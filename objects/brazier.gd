extends Area2D

const Util := preload("res://objects/object_util.gd")
const GROUP := "ordered_braziers"
const FLAME_OFFSET := Vector2(0, -24)
const HINT_RANGE := 112.0
const WARM := Color(1.0, 0.68, 0.42)

@export var target: Node = null
@export var order := 0

var lit := false
var _sprite: AnimatedSprite2D
var _glow: PointLight2D
var _hinted := false
var _time := 0.0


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


func _physics_process(delta: float) -> void:
	if lit:
		return
	_time += delta
	_sprite.modulate = Color.WHITE.lerp(WARM, 0.5 + 0.5 * sin(_time * 3.0))
	if _hinted:
		return
	var level := get_tree().current_scene
	if level == null or not level.has_method("show_hint"):
		_hinted = true
		return
	var player: Variant = level.get("player")
	if player is Node2D and player.global_position.distance_to(global_position) <= HINT_RANGE:
		_hinted = true
		level.show_hint("R" if order == 0 else "1")


func reset() -> void:
	lit = false
	_sprite.play("unlit")
	_sprite.modulate = Color.WHITE
	_glow.enabled = false


func _light_up() -> void:
	lit = true
	_sprite.modulate = Color.WHITE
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
