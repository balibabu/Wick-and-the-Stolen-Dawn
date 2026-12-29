# Wick and the Stolen Dawn

A 2D adventure platformer for Android (also runs on PC), built with Godot 4.7 (Compatibility renderer).
Wick, a young lamplighter carrying the last lit lantern, crosses five lands and relights their beacons to bring morning back.

5 worlds × 8 levels (7 normal + 1 boss), one-button **Flash** mechanic (stuns enemies, makes moon platforms solid, lights braziers), star shards, fireflies, checkpoints, saving.

## Running

### PC (keyboard)

| Action | Keys |
| --- | --- |
| Move | A / D or ← / → |
| Jump | Space / W / ↑ (release early for a short hop) |
| Flash | F / X / Shift |
| Pause | Esc / P |

```bash
~/.local/bin/godot --path .
```

### Android

Export templates for Godot 4.7.2 and an Android SDK with a debug keystore must be configured in *Editor → Editor Settings → Export → Android*.

```bash
godot --headless --path . --export-debug "Android" build/wick-and-the-stolen-dawn.apk
adb install build/wick-and-the-stolen-dawn.apk
```

The game is landscape (sensor landscape), uses `TouchScreenButton` controls (left/right bottom-left with pass-by press, jump bottom-right, flash beside it, pause top-right) and saves progress to `user://wick_save.cfg`.

## Project layout

| Path | Contents |
| --- | --- |
| `autoload/` | `GameManager` (progress, save, run state), `SceneChanger` (fades), `AudioManager` (SFX pool + music) |
| `core/` | `SpriteLib` (SpriteFrames from the sheets), `TileSetFactory`, `LevelBuilder` (ASCII maps → tiles/entities), `LevelTemplate` scene + controller, `levels/w1–w5.gd` (all 40 maps) |
| `actors/player/` | Wick: movement, health, lantern light, Flash, Hurtbox/FlashArea, camera, lantern light |
| `actors/enemies/` | Gloomling, Thornback, Moth, Spitter, spit blob, the Umbra boss |
| `objects/` | Pickups, checkpoint, brazier, gate, mushroom, spikes, moon platform, beacon, platforms, hazards, wind |
| `ui/` | Title, How to Play, world map, level select, HUD, hint banner, pause, results, touch controls, `ui_kit.gd` styles |
| `levels/<id>.tscn` | One inherited scene per level (just sets `level_id`) |
| `assets/` | Starter sprite sheets (`sprites/`, `ui_sprites/`), generated tiles, backgrounds, launcher icons (`icons/`), audio (SoundFont music as `.ogg`, synthesised effects as `.wav`) |
| `tools/` | `gen_art.py` + `art/` package (tiles, backgrounds, UI and object art — deterministic), `gen_audio.py`, `compose_music.py` + `audio/` package (SoundFont scores, rendering, metering), `validate_levels.gd` + `level_audit.gd`, `smoke_test.tscn`, `flow_test.tscn`, `stomp_test.tscn` |
| `docs/` | `architecture.md` (contracts), `level_legend.md` (map format + design rules) |

## Authoring levels

Levels are ASCII maps, one character per 32 px tile — see `docs/level_legend.md`. Edit `core/levels/w<n>.gd` and validate:

```bash
godot --headless --path . -s tools/validate_levels.gd
```

Besides the structural checks, `tools/level_audit.gd` simulates Wick with the real physics constants (tile collision, jump arcs, ice, mushroom and moth bounces, updrafts, gusts, conveyors, one-way and moving platforms, lifts, key gates, braziers) and explores every level from the start. It fails the run when the beacon, any star shard, heart, key, firefly or checkpoint cannot be collected, or when a gate or brazier can never be opened, and warns about cells that need an edge-of-tile takeoff. The full pass takes about five minutes.

## Regenerating art and audio

```bash
python3 tools/gen_art.py
python3 tools/gen_audio.py
godot --headless --path . --import
```

## Music

Tracks are composed as note lists in `tools/audio/tracks.py` (chords, melody notation `E5:2 r:1 | ...`, instruments by GM program), rendered through FluidSynth with the GeneralUser GS SoundFont, then filtered, reverberated and mastered to -18 LUFS / -1.5 dBTP. Each render prints length, loudness, true peak, per-section loudness and the loop-seam check, and writes `assets/audio/music/<track>.ogg` plus the reference MIDI to `tools/audio/scores/`.

```bash
pip install numpy scipy soundfile mido pyloudnorm pedalboard
sudo apt install fluidsynth
curl -L -o ~/.local/soundfonts/GeneralUser-GS.sf2 https://github.com/mrbumpy409/GeneralUser-GS/raw/main/GeneralUser-GS.sf2
python3 tools/compose_music.py w2
python3 tools/compose_music.py --check
```

`FLUIDSYNTH` and `SOUNDFONT` override the binary and SoundFont paths. Music and effects play on separate `Music` / `SFX` audio buses with their own volume sliders in Settings; tracks crossfade over one second.

## Automated checks

```bash
godot --headless --path . res://tools/smoke_test.tscn
DISPLAY=:99 godot --path . res://tools/flow_test.tscn
```

The flow test drives the real game (title → map → level select → levels → pause → results) and writes screenshots to `/tmp/wick_shots`.
`FLOW_MOBILE=1` renders it at a phone aspect ratio (1920×864) and `WICK_MOBILE=1` switches on the touch layout (touch buttons, safe inset) on desktop.
The stomp test drops Wick onto a Gloomling from several heights and walks into it from the side.

```bash
DISPLAY=:99 godot --path . res://tools/stomp_test.tscn
WICK_MOBILE=1 FLOW_MOBILE=1 DISPLAY=:99 godot --path . --resolution 1920x864 res://tools/flow_test.tscn
```
