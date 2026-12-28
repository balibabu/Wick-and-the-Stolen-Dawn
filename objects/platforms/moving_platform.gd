extends AnimatableBody2D

const Util := preload("res://objects/object_util.gd")
const TILE := 32
const SHAPE_SIZE := Vector2(64, 12)

@export var travel := Vector2.ZERO
@export var powered := false
@export var speed := 60.0
@export var pause := 0.5

var _start := Vector2.ZERO
var _wait := 0.0
var _forward := true
var _active := true
var _sprite: Sprite2D


func _ready() -> void:
	collision_layer = 1
	collision_mask = 0
	sync_to_physics = true
	_start = position
	_active = not powered
	_wait = pause
	_sprite = $Sprite
	var sheet := Util.tile_sheet(Util.world())
	if sheet == null:
		_sprite.visible = false
		return
	var coords: Vector2i = TileSetFactory.KIND_CELLS[TileSetFactory.Kind.ONEWAY]
	_sprite.texture = sheet
	_sprite.region_enabled = true
	_sprite.region_rect = Rect2(coords.x * TILE, coords.y * TILE, SHAPE_SIZE.x, TILE)
	_sprite.position = Vector2(0, (SHAPE_SIZE.y - TILE) / 2.0)


func on_lit() -> void:
	if _active:
		return
	_active = true
	_wait = pause


func _physics_process(delta: float) -> void:
	if not _active or travel == Vector2.ZERO:
		return
	if _wait > 0.0:
		_wait -= delta
		return
	var target := _start + travel if _forward else _start
	var to_target := target - position
	var step := speed * delta
	if to_target.length() <= step:
		position = target
		_forward = not _forward
		_wait = pause
	else:
		position += to_target.normalized() * step
