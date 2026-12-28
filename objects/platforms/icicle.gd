extends CharacterBody2D

const SHAKE_TIME := 0.4
const GRAVITY := 900.0
const MAX_FALL := 700.0
const MAX_FALL_TIME := 4.0
const SHAKE_AMOUNT := 2.0
const TIP := Vector2(0, 8)

enum State { HANGING, SHAKING, FALLING }

var _state := State.HANGING
var _timer := 0.0
var _velocity := Vector2.ZERO
var _art: Node2D
var _hazard_shape: CollisionShape2D


func _ready() -> void:
	collision_layer = 0
	collision_mask = 1
	_art = $Art
	_hazard_shape = $Hazard/Shape
	_hazard_shape.disabled = true
	$Trigger.body_entered.connect(_on_trigger_body_entered)


func trigger() -> void:
	if _state != State.HANGING:
		return
	_state = State.SHAKING
	_timer = 0.0


func _on_trigger_body_entered(_body: Node2D) -> void:
	trigger()


func _physics_process(delta: float) -> void:
	_timer += delta
	match _state:
		State.SHAKING:
			_art.position.x = randf_range(-SHAKE_AMOUNT, SHAKE_AMOUNT)
			if _timer >= SHAKE_TIME:
				_start_fall()
		State.FALLING:
			_velocity.y = minf(_velocity.y + GRAVITY * delta, MAX_FALL)
			var collision := move_and_collide(_velocity * delta)
			if collision != null or _timer >= MAX_FALL_TIME:
				_shatter()


func _start_fall() -> void:
	_state = State.FALLING
	_timer = 0.0
	_velocity = Vector2.ZERO
	_art.position.x = 0.0
	_hazard_shape.set_deferred("disabled", false)


func _shatter() -> void:
	SpriteLib.spawn_effect("poof", get_parent(), global_position + TIP)
	AudioManager.play_sfx("icicle")
	queue_free()
