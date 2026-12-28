extends Control

const LEVEL_SELECT := "res://ui/level_select.tscn"
const STARS := 3
const STAR_SIZE := 48
const POP_DELAY := 0.3
const POP_START := 0.4
const CONFETTI_COLORS := [UIKit.GOLD, UIKit.ORANGE, UIKit.CREAM, UIKit.MOSS, Color.WHITE]

@onready var _heading: Label = $Center/Box/Heading
@onready var _stars: HBoxContainer = $Center/Box/Stars
@onready var _fireflies: Label = $Center/Box/FireflyRow/Count
@onready var _final: Label = $Center/Box/Final
@onready var _next: Button = $Center/Box/Buttons/Next
@onready var _retry: Button = $Center/Box/Buttons/Retry
@onready var _menu: Button = $Center/Box/Buttons/Menu

var _world := 1


func _ready() -> void:
	theme = UIKit.theme()
	$Background.texture = UIKit.gradient_texture(UIKit.NAVY, UIKit.INK)
	var result: Dictionary = GameManager.last_result
	if result.is_empty():
		result = {"level_id": GameManager.current_level_id, "stars": 0, "fireflies": 0, "next_id": "", "world": GameManager.selected_world}
	var level_id := String(result.get("level_id", GameManager.current_level_id))
	var stars := clampi(int(result.get("stars", 0)), 0, STARS)
	var next_id := String(result.get("next_id", ""))
	_world = int(result.get("world", GameManager.selected_world))
	_heading.text = "%s cleared!" % UIKit.level_name(level_id)
	_fireflies.text = "× %d" % int(result.get("fireflies", 0))
	_next.visible = next_id != ""
	_final.visible = next_id == ""
	_next.pressed.connect(_on_next.bind(next_id))
	_retry.pressed.connect(GameManager.restart_level)
	_menu.pressed.connect(_on_menu)
	UIKit.attach_click_sfx(self)
	$Center/Box/FireflyRow/Icon.texture = SpriteLib.hud_icon("firefly")
	_spawn_confetti()
	_pop_stars(stars)
	if _next.visible:
		_next.grab_focus()
	else:
		_retry.grab_focus()


func _unhandled_input(event: InputEvent) -> void:
	if not _next.visible and event.is_action_pressed("ui_cancel"):
		_on_menu()


func _pop_stars(stars: int) -> void:
	for i in STARS:
		var earned := i < stars
		var rect := UIKit.icon_rect(SpriteLib.hud_icon("shard" if earned else "shard_empty"), STAR_SIZE)
		rect.pivot_offset = Vector2(STAR_SIZE / 2.0, STAR_SIZE / 2.0)
		rect.modulate.a = 0.0
		_stars.add_child(rect)
		var tween := create_tween()
		if earned:
			tween.tween_interval(POP_START + i * POP_DELAY)
			tween.tween_callback(_prepare_pop.bind(rect))
			tween.tween_property(rect, "scale", Vector2(1.25, 1.25), 0.12).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			tween.tween_property(rect, "scale", Vector2.ONE, 0.1)
		else:
			tween.tween_interval(POP_START + stars * POP_DELAY)
			tween.tween_property(rect, "modulate:a", 0.7, 0.3)


func _prepare_pop(rect: TextureRect) -> void:
	rect.scale = Vector2.ZERO
	rect.modulate.a = 1.0
	AudioManager.play_sfx("shard")


func _spawn_confetti() -> void:
	var particles := CPUParticles2D.new()
	particles.name = "Confetti"
	particles.position = Vector2(320, -10)
	particles.amount = 70
	particles.lifetime = 3.5
	particles.preprocess = 2.0
	particles.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	particles.emission_rect_extents = Vector2(320, 2)
	particles.direction = Vector2(0, 1)
	particles.spread = 20.0
	particles.gravity = Vector2(0, 120)
	particles.initial_velocity_min = 30.0
	particles.initial_velocity_max = 80.0
	particles.angular_velocity_min = -240.0
	particles.angular_velocity_max = 240.0
	particles.scale_amount_min = 2.0
	particles.scale_amount_max = 3.0
	particles.texture = UIKit.pixel_texture()
	particles.color_initial_ramp = _confetti_gradient()
	add_child(particles)
	move_child(particles, 1)


func _confetti_gradient() -> Gradient:
	var gradient := Gradient.new()
	var offsets := PackedFloat32Array()
	for i in CONFETTI_COLORS.size():
		offsets.append(float(i) / (CONFETTI_COLORS.size() - 1))
	gradient.offsets = offsets
	gradient.colors = PackedColorArray(CONFETTI_COLORS)
	return gradient


func _on_next(next_id: String) -> void:
	GameManager.start_level(next_id)


func _on_menu() -> void:
	GameManager.selected_world = _world
	SceneChanger.change_scene(LEVEL_SELECT)
