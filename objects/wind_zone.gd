extends Area2D

const STRENGTH := 80.0
const PARTICLES_PER_TILE := 3.0
const STREAK_LENGTH := 12.0

@export var size := Vector2(32, 32)
@export var direction := Vector2.UP


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2
	var rect := RectangleShape2D.new()
	rect.size = size
	$Shape.shape = rect
	_setup_particles()


func _physics_process(_delta: float) -> void:
	var push := direction.normalized() * STRENGTH
	for body in get_overlapping_bodies():
		if body.has_method("apply_wind"):
			body.apply_wind(push)


func _setup_particles() -> void:
	var dir := direction.normalized()
	var particles: CPUParticles2D = $Streaks
	particles.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	particles.emission_rect_extents = size / 2.0
	particles.direction = dir
	particles.spread = 6.0
	particles.gravity = Vector2.ZERO
	particles.initial_velocity_min = 40.0
	particles.initial_velocity_max = 70.0
	var travel := absf(dir.x) * size.x + absf(dir.y) * size.y
	particles.lifetime = maxf(travel / 55.0, 0.4)
	particles.preprocess = particles.lifetime
	particles.amount = maxi(int(size.x * size.y / 1024.0 * PARTICLES_PER_TILE), 6)
	particles.angle_min = rad_to_deg(dir.angle())
	particles.angle_max = particles.angle_min
	particles.texture = _streak_texture()


func _streak_texture() -> GradientTexture2D:
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
	gradient.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 0.6), Color(1, 1, 1, 0)])
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill_from = Vector2(0, 0.5)
	texture.fill_to = Vector2(1, 0.5)
	texture.width = int(STREAK_LENGTH)
	texture.height = 2
	return texture
