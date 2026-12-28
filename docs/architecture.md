# Wick and the Stolen Dawn — architecture contracts

All code lives in this Godot 4.7 project (Compatibility renderer, 640×360 viewport). Scripts have **no comments**. Use tabs for indentation (GDScript). Every scene must load without errors: verify with `~/.local/bin/godot --headless --path . --import` and by running `~/.local/bin/godot --headless --path . --quit-after 3 res://path/to/scene.tscn` (parse errors print to stderr).

## Folders (write scopes)

| Folder | Owner | Contents |
| --- | --- | --- |
| `autoload/`, `core/`, `actors/player/`, `levels/`, `project.godot` | lead | GameManager, SceneChanger, AudioManager, SpriteLib, TileSetFactory, LevelBuilder, LevelTemplate, player |
| `actors/enemies/` | enemies agent | gloomling, thornback, moth, spitter, spit_blob, umbra_boss |
| `objects/` | objects agent | pickups, checkpoint, brazier, gate, mushroom, spikes, moon platform, beacon, platforms, hazards, wind zone |
| `ui/` | ui agent | title, world_map, level_select, hud, pause_menu, results, touch_controls |
| `assets/tiles`, `assets/backgrounds`, `assets/audio`, `assets/ui_sprites/extra`, `icon.png` | art agent | generated PNG/WAV |
| `core/levels/*.gd`, `tools/validate_levels.gd` | levels agent | 40 level maps |

## Collision layers

| Layer | Bit value | Holds |
| --- | --- | --- |
| 1 World | 1 | ground, platforms, gates (StaticBody2D / AnimatableBody2D) |
| 2 Player | 2 | Wick's CharacterBody2D (layer 2, mask 1) |
| 3 Enemies | 4 | enemy Hitbox Area2D (layer 4, mask 0, `monitorable`) |
| 4 Flashables | 8 | brazier / moon platform areas and blobs (layer 8, mask 0, `monitorable`) |
| 5 Hazards | 16 | spikes, blobs, lava, water, jets, falling icicles (layer 16, mask 0) |

Pickups / mushroom / checkpoint / beacon are Area2D with `collision_mask = 2`, `collision_layer = 0` and use `body_entered`.

## Groups and meta (how things find each other)

