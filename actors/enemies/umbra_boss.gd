extends CharacterBody2D

signal defeated

enum State { HOVER, WARN, ATTACK, LOW, STUNNED, INVULNERABLE, DYING }

const RADIUS := 20.0
const TILE := 32.0
const DEFAULT_ARENA := Rect2(32, 32, 576, 288)
const HOVER_DEPTH := 48.0
const HOVER_MARGIN := 56.0
const HOVER_TIME := 2.5
const HOVER_SPEED := 70.0
const RISE_SPEED := 190.0
const WARN_TIME := 0.6
const WARN_PULSE := 0.1
const SWOOP_SPEED := 280.0
const SWOOP_TIMEOUT := 2.5
const LOW_TIME := 1.8
const LOW_GAP := 10.0
const LOW_SPEED := 220.0
const BLOB_TIME := 0.6
const STUN_TIME := 2.5
const DROP_SPEED := 420.0
const INVULNERABLE_TIME := 1.5
const BLINK_INTERVAL := 0.08
const SPEED_GAIN := 1.1
const ARRIVE_DIST := 2.0
const WARN_TINT := Color(1.0, 0.35, 0.35)
const BLOB_SCENE := "res://actors/enemies/spit_blob.tscn"
const BLOB_SPEED := 90.0
const BLOB_SPREAD := deg_to_rad(20.0)
const ICICLE_SCENE := "res://objects/platforms/icicle.tscn"
const ICICLE_MIN_DELAY := 0.2
const ICICLE_MAX_DELAY := 0.8

var config: Dictionary = {}:
	set(value):
		config = value
		setup(value)

var twist: Array[String] = []
var tint := Color.WHITE
var world := 1
var arena := Rect2()

var state := State.HOVER

var _timer := 0.0
var _time := 0.0
var _speed_mult := 1.0
var _hits_left := 3
var _flashable := false
var _hover_side := 1.0
var _at_altitude := false
var _swoop_target := Vector2.ZERO
var _spat := false
var _pulse_timer := 0.0
var _pulse_on := false
var _blink_timer := 0.0
var _player: Node2D

@onready var sprite: AnimatedSprite2D = $Sprite
@onready var hitbox: Area2D = $Hitbox


func setup(value: Dictionary) -> void:
	twist.assign(value.get("twist", []))
	tint = value.get("tint", Color.WHITE)
	world = int(value.get("world", 1))
	arena = value.get("arena", Rect2())


func _ready() -> void:
	if arena.size.x <= 0.0 or arena.size.y <= 0.0:
		arena = DEFAULT_ARENA
	hitbox.set_meta("target", self)
	sprite.sprite_frames = SpriteLib.frames("umbra")
	sprite.modulate = tint
	_hits_left = 5 if world == 5 else 3
	_enter_hover()


func _physics_process(delta: float) -> void:
	_time += delta
	match state:
		State.HOVER:
			_hover(delta)
		State.WARN:
			_warn(delta)
		State.ATTACK:
			_attack(delta)
		State.LOW:
			_low(delta)
		State.STUNNED:
			_stunned(delta)
		State.INVULNERABLE:
			_invulnerable(delta)
	_clamp_to_arena()


func player_touched(player: Node) -> void:
	match state:
		State.STUNNED:
			if player.can_stomp(global_position.y):
				player.bounce(_bounce_speed())
				_take_hit()
			else:
				player.hurt(global_position)
		State.HOVER, State.WARN, State.ATTACK, State.LOW:
			player.hurt(global_position)


func on_flashed() -> void:
	if _flashable:
		_enter_stunned()


func _hover(delta: float) -> void:
	if not _at_altitude:
		if _move_toward(Vector2(global_position.x, _hover_y()), RISE_SPEED * _speed_mult, delta):
			_at_altitude = true
			_timer = HOVER_TIME
		return
	var target := Vector2(_hover_x(), _hover_y() + sin(_time * 2.0) * 5.0)
	if _move_toward(target, HOVER_SPEED * _speed_mult, delta):
		_hover_side = -_hover_side
	_timer -= delta
	if _timer <= 0.0:
		_enter_warn()


func _warn(delta: float) -> void:
	_pulse_timer -= delta
	if _pulse_timer <= 0.0:
		_pulse_timer = WARN_PULSE
		_pulse_on = not _pulse_on
		sprite.modulate = tint.lerp(WARN_TINT, 0.75) if _pulse_on else tint
	_timer -= delta
	if _timer <= 0.0:
		_enter_attack()


func _attack(delta: float) -> void:
	_timer -= delta
	if _move_toward(_swoop_target, SWOOP_SPEED * _speed_mult, delta) or _timer <= 0.0:
		_flashable = true
		_enter_low()


func _low(delta: float) -> void:
	_move_toward(Vector2(global_position.x, _low_y()), LOW_SPEED * _speed_mult, delta)
	_timer -= delta
	if not _spat and _timer <= LOW_TIME - BLOB_TIME:
		_spat = true
		_spit_blobs()
	if _timer <= 0.0:
		_enter_hover()


func _stunned(delta: float) -> void:
	_move_toward(Vector2(global_position.x, _floor_y()), DROP_SPEED * _speed_mult, delta)
	_timer -= delta
	if _timer <= 0.0:
		_enter_hover()


