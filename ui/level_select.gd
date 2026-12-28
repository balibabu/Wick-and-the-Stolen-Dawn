extends Control

const MAP_BG := "res://assets/ui_sprites/world_map.png"
const WORLD_MAP := "res://ui/world_map.tscn"
const STARS_PER_WORLD := 24

@onready var _lamps: HBoxContainer = $Lamps
@onready var _heading: Label = $Heading
@onready var _total: Label = $Total/Count

var _world := 1


func _ready() -> void:
	theme = UIKit.theme()
	$BackgroundImage.texture = UIKit.load_texture(MAP_BG)
	$Total/Icon.texture = SpriteLib.hud_icon("shard")
	_world = clampi(GameManager.selected_world, 1, LevelData.WORLD_NAMES.size())
	_heading.text = "World %d — %s" % [_world, LevelData.WORLD_NAMES[_world - 1]]
	_total.text = "%d / %d" % [GameManager.world_stars(_world), STARS_PER_WORLD]
	$Back.pressed.connect(_on_back)
	UIKit.attach_click_sfx(self)
	_build_lamps()
	AudioManager.play_music("w%d" % _world)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		_on_back()


func _build_lamps() -> void:
	var first: LevelButton = null
	for info in LevelData.world_levels(_world):
		var unlocked := GameManager.is_unlocked(info.id)
		var stars := int(GameManager.best_stars.get(info.id, 0))
		var completed := GameManager.best_stars.has(info.id)
		var lamp := LevelButton.new()
		lamp.setup(info, unlocked, stars, completed)
		lamp.pressed.connect(_on_level.bind(lamp))
		_lamps.add_child(lamp)
		if unlocked:
			first = lamp
	if first:
		first.grab_focus()
	else:
		$Back.grab_focus()


func _on_level(lamp: LevelButton) -> void:
	GameManager.start_level(lamp.level_id)


func _on_back() -> void:
	SceneChanger.change_scene(WORLD_MAP)
