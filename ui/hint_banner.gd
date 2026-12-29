extends CanvasLayer

const SHOW_TIME := 3.4
const FADE := 0.3
const ICON := 24
const TOP := 50.0

var _queue := []
var _panel: PanelContainer
var _icon: TextureRect
var _title: Label
var _text: Label
var _action: Control
var _busy := false


func _ready() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = UIKit.theme()
	add_child(root)
	var strip := HBoxContainer.new()
	strip.set_anchors_preset(Control.PRESET_TOP_WIDE)
	strip.offset_top = TOP
	strip.alignment = BoxContainer.ALIGNMENT_CENTER
	strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(strip)
	_panel = PanelContainer.new()
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.visible = false
	strip.add_child(_panel)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	_panel.add_child(row)
	_icon = UIKit.icon_rect(null, ICON)
	_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(_icon)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 0)
	row.add_child(column)
	_title = UIKit.label("", 11, UIKit.GOLD, 2, HORIZONTAL_ALIGNMENT_LEFT)
	_text = UIKit.label("", 10, UIKit.CREAM, 2, HORIZONTAL_ALIGNMENT_LEFT)
	column.add_child(_title)
	column.add_child(_text)
	_action = CenterContainer.new()
	_action.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(_action)


func show_hint(key: String, world: int) -> void:
	show_hints([key], world)


func show_hints(keys: Array, world: int) -> void:
	for key in keys:
		_queue.append(key)
	_next(world)


func _next(world: int) -> void:
	if _busy or _queue.is_empty():
		return
	_busy = true
	var hint: Dictionary = Mechanics.HINTS[_queue.pop_front()]
	_icon.texture = Mechanics.icon(hint.icon, world)
	_title.text = hint.title
	_text.text = hint.text
	for child in _action.get_children():
		child.queue_free()
	if hint.has("action"):
		_action.add_child(_action_chip(hint.action))
	_panel.modulate.a = 0.0
	_panel.visible = true
	var tween := create_tween()
	tween.tween_property(_panel, "modulate:a", 1.0, FADE)
	tween.tween_interval(SHOW_TIME)
	tween.tween_property(_panel, "modulate:a", 0.0, FADE)
	await tween.finished
	_panel.visible = false
	_busy = false
	_next(world)


func _action_chip(action: String) -> Control:
	if UIKit.is_mobile():
		return UIKit.icon_rect(SpriteLib.button_texture("jump" if action == "jump" else "flash"), 22)
	var cap := PanelContainer.new()
	cap.add_theme_stylebox_override("panel", UIKit.flat_style(UIKit.NAVY, UIKit.GOLD, 1, Vector2(5, 1)))
	cap.add_child(UIKit.label(_key_name(action), 9, UIKit.GOLD, 0))
	return cap


func _key_name(action: String) -> String:
	for event in InputMap.action_get_events(action):
		if event is InputEventKey:
			var code: int = event.physical_keycode if event.physical_keycode != 0 else event.keycode
			return OS.get_keycode_string(code).to_upper()
	return action
