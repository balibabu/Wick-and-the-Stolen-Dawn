extends Area2D

const Util := preload("res://objects/object_util.gd")
const WIDTH := 64.0
const SPEED := 70.0
const START_X := -32.0
const TRIGGER_DISTANCE := 96.0
const TEXTURE_HEIGHT := 256.0

const PALETTES := {
	"lava": {
		"top": Color(1.0, 0.72, 0.18),
		"bottom": Color(0.76, 0.1, 0.08),
		"spark": Color(1.0, 0.6, 0.2, 0.9),
	},
	"snow": {
		"top": Color(1.0, 1.0, 1.0),
		"bottom": Color(0.66, 0.85, 0.95),
		"spark": Color(1.0, 1.0, 1.0, 0.9),
	},
	"darkness": {
		"top": Color(0.3, 0.12, 0.45),
		"bottom": Color(0.05, 0.0, 0.12),
		"spark": Color(0.6, 0.4, 0.9, 0.7),
	},
}

@export var kind := "darkness"
@export var height := 320.0

var _moving := false
var _level: Node


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2
	height = maxf(height, 32.0)
	_level = Util.level(self, "return_to_checkpoint")
	position.x = START_X
	var rect := RectangleShape2D.new()
	rect.size = Vector2(WIDTH, height)
	$Shape.shape = rect
	_build_visual()
	body_entered.connect(_on_body_entered)


func _build_visual() -> void:
	var palette: Dictionary = PALETTES.get(kind, PALETTES["darkness"])
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 1.0])
	gradient.colors = PackedColorArray([palette.top, palette.bottom])
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill_from = Vector2(0.5, 0.0)
	texture.fill_to = Vector2(0.5, 1.0)
	texture.width = 16
	texture.height = int(TEXTURE_HEIGHT)
	var wall: Sprite2D = $Wall
	wall.texture = texture
	wall.scale = Vector2(WIDTH / 16.0, height / TEXTURE_HEIGHT)
	var edge: CPUParticles2D = $Edge
	edge.position = Vector2(WIDTH / 2.0, 0)
	edge.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	edge.emission_rect_extents = Vector2(2, height / 2.0 - 4.0)
	edge.amount = maxi(int(height / 32.0), 8) * 3
	edge.lifetime = 0.8
	edge.preprocess = 0.8
	edge.direction = Vector2(1, 0)
	edge.spread = 20.0
	edge.gravity = Vector2(0, 40) if kind == "snow" else Vector2.ZERO
	edge.initial_velocity_min = 30.0
	edge.initial_velocity_max = 70.0
	edge.scale_amount_min = 1.5
	edge.scale_amount_max = 3.5
	edge.color = palette.spark


func _physics_process(delta: float) -> void:
	if _level == null:
		return
	var player = _level.get("player")
	if not is_instance_valid(player):
		return
	if not _moving:
		var front := global_position.x + WIDTH / 2.0
		if player.global_position.x - front > TRIGGER_DISTANCE:
			_moving = true
		return
	position.x += SPEED * delta


func _on_body_entered(_body: Node2D) -> void:
	if _level == null:
		return
	_level.return_to_checkpoint()
	_moving = false
	position.x = START_X
