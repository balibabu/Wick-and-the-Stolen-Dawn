extends Area2D

const SKINS := ["bramble", "crystal", "ice", "iron"]

@export var skin := 0


func _ready() -> void:
	collision_layer = 16
	collision_mask = 0
	monitorable = true
	var sprite: AnimatedSprite2D = $Sprite
	sprite.sprite_frames = SpriteLib.frames("spikes")
	sprite.play(SKINS[clampi(skin, 0, SKINS.size() - 1)])
