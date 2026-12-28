extends Area2D

const BOUNCE_SPEED := 520.0

var _sprite: AnimatedSprite2D


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2
	_sprite = $Sprite
	_sprite.sprite_frames = SpriteLib.frames("mushroom")
	_sprite.play("idle")
	_sprite.animation_finished.connect(_on_animation_finished)
	body_entered.connect(_on_body_entered)


func _physics_process(_delta: float) -> void:
	for body in get_overlapping_bodies():
		_try_bounce(body)


func _on_body_entered(body: Node2D) -> void:
	_try_bounce(body)


func _try_bounce(body: Node2D) -> void:
	if not body.has_method("bounce"):
		return
	if body.velocity.y <= 0.0:
		return
	body.bounce(BOUNCE_SPEED)
	_sprite.play("bounce")
	AudioManager.play_sfx("mushroom")


func _on_animation_finished() -> void:
	_sprite.play("idle")
