extends StaticBody2D

const TILE := 32
const FRAME_HEIGHT := 64.0
const SENSOR_WIDTH := 24.0

@export var height_tiles := 2
@export var needs_key := false

var _sprite: AnimatedSprite2D
var _shape: CollisionShape2D
var _sensor: Area2D
var _opening := false


func _ready() -> void:
	collision_layer = 1
	collision_mask = 0
	_sprite = $Sprite
	_shape = $Shape
	_sensor = $KeySensor
	height_tiles = maxi(height_tiles, 1)
	var height := float(height_tiles * TILE)
	var rect := RectangleShape2D.new()
	rect.size = Vector2(8, height)
	_shape.shape = rect
	_shape.position = Vector2(0, -height / 2.0)
	_sprite.sprite_frames = SpriteLib.frames("gate" if needs_key else "gate_brazier")
	_sprite.scale = Vector2(1, height / FRAME_HEIGHT)
	_sprite.offset = Vector2(0, -FRAME_HEIGHT / 2.0)
	_sprite.play("closed")
	_sprite.animation_finished.connect(_on_animation_finished)
	_setup_sensor(height)


func _setup_sensor(height: float) -> void:
	_sensor.collision_layer = 0
	_sensor.collision_mask = 2
	_sensor.monitoring = needs_key
	var rect := RectangleShape2D.new()
	rect.size = Vector2(SENSOR_WIDTH, height)
	var sensor_shape: CollisionShape2D = _sensor.get_node("Shape")
	sensor_shape.shape = rect
	sensor_shape.position = Vector2(0, -height / 2.0)
	if needs_key:
		_sensor.body_entered.connect(_on_sensor_body_entered)


func on_lit() -> void:
	open()


func open() -> void:
	if _opening:
		return
	_opening = true
	AudioManager.play_sfx("gate")
	_sprite.play("open")


func _on_animation_finished() -> void:
	if not _opening:
		return
	_shape.set_deferred("disabled", true)
	_sensor.set_deferred("monitoring", false)


func _on_sensor_body_entered(body: Node2D) -> void:
	if _opening or not body.has_method("has_key"):
		return
	if not body.has_key():
		return
	body.consume_key()
	AudioManager.play_sfx("unlock")
	open()
