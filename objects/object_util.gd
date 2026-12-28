extends RefCounted

const SHEET_PATH := "res://assets/tiles/w%d.png"
const GLOW_SIZE := 128

static var _glow_texture: GradientTexture2D


static func level(node: Node, method := "") -> Node:
	var tree := node.get_tree()
	if tree == null:
		return null
	var scene := tree.current_scene
	if scene == null or scene == node:
		return null
	if method != "" and not scene.has_method(method):
		return null
	return scene


static func is_dark() -> bool:
	var info = GameManager.level_info()
	return info is Dictionary and bool(info.get("dark", false))


static func world() -> int:
	var info = GameManager.level_info()
	if info is Dictionary and info.has("world"):
		return int(info.world)
	return 1


static func tile_sheet(world: int) -> Texture2D:
	var path := SHEET_PATH % world
	if not ResourceLoader.exists(path):
		return null
	return load(path)


static func tile_at(world: int, coords: Vector2i) -> Texture2D:
	if tile_sheet(world) == null:
		return null
	return TileSetFactory.tile_texture(world, coords)


static func glow_texture() -> GradientTexture2D:
	if _glow_texture == null:
		var gradient := Gradient.new()
		gradient.offsets = PackedFloat32Array([0.0, 0.4, 1.0])
		gradient.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.5), Color(1, 1, 1, 0)])
		_glow_texture = GradientTexture2D.new()
		_glow_texture.gradient = gradient
		_glow_texture.fill = GradientTexture2D.FILL_RADIAL
		_glow_texture.fill_from = Vector2(0.5, 0.5)
		_glow_texture.fill_to = Vector2(0.5, 0.0)
		_glow_texture.width = GLOW_SIZE
		_glow_texture.height = GLOW_SIZE
	return _glow_texture


static func make_glow(parent: Node, color: Color, pos := Vector2.ZERO, texture_scale := 1.2) -> PointLight2D:
	var light := PointLight2D.new()
	light.texture = glow_texture()
	light.texture_scale = texture_scale
	light.energy = 1.0
	light.color = color
	light.position = pos
	light.blend_mode = Light2D.BLEND_MODE_ADD
	light.enabled = is_dark()
	parent.add_child(light)
	return light
