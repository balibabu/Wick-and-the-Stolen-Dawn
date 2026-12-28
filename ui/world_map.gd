extends Control

const MAP_BG := "res://assets/ui_sprites/world_map.png"
const LEVEL_SELECT := "res://ui/level_select.tscn"
const TITLE := "res://ui/title.tscn"
const ISLAND_X := [90, 210, 330, 450, 560]
const ISLAND_Y := 185
const ISLAND_SIZE := Vector2(118, 68)
const STARS_PER_WORLD := 24

@onready var _islands: Control = $Islands


func _ready() -> void:
	theme = UIKit.theme()
	$BackgroundImage.texture = UIKit.load_texture(MAP_BG)
	$Back.pressed.connect(_on_back)
	UIKit.attach_click_sfx(self)
	_build_islands()
	AudioManager.play_music("title")


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		_on_back()


func _build_islands() -> void:
	var first: Button = null
	for world in range(1, 6):
		var unlocked := GameManager.is_world_unlocked(world)
		var button := _make_island(world, unlocked)
		_islands.add_child(button)
		if unlocked and first == null:
			first = button
	if first:
		first.grab_focus()
	else:
		$Back.grab_focus()


func _make_island(world: int, unlocked: bool) -> Button:
	var button := UIKit.button("", ISLAND_SIZE)
	button.name = "World%d" % world
	button.position = Vector2(ISLAND_X[world - 1] - ISLAND_SIZE.x / 2.0, ISLAND_Y - ISLAND_SIZE.y / 2.0)
	button.disabled = not unlocked
	UIKit.set_locked(button, not unlocked)
	UIKit.apply_styles(
		button,
		UIKit.flat_style(Color(UIKit.NAVY, 0.45), UIKit.CREAM, 2, Vector2(6, 4)),
		UIKit.flat_style(Color(UIKit.NAVY, 0.65), UIKit.GOLD, 2, Vector2(6, 4)),
		UIKit.flat_style(Color(UIKit.GOLD, 0.55), UIKit.GOLD, 2, Vector2(6, 4)),
		UIKit.flat_style(Color(UIKit.INK, 0.6), UIKit.LOCKED, 2, Vector2(6, 4))
	)
	button.pressed.connect(_on_world.bind(world))
	var box := VBoxContainer.new()
	box.name = "Content"
	box.set_anchors_preset(Control.PRESET_FULL_RECT)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 1)
	var tint := UIKit.CREAM if unlocked else UIKit.GREY
	box.add_child(UIKit.label("WORLD %d" % world, 9, UIKit.GOLD if unlocked else UIKit.GREY, 2))
	box.add_child(UIKit.label(LevelData.WORLD_NAMES[world - 1], 12, tint, 3))
	var summary := "%d / %d" % [GameManager.world_stars(world), STARS_PER_WORLD] if unlocked else "Locked"
	var row := UIKit.count_row(SpriteLib.hud_icon("shard" if unlocked else "shard_empty"), summary, 16, 11)
	box.add_child(row)
	button.add_child(box)
	return button


func _on_world(world: int) -> void:
	GameManager.selected_world = world
	SceneChanger.change_scene(LEVEL_SELECT)


func _on_back() -> void:
	SceneChanger.change_scene(TITLE)
