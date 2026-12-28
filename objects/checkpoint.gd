extends Area2D

const Util := preload("res://objects/object_util.gd")
const SAME_PLACE := 8.0

var lit := false
var _sprite: AnimatedSprite2D
var _glow: PointLight2D


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2
	_sprite = $Sprite
	_sprite.sprite_frames = SpriteLib.frames("checkpoint")
	_sprite.play("unlit")
	_glow = Util.make_glow(self, Color(1.0, 0.85, 0.55), Vector2(0, -4), 1.4)
	_glow.enabled = false
	body_entered.connect(_on_body_entered)
	if GameManager.checkpoint_set and GameManager.checkpoint.distance_to(global_position) < SAME_PLACE:
		_set_lit(true)


func _on_body_entered(body: Node2D) -> void:
	if lit or not body.has_method("refill_light"):
		return
	var level := Util.level(self, "set_checkpoint")
	if level:
		level.set_checkpoint(global_position)
	body.refill_light()
	_set_lit(true)
	AudioManager.play_sfx("checkpoint")


func _set_lit(value: bool) -> void:
	lit = value
	_sprite.play("lit" if value else "unlit")
	_glow.enabled = value and Util.is_dark()
