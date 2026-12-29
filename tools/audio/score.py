import random
import re

from mido import Message, MidiFile, MidiTrack, MetaMessage

TICKS = 480
PC = {"C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11}
ACCIDENTAL = {"#": 1, "b": -1, "": 0}
QUALITIES = {
    "": (0, 4, 7), "5": (0, 7), "m": (0, 3, 7), "6": (0, 4, 7, 9), "7": (0, 4, 7, 10), "9": (0, 4, 7, 10, 14),
    "maj7": (0, 4, 7, 11), "maj9": (0, 4, 7, 11, 14), "m6": (0, 3, 7, 9), "m7": (0, 3, 7, 10), "m9": (0, 3, 7, 10, 14),
    "add9": (0, 4, 7, 14), "sus4": (0, 5, 7), "7sus4": (0, 5, 7, 10), "6/9": (0, 4, 7, 9, 14), "dim": (0, 3, 6),
}
NOTE_NAME = re.compile(r"^([A-G])([#b]?)(\d)$")
CHORD_NAME = re.compile(r"^([A-G])([#b]?)([a-z0-9/]*)(?:/([A-G])([#b]?))?$")


def pitch(name):
    match = NOTE_NAME.match(name)
    assert match, name
    letter, accidental, octave = match.groups()
    return 12 * (int(octave) + 1) + PC[letter] + ACCIDENTAL[accidental]


def name_of(midi):
    letters = ["C", "C#", "D", "Eb", "E", "F", "F#", "G", "Ab", "A", "Bb", "B"]
    return "%s%d" % (letters[midi % 12], midi // 12 - 1)


def chord(symbol):
    root, root_acc, quality, bass, bass_acc = CHORD_NAME.match(symbol).groups()
    base = PC[root] + ACCIDENTAL[root_acc]
    bass_pc = base if bass is None else PC[bass] + ACCIDENTAL[bass_acc]
    return [base + interval for interval in QUALITIES[quality]], bass_pc


def voicing(tones, low, high):
    out = []
    for tone in tones:
        midi = low + (tone - low) % 12
        while midi <= high:
            out.append(midi)
            midi += 12
    return sorted(set(out))


def octave_note(pc, octave):
    return 12 * (octave + 1) + pc % 12


def parse_melody(text, beats):
    notes, beat = [], 0.0
    for bar in text.strip().split("|"):
        total = 0.0
        for token in bar.split():
            note, _, length = token.partition(":")
            length = float(length)
            if note != "r":
                notes.append((beat, length, pitch(note)))
            beat += length
            total += length
        assert abs(total - beats) < 1e-6, "bar %s sums to %s beats" % (bar.strip(), total)
    return notes


def humanize(notes, bpm, seed, timing_ms=10.0, velocity_delta=5.0):
    rng = random.Random(seed)
    jitter = timing_ms / 1000.0 * bpm / 60.0
    return [(max(0.0, start + rng.uniform(-jitter, jitter)), length, note, max(1, min(127, velocity + rng.uniform(-velocity_delta, velocity_delta))))
            for start, length, note, velocity in notes]


def sounding_beats(notes, total_beats):
    sounding = [False] * total_beats
    for start, length, *_ in notes:
        for beat in range(int(start), min(total_beats, int(start + length + 0.999))):
            sounding[beat] = True
    return sounding


def rests_every(notes, beats_per_bar, total_beats, bars=4):
    sounding = sounding_beats(notes, total_beats)
    window = beats_per_bar * bars
    return all(any(not busy for busy in sounding[start:start + window]) for start in range(0, total_beats, window))


class Stem:
    def __init__(self, name, program, notes):
        self.name = name
        self.program = program
        self.notes = notes


def write_midi(path, bpm, beats_per_bar, total_beats, stems, passes=1):
    midi = MidiFile(ticks_per_beat=TICKS)
    tempo = MidiTrack()
    midi.tracks.append(tempo)
    us_per_beat = int(round(60_000_000 / bpm))
    tempo.append(MetaMessage("set_tempo", tempo=us_per_beat, time=0))
    tempo.append(MetaMessage("time_signature", numerator=beats_per_bar, denominator=4, time=0))
    for stem in stems:
        track = MidiTrack()
        midi.tracks.append(track)
        track.append(MetaMessage("track_name", name=stem.name, time=0))
        track.append(Message("program_change", program=stem.program, channel=0, time=0))
        events = []
        for repeat in range(passes):
            for start, length, note, velocity in stem.notes:
                on = int(round((start + repeat * total_beats) * TICKS))
                off = on + max(1, int(round(length * TICKS)))
                events.append((on, 1, Message("note_on", note=note, velocity=int(round(velocity)), channel=0)))
                events.append((off, 0, Message("note_off", note=note, velocity=0, channel=0)))
        events.sort(key=lambda event: (event[0], event[1]))
        last = 0
        for tick, _, message in events:
            message.time = tick - last
            last = tick
            track.append(message)
        track.append(MetaMessage("end_of_track", time=0))
    midi.save(path)
