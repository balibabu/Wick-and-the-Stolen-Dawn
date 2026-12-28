extends Control

signal closed

const SPRITE := 48
const SMALL := 32
const CARD_W := 104.0
const CARD_H := 78.0
const CAPTIONS := [
	"Move",
	"Jump, hold for higher",
	"Flash stuns foes, lights braziers",
	"Stomp creatures from above",
	"Flash uses light, it refills",
	"Touch lamps to save your spot",
	"3 shards = 3 stars, keys open gates",
	"Spikes, water and pits hurt",
]
const KEYS := {0: ["move_left", "move_right"], 1: ["jump"], 2: ["flash"]}

static var _arrow: Texture2D

var _close: Button


func _ready() -> void:
	theme = UIKit.theme()
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.6)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var panel := PanelContainer.new()
	center.add_child(panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)
	panel.add_child(column)
	column.add_child(UIKit.heading("How to Play", 20))
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 4)
	column.add_child(grid)
	for index in CAPTIONS.size():
		grid.add_child(_card(index))
	_close = UIKit.button("Close", Vector2(0, 32))
	column.add_child(_close)
	_close.pressed.connect(close_guide)
	_close.grab_focus()


func open() -> void:
	visible = true
	_close.grab_focus()


func close_guide() -> void:
	visible = false
	closed.emit()


func _card(index: int) -> Control:
	var card := VBoxContainer.new()
	card.add_theme_constant_override("separation", 2)
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(_visual(index))
	var caption := UIKit.label(CAPTIONS[index], 9)
	caption.custom_minimum_size = Vector2(CARD_W, 0)
	caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	card.add_child(caption)
	return card


func _visual(index: int) -> Control:
	var area := Control.new()
	area.custom_minimum_size = Vector2(CARD_W, CARD_H)
	area.mouse_filter = Control.MOUSE_FILTER_IGNORE
	match index:
		3:
			_place(area, _sprite("wick", "fall", 0, SMALL), Vector2(30, 0))
			_place(area, UIKit.icon_rect(_down_arrow(), 16), Vector2(70, 20))
			_place(area, _sprite("gloomling", "walk", 0, SMALL), Vector2(30, 42))
		4:
			_place(area, _sprite("wick", "idle", 0, SMALL), Vector2(4, 10))
			_place(area, _light_bar(), Vector2(36, 24))
		5:
			_row(area, [_sprite("checkpoint", "lit", 0, SPRITE)])
		6:
			_row(area, [_hud("shard"), _hud("shard"), _hud("shard"), _item(12), _hud("firefly")])
		7:
			_row(area, [_sprite("spikes", "bramble", 0, SMALL), _tile(TileSetFactory.Kind.WATER), _hud("heart_full"), _hud("heart_empty"), _hud("heart_empty")])
		_:
			var items := []
			for action in KEYS[index]:
				items.append(_key(action))
			if index == 1:
				items.append(_sprite("wick", "jump", 1, SPRITE))
			elif index == 2:
				items.append(_sprite("wick", "flash", 1, SPRITE))
			_row(area, items)
	return area


func _row(area: Control, items: Array) -> void:
	var row := HBoxContainer.new()
	row.set_anchors_preset(Control.PRESET_FULL_RECT)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 4)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	area.add_child(row)
	for item in items:
		item.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(item)


func _place(area: Control, item: Control, pos: Vector2) -> void:
	item.position = pos
	area.add_child(item)


func _sprite(key: String, anim: String, frame: int, px: int) -> TextureRect:
	var texture: Texture2D = SpriteLib.frames(key).get_frame_texture(anim, frame)
	return UIKit.icon_rect(texture, px)


func _hud(icon: String) -> TextureRect:
	return UIKit.icon_rect(SpriteLib.hud_icon(icon), 24)


func _item(frame: int) -> TextureRect:
	return UIKit.icon_rect(SpriteLib.atlas("items", frame), 24)


func _tile(kind: TileSetFactory.Kind) -> TextureRect:
	return UIKit.icon_rect(TileSetFactory.tile_texture(1, TileSetFactory.KIND_CELLS[kind]), SMALL)


func _key(action: String) -> Control:
	if UIKit.is_mobile():
		return UIKit.icon_rect(SpriteLib.button_texture(_button_texture(action)), 40)
	var cap := PanelContainer.new()
	cap.add_theme_stylebox_override("panel", UIKit.flat_style(UIKit.NAVY, UIKit.GOLD, 1, Vector2(7, 2)))
	cap.add_child(UIKit.label(_key_name(action), 10, UIKit.GOLD, 0))
	return cap


func _button_texture(action: String) -> String:
	match action:
		"move_left":
			return "left"
		"move_right":
			return "right"
		_:
			return action


func _key_name(action: String) -> String:
	for event in InputMap.action_get_events(action):
		if event is InputEventKey:
			var code: int = event.physical_keycode if event.physical_keycode != 0 else event.keycode
			return OS.get_keycode_string(code).to_upper()
	return action


func _light_bar() -> Control:
	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override("panel", UIKit.flat_style(UIKit.INK, UIKit.CREAM, 1, Vector2(2, 2)))
	var fill := ColorRect.new()
	fill.color = UIKit.ORANGE
	fill.custom_minimum_size = Vector2(44, 8)
	frame.add_child(fill)
	return frame


func _down_arrow() -> Texture2D:
	if _arrow:
		return _arrow
	var image := Image.create(16, 16, false, Image.FORMAT_RGBA8)
	for y in 16:
		for x in 16:
			var head: bool = y >= 8 and absf(x - 7.5) <= 13.0 - y
			var stem: bool = x >= 6 and x <= 9 and y >= 2 and y < 8
			if head or stem:
				image.set_pixel(x, y, UIKit.GOLD)
	_arrow = ImageTexture.create_from_image(image)
	return _arrow
