class_name LevelBuilder
extends RefCounted

const TILE := 32
const SOURCE_ID := 0

const SCENES := {
	"g": "res://actors/enemies/gloomling.tscn",
	"t": "res://actors/enemies/thornback.tscn",
	"h": "res://actors/enemies/moth.tscn",
	"s": "res://actors/enemies/spitter.tscn",
	"U": "res://actors/enemies/umbra_boss.tscn",
	"f": "res://objects/pickups/firefly.tscn",
	"*": "res://objects/pickups/star_shard.tscn",
	"H": "res://objects/pickups/heart.tscn",
	"K": "res://objects/pickups/key.tscn",
	"C": "res://objects/checkpoint.tscn",
	"R": "res://objects/brazier.tscn",
	"G": "res://objects/gate.tscn",
	"D": "res://objects/gate.tscn",
	"^": "res://objects/spikes.tscn",
	"x": "res://objects/bounce_mushroom.tscn",
	"o": "res://objects/moon_platform.tscn",
	"B": "res://objects/beacon.tscn",
	"m": "res://objects/platforms/moving_platform.tscn",
	"n": "res://objects/platforms/moving_platform.tscn",
	"E": "res://objects/platforms/moving_platform.tscn",
	"V": "res://objects/platforms/vanishing_brick.tscn",
	"M": "res://objects/platforms/crumbling_ledge.tscn",
	"i": "res://objects/platforms/icicle.tscn",
	"j": "res://objects/hazards/fire_jet.tscn",
	"L": "res://objects/hazards/lava.tscn",
	"W": "res://objects/hazards/water.tscn",
	"Y": "res://objects/wind_zone.tscn",
	"k": "res://objects/wind_zone.tscn",
	"q": "res://objects/wind_zone.tscn",
	"Z": "res://objects/hazards/chaser.tscn",
}

const TILE_KINDS := {
	"=": TileSetFactory.Kind.ONEWAY,
	"I": TileSetFactory.Kind.ICE,
	"<": TileSetFactory.Kind.CONV_L,
	">": TileSetFactory.Kind.CONV_R,
	"L": TileSetFactory.Kind.LAVA,
	"W": TileSetFactory.Kind.WATER,
}

const MASK_SOLID := "#I<>"

const DARK_TINT := Color(0.2, 0.22, 0.42)
const LOOK_AHEAD := 48.0
const EDGE_PAD := 16.0


static func normalize_rows(rows: Array) -> Array:
	var width := 0
	for row in rows:
		width = maxi(width, String(row).length())
	var result := []
	for row in rows:
		var line := String(row)
		if line.length() < width:
			line += ".".repeat(width - line.length())
		result.append(line)
	return result


