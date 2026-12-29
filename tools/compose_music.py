#!/usr/bin/env python3
import json
import os
import sys
import tempfile

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))

import numpy as np
import soundfile as sf

from audio.render import SR, active_level, export, find_soundfont, integrated_lufs, master, mix, process, render_midi, seam_report, section_loudness, true_peak_db
from audio.score import write_midi
from audio.tracks import TRACKS, arrange, lantern_present

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
MUSIC_DIR = os.path.join(ROOT, "assets", "audio", "music")
SCORE_DIR = os.path.join(ROOT, "tools", "audio", "scores")


def second_pass(track, total_beats, stems, length):
    soundfont = find_soundfont()
    rendered = []
    with tempfile.TemporaryDirectory() as folder:
        for stem in stems:
            path = os.path.join(folder, stem.name + ".mid")
            write_midi(path, track.bpm, track.beats, total_beats, [stem], passes=2)
            audio = render_midi(path, soundfont)
            chunk = audio[length: 2 * length]
            second = np.zeros((length, 2), dtype=np.float32)
            second[: len(chunk)] = chunk
            rendered.append(second)
    return rendered


def section_bounds(track):
    seconds_per_beat = 60.0 / track.bpm
    bounds, beat = [], 0.0
    for section in track.sections:
        start = beat
        beat += len(section.chords) * track.beats
        bounds.append((start * seconds_per_beat, beat * seconds_per_beat))
    return bounds


def measure(audio, track):
    bounds = section_bounds(track)
    return {
        "length_s": round(len(audio) / SR, 2),
        "lufs": round(integrated_lufs(audio), 1),
        "true_peak_dbtp": round(true_peak_db(audio), 1),
        "sections_lufs": {section.name: value for section, value in zip(track.sections, section_loudness(audio, bounds))},
        "seam": seam_report(audio),
    }


def render_track(track, check_only=False):
    total_beats, stems = arrange(track)
    length = int(round(total_beats * 60.0 / track.bpm * SR))
    os.makedirs(SCORE_DIR, exist_ok=True)
    write_midi(os.path.join(SCORE_DIR, track.name + ".mid"), track.bpm, track.beats, total_beats, stems)
    rendered = second_pass(track, total_beats, stems, length)
    melody_level = active_level(rendered[0])
    gains = [1.0] + [10 ** ((melody_level + layer.level_db - active_level(audio)) / 20) for layer, audio in zip(track.layers, rendered[1:])]
    final = master(process(mix(list(zip(stems, rendered)), gains)))
    report = measure(final, track)
    report.update({
        "track": track.name, "bpm": track.bpm, "bars": total_beats // track.beats,
        "lantern_motif": lantern_present(track),
        "parts_db": {stem.name: round(active_level(audio) + 20 * np.log10(gain), 1) for stem, audio, gain in zip(stems, rendered, gains)},
    })
    if check_only:
        return report
    path = export(final, os.path.join(MUSIC_DIR, track.name + ".ogg"))
    decoded, sr = sf.read(path, dtype="float32", always_2d=True)
    report["decoded"] = measure(decoded, track)
    report["file"] = os.path.relpath(path, ROOT)
    return report


def main():
    args = sys.argv[1:]
    check_only = "--check" in args
    names = [arg for arg in args if not arg.startswith("--")] or sorted(TRACKS)
    for name in names:
        print(json.dumps(render_track(TRACKS[name], check_only), indent=1))


if __name__ == "__main__":
    main()
