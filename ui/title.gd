extends Control

const WORLD_MAP := "res://ui/world_map.tscn"
const TITLE_BG := "res://assets/ui_sprites/title_bg.png"
const STAR_TOTAL := 120

@onready var _settings: Control = $SettingsPopup
@onready var _music: CheckButton = $SettingsPopup/Center/Panel/VBox/MusicRow/Music
@onready var _sound: CheckButton = $SettingsPopup/Center/Panel/VBox/SoundRow/Sound
@onready var _music_volume: HSlider = $SettingsPopup/Center/Panel/VBox/MusicVolume
@onready var _sound_volume: HSlider = $SettingsPopup/Center/Panel/VBox/SoundVolume
@onready var _close: Button = $SettingsPopup/Center/Panel/VBox/Close
@onready var _play: Button = $Menu/Play
@onready var _wick: AnimatedSprite2D = $WickSlot/Wick
@onready var _guide: Control = $GuidePanel

var _starting := false


func _ready() -> void:
	theme = UIKit.theme()
	$BackgroundImage.texture = UIKit.load_texture(TITLE_BG)
	_wick.sprite_frames = SpriteLib.frames("wick")
	_wick.play("idle")
	if UIKit.is_mobile() or OS.has_feature("web"):
		$Menu/Quit.hide()
	$Totals/Stars/Icon.texture = SpriteLib.hud_icon("shard")
	$Totals/Fireflies/Icon.texture = SpriteLib.hud_icon("firefly")
	_refresh_totals()
	_play.pressed.connect(_on_play)
	$Menu/Guide.pressed.connect(_on_guide)
	_guide.closed.connect(_close_guide)
	$Menu/Settings.pressed.connect(_on_settings)
	$Menu/Quit.pressed.connect(get_tree().quit)
	_close.pressed.connect(_close_settings)
	_music.toggled.connect(_on_music_toggled)
	_music_volume.value_changed.connect(_on_music_volume)
	_sound_volume.value_changed.connect(_on_sound_volume)
	_sound.toggled.connect(_on_sound_toggled)
	GameManager.settings_changed.connect(_refresh_settings)
	UIKit.attach_click_sfx(self)
	_refresh_settings()
	_play.grab_focus()
	AudioManager.play_music("title")


func _unhandled_input(event: InputEvent) -> void:
	if _guide.visible:
		if event.is_action_pressed("ui_cancel"):
			_guide.close_guide()
		return
	if _settings.visible:
		if event.is_action_pressed("ui_cancel"):
			_close_settings()
		return
	if event.is_action_pressed("ui_accept"):
		_on_play()
	elif event.is_action_pressed("ui_cancel"):
		_on_settings()


func _refresh_totals() -> void:
	$Totals/Stars/Count.text = "%d / %d" % [GameManager.total_stars(), STAR_TOTAL]
	$Totals/Fireflies/Count.text = str(GameManager.total_fireflies())


func _refresh_settings() -> void:
	_music.set_pressed_no_signal(GameManager.music_on)
	_sound.set_pressed_no_signal(GameManager.sfx_on)
	_music_volume.set_value_no_signal(GameManager.music_volume)
	_sound_volume.set_value_no_signal(GameManager.sfx_volume)


func _on_music_toggled(on: bool) -> void:
	GameManager.set_music(on)


func _on_music_volume(value: float) -> void:
	GameManager.set_music_volume(value)


func _on_sound_volume(value: float) -> void:
	GameManager.set_sfx_volume(value)


func _on_sound_toggled(on: bool) -> void:
	GameManager.set_sfx(on)


func _on_play() -> void:
	if _starting:
		return
	_starting = true
	SceneChanger.change_scene(WORLD_MAP)


func _on_settings() -> void:
	_refresh_settings()
	_settings.visible = true
	_close.grab_focus()


func _on_guide() -> void:
	_guide.open()


func _close_guide() -> void:
	_play.grab_focus()


func _close_settings() -> void:
	_settings.visible = false
	_play.grab_focus()
