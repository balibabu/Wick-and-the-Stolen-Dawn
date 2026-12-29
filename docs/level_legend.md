# Level map legend and authoring rules

One character = one 32 px tile. Rows may have different lengths (the builder pads with `.`); keep them aligned anyway. Levels live in `core/levels/w<world>.gd`, one `levels()` function returning an Array of Dictionaries:

```gdscript
{
	"id": "1-1", "name": "First Light",
	"rows": [ "....", "...." ],
	"dark": true,            (optional: lantern light + CanvasModulate; world 2 default maps use it)
	"skin": 1,               (optional: spikes skin 0 bramble, 1 crystal, 2 ice, 3 iron; defaults to world − 1 capped at 3)
	"chaser": "lava",        (optional: kind of the `Z` chaser — "lava" | "snow" | "darkness")
	"boss": true,            (optional; defaults to true when the id ends in -8)
	"twist": ["icicles"],    (boss only: any of "icicles", "blobs", "lava")
	"tint": Color(0.5, 0.85, 1),  (boss only: Sprite modulate)
	"music": "boss",         (optional override)
}
```

## Terrain (drawn as tiles)

| Char | Meaning |
| --- | --- |
| `#` | solid ground (auto-edges) |
| `=` | one-way platform (jump through from below) |
| `I` | ice: solid, slippery (accel 300 / friction 200) |
| `<` `>` | conveyor left / right (solid, adds 60 px/s) |
| `L` | lava (no collision; touching returns Wick to the checkpoint) |
| `W` | water / freezing water (same as lava visually blue) |
| `V` | vanishing brick (2 s visible / 2 s gone; checkerboard phases) |
| `M` | crumbling ledge (horizontal runs merge into one ledge) |

## Entities

| Char | Meaning | Placement |
| --- | --- | --- |
| `P` | Wick's start (exactly one) | cell centre |
| `B` | beacon = level exit (exactly one, non-boss) | stands on the floor (cell bottom) |
| `U` | the Umbra boss (exactly one, boss levels only) | cell centre |
| `C` | checkpoint lamp | cell centre |
| `f` `*` `H` `K` | firefly, star shard (exactly 3 per normal level), heart, key | cell centre |
| `^` | spikes (world skin) | cell centre |
| `g` `t` `h` `s` | Gloomling, Thornback, Moth, Spitter | cell centre, stands on the floor below |
| `x` | bounce mushroom (520 px/s) | cell centre, stands on the floor below |
| `o` | moon platform (solid for 4 s after a Flash) | collision at the top of this cell |
| `R` | brazier (Flash lights it → opens the nearest `G` gate or `E` elevator to its right; never a `D` key gate) | cell bottom |
| `1` `2` `3` `4` | ordered braziers (light in this order; wrong order resets all; once all are lit each opens its nearest `G` gate / `E` elevator to the right) | cell bottom |
| `G` | gate, 2 tiles tall, bottom on this cell's floor (stacked `G`s merge) | cell bottom |
| `D` | locked gate (needs a key; same geometry as `G`) | cell bottom |
| `m` | moving platform, horizontal, travels 3 tiles right and back | cell centre |
| `n` | moving platform, vertical, travels 3 tiles up and back | cell centre |
| `E` | elevator: vertical platform (3 tiles up) that only moves once the nearest brazier to its left is lit | cell centre |
| `i` | icicle hanging from the ceiling (cell above it must be solid) | cell centre |
| `j` | fire jet (1.5 s on / 1.5 s off; flame 2 tiles tall) | stands on the floor below |
| `Y` | updraft column (vertical runs merge; lifts at 80 px/s) | column |
| `k` `q` | wind pushing right / left (horizontal runs merge) | row |
| `Z` | chaser wall (one per level; kind from `"chaser"`); starts at the left edge, advances once Wick moves | left edge |

## Design rules (from the brief)

- Normal levels 80–150 tiles wide, 10–14 rows tall (vertical levels may be taller and narrower, but still ≥ 40 columns). Boss arenas exactly the one-screen layout from brief §12 (20 × 11), decorated with `===` platforms and hazards per world.
- Every normal level: exactly one `P`, one `B`, three `*`, at least one `C` placed **before** the hardest part (every 50–70 tiles on long levels).
- Shards: one off the main path, one after a tricky jump, one behind a Flash (from 1-4 onward: behind a brazier gate or on a moon platform).
- No gap wider than 3 tiles and no ledge taller than 2 tiles unless there is a mushroom, moon platform, moving platform, updraft or stair steps.
- Jump reach: 2¼ tiles high, 3 tiles far (4½ tiles with a mushroom, 480 px/s moth bounce ≈ 5 tiles).
- Recipe per level: show the new idea somewhere safe → add a risk → mix it with an older idea.
- Keep the floor on the bottom two rows mostly solid; pits are gaps of 1–3 columns (KillZone below) or filled with `L` / `W`.
- World skins: 1 brambles/ponds (`W`), 2 pits/crystal spikes, 3 ice (`I`) / freezing water (`W`) / icicles, 4 lava (`L`) / jets (`j`), 5 wind / vanishing bricks (`V`) / iron spikes.

## World 5 boss (5-8 Dawn)

`"twist": ["icicles", "blobs", "lava"]`, some `L` on the floor edges, no tint. World 2 boss: `"dark": true`, moon platforms on the sides. World 3 boss: `"twist": ["icicles"]`, `"tint": Color(0.72, 0.88, 1)`. World 4 boss: `"twist": ["blobs", "lava"]`, `"tint": Color(1, 0.54, 0.4)`, lava on part of the floor.

## Validation

Run `~/.local/bin/godot --headless --path . -s tools/validate_levels.gd` — it reports errors (must fix) and warnings (check by hand).
