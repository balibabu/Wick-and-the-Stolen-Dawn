extends StaticBody2D

const Util := preload("res://objects/object_util.gd")
const CYCLE := 4.0
const VISIBLE_TIME := 2.0
const BLINK_TIME := 0.6
const BLINK_STEP := 0.2

@export var phase := 0.0

var _time := 0.0
var _solid := true
var _sprite: Sprite2D
var _shape: CollisionShape2D


func _ready() -> void:
	collision_layer = 1
	collision_mask = 0
	_sprite = $Sprite
	_shape = $Shape
	_sprite.texture = Util.tile_at(Util.world(), TileSetFactory.KIND_CELLS[TileSetFactory.Kind.VANISH])
	_time = phase
	_apply()


func _process(delta: float) -> void:
	_time += delta
	_apply()


func _apply() -> void:
	var t := fposmod(_time, CYCLE)
	var solid := t < VISIBLE_TIME
	if solid != _solid:
		_solid = solid
		_shape.set_deferred("disabled", not solid)
	var blinking := solid and t >= VISIBLE_TIME - BLINK_TIME
	_sprite.visible = solid and (not blinking or fmod(t, BLINK_STEP) < BLINK_STEP / 2.0)
