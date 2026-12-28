extends Area2D

const Util := preload("res://objects/object_util.gd")

var _sprite: AnimatedSprite2D
var _glow: PointLight2D
var _lit := false


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2
	_sprite = $Sprite
	_sprite.sprite_frames = SpriteLib.frames("beacon")
	_sprite.play("unlit")
	_glow = Util.make_glow(self, Color(1.0, 0.82, 0.5), Vector2(0, -36), 2.2)
	_glow.enabled = false
	body_entered.connect(_on_body_entered)


func _on_body_entered(_body: Node2D) -> void:
	if _lit:
		return
	_lit = true
	_sprite.play("lit")
	_glow.enabled = Util.is_dark()
	AudioManager.play_sfx("beacon")
	var level := Util.level(self, "complete_level")
	if level:
		level.complete_level()
