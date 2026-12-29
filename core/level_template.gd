extends Node2D

const PLAYER_SCENE := "res://actors/player/player.tscn"
const HUD_SCENE := "res://ui/hud.tscn"
const TOUCH_SCENE := "res://ui/touch_controls.tscn"
const HINT_SCENE := "res://ui/hint_banner.tscn"
const PAUSE_SCENE := "res://ui/pause_menu.tscn"
const RESULTS_SCENE := "res://ui/results.tscn"
const LEVEL_SELECT_SCENE := "res://ui/level_select.tscn"

const COMPLETE_DELAY := 1.8
const SIDE_INSET := 160.0

@export var level_id := ""

var info := {}
var player: CharacterBody2D
var camera: Camera2D
var boss: Node = null
var pause_menu: CanvasLayer
var _finished := false
var _spawn := Vector2.ZERO
var _built := {}
var _ambient: CPUParticles2D
var _hint_banner: CanvasLayer
var _hints_shown := {}


func _ready() -> void:
	info = GameManager.level_info(level_id)
	if info.is_empty():
		info = GameManager.level_info(GameManager.current_level_id)
	level_id = info.id
	GameManager.current_level_id = level_id
	_built = LevelBuilder.build(self, info, SIDE_INSET if UIKit.is_mobile() else 0.0)
	_spawn = _built.spawn
	boss = _built.boss
	_spawn_player()
	_spawn_ui()
	if boss:
		boss.defeated.connect(_on_boss_defeated)
	_setup_ambient(int(info.world))
	AudioManager.play_music(String(info.music))


func _process(_delta: float) -> void:
	if _ambient and camera:
		_ambient.position = camera.get_screen_center_position() + Vector2(0, 190)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause") and not get_tree().paused and not _finished:
		pause_menu.open()


func _spawn_player() -> void:
	player = load(PLAYER_SCENE).instantiate()
	player.position = GameManager.checkpoint if GameManager.checkpoint_set else _spawn
	add_child(player)
	player.died.connect(_on_player_defeated)
	player.fall_limit = _built.height + 48.0
	camera = player.get_node("Camera")
	LevelBuilder.apply_camera_limits(camera, _built)
	camera.reset_smoothing()
	camera.make_current()


func _spawn_ui() -> void:
	var hud: Node = load(HUD_SCENE).instantiate()
	add_child(hud)
	hud.bind(player)
	add_child(load(TOUCH_SCENE).instantiate())
	var hints: Array = Mechanics.introduced_in(info)
	_hint_banner = load(HINT_SCENE).instantiate()
	add_child(_hint_banner)
	for key in hints:
		_hints_shown[key] = true
	if not hints.is_empty():
		_hint_banner.show_hints(hints, int(info.world))
	pause_menu = load(PAUSE_SCENE).instantiate()
	add_child(pause_menu)
	pause_menu.restart_requested.connect(_on_restart_requested)
	pause_menu.menu_requested.connect(_on_menu_requested)


func _setup_ambient(world: int) -> void:
	if world != 3 and world != 4:
		return
	_ambient = CPUParticles2D.new()
	_ambient.z_index = -5
	_ambient.emitting = true
	_ambient.amount = 70
	_ambient.lifetime = 7.0
	_ambient.preprocess = 7.0
	_ambient.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_ambient.emission_rect_extents = Vector2(420, 10)
	if world == 3:
		_ambient.direction = Vector2(0, 1)
		_ambient.spread = 20.0
		_ambient.gravity = Vector2(0, 12)
		_ambient.initial_velocity_min = 25.0
		_ambient.initial_velocity_max = 45.0
		_ambient.scale_amount_min = 1.5
		_ambient.scale_amount_max = 3.0
		_ambient.color = Color(1, 1, 1, 0.85)
	else:
		_ambient.position.y = 190
		_ambient.direction = Vector2(0, -1)
		_ambient.spread = 30.0
		_ambient.gravity = Vector2(0, -25)
		_ambient.initial_velocity_min = 20.0
		_ambient.initial_velocity_max = 50.0
		_ambient.scale_amount_min = 1.0
		_ambient.scale_amount_max = 2.5
		_ambient.color = Color(1.0, 0.7, 0.3, 0.9)
	add_child(_ambient)


func set_checkpoint(pos: Vector2) -> void:
	GameManager.checkpoint = pos
	GameManager.checkpoint_set = true


func return_to_checkpoint() -> void:
	player.respawn_at(GameManager.checkpoint if GameManager.checkpoint_set else _spawn)


func respawn_position() -> Vector2:
	return GameManager.checkpoint if GameManager.checkpoint_set else _spawn


func complete_level() -> void:
	if _finished:
		return
	_finished = true
	player.input_locked = true
	player.velocity.x = 0.0
	var stars: int = int(player.hearts) if boss else GameManager.run_shards.size()
	GameManager.complete_level(stars, GameManager.run_fireflies)
	await get_tree().create_timer(COMPLETE_DELAY).timeout
	SceneChanger.change_scene(RESULTS_SCENE)


func _on_boss_defeated() -> void:
	if int(info.world) == 5:
		_sunrise()
		await get_tree().create_timer(3.0).timeout
	complete_level()


func _sunrise() -> void:
	var layer := CanvasLayer.new()
	layer.name = "Sunrise"
	layer.layer = 5
	add_child(layer)
	var wash := TextureRect.new()
	wash.texture = _gradient_texture([Color(1.0, 0.7, 0.35), Color(1.0, 0.95, 0.72)], false)
	wash.set_anchors_preset(Control.PRESET_FULL_RECT)
	wash.stretch_mode = TextureRect.STRETCH_SCALE
	wash.material = _additive_material()
	wash.modulate = Color(1, 1, 1, 0)
	layer.add_child(wash)
	var sun := Sprite2D.new()
	sun.texture = _gradient_texture([Color(1.0, 0.97, 0.8), Color(1.0, 0.6, 0.3, 0.0)], true)
	sun.scale = Vector2(6, 6)
	sun.position = Vector2(320, 440)
	sun.material = _additive_material()
	layer.add_child(sun)
	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(wash, "modulate:a", 0.42, 3.0)
	tween.tween_property(sun, "position:y", 140.0, 3.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tween.tween_property(get_node("Shade"), "color", Color.WHITE, 3.0)
	tween.tween_property(get_node("SkyLayer/SkyRect"), "modulate", Color(1.0, 0.93, 0.88), 3.0)
	AudioManager.play_sfx("beacon")


func _gradient_texture(colors: Array, radial: bool) -> GradientTexture2D:
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 1.0])
	gradient.colors = PackedColorArray(colors)
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.width = 64
	texture.height = 64
	if radial:
		texture.fill = GradientTexture2D.FILL_RADIAL
		texture.fill_from = Vector2(0.5, 0.5)
		texture.fill_to = Vector2(0.5, 0.0)
	return texture


func _additive_material() -> CanvasItemMaterial:
	var material := CanvasItemMaterial.new()
	material.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	return material


func _on_player_defeated() -> void:
	SceneChanger.reload_scene()


func _on_restart_requested() -> void:
	GameManager.restart_level()


func _on_menu_requested() -> void:
	GameManager.selected_world = int(info.world)
	SceneChanger.change_scene(LEVEL_SELECT_SCENE)


func show_hint(key: String) -> void:
	if _hints_shown.has(key) or not is_instance_valid(_hint_banner):
		return
	_hints_shown[key] = true
	_hint_banner.show_hint(key, int(info.world))
