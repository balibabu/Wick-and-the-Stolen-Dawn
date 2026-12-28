extends "res://actors/enemies/enemy_base.gd"

const SPIT_INTERVAL := 2.5
const SPIT_RANGE := 220.0
const FIRE_FRAME := 3
const BLOB_SPEED := 90.0
const MOUTH := Vector2(10.0, -4.0)
const STUN_TINT := Color(0.55, 0.6, 1.0)
const BLOB_SCENE := "res://actors/enemies/spit_blob.tscn"

var _cooldown := 1.0
var _spitting := false
var _fired := false
var _face := 1


func _ready() -> void:
	super()
	sprite.frame_changed.connect(_on_frame_changed)
	sprite.animation_finished.connect(_on_animation_finished)


func _on_stunned() -> void:
	_spitting = false
	sprite.modulate = STUN_TINT


func _on_patrol() -> void:
	sprite.modulate = Color.WHITE


func _patrol_process(delta: float) -> void:
	if _spitting:
		return
	_cooldown -= delta
	var player := _get_player()
	if player == null:
		return
	var to_player: Vector2 = player.global_position - global_position
	_face = -1 if to_player.x < 0.0 else 1
	sprite.flip_h = _face < 0
	if _cooldown > 0.0 or to_player.length() > SPIT_RANGE:
		return
	_cooldown = SPIT_INTERVAL
	_spitting = true
	_fired = false
	sprite.play("spit")


func _on_frame_changed() -> void:
	if _spitting and not _fired and sprite.animation == "spit" and sprite.frame == FIRE_FRAME:
		_fired = true
		_fire()


func _on_animation_finished() -> void:
	if sprite.animation != "spit":
		return
	_spitting = false
	if state == State.PATROL:
		sprite.play(patrol_animation)


func _fire() -> void:
	if not ResourceLoader.exists(BLOB_SCENE):
		return
	var player := _get_player()
	if player == null or get_parent() == null:
		return
	var origin := global_position + Vector2(MOUTH.x * _face, MOUTH.y)
	var blob: Node2D = load(BLOB_SCENE).instantiate()
	blob.setup(origin, player.global_position - origin, BLOB_SPEED)
	get_parent().add_child(blob)