func _invulnerable(delta: float) -> void:
	_move_toward(Vector2(global_position.x, _hover_y()), RISE_SPEED * _speed_mult, delta)
	_blink_timer -= delta
	if _blink_timer <= 0.0:
		_blink_timer = BLINK_INTERVAL
		sprite.visible = not sprite.visible
	_timer -= delta
	if _timer <= 0.0:
		_enter_hover()


func _enter_hover() -> void:
	state = State.HOVER
	_timer = HOVER_TIME
	_flashable = false
	_hover_side = -1.0 if global_position.x > _center().x else 1.0
	_at_altitude = absf(global_position.y - _hover_y()) <= ARRIVE_DIST
	sprite.visible = true
	sprite.modulate = tint
	sprite.play("idle")


func _enter_warn() -> void:
	state = State.WARN
	_timer = WARN_TIME
	_pulse_timer = 0.0
	_pulse_on = false
	sprite.play("attack")
	sprite.pause()
	sprite.frame = 0


func _enter_attack() -> void:
	state = State.ATTACK
	_timer = SWOOP_TIMEOUT
	sprite.modulate = tint
	_swoop_target = _clamped(_player_position())
	sprite.play("attack")
	AudioManager.play_sfx("swoop")


func _enter_low() -> void:
	state = State.LOW
	_timer = LOW_TIME
	_spat = false
	sprite.play("idle")
	_drop_icicles()


func _enter_stunned() -> void:
	state = State.STUNNED
	_timer = STUN_TIME
	_flashable = false
	sprite.visible = true
	sprite.modulate = tint
	sprite.play("stunned")
	AudioManager.play_sfx("stun")


func _enter_invulnerable() -> void:
	state = State.INVULNERABLE
	_timer = INVULNERABLE_TIME
	_flashable = false
	_speed_mult *= SPEED_GAIN
	_blink_timer = 0.0
	sprite.modulate = tint
	sprite.play("stunned")


func _enter_dying() -> void:
	state = State.DYING
	_flashable = false
	sprite.visible = true
	sprite.modulate = tint
	sprite.play("defeat")
	await sprite.animation_finished
	defeated.emit()
	queue_free()


func _take_hit() -> void:
	_hits_left -= 1
	AudioManager.play_sfx("boss_hit")
	if _hits_left <= 0:
		_enter_dying()
	else:
		_enter_invulnerable()


func _drop_icicles() -> void:
	if not "icicles" in twist or not ResourceLoader.exists(ICICLE_SCENE):
		return
	var parent := get_parent()
	if parent == null:
		return
	var columns := maxi(int(arena.size.x / TILE), 1)
	for i in 2:
		var icicle: Node2D = load(ICICLE_SCENE).instantiate()
		icicle.position = Vector2(arena.position.x + 16.0 + TILE * randi_range(0, columns - 1), arena.position.y + 16.0)
		parent.add_child(icicle)
		_trigger_later(icicle, randf_range(ICICLE_MIN_DELAY, ICICLE_MAX_DELAY))


func _trigger_later(icicle: Node, delay: float) -> void:
	await get_tree().create_timer(delay, false).timeout
	if is_instance_valid(icicle) and icicle.has_method("trigger"):
		icicle.trigger()


func _spit_blobs() -> void:
	if not "blobs" in twist or not ResourceLoader.exists(BLOB_SCENE):
		return
	var parent := get_parent()
	if parent == null:
		return
	var aim := _player_position() - global_position
	aim = aim.normalized() if aim.length() > 1.0 else Vector2.DOWN
	for angle in [-BLOB_SPREAD, 0.0, BLOB_SPREAD]:
		var dir: Vector2 = aim.rotated(angle)
		var blob: Node2D = load(BLOB_SCENE).instantiate()
		blob.setup(global_position + dir * (RADIUS + 6.0), dir, BLOB_SPEED)
		parent.add_child(blob)


func _move_toward(target: Vector2, speed: float, delta: float) -> bool:
	var offset := target - global_position
	var step := speed * delta
	if offset.length() <= step:
		global_position = target
		return true
	global_position += offset.normalized() * step
	return false


func _player_position() -> Vector2:
	var player := _get_player()
	if player != null:
		return player.global_position
	return _center()


func _get_player() -> Node2D:
	if _player == null or not is_instance_valid(_player):
		_player = null
		var level := get_tree().current_scene
		if level != null:
			var found: Variant = level.get("player")
			if found is Node2D:
				_player = found
	return _player


func _bounce_speed() -> float:
	return 360.0 if Input.is_action_pressed("jump") else 260.0


func _hover_x() -> float:
	return _center().x + _hover_side * maxf(arena.size.x / 2.0 - HOVER_MARGIN, 0.0)


func _hover_y() -> float:
	return arena.position.y + HOVER_DEPTH


func _low_y() -> float:
	return arena.end.y - RADIUS - LOW_GAP


func _floor_y() -> float:
	return arena.end.y - RADIUS


func _center() -> Vector2:
	return arena.get_center()


func _clamped(pos: Vector2) -> Vector2:
	return pos.clamp(arena.position + Vector2(RADIUS, RADIUS), arena.end - Vector2(RADIUS, RADIUS))


func _clamp_to_arena() -> void:
	global_position = _clamped(global_position)
