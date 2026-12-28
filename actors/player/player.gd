extends CharacterBody2D

signal hearts_changed(hearts: int)
signal light_changed(light: float)
signal shards_changed(count: int)
signal fireflies_changed(count: int)
signal keys_changed(count: int)
signal flashed
signal flash_failed
signal died

enum State { IDLE, RUN, JUMP, FALL, HURT, DEFEAT }

const RUN_SPEED := 140.0
const ACCEL := 900.0
const FRICTION := 1200.0
const ICE_ACCEL := 300.0
const ICE_FRICTION := 200.0
const GRAVITY_UP := 900.0
const GRAVITY_DOWN := 1300.0
const JUMP_SPEED := 360.0
const SHORT_HOP := 0.45
const COYOTE_TIME := 0.10
const JUMP_BUFFER := 0.12
const MAX_FALL := 500.0
const STOMP_BOUNCE := 260.0
const STOMP_BOUNCE_HELD := 360.0
const KNOCKBACK := Vector2(150.0, -200.0)
const HURT_LOCK := 0.25
const INVINCIBLE_TIME := 1.2
const LIGHT_MAX := 100.0
const FLASH_COST := 25.0
const FLASH_COOLDOWN := 0.8
const REFILL_RATE := 5.0
const FLASH_ANIM_TIME := 0.28
const FEET := 16.0
const STOMP_TOLERANCE := 10.0
const LOOK_AHEAD := 48.0

var hearts := 3
var light := LIGHT_MAX
var facing := 1
var state := State.IDLE
var input_locked := false
var fall_limit := 1.0e9
var invincible := false

var _sprite: AnimatedSprite2D
var _camera: Camera2D
var _light: PointLight2D
var _hurtbox: Area2D
var _flash_area: Area2D
var _coyote := 0.0
var _buffer := 0.0
var _cooldown := 0.0
var _lock := 0.0
var _inv_time := 0.0
var _flash_time := 0.0
var _prev_feet := 0.0
var _was_on_floor := false
var _wind := Vector2.ZERO


func _ready() -> void:
	_sprite = $Sprite
	_camera = $Camera
	_light = $Light
	_hurtbox = $Hurtbox
	_flash_area = $FlashArea
	_sprite.sprite_frames = SpriteLib.frames("wick")
	_sprite.play("idle")
	_setup_light()
	var dark: bool = GameManager.level_info().get("dark", false)
	_light.texture_scale = 3.2 if dark else 1.2
	_light.energy = 1.3 if dark else 0.55
	hearts = 3
	light = LIGHT_MAX


func _setup_light() -> void:
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
	gradient.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.45), Color(1, 1, 1, 0)])
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(0.5, 0.0)
	texture.width = 256
	texture.height = 256
	_light.texture = texture
	_light.color = Color(1.0, 0.92, 0.72)
	_light.blend_mode = Light2D.BLEND_MODE_ADD


func _process(delta: float) -> void:
	var target := float(facing) * LOOK_AHEAD
	_camera.offset.x = lerpf(_camera.offset.x, target, minf(delta * 4.0, 1.0))
	if invincible and state != State.DEFEAT:
		_sprite.visible = fmod(_inv_time, 0.14) > 0.06
	else:
		_sprite.visible = true


