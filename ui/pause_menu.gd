extends CanvasLayer

signal restart_requested
signal menu_requested

@onready var _resume: Button = $Root/Center/Panel/VBox/Resume
@onready var _music: CheckButton = $Root/Center/Panel/VBox/MusicRow/Music
@onready var _sound: CheckButton = $Root/Center/Panel/VBox/SoundRow/Sound


func _ready() -> void:
	$Root.theme = UIKit.theme()
	visible = false
	_resume.pressed.connect(close)
	$Root/Center/Panel/VBox/Restart.pressed.connect(_on_restart)
	$Root/Center/Panel/VBox/LevelSelect.pressed.connect(_on_menu)
	_music.toggled.connect(_on_music_toggled)
	_sound.toggled.connect(_on_sound_toggled)
	GameManager.settings_changed.connect(_refresh_settings)
	UIKit.attach_click_sfx($Root)
	_refresh_settings()


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		close()


func open() -> void:
	if visible:
		return
	_refresh_settings()
	get_tree().paused = true
	visible = true
	_resume.grab_focus()


func close() -> void:
	get_tree().paused = false
	visible = false


func _refresh_settings() -> void:
	_music.set_pressed_no_signal(GameManager.music_on)
	_sound.set_pressed_no_signal(GameManager.sfx_on)


func _on_music_toggled(on: bool) -> void:
	GameManager.set_music(on)


func _on_sound_toggled(on: bool) -> void:
	GameManager.set_sfx(on)


func _on_restart() -> void:
	close()
	restart_requested.emit()


func _on_menu() -> void:
	close()
	menu_requested.emit()