- An enemy `Hitbox` (Area2D, layer 4) is in group `enemy_hitbox` and has meta `target` = the enemy root (`set_meta("target", self)` in the enemy's `_ready`). Wick's Hurtbox (mask 4|16) scans overlaps each physics frame: for `enemy_hitbox` areas it calls `target.player_touched(player)`; for areas in group `hazard` it calls `player.hurt(area.global_position, area.is_in_group("bounce"))`; for areas in group `respawn_hazard` it calls `player.respawn_fall()`.
- Anything reactable to Flash is an Area2D on layer 8 with meta `target` = owner. Wick's FlashArea (mask 4|8) reads `get_overlapping_areas()` when Flash fires and calls `target.on_flashed()`. Enemy Hitboxes therefore also carry `target`, and enemies implement `on_flashed()`.
- Lava, water and the level KillZone are Area2D in group `respawn_hazard` (layer 16). Spikes / jets / falling icicles / blobs are in group `hazard` (spikes and jets also `bounce`).
- The running level is `get_tree().current_scene`. It exposes `player`, `set_checkpoint(pos)`, `return_to_checkpoint()`, `complete_level()`.

## Core APIs (already implemented)

### `GameManager` (autoload)
`level_info(id := "") -> Dictionary` {id, name, world, index, boss, dark, skin, music, rows}, `is_unlocked(id)`, `is_world_unlocked(w)`, `world_stars(w)`, `world_fireflies(w)`, `total_stars()`, `total_fireflies()`, `start_level(id)`, `restart_level()`, `next_level_id()`, `complete_level(stars, fireflies)`, `set_music(bool)`, `set_sfx(bool)` (both save), signal `settings_changed`.
Run state: `current_level_id`, `selected_world`, `last_result` {level_id, stars, fireflies, next_id, world}, `run_shards: Array[int]` (indices 0–2 collected this level), `run_fireflies: int`, `run_keys: int`, `checkpoint: Vector2`, `checkpoint_set: bool`. Settings: `music_on`, `sfx_on`.

### `SceneChanger` (autoload)
`change_scene(path)`, `reload_scene()` (fade out/in; safe to call repeatedly, ignores while busy).

### `AudioManager` (autoload)
`play_sfx(name, volume_db := 0.0, pitch := 1.0)` (names below), `play_music(track)` (tracks: `title`, `w1`…`w5`, `boss`), `stop_music()`.
SFX names: `jump land flash fizzle firefly shard hurt stomp stun checkpoint gate beacon boss_hit defeat ui_click heart key mushroom splash poof crumble jet swoop icicle bounce unlock`.

### `SpriteLib` (`class_name SpriteLib`, static)
- `frames(key) -> SpriteFrames` keys: `wick gloomling moth thornback spitter spit_blob umbra items checkpoint brazier mushroom moon_platform spikes gate beacon flash_burst poof`.
  Animations: wick `idle run jump fall flash hurt defeat`; walkers `walk stunned`; moth `fly stunned`; spitter `idle spit`; spit_blob `fly`; umbra `idle attack stunned defeat`; items `firefly star heart key`; checkpoint/brazier/beacon `unlit lit`; mushroom `idle bounce`; moon_platform `hidden solid flicker glow`; spikes `bramble crystal ice iron`; gate `closed open`; flash_burst `burst`; poof `poof`.
- `atlas(key, frame_index) -> AtlasTexture`, `hud_icon(name) -> AtlasTexture` (`heart_full heart_empty firefly shard shard_empty`), `button_texture(name, pressed := false)` for `left right jump flash pause`.
- `spawn_effect(key, parent, pos, anim := "") -> AnimatedSprite2D` one-shot effect that frees itself (use for `poof` and `flash_burst`).

### `TileSetFactory` (`class_name TileSetFactory`, static)
`make(world) -> TileSet`, `tile_texture(world, coords) -> AtlasTexture` (32×32 tile from `assets/tiles/w<world>.png`), `decor_coords(i)`, `cell_coords(kind)`. Kind enum: `NONE SOLID ONEWAY ICE CONV_L CONV_R CRUMBLE VANISH LAVA WATER`. Tilesheet layout (4 columns × 8 rows, 32 px): rows 0–3 terrain variants, row 4 `=` platform (0,4), ice (1,4), conveyor left (2,4), right (3,4); row 5 crumbling (0,5), vanishing brick (1,5), lava (2,5), water (3,5); rows 6–7 decor.
The running level's Ground TileMapLayer is `get_tree().current_scene.get_node("World/Ground")`; feet tile kind: `ground.get_cell_tile_data(ground.local_to_map(pos)).get_custom_data("kind")`.

### Player — `res://actors/player/player.tscn` (root `Player: CharacterBody2D`, child `Camera: Camera2D`)
Properties: `hearts: int`, `light: float`, `facing: int` (1 or −1), `velocity`, `input_locked: bool`, `invincible: bool`.
Methods: `bounce(speed)` (stomp 260/360, mushroom 520, moth 480), `hurt(source_pos, bounce_up := false)`, `respawn_fall()` (pit/lava/water: −1 heart, back to checkpoint or defeat), `respawn_at(pos)`, `add_light(amount)`, `refill_light()`, `heal()`, `add_key()`, `has_key()`, `consume_key()`, `collect_firefly()`, `collect_shard(index)`, `can_stomp(target_y) -> bool`.
Signals: `hearts_changed(hearts)`, `light_changed(light)`, `shards_changed(count)`, `fireflies_changed(count)`, `keys_changed(count)`, `flashed`, `died` (after the defeat animation).

## Enemy contracts (enemies agent)

- Root `CharacterBody2D` (`collision_layer = 4`, `collision_mask = 1`); children `Sprite: AnimatedSprite2D`, `Shape: CollisionShape2D`, `Hitbox: Area2D` (`collision_layer = 4`, `collision_mask = 0`, `monitorable = true`) with a `CollisionShape2D`, `LedgeRay: RayCast2D` pointing down and ahead, `WallRay: RayCast2D` ahead.
- Every enemy implements `player_touched(player)`, `on_flashed()`, `defeat()` (poof effect + `stomp` sfx, `queue_free`), `stun()` (3 s, `stun` sfx). States: PATROL, STUNNED, DEFENDED→freed. Flip `Sprite.flip_h` to face the move direction.
- Stomp rule: `player.can_stomp(global_position.y)` and the enemy is stompable → `player.bounce(260 or 360 if Jump held)` then `defeat()`. Thornback is stompable only while stunned. Moth: stomp defeats it; while stunned a touch is a springboard `player.bounce(480)` and the moth survives.
- Walker: `speed` 40 (gloomling) / 30 (thornback), gravity 900, turns at walls (`is_on_wall()` or WallRay) and ledges (LedgeRay not colliding). Collision: gloomling 18×18 at (0, 7); thornback 22×14 at (0, 9). Origin at cell centre (feet at +16).
- Moth: no gravity, bobs ±6 px in place; if the player is within 120 px it drifts toward him at 45 px/s; collision circle r 8.
- Spitter: rooted (no movement), `spit` every 2.5 s when the player is within 220 px, fires the blob on frame 3 of `spit` (use `frame_changed`), blob speed 90 toward the player. Collision 16×26 at (0, 3).
- `spit_blob.tscn`: root `CharacterBody2D` (layer 16 + 8, mask 1), `setup(from: Vector2, dir: Vector2, speed := 90.0)`, `on_flashed()` pops it, vanishes on walls (`is_on_wall()`), after 4 s, or when it hits the player (`player.hurt(global_position)`); `fly` animation; `poof` on pop.
- `umbra_boss.tscn`: root `CharacterBody2D` (layer 4, mask 0, gravity 0), circle r 20. `setup(config: Dictionary)` with `config = {twist: Array[String], tint: Color, world: int, arena: Rect2}` (called before `add_child`). Signal `defeated`. States: HOVER 2.5 s (drift side to side near the arena ceiling) → WARN 0.6 s (stop, flare eyes: play `attack`?) → ATTACK swoop to the player's position → LOW 1.8 s near the floor → back to HOVER. `on_flashed()` only while LOW → STUNNED 2.5 s (drops to the floor, `stunned` anim, `stun` sfx). While STUNNED `player_touched` → `player.bounce(360 if Jump held else 260)`, `boss_hit` sfx, one hit, then INVULNERABLE 1.5 s (blink) and +10 % speed. Otherwise touch hurts the player. Hits to beat: 3 (world 5: 5). Twists: `icicles` → after each swoop spawn 2 `objects/platforms/icicle.tscn` along the arena ceiling and call `trigger()` after a random 0.2–0.8 s; `blobs` → during LOW spit 3 `spit_blob.tscn` spread toward the player; `lava` → nothing extra (map has lava). Apply `tint` to `Sprite.modulate` unless white. Defeat: `defeat` anim, `boss_hit`, then `defeated.emit()`, `queue_free`.

## Object contracts (objects agent)

Set exported properties before `add_child` (the builder does `node.set(name, value)`). Origin conventions: cell centre unless noted; "cell bottom" = (x·32+16, y·32+32).

| Scene | Exported props | Behaviour |
| --- | --- | --- |
| `pickups/firefly.tscn` | — | Area2D mask 2, bob ±3 px, `firefly` anim, `items` sheet; touch → `player.collect_firefly()`, `player.add_light(10)`, sfx `firefly`, free |
| `pickups/star_shard.tscn` | `shard_index: int` | skip spawning if `GameManager.run_shards.has(shard_index)` (free self in `_ready`); touch → `player.collect_shard(shard_index)`, sfx `shard`, sparkle (flash_burst scaled 0.4), free |
| `pickups/heart.tscn` | — | touch → `player.heal()`, sfx `heart` |
| `pickups/key.tscn` | — | touch → `player.add_key()`, sfx `key` |
| `checkpoint.tscn` | — | Area2D mask 2, origin cell centre; touch → `lit`, `level.set_checkpoint(global_position)`, `player.refill_light()`, sfx `checkpoint` (only once) |
| `brazier.tscn` | `target: Node`, `order: int = 0` | origin cell bottom; Area2D (`collision_layer = 8`, `collision_mask = 0`, `monitorable`) + meta target; `on_flashed()` → `lit` anim, sfx `gate`; if `order > 0`: correct only if `order == lit_count_in_group("ordered_braziers") + 1`, otherwise reset all in that group to `unlit`; when lit call `target.on_lit()` (if any) |
| `gate.tscn` | `height_tiles: int = 2`, `needs_key: bool = false` | origin cell bottom centre; StaticBody2D (layer 1) with shape 8×(height·32) centred on the cell; sprite `gate` sheet bottom-aligned (`offset = (0, -32)` for 2 tiles, scale y for other heights); `on_lit()` → `open` anim + sfx `gate`, disable the shape at the end; if `needs_key`: Area2D mask 2, on touch with `player.has_key()` → `player.consume_key()`, sfx `unlock`, open |
| `bounce_mushroom.tscn` | — | origin cell centre; Area2D mask 2 only on the cap (shape 24×10 at (0, 4)); body_entered while `player.velocity.y > 0` → `player.bounce(520)`, `bounce` anim, sfx `mushroom` |
| `spikes.tscn` | `skin: int` | origin cell centre; Area2D layer 16, groups `hazard` + `bounce`, shape 28×8 at (0, 12); anim = `bramble/crystal/ice/iron` |
| `moon_platform.tscn` | — | origin cell centre; collision 32×12 at (0, −10); starts `hidden` (no collision, alpha 0.35); `on_flashed()` → solid 4 s (`solid`), flicker during the last second (`flicker`, collision on), then hidden; sfx `flash` is already played by Wick — use no extra sfx |
| `beacon.tscn` | — | origin cell bottom centre; Area2D mask 2 (shape 40×60 at (0, −30)); touch → `lit`, sfx `beacon`, `level.complete_level()` |
| `platforms/moving_platform.tscn` | `travel: Vector2`, `powered: bool = false`, `speed := 60.0`, `pause := 0.5` | AnimatableBody2D (layer 1, `sync_to_physics`), 64×12 shape; moves from start to start+travel and back with 0.5 s pauses; if `powered` it stays still until `on_lit()`; sprite = two `=` tiles from `TileSetFactory.tile_texture(world, Vector2i(0, 4))` via a `Sprite2D` with region 64×32 |
| `platforms/crumbling_ledge.tscn` | `width_tiles: int` | AnimatableBody2D; tiles `(0,5)`; stands 0.4 s shaking when the player stands on it (Area2D mask 2 above), then falls (gravity) and fades, back after 3 s; sfx `crumble` |
| `platforms/vanishing_brick.tscn` | `phase: float` | StaticBody2D 32×32 using tile `(1,5)`; 2 s visible / 2 s gone, offset by `phase` |
| `platforms/icicle.tscn` | — | origin cell centre hanging from the ceiling (sprite top at −16); Area2D mask 2 (40×64 below) detects the player passing underneath → shake 0.4 s → fall (gravity 900); Area2D layer 16 group `hazard` active while falling; breaks on floor (`poof`, sfx `icicle`), free; `trigger()` = shake now |
| `hazards/fire_jet.tscn` | `phase: float` | origin cell bottom; flame 32×64 upward; 1.5 s on / 1.5 s off offset by phase; Area2D layer 16 group `hazard` only while on; sfx `jet` when igniting |
| `hazards/lava.tscn`, `hazards/water.tscn` | `size: Vector2` | Area2D only (tiles are drawn by the builder), layer 16, group `respawn_hazard` |
| `hazards/chaser.tscn` | `kind: String` (`lava` / `snow` / `darkness`), `height: float` | a vertical wall (Sprite2D/ColorRect + Area2D mask 2, 64×height) starting at x = −32; starts advancing at 70 px/s once the player is 96 px right of it; touching the player → `level.return_to_checkpoint()` and reset to x = −32; drawn with the world palette (lava: orange gradient, snow: white-blue, darkness: purple-black) |
| `wind_zone.tscn` | `size: Vector2`, `direction: Vector2` | Area2D mask 2; while the player overlaps: `player.external_velocity += direction * 80` (add a `var external_velocity := Vector2.ZERO` to the player? **No** — call `player.apply_wind(direction * 80)` which the player sums each physics frame and resets). Faint particles for feedback |

Player helper for wind: `player.apply_wind(velocity: Vector2)` — accumulates into the frame's movement (the player resets the accumulator every physics tick).

## UI contracts (ui agent)

All screens are `Control` roots with `anchors_preset = 15` except HUD / pause / touch which are `CanvasLayer`. Style: pixel look, palette from the brief, default font with outline, buttons via `StyleBoxFlat` (or `TextureButton` with `ui/panel_button.png` 9-patch from the art agent if present). Play `ui_click` on presses.

- `title.tscn`: background `res://assets/ui_sprites/title_bg.png`, Wick idle sprite (SpriteLib frames `wick`), title label, buttons Play → `SceneChanger.change_scene("res://ui/world_map.tscn")`, Settings (popup with Music/Sound `CheckButton`s bound to `GameManager.music_on/sfx_on` and `set_music/set_sfx`), plays `AudioManager.play_music("title")`. Also allow keyboard: Enter = Play.
- `world_map.tscn`: background `res://assets/ui_sprites/world_map.png`; five island buttons with world names; locked → `modulate = Color(0.35, 0.35, 0.45)` and disabled; shows `x/24 stars`; click → `GameManager.selected_world = w`, change to `res://ui/level_select.tscn`; Back → title.
- `level_select.tscn`: title `World w — Name`; 8 lamp buttons (use `SpriteLib.frames("checkpoint")` unlit/lit, scale ×2) with level number, stars underneath (★ glyphs or `hud_icon("shard")`), locked → dark and disabled; click → `GameManager.start_level(id)`; Back → world map; plays `w<w>` music.
- `hud.tscn` (`CanvasLayer`, script with `bind(player)`): hearts ×3 (`hud_icon heart_full/empty`), light bar 100×10 with warm fill and shake when `< 25` (listen to `light_changed`), three shard icons centred (`shard`/`shard_empty`), firefly icon + count top-right (leave room for the pause button at the very corner).
- `pause_menu.tscn` (`CanvasLayer`, `process_mode = WHEN_PAUSED`, hidden): `open()` pauses the tree and shows; Resume / Restart (`restart_requested.emit()`) / Level select (`menu_requested.emit()`) / Music & Sound toggles; handles the `pause` action while open to resume.
- `results.tscn`: reads `GameManager.last_result`; shows stars with a pop-in tween (sfx `shard` per star), firefly count, level name; buttons Next (if `next_id != ""` → `GameManager.start_level(next_id)`), Retry (`restart_level()`), Menu (level select); music continues.
- `touch_controls.tscn` (`CanvasLayer`): `TouchScreenButton`s `texture_normal/pressed` from `SpriteLib.button_texture`, `action` set, `passby_press = true` for left/right, `shape` circle r 36; left/right bottom-left (24 px margin), jump bottom-right corner, flash beside and slightly above it, pause top-right (24 px margin); inside `Control` nodes anchored to the corners.

## Art / audio deliverables (art agent)

- `assets/tiles/w1.png … w5.png` — 128×256, layout above. Row 0–3 terrain: index = exposure mask (bit0 top exposed, bit1 right, bit2 bottom, bit3 left), i.e. `(mask % 4, mask / 4)`. Palettes per world from brief §10.
- `assets/backgrounds/w<n>_sky.png`, `w<n>_far.png`, `w<n>_mid.png`, `w<n>_near.png` — 640×360, far/mid/near horizontally tileable, transparent PNG for the layers (sky opaque).
- `assets/ui_sprites/title_bg.png`, `world_map.png` (640×360), `assets/ui_sprites/panel_button.png` (48×16 nine-patch, normal + `panel_button_pressed.png`), `icon.png` 512×512 at project root.
- `assets/audio/sfx/<name>.wav` for every SFX name above; `assets/audio/music/{title,w1,w2,w3,w4,w5,boss}.wav` — 22050 Hz 16-bit mono WAV, seamless loops 16–30 s, distinct key/tempo per world; boss theme tense.