static func build(level: Node2D, data: Dictionary, inset := 0.0) -> Dictionary:
	var grid := normalize_rows(data.rows)
	var h := grid.size()
	var w := String(grid[0]).length()
	var world := int(data.world)
	var ground: TileMapLayer = level.get_node("World/Ground")
	var decor: TileMapLayer = level.get_node("World/Decor")
	var entities: Node2D = level.get_node("World/Entities")
	var hazards: Node2D = level.get_node("World/Hazards")
	var tile_set := TileSetFactory.make(world)
	ground.tile_set = tile_set
	decor.tile_set = tile_set
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(String(data.id))
	var result := {
		"width": w * TILE,
		"height": h * TILE,
		"spawn": Vector2(TILE * 3, 0),
		"boss": null,
		"beacon": null,
		"inset": inset,
	}
	var braziers := []
	var targets := []
	var consumed := {}
	for y in h:
		var line: String = grid[y]
		var x := 0
		while x < w:
			if consumed.has(Vector2i(x, y)):
				x += 1
				continue
			var ch := line[x]
			var count := 1
			if ch == ".":
				x += 1
				continue
			if ch == "#":
				ground.set_cell(Vector2i(x, y), SOURCE_ID, TileSetFactory.terrain_coords(_exposure_mask(grid, x, y)))
			elif TILE_KINDS.has(ch):
				ground.set_cell(Vector2i(x, y), SOURCE_ID, TileSetFactory.cell_coords(TILE_KINDS[ch]))
				if ch == "L" or ch == "W":
					var run := _run_length(grid, x, y, ch, true)
					_spawn(level, hazards, SCENES[ch], _center(x, y, run, 1), {"size": Vector2(run * TILE, TILE)})
					x += run
					continue
			elif ch == "P":
				result.spawn = _cell_center(x, y)
				level.get_node("World/SpawnPoint").position = result.spawn
			elif ch in ["1", "2", "3", "4"] or SCENES.has(ch):
				var props := {}
				var pos := _cell_center(x, y)
				if ch in ["1", "2", "3", "4"]:
					props["order"] = int(ch)
					var brazier := _spawn(level, entities, SCENES["R"], _cell_bottom(x, y), props)
					if brazier:
						braziers.append(brazier)
				else:
					match ch:
						"B", "j", "R":
							pos = _cell_bottom(x, y)
						"G", "D":
							count = _run_length(grid, x, y, ch, false)
							pos = _cell_bottom(x, y + count - 1)
							props["height_tiles"] = count
							props["needs_key"] = ch == "D"
							_mark_vertical(consumed, x, y, count)
						"M":
							count = _run_length(grid, x, y, ch, true)
							props["width_tiles"] = count
							pos = _center(x, y, count, 1)
						"Y":
							count = _run_length(grid, x, y, ch, false)
							props["size"] = Vector2(TILE, count * TILE)
							props["direction"] = Vector2.UP
							pos = _center(x, y, 1, count)
							_mark_vertical(consumed, x, y, count)
						"k":
							count = _run_length(grid, x, y, ch, true)
							props["size"] = Vector2(count * TILE, TILE)
							props["direction"] = Vector2.RIGHT
							pos = _center(x, y, count, 1)
						"q":
							count = _run_length(grid, x, y, ch, true)
							props["size"] = Vector2(count * TILE, TILE)
							props["direction"] = Vector2.LEFT
							pos = _center(x, y, count, 1)
						"^":
							props["skin"] = int(data.skin)
						"V":
							props["phase"] = float((x + y) % 2) * 2.0
						"j":
							props["phase"] = float(x % 2) * 1.5
						"m":
							props["travel"] = Vector2(3 * TILE, 0)
						"n":
							props["travel"] = Vector2(0, -3 * TILE)
						"E":
							props["travel"] = Vector2(0, -3 * TILE)
							props["powered"] = true
						"Z":
							props["kind"] = String(data.get("chaser", "darkness"))
							props["height"] = h * TILE
							pos = Vector2(-TILE, h * TILE / 2.0)
						"U":
							props["config"] = {
								"twist": data.get("twist", []),
								"tint": data.get("tint", Color.WHITE),
								"world": world,
								"arena": Rect2(TILE, TILE, (w - 2) * TILE, (h - 2) * TILE),
							}
					var node := _spawn(level, entities, SCENES[ch], pos, props)
					if node:
						if ch == "U":
							node.setup(props.config)
						if ch == "R":
							braziers.append(node)
						elif ch == "G" or ch == "D" or ch == "E":
							targets.append(node)
						elif ch == "B":
							result.beacon = node
						elif ch == "U":
							result.boss = node
			x += count
	_link_braziers(braziers, targets)
	_scatter_decor(decor, grid, w, h, rng)
	_setup_kill_zone(level, result)
	_setup_background(level, data, result)
	return result


static func _exposure_mask(grid: Array, x: int, y: int) -> int:
	var mask := 0
	if not _solid(grid, x, y - 1):
		mask |= 1
	if not _solid(grid, x + 1, y):
		mask |= 2
	if not _solid(grid, x, y + 1):
		mask |= 4
	if not _solid(grid, x - 1, y):
		mask |= 8
	return mask


static func _solid(grid: Array, x: int, y: int) -> bool:
	if y < 0:
		return false
	if x < 0 or x >= String(grid[0]).length() or y >= grid.size():
		return true
	return MASK_SOLID.contains(String(grid[y])[x])


static func _run_length(grid: Array, x: int, y: int, ch: String, horizontal: bool) -> int:
	var count := 0
	while true:
		var nx := x + (count if horizontal else 0)
		var ny := y + (0 if horizontal else count)
		if ny >= grid.size() or nx >= String(grid[0]).length():
			break
		if String(grid[ny])[nx] != ch:
			break
		count += 1
	return maxi(count, 1)


static func _mark_vertical(consumed: Dictionary, x: int, y: int, count: int) -> void:
	for dy in count:
		consumed[Vector2i(x, y + dy)] = true


