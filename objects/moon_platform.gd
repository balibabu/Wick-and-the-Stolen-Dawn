extends StaticBody2D

const HIDDEN_ALPHA := 0.35
const FLICKER_ALPHA := 0.45
const SOLID_TIME := 4.0
const FLICKER_TIME := 1.0
const GLOW_TIME := 0.25
const BLINK_STEP := 0.1

enum State { HIDDEN, GLOW, SOLID, FLICKER }

var _state := State.HIDDEN
var _timer := 0.0
var _sprite: AnimatedSprite2D
var _shape: CollisionShape2D


func _ready() -> void:
	collision_layer = 1
	collision_mask = 0
	_sprite = $Sprite
	_shape = $Shape
	var flash_area: Area2D = $FlashArea
	flash_area.collision_layer = 8
	flash_area.collision_mask = 0
	flash_area.monitorable = true
	flash_area.set_meta("target", self)
	_sprite.sprite_frames = SpriteLib.frames("moon_platform")
	_sprite.play("hidden")
	_sprite.modulate.a = HIDDEN_ALPHA
	_shape.disabled = true


func on_flashed() -> void:
	_set_state(State.GLOW)


func _set_state(state: State) -> void:
	_state = state
	_timer = 0.0
	match state:
		State.HIDDEN:
			_sprite.play("hidden")
			_sprite.modulate.a = HIDDEN_ALPHA
			_shape.set_deferred("disabled", true)
		State.GLOW:
			_sprite.play("glow")
			_sprite.modulate.a = 1.0
			_shape.set_deferred("disabled", false)
		State.SOLID:
			_sprite.play("solid")
			_sprite.modulate.a = 1.0
		State.FLICKER:
			_sprite.play("flicker")


func _process(delta: float) -> void:
	_timer += delta
	match _state:
		State.GLOW:
			if _timer >= GLOW_TIME:
				_set_state(State.SOLID)
		State.SOLID:
			if _timer >= SOLID_TIME - FLICKER_TIME - GLOW_TIME:
				_set_state(State.FLICKER)
		State.FLICKER:
			var on := fmod(_timer, BLINK_STEP * 2.0) < BLINK_STEP
			_sprite.modulate.a = 1.0 if on else FLICKER_ALPHA
			if _timer >= FLICKER_TIME:
				_set_state(State.HIDDEN)
		_:
			pass
