extends Area2D

const Util := preload("res://objects/object_util.gd")
const BOB_AMPLITUDE := 3.0
const BOB_SPEED := 3.0

var _sprite: AnimatedSprite2D
var _glow: PointLight2D
var _time := 0.0
var _base_y := 0.0
var _collected := false


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2
	_sprite = $Sprite
	_sprite.sprite_frames = SpriteLib.frames("items")
	_sprite.play(_anim())
	_base_y = position.y
	_time = fposmod(global_position.x * 0.37 + global_position.y * 0.11, TAU)
	_glow = Util.make_glow(self, _glow_color(), Vector2.ZERO, 0.9)
	body_entered.connect(_on_body_entered)


func _process(delta: float) -> void:
	if _collected:
		return
	_time += delta
	position.y = _base_y + sin(_time * BOB_SPEED) * BOB_AMPLITUDE


func _on_body_entered(body: Node2D) -> void:
	if _collected or not body.has_method("heal"):
		return
	_collected = true
	_collect(body)
	AudioManager.play_sfx(_sfx())
	queue_free()


func _anim() -> String:
	return "firefly"


func _sfx() -> String:
	return "firefly"


func _glow_color() -> Color:
	return Color(1.0, 0.92, 0.55)


func _collect(_player: Node) -> void:
	pass