func _physics_process(delta: float) -> void:
	_tick_timers(delta)
	var on_floor := is_on_floor()
	if on_floor:
		_coyote = COYOTE_TIME
	else:
		_coyote -= delta
	_buffer -= delta
	if Input.is_action_just_pressed("jump") and _can_control():
		_buffer = JUMP_BUFFER
	var dir := Input.get_axis("move_left", "move_right") if _can_control() else 0.0
	if dir != 0.0:
		facing = 1 if dir > 0.0 else -1
		var kind := _feet_tile_kind() if on_floor else TileSetFactory.Kind.NONE
		var accel := ICE_ACCEL if kind == TileSetFactory.Kind.ICE else ACCEL
		var friction := ICE_FRICTION if kind == TileSetFactory.Kind.ICE else FRICTION
		velocity.x = move_toward(velocity.x, dir * RUN_SPEED, accel * delta)
	else:
		var friction := ICE_FRICTION if on_floor and _feet_tile_kind() == TileSetFactory.Kind.ICE else FRICTION
		velocity.x = move_toward(velocity.x, 0.0, friction * delta)
	if not on_floor:
		var gravity := GRAVITY_UP if velocity.y < 0.0 else GRAVITY_DOWN
		velocity.y = minf(velocity.y + gravity * delta, MAX_FALL)
	if Input.is_action_just_released("jump") and velocity.y < 0.0:
		velocity.y *= SHORT_HOP
	if _buffer > 0.0 and _coyote > 0.0 and _can_control():
		velocity.y = -JUMP_SPEED
		_buffer = 0.0
		_coyote = 0.0
		state = State.JUMP
		AudioManager.play_sfx("jump")
	var extra := _wind
	_wind = Vector2.ZERO
	if on_floor:
		extra.x += _conveyor_speed()
	if extra.y < 0.0:
		velocity.y = minf(velocity.y, extra.y)
		extra.y = 0.0
	_prev_feet = global_position.y + FEET
	move_and_slide()
	if extra != Vector2.ZERO:
		global_position += extra * delta
	if global_position.y > fall_limit:
		respawn_fall()
		return
	if is_on_floor() and not _was_on_floor and velocity.y >= 0.0:
		AudioManager.play_sfx("land", -8.0)
	_was_on_floor = is_on_floor()
	if Input.is_action_just_pressed("flash") and _can_control():
		try_flash()
	_check_hurtbox()
	_update_state()
	_update_animation()


func _tick_timers(delta: float) -> void:
	_cooldown = maxf(_cooldown - delta, 0.0)
	_lock = maxf(_lock - delta, 0.0)
	_flash_time = maxf(_flash_time - delta, 0.0)
	if invincible:
		_inv_time -= delta
		if _inv_time <= 0.0:
			invincible = false
	if light < FLASH_COST:
		light = minf(light + REFILL_RATE * delta, FLASH_COST)
		light_changed.emit(light)


func _can_control() -> bool:
	return not input_locked and state != State.HURT and state != State.DEFEAT


func _feet_tile_kind() -> int:
	var ground: TileMapLayer = get_tree().current_scene.get_node_or_null("World/Ground")
	if ground == null:
		return TileSetFactory.Kind.NONE
	var cell := ground.local_to_map(ground.to_local(global_position + Vector2(0, 18)))
	var data := ground.get_cell_tile_data(cell)
	if data == null:
		return TileSetFactory.Kind.NONE
	return data.get_custom_data("kind")


func _conveyor_speed() -> float:
	match _feet_tile_kind():
		TileSetFactory.Kind.CONV_L:
			return -60.0
		TileSetFactory.Kind.CONV_R:
			return 60.0
	return 0.0


func _update_state() -> void:
	if state == State.HURT and _lock <= 0.0:
		state = State.JUMP if velocity.y < 0.0 else State.FALL
	if state == State.DEFEAT or state == State.HURT:
		return
	state = State.JUMP if velocity.y < 0.0 else State.FALL
	if is_on_floor():
		state = State.RUN if absf(velocity.x) > 5.0 else State.IDLE


func _update_animation() -> void:
	_sprite.flip_h = facing < 0
	if state == State.DEFEAT or state == State.HURT:
		_play_once_or_loop("defeat" if state == State.DEFEAT else "hurt")
		return
	if _flash_time > 0.0:
		if _sprite.animation != "flash":
			_sprite.play("flash")
		return
	match state:
		State.RUN:
			_sprite.play("run")
		State.JUMP:
			_sprite.play("jump")
		State.FALL:
			_sprite.play("fall")
		_:
			_sprite.play("idle")


func _play_once_or_loop(anim: String) -> void:
	if _sprite.animation != anim:
		_sprite.play(anim)


func try_flash() -> void:
	if _cooldown > 0.0:
		return
	if light < FLASH_COST:
		AudioManager.play_sfx("fizzle")
		flash_failed.emit()
		return
	light -= FLASH_COST
	_cooldown = FLASH_COOLDOWN
	_flash_time = FLASH_ANIM_TIME
	_sprite.play("flash")
	AudioManager.play_sfx("flash")
	SpriteLib.spawn_effect("flash_burst", get_parent(), global_position)
	var tween := create_tween()
	tween.tween_property(_light, "energy", 2.6, 0.08)
	tween.tween_property(_light, "energy", 1.3 if GameManager.level_info().get("dark", false) else 0.55, 0.35)
	for area in _flash_area.get_overlapping_areas():
		var target = area.get_meta("target", null)
		if target != null and target.has_method("on_flashed"):
			target.on_flashed()
	light_changed.emit(light)
	flashed.emit()


