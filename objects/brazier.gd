extends Area2D

const Util := preload("res://objects/object_util.gd")
const GROUP := "ordered_braziers"
const FLAME_OFFSET := Vector2(0, -24)

@export var target: Node = null
@export var order := 0

var lit := false
var _sprite: AnimatedSprite2D
var _glow: PointLight2D


func _ready() -> void:
	collision_layer = 8
	collision_mask = 0
	monitorable = true
	set_meta("target", self)
	_sprite = $Sprite
	_sprite.sprite_frames = SpriteLib.frames("brazier")
	_sprite.play("unlit")
	_glow = Util.make_glow(self, Color(1.0, 0.72, 0.4), FLAME_OFFSET, 1.6)
	_glow.enabled = false
	if order > 0:
		add_to_group(GROUP)


func on_flashed() -> void:
	if lit:
		return
	if order > 0 and order != _lit_count() + 1:
		_reset_group()
		return
	_light_up()
	if order == 0:
		_notify_target(self)
	elif _lit_count() == _group().size():
		for brazier in _group():
			_notify_target(brazier)


func reset() -> void:
	lit = false
	_sprite.play("unlit")
	_glow.enabled = false


func _light_up() -> void:
	lit = true
	_sprite.play("lit")
	_glow.enabled = Util.is_dark()
	AudioManager.play_sfx("gate")


func _group() -> Array:
	return get_tree().get_nodes_in_group(GROUP)


func _lit_count() -> int:
	var count := 0
	for brazier in _group():
		if brazier.lit:
			count += 1
	return count


func _reset_group() -> void:
	for brazier in _group():
		brazier.reset()
	AudioManager.play_sfx("fizzle")


func _notify_target(brazier: Node) -> void:
	var node = brazier.target
	if is_instance_valid(node) and node.has_method("on_lit"):
		node.on_lit()
