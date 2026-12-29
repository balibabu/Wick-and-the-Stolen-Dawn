from dataclasses import dataclass, field

from audio.score import Stem, chord, humanize, octave_note, parse_melody, pitch, rests_every, voicing

LANTERN_RHYTHM = (2, 1, 3)


@dataclass
class Section:
    name: str
    chords: list
    melody: str
    mute: tuple = field(default_factory=tuple)


@dataclass
class Layer:
    name: str
    program: int
    level_db: float
    velocity: int
    pattern: object


@dataclass
class Track:
    name: str
    bpm: int
    beats: int
    sections: list
    layers: list
    melody_program: int
    melody_velocity: int
    lantern: tuple
    seed: int


def sustained(pcs, bass_pc, beats):
    return [(0.0, float(beats), midi) for midi in voicing(pcs, 55, 71)]


def arpeggio(pcs):
    tones = voicing(pcs, 48, 83)
    order = [0, 2, 1] if len(tones) < 4 else [0, 3, 2]
    return [(float(i), 1.0, tones[index]) for i, index in enumerate(order)]


def root(bar, bass_pc, beats):
    notes = [(0.0, beats - 0.5, octave_note(bass_pc, 2))]
    if bar % 4 == 3:
        notes.append((beats - 1.0, 1.0, octave_note(bass_pc, 2) + 7))
    return notes


def w2_patterns():
    def pad(bar, pcs, bass_pc, beats, bar_beat):
        return [(bar_beat + offset, length, midi) for offset, length, midi in sustained(pcs, bass_pc, beats)]

    def harp(bar, pcs, bass_pc, beats, bar_beat):
        order = arpeggio(pcs)
        if bar % 2:
            order = order[::-1]
        return [(bar_beat + offset, length, midi) for offset, length, midi in order]

    def bass(bar, pcs, bass_pc, beats, bar_beat):
        return [(bar_beat + offset, length, midi) for offset, length, midi in root(bar, bass_pc, beats)]

    return pad, harp, bass


PAD, HARP, BASS = w2_patterns()

W2_A = ["Cmaj7", "Bm7", "Cmaj7", "Em9", "Am9", "Bm7", "Cmaj7", "D6/9"]
W2_B = ["Am9", "Em9", "Am9", "Bm7", "Cmaj7", "Cm6", "G/D", "Dsus4"]

MELODY_A = """
E5:2 r:1 | D5:1 F#5:2 | G5:3 | G4:1 B4:1 F#5:1 |
E5:3 | D5:2 B4:1 | E5:1.5 D5:.5 B4:1 | A4:2 r:1
"""
MELODY_A2 = """
G5:2 r:1 | F#5:1 D5:1 B4:1 | E5:2 G5:1 | F#5:1 D5:1 B4:1 |
C5:2 E5:1 | D5:3 | B4:1.5 A4:.5 F#4:1 | A4:2 r:1
"""
MELODY_B = """
E5:3 | B4:3 | C5:2 r:1 | F#5:3 |
E5:3 | Eb5:2 C5:1 | D5:2 B4:1 | A4:2 r:1
"""
MELODY_A3 = """
E5:2 r:1 | D5:1 F#5:2 | G5:3 | G4:1 B4:1 F#5:1 |
E5:3 | D5:2 r:1 | G4:2 B4:1 | F#5:3
"""

W2 = Track(
    name="w2", bpm=66, beats=3, seed=202,
    sections=[
        Section("A", W2_A, MELODY_A, mute=("pad",)),
        Section("A'", W2_A, MELODY_A2),
        Section("B", W2_B, MELODY_B),
        Section("A''", W2_A, MELODY_A3),
    ],
    layers=[
        Layer("pad", 89, -16.0, 42, PAD),
        Layer("harp", 46, -12.0, 54, HARP),
        Layer("bass", 35, -10.0, 60, BASS),
    ],
    melody_program=11, melody_velocity=80, lantern=("G4", "B4", "F#5"),
)

TRACKS = {"w2": W2}


def arrange(track):
    stems = {layer.name: [] for layer in track.layers}
    melody = []
    total_bars = sum(len(section.chords) for section in track.sections)
    bar = 0
    for section in track.sections:
        for index, symbol in enumerate(section.chords):
            pcs, bass_pc = chord(symbol)
            bar_beat = (bar + index) * track.beats
            for layer in track.layers:
                if layer.name in section.mute:
                    continue
                for offset, length, midi in layer.pattern(index, pcs, bass_pc, track.beats, bar_beat):
                    stems[layer.name].append((offset, length, midi, layer.velocity))
        for start, length, midi in parse_melody(section.melody, track.beats):
            melody.append((bar * track.beats + start, length, midi, track.melody_velocity))
        bar += len(section.chords)
    total_beats = total_bars * track.beats
    assert rests_every(melody, track.beats, total_beats), "melody needs a rest beat every 4 bars"
    return total_beats, [Stem("melody", track.melody_program, humanize(melody, track.bpm, track.seed))] + [
        Stem(layer.name, layer.program, humanize(stems[layer.name], track.bpm, track.seed + number))
        for number, layer in enumerate(track.layers)
    ]


def lantern_present(track):
    wanted = [pitch(note) for note in track.lantern]
    total_beats, stems = arrange(track)
    notes = sorted((start, length, midi) for start, length, midi, _ in stems[0].notes)
    for index in range(len(notes) - 2):
        window = notes[index:index + 3]
        if [midi for _, _, midi in window] == wanted and [length for _, length, _ in window] == [float(b) for b in LANTERN_RHYTHM]:
            return True
    return False