func _check_hurtbox() -> void:
	if invincible or state == State.DEFEAT:
		return
	for area in _hurtbox.get_overlapping_areas():
		if area.is_in_group("enemy_hitbox"):
			var target = area.get_meta("target", null)
			if target != null and target.has_method("player_touched"):
				target.player_touched(self)
			if invincible:
				return
		elif area.is_in_group("respawn_hazard"):
			respawn_fall()
			return
		elif area.is_in_group("hazard"):
			hurt(area.global_position, area.is_in_group("bounce"))
			if invincible:
				return


func can_stomp(target_y: float) -> bool:
	var limit := target_y + STOMP_TOLERANCE
	return _prev_feet <= limit or global_position.y + FEET <= limit


func bounce(speed: float) -> void:
	if state == State.DEFEAT:
		return
	velocity.y = -speed
	_coyote = 0.0
	_lock = 0.0
	state = State.JUMP
	if _sprite.animation == "jump":
		_sprite.frame = 0
	_sprite.play("jump")


func hurt(source_pos: Vector2, bounce_up := false) -> void:
	if invincible or state == State.DEFEAT:
		return
	_lose_heart()
	if state == State.DEFEAT:
		return
	invincible = true
	_inv_time = INVINCIBLE_TIME
	state = State.HURT
	_lock = HURT_LOCK
	var away := signf(global_position.x - source_pos.x)
	if away == 0.0:
		away = -float(facing)
	velocity = Vector2(away * KNOCKBACK.x, KNOCKBACK.y)
	if bounce_up:
		velocity.y = -STOMP_BOUNCE_HELD
	_sprite.play("hurt")
	AudioManager.play_sfx("hurt")


func respawn_fall() -> void:
	if state == State.DEFEAT:
		return
	_lose_heart()
	if state == State.DEFEAT:
		return
	invincible = true
	_inv_time = INVINCIBLE_TIME
	AudioManager.play_sfx("hurt")
	respawn_at(get_tree().current_scene.respawn_position())


func respawn_at(pos: Vector2) -> void:
	global_position = pos
	velocity = Vector2.ZERO
	_wind = Vector2.ZERO
	state = State.IDLE
	_sprite.play("idle")
	_camera.reset_smoothing()
	_camera.offset.x = float(facing) * LOOK_AHEAD


func _lose_heart() -> void:
	hearts -= 1
	hearts_changed.emit(hearts)
	if hearts <= 0:
		_defeat()


func _defeat() -> void:
	if state == State.DEFEAT:
		return
	hearts = 0
	state = State.DEFEAT
	input_locked = true
	velocity = Vector2.ZERO
	_sprite.visible = true
	_sprite.play("defeat")
	AudioManager.play_sfx("defeat")
	await _sprite.animation_finished
	died.emit()


func add_light(amount: float) -> void:
	light = clampf(light + amount, 0.0, LIGHT_MAX)
	light_changed.emit(light)


func refill_light() -> void:
	light = LIGHT_MAX
	light_changed.emit(light)


func heal() -> void:
	hearts = mini(hearts + 1, 3)
	hearts_changed.emit(hearts)


func add_key() -> void:
	GameManager.run_keys += 1
	keys_changed.emit(GameManager.run_keys)


func has_key() -> bool:
	return GameManager.run_keys > 0


func consume_key() -> void:
	GameManager.run_keys = maxi(GameManager.run_keys - 1, 0)
	keys_changed.emit(GameManager.run_keys)


func collect_firefly() -> void:
	GameManager.run_fireflies += 1
	fireflies_changed.emit(GameManager.run_fireflies)


func collect_shard(index: int) -> void:
	if GameManager.run_shards.has(index):
		return
	GameManager.run_shards.append(index)
	shards_changed.emit(GameManager.run_shards.size())


func apply_wind(extra: Vector2) -> void:
	_wind += extra