static func _cell_center(x: int, y: int) -> Vector2:
	return Vector2(x * TILE + TILE / 2.0, y * TILE + TILE / 2.0)


static func _cell_bottom(x: int, y: int) -> Vector2:
	return Vector2(x * TILE + TILE / 2.0, (y + 1) * TILE)


static func _center(x: int, y: int, w: int, h: int) -> Vector2:
	return Vector2(x * TILE + w * TILE / 2.0, y * TILE + h * TILE / 2.0)


static func _spawn(level: Node, parent: Node, path: String, pos: Vector2, props: Dictionary) -> Node:
	if not ResourceLoader.exists(path):
		push_warning("Missing scene: " + path)
		return null
	var scene: PackedScene = load(path)
	var node: Node = scene.instantiate()
	node.position = pos
	for key in props:
		node.set(key, props[key])
	parent.add_child(node)
	node.owner = level
	return node


static func _link_braziers(braziers: Array, targets: Array) -> void:
	for brazier in braziers:
		var best: Node = null
		var best_dist := INF
		for target in targets:
			if target.position.x < brazier.position.x - TILE / 2.0:
				continue
			var dist: float = abs(target.position.x - brazier.position.x) + abs(target.position.y - brazier.position.y) * 0.25
			if dist < best_dist:
				best_dist = dist
				best = target
		if best:
			brazier.set("target", best)


static func _scatter_decor(decor: TileMapLayer, grid: Array, w: int, h: int, rng: RandomNumberGenerator) -> void:
	for y in h:
		for x in w:
			var ch := String(grid[y])[x]
			if ch != "#":
				continue
			var above_air := y > 0 and String(grid[y - 1])[x] == "."
			var below_air := y < h - 1 and String(grid[y + 1])[x] == "."
			if above_air and rng.randf() < 0.4:
				decor.set_cell(Vector2i(x, y - 1), SOURCE_ID, TileSetFactory.decor_coords(rng.randi_range(0, 3)))
			elif below_air and rng.randf() < 0.18:
				decor.set_cell(Vector2i(x, y + 1), SOURCE_ID, TileSetFactory.decor_coords(5))


static func apply_camera_limits(camera: Camera2D, result: Dictionary) -> void:
	camera.limit_left = -int(result.inset)
	camera.limit_right = result.width + int(result.inset)
	camera.limit_top = 0
	camera.limit_bottom = result.height


static func _setup_kill_zone(level: Node2D, result: Dictionary) -> void:
	var zone: Area2D = level.get_node("World/KillZone")
	var shape := RectangleShape2D.new()
	shape.size = Vector2(result.width + 800, 64)
	zone.get_node("Shape").shape = shape
	zone.position = Vector2(result.width / 2.0, result.height + 96)


static func _setup_background(level: Node2D, data: Dictionary, result: Dictionary) -> void:
	var world := int(data.world)
	level.get_node("SkyLayer/SkyRect").texture = load("res://assets/backgrounds/w%d_sky.png" % world)
	var viewport: Viewport = level.get_viewport()
	var view: Vector2 = viewport.get_visible_rect().size if viewport else Vector2(640, 360)
	var pad: float = result.inset + LOOK_AHEAD
	var layers := {"Far": [0.2, 0.1], "Mid": [0.45, 0.25], "Near": [0.7, 0.45]}
	for layer_name in layers:
		var parallax: Parallax2D = level.get_node(layer_name)
		var sprite: Sprite2D = parallax.get_node("Sprite")
		sprite.texture = load("res://assets/backgrounds/w%d_%s.png" % [world, layer_name.to_lower()])
		sprite.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
		sprite.region_enabled = true
		var scale := Vector2(layers[layer_name][0], layers[layer_name][1])
		parallax.scroll_scale = scale
		var from_x := -pad * scale.x
		var to_x: float = (float(result.width) + pad - view.x) * scale.x + view.x
		var tex_height: float = sprite.texture.get_height()
		sprite.position = Vector2(from_x, 0)
		sprite.scale = Vector2(1, (view.y + maxf(result.height - view.y, 0.0) * scale.y) / tex_height)
		sprite.region_rect = Rect2(0, 0, maxf(to_x - from_x, view.x + EDGE_PAD), tex_height)
	var shade: CanvasModulate = level.get_node("Shade")
	shade.color = DARK_TINT if data.dark else Color.WHITE
