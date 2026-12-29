import os
import shutil
import subprocess
import tempfile

import numpy as np
import pyloudnorm as pyln
import soundfile as sf
from pedalboard import Gain, HighpassFilter, Limiter, LowpassFilter, Pedalboard, Reverb
from scipy.signal import resample_poly

SR = 44100
TARGET_LUFS = -18.0
CEILING_DB = -1.5
OGG_COMPRESSION = 0.3


def _first_existing(paths):
    for path in paths:
        if path and os.path.exists(os.path.expanduser(path)):
            return os.path.expanduser(path)
    return None


def find_soundfont():
    found = _first_existing([
        os.environ.get("SOUNDFONT"),
        os.path.join(os.path.dirname(__file__), "GeneralUser-GS.sf2"),
        "~/.local/soundfonts/GeneralUser-GS.sf2",
        "/usr/share/sounds/sf2/GeneralUser-GS.sf2",
        "/usr/share/soundfonts/GeneralUser-GS.sf2",
    ])
    assert found, "GeneralUser-GS.sf2 not found; set SOUNDFONT=/path/to/GeneralUser-GS.sf2"
    return found


def find_fluidsynth():
    found = shutil.which(os.environ.get("FLUIDSYNTH", "fluidsynth")) or _first_existing([
        os.environ.get("FLUIDSYNTH"), "~/.local/mm/fs/bin/fluidsynth", "/usr/bin/fluidsynth",
    ])
    assert found, "fluidsynth not found; set FLUIDSYNTH=/path/to/fluidsynth"
    return found


def render_midi(midi_path, soundfont):
    fluidsynth = find_fluidsynth()
    with tempfile.TemporaryDirectory() as folder:
        out = os.path.join(folder, "render.wav")
        cmd = [fluidsynth, "-ni", "-q", "-g", "1.0", "-R", "0", "-C", "0", "-r", str(SR), "-O", "float", "-F", out, soundfont, midi_path]
        subprocess.run(cmd, check=True, capture_output=True)
        audio, sr = sf.read(out, dtype="float32", always_2d=True)
    assert sr == SR, sr
    return audio


def active_level(audio):
    mono = np.abs(audio).max(axis=1)
    frames = mono[: len(mono) // 256 * 256].reshape(-1, 256).max(axis=1)
    loud = frames[frames > 1e-4]
    if loud.size == 0:
        return -120.0
    return 20 * np.log10(max(1e-9, float(np.percentile(loud, 90))))


def mix(stems, gains):
    length = max(len(audio) for _, audio in stems)
    out = np.zeros((length, 2), dtype=np.float32)
    for (stem, audio), gain in zip(stems, gains):
        out[: len(audio)] += audio * gain
    return out


def process(audio):
    board = Pedalboard([
        HighpassFilter(cutoff_frequency_hz=45.0),
        LowpassFilter(cutoff_frequency_hz=7000.0),
        Reverb(room_size=0.72, damping=0.6, wet_level=0.2, dry_level=0.8, width=1.0),
    ])
    return board(audio, SR)


def integrated_lufs(audio):
    return float(pyln.Meter(SR).integrated_loudness(np.ascontiguousarray(audio, dtype=np.float64)))


def true_peak_db(audio):
    peak = float(np.abs(resample_poly(audio, 4, 1, axis=0)).max())
    return 20 * np.log10(max(peak, 1e-9))


def master(audio):
    audio = audio.copy()
    for _ in range(4):
        audio = (Gain(gain_db=TARGET_LUFS - integrated_lufs(audio))(audio, SR)).astype(np.float32)
        peak = true_peak_db(audio)
        if peak <= CEILING_DB:
            break
        audio = Limiter(threshold_db=CEILING_DB - 0.3, release_ms=120.0)(audio, SR).astype(np.float32)
    return audio


def seam_report(audio):
    step = float(np.abs(audio[-1] - audio[0]).max())
    diffs = np.abs(np.diff(audio, axis=0)).max(axis=1)
    normal = float(np.percentile(diffs, 99.99))
    tail = audio[-SR // 20:]
    head = audio[: SR // 20]
    return {
        "seam_step_dbfs": round(20 * np.log10(max(step, 1e-9)), 1),
        "normal_step_dbfs": round(20 * np.log10(max(normal, 1e-9)), 1),
        "seam_ok": step <= normal * 1.5,
        "tail_rms_dbfs": round(20 * np.log10(max(float(np.sqrt((tail ** 2).mean())), 1e-9)), 1),
        "head_rms_dbfs": round(20 * np.log10(max(float(np.sqrt((head ** 2).mean())), 1e-9)), 1),
    }


def section_loudness(audio, boundaries_seconds):
    return [round(integrated_lufs(audio[int(a * SR): int(b * SR)]), 1) for a, b in boundaries_seconds]


def export(audio, path):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with sf.SoundFile(path, "w", samplerate=SR, channels=2, format="OGG", subtype="VORBIS", compression_level=OGG_COMPRESSION) as out:
        for start in range(0, len(audio), 65536):
            out.write(audio[start:start + 65536])
    return path
