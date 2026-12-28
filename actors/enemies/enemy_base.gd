extends CharacterBody2D

enum State { PATROL, STUNNED, DEFEATED }

const STUN_TIME := 3.0
const STUN_ANIM := "stunned"

@export var sprite_key := "gloomling"
@export var patrol_animation := "walk"
@export var stompable_only_when_stunned := false

var state := State.PATROL

var _stun_timer := 0.0
var _player: Node2D

@onready var sprite: AnimatedSprite2D = $Sprite
@onready var hitbox: Area2D = $Hitbox


func _ready() -> void:
	hitbox.set_meta("target", self)
	sprite.sprite_frames = SpriteLib.frames(sprite_key)
	_play(patrol_animation)


func _physics_process(delta: float) -> void:
	match state:
		State.PATROL:
			_patrol_process(delta)
		State.STUNNED:
			_stunned_process(delta)
			_stun_timer -= delta
			if _stun_timer <= 0.0:
				_end_stun()


func player_touched(player: Node) -> void:
	if state == State.DEFEATED:
		return
	if player.can_stomp(global_position.y) and _is_stompable():
		player.bounce(bounce_speed())
		defeat()
	elif state == State.PATROL:
		player.hurt(global_position)


func on_flashed() -> void:
	if state != State.DEFEATED:
		stun()


func stun() -> void:
	state = State.STUNNED
	_stun_timer = STUN_TIME
	velocity = Vector2.ZERO
	AudioManager.play_sfx("stun")
	_play(STUN_ANIM)
	_on_stunned()


func defeat() -> void:
	if state == State.DEFEATED:
		return
	state = State.DEFEATED
	AudioManager.play_sfx("stomp")
	_spawn_poof()
	queue_free()


func bounce_speed() -> float:
	return 360.0 if Input.is_action_pressed("jump") else 260.0


func _is_stompable() -> bool:
	return not stompable_only_when_stunned or state == State.STUNNED


func _play(anim: String) -> void:
	sprite.play(anim if sprite.sprite_frames.has_animation(anim) else patrol_animation)


func _end_stun() -> void:
	state = State.PATROL
	_play(patrol_animation)
	_on_patrol()


func _get_player() -> Node2D:
	if _player == null or not is_instance_valid(_player):
		var level := get_tree().current_scene
		_player = null
		if level != null:
			var found: Variant = level.get("player")
			if found is Node2D:
				_player = found
	return _player


func _spawn_poof() -> void:
	if not is_inside_tree() or get_parent() == null:
		return
	var parent := get_parent()
	var pos := global_position
	if parent is Node2D:
		pos = (parent as Node2D).to_local(pos)
	SpriteLib.spawn_effect("poof", parent, pos)


func _patrol_process(_delta: float) -> void:
	pass


func _stunned_process(_delta: float) -> void:
	pass


func _on_stunned() -> void:
	pass


func _on_patrol() -> void:
	pass
