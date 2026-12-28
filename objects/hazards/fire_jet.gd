extends Area2D

const PERIOD := 3.0
const ON_TIME := 1.5
const FLICKER_SPEED := 18.0
const FLICKER_AMOUNT := 0.08

@export var phase := 0.0

var _time := 0.0
var _on := false
var _flame: Node2D
var _shape: CollisionShape2D


func _ready() -> void:
	collision_layer = 16
	collision_mask = 0
	monitorable = true
	_flame = $Flame
	_shape = $Shape
	_time = phase
	_set_on(fposmod(_time, PERIOD) < ON_TIME, false)


func _process(delta: float) -> void:
	_time += delta
	var on := fposmod(_time, PERIOD) < ON_TIME
	if on != _on:
		_set_on(on)
	if _on:
		var pulse := 1.0 + sin(_time * FLICKER_SPEED) * FLICKER_AMOUNT
		_flame.scale = Vector2(2.0 - pulse, pulse)


func _set_on(on: bool, play_sound := true) -> void:
	_on = on
	_flame.visible = on
	_flame.scale = Vector2.ONE
	_shape.set_deferred("disabled", not on)
	if on and play_sound:
		AudioManager.play_sfx("jet")
