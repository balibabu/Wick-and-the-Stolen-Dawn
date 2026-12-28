extends CharacterBody2D

const LIFETIME := 4.0
const TOUCH_DELAY := 0.1
const TOUCH_RADIUS := 7.0

var _from := Vector2.ZERO
var _direction := Vector2.RIGHT
var _speed := 90.0
var _life := LIFETIME
var _touch_wait := -1.0
var _popped := false

var _touch_shape := CircleShape2D.new()

@onready var sprite: AnimatedSprite2D = $Sprite
@onready var hitbox: Area2D = $Hitbox


func setup(from: Vector2, dir: Vector2, speed := 90.0) -> void:
	_from = from
	_direction = dir.normalized() if dir.length() > 0.0 else Vector2.RIGHT
	_speed = speed
	if is_inside_tree():
		global_position = from
		sprite.flip_h = _direction.x < 0.0


func _ready() -> void:
	global_position = _from
	hitbox.set_meta("target", self)
	_touch_shape.radius = TOUCH_RADIUS
	sprite.sprite_frames = SpriteLib.frames("spit_blob")
	sprite.flip_h = _direction.x < 0.0
	sprite.play("fly")


func _physics_process(delta: float) -> void:
	if _popped:
		return
	velocity = _direction * _speed
	move_and_slide()
	_life -= delta
	if is_on_wall() or is_on_floor() or is_on_ceiling() or _life <= 0.0:
		pop()
		return
	if _touch_wait > 0.0:
		_touch_wait -= delta
		if _touch_wait <= 0.0:
			pop()
	elif _touching_player():
		_touch_wait = TOUCH_DELAY


func on_flashed() -> void:
	pop()


func pop() -> void:
	if _popped:
		return
	_popped = true
	AudioManager.play_sfx("poof")
	if is_inside_tree() and get_parent() != null:
		var parent := get_parent()
		var pos := global_position
		if parent is Node2D:
			pos = (parent as Node2D).to_local(pos)
		SpriteLib.spawn_effect("poof", parent, pos)
	queue_free()


func _touching_player() -> bool:
	var params := PhysicsShapeQueryParameters2D.new()
	params.shape = _touch_shape
	params.transform = Transform2D(0.0, global_position)
	params.collision_mask = 2
	params.collide_with_bodies = true
	params.collide_with_areas = false
	return not get_world_2d().direct_space_state.intersect_shape(params, 1).is_empty()
