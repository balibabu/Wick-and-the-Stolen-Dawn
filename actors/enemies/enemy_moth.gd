extends "res://actors/enemies/enemy_base.gd"

const CHASE_RANGE := 120.0
const CHASE_SPEED := 45.0
const BOB_AMPLITUDE := 6.0
const BOB_SPEED := 4.0
const SPRING_BOUNCE := 480.0

var _anchor := Vector2.ZERO
var _time := 0.0


func _ready() -> void:
	super()
	_anchor = position
	_time = randf() * TAU


func player_touched(player: Node) -> void:
	if state == State.DEFEATED:
		return
	if state == State.STUNNED:
		var falling: float = player.velocity.y
		player.bounce(SPRING_BOUNCE)
		if falling >= 0.0:
			AudioManager.play_sfx("mushroom")
		return
	if player.can_stomp(global_position.y):
		player.bounce(bounce_speed())
		defeat()
	else:
		player.hurt(global_position)


func _patrol_process(delta: float) -> void:
	_time += delta
	var drift := Vector2.ZERO
	var player := _get_player()
	if player != null:
		var to_player := player.global_position - _anchor
		if to_player.length() <= CHASE_RANGE:
			drift = to_player.normalized() * CHASE_SPEED
	_anchor += drift * delta
	if drift.x != 0.0:
		sprite.flip_h = drift.x < 0.0
	var bob := Vector2(0.0, sin(_time * BOB_SPEED) * BOB_AMPLITUDE)
	velocity = (_anchor + bob - global_position) / delta
	move_and_slide()
	_anchor = global_position - bob
