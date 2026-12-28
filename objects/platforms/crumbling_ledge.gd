extends AnimatableBody2D

const Util := preload("res://objects/object_util.gd")
const TILE := 32
const SHAPE_HEIGHT := 16.0
const SENSOR_HEIGHT := 10.0
const SHAKE_TIME := 0.4
const FALL_TIME := 0.8
const RETURN_TIME := 3.0
const GRAVITY := 900.0
const MAX_FALL := 600.0
const SHAKE_AMOUNT := 1.5

enum State { IDLE, SHAKING, FALLING, GONE }

@export var width_tiles := 1

var _state := State.IDLE
var _timer := 0.0
var _velocity := 0.0
var _start := Vector2.ZERO
var _art: Node2D
var _shape: CollisionShape2D
var _sensor: Area2D


func _ready() -> void:
	collision_layer = 1
	collision_mask = 0
	sync_to_physics = true
	width_tiles = maxi(width_tiles, 1)
	_start = position
	_art = $Art
	_shape = $Shape
	_sensor = $Sensor
	var width := float(width_tiles * TILE)
	var rect := RectangleShape2D.new()
	rect.size = Vector2(width, SHAPE_HEIGHT)
	_shape.shape = rect
	_shape.position = Vector2(0, -SHAPE_HEIGHT / 2.0)
	var sensor_rect := RectangleShape2D.new()
	sensor_rect.size = Vector2(width - 4.0, SENSOR_HEIGHT)
	var sensor_shape: CollisionShape2D = _sensor.get_node("Shape")
	sensor_shape.shape = sensor_rect
	sensor_shape.position = Vector2(0, -SHAPE_HEIGHT - SENSOR_HEIGHT / 2.0 + 1.0)
	_sensor.body_entered.connect(_on_sensor_body_entered)
	_build_art()


func _build_art() -> void:
	var texture := Util.tile_at(Util.world(), TileSetFactory.KIND_CELLS[TileSetFactory.Kind.CRUMBLE])
	for i in width_tiles:
		var tile := Sprite2D.new()
		tile.texture = texture
		tile.position = Vector2((i - (width_tiles - 1) / 2.0) * TILE, 0)
		_art.add_child(tile)


func _physics_process(delta: float) -> void:
	_timer += delta
	match _state:
		State.IDLE:
			for body in _sensor.get_overlapping_bodies():
				_on_sensor_body_entered(body)
		State.SHAKING:
			_art.position.x = randf_range(-SHAKE_AMOUNT, SHAKE_AMOUNT)
			if _timer >= SHAKE_TIME:
				_start_fall()
		State.FALLING:
			_velocity = minf(_velocity + GRAVITY * delta, MAX_FALL)
			position.y += _velocity * delta
			modulate.a = maxf(1.0 - _timer / FALL_TIME, 0.0)
			if _timer >= FALL_TIME:
				_set_gone()
		State.GONE:
			if _timer >= RETURN_TIME - FALL_TIME:
				_restore()


func _on_sensor_body_entered(body: Node2D) -> void:
	if _state != State.IDLE or not body.has_method("respawn_at"):
		return
	_state = State.SHAKING
	_timer = 0.0
	AudioManager.play_sfx("crumble")


func _start_fall() -> void:
	_state = State.FALLING
	_timer = 0.0
	_velocity = 0.0
	_art.position.x = 0.0
	_shape.set_deferred("disabled", true)


func _set_gone() -> void:
	_state = State.GONE
	_timer = 0.0
	visible = false


func _restore() -> void:
	_state = State.IDLE
	_timer = 0.0
	_velocity = 0.0
	position = _start
	modulate.a = 1.0
	visible = true
	_shape.set_deferred("disabled", false)
