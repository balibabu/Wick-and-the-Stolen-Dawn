extends "res://actors/enemies/enemy_base.gd"

const GRAVITY := 900.0
const MAX_FALL_SPEED := 500.0
const LEDGE_AHEAD := 14.0
const LEDGE_DOWN := 24.0
const WALL_AHEAD := 12.0
const WALL_HEIGHT := 2.0

@export var speed := 40.0

var _dir := -1

@onready var _ledge_ray: RayCast2D = $LedgeRay
@onready var _wall_ray: RayCast2D = $WallRay


func _aim_rays() -> void:
	_ledge_ray.target_position = Vector2(LEDGE_AHEAD * _dir, LEDGE_DOWN)
	_wall_ray.target_position = Vector2(WALL_AHEAD * _dir, WALL_HEIGHT)
	_ledge_ray.force_raycast_update()
	_wall_ray.force_raycast_update()


func _patrol_process(delta: float) -> void:
	_aim_rays()
	velocity.x = _dir * speed
	velocity.y = minf(velocity.y + GRAVITY * delta, MAX_FALL_SPEED)
	move_and_slide()
	if is_on_floor() and (is_on_wall() or _wall_ray.is_colliding() or not _ledge_ray.is_colliding()):
		_dir = -_dir
	sprite.flip_h = _dir < 0


func _stunned_process(delta: float) -> void:
	velocity.x = 0.0
	velocity.y = minf(velocity.y + GRAVITY * delta, MAX_FALL_SPEED)
	move_and_slide()
