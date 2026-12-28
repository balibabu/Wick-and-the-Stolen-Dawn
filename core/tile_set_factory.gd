class_name TileSetFactory
extends RefCounted

const TILE := 32
const COLS := 4
const ROWS := 8

enum Kind { NONE, SOLID, ONEWAY, ICE, CONV_L, CONV_R, CRUMBLE, VANISH, LAVA, WATER }

const HALF := TILE / 2.0
const FULL_SQUARE := [Vector2(-16, -16), Vector2(16, -16), Vector2(16, 16), Vector2(-16, 16)]
const ONEWAY_TOP := [Vector2(-16, -16), Vector2(16, -16), Vector2(16, -8), Vector2(-16, -8)]

const KIND_CELLS := {
	Kind.ONEWAY: Vector2i(0, 4),
	Kind.ICE: Vector2i(1, 4),
	Kind.CONV_L: Vector2i(2, 4),
	Kind.CONV_R: Vector2i(3, 4),
	Kind.CRUMBLE: Vector2i(0, 5),
	Kind.VANISH: Vector2i(1, 5),
	Kind.LAVA: Vector2i(2, 5),
	Kind.WATER: Vector2i(3, 5),
}

const SOLID_KINDS := [Kind.SOLID, Kind.ICE, Kind.CONV_L, Kind.CONV_R]


static func make(world: int) -> TileSet:
	var tile_set := TileSet.new()
	tile_set.tile_size = Vector2i(TILE, TILE)
	tile_set.add_physics_layer(0)
	tile_set.set_physics_layer_collision_layer(0, 1)
	tile_set.set_physics_layer_collision_mask(0, 0)
	tile_set.add_custom_data_layer(0)
	tile_set.set_custom_data_layer_name(0, "kind")
	tile_set.set_custom_data_layer_type(0, TYPE_INT)
	var source := TileSetAtlasSource.new()
	source.texture = load("res://assets/tiles/w%d.png" % world)
	if source.texture == null:
		push_warning("Missing tilesheet for world %d" % world)
		return tile_set
	source.texture_region_size = Vector2i(TILE, TILE)
	tile_set.add_source(source, 0)
	for y in ROWS:
		for x in COLS:
			source.create_tile(Vector2i(x, y))
	for mask in 16:
		var coords := Vector2i(mask % COLS, mask / COLS)
		_make_solid(source, coords, Kind.SOLID)
	_make_tile(source, KIND_CELLS[Kind.ONEWAY], Kind.ONEWAY, PackedVector2Array(ONEWAY_TOP), true)
	_make_solid(source, KIND_CELLS[Kind.ICE], Kind.ICE)
	_make_solid(source, KIND_CELLS[Kind.CONV_L], Kind.CONV_L)
	_make_solid(source, KIND_CELLS[Kind.CONV_R], Kind.CONV_R)
	_make_tile(source, KIND_CELLS[Kind.CRUMBLE], Kind.CRUMBLE, PackedVector2Array(), false)
	_make_tile(source, KIND_CELLS[Kind.VANISH], Kind.VANISH, PackedVector2Array(), false)
	_make_tile(source, KIND_CELLS[Kind.LAVA], Kind.LAVA, PackedVector2Array(), false)
	_make_tile(source, KIND_CELLS[Kind.WATER], Kind.WATER, PackedVector2Array(), false)
	return tile_set


static func _make_solid(source: TileSetAtlasSource, coords: Vector2i, kind: Kind) -> void:
	_make_tile(source, coords, kind, PackedVector2Array(FULL_SQUARE), false)


static func _make_tile(source: TileSetAtlasSource, coords: Vector2i, kind: Kind, polygon: PackedVector2Array, one_way: bool) -> void:
	var data := source.get_tile_data(coords, 0)
	data.set_custom_data("kind", kind)
	if polygon.is_empty():
		return
	data.add_collision_polygon(0)
	data.set_collision_polygon_points(0, 0, polygon)
	data.set_collision_polygon_one_way(0, 0, one_way)


static func terrain_coords(exposed_mask: int) -> Vector2i:
	return Vector2i(exposed_mask % COLS, exposed_mask / COLS)


static func cell_coords(kind: Kind) -> Vector2i:
	return KIND_CELLS[kind]


static func decor_coords(index: int) -> Vector2i:
	return Vector2i(index % COLS, 6 + index / COLS)


static func tile_texture(world: int, coords: Vector2i) -> AtlasTexture:
	var at := AtlasTexture.new()
	at.atlas = load("res://assets/tiles/w%d.png" % world)
	at.region = Rect2(coords.x * TILE, coords.y * TILE, TILE, TILE)
	return at
