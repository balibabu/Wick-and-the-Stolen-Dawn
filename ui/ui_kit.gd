class_name UIKit
extends RefCounted

const NAVY := Color("1B2A49")
const MOSS := Color("6A994E")
const GOLD := Color("E9C46A")
const CREAM := Color("FFF4E0")
const ORANGE := Color("F4A261")
const INK := Color("0F1830")
const LOCKED := Color(0.35, 0.35, 0.45)
const RED := Color(0.78, 0.24, 0.2)
const GREY := Color(0.72, 0.72, 0.78)
const PANEL_TEXTURE := "res://assets/ui_sprites/panel_button.png"
const PANEL_TEXTURE_PRESSED := "res://assets/ui_sprites/panel_button_pressed.png"
const KEY_ICON_FRAME := 12

static var _theme: Theme
static var _button_styles := {}
static var _check_icons := {}
static var _flat := true


static func autoload(node_name: String) -> Node:
	var loop := Engine.get_main_loop() as SceneTree
	if loop == null or loop.root == null:
		return null
	return loop.root.get_node_or_null(node_name)


static func click() -> void:
	var audio := autoload("AudioManager")
	if audio:
		audio.play_sfx("ui_click")


static func attach_click_sfx(root: Node) -> void:
	for node in root.find_children("*", "BaseButton", true, false):
		node.pressed.connect(click)
	if root is BaseButton:
		root.pressed.connect(click)


static func is_mobile() -> bool:
	return OS.has_feature("mobile") or DisplayServer.get_name() == "Android" or OS.get_environment("WICK_MOBILE") == "1"


static func load_texture(path: String) -> Texture2D:
	if not ResourceLoader.exists(path):
		return null
	var texture: Texture2D = load(path)
	return texture


static func level_name(id: String) -> String:
	var info := LevelData.get_level(id)
	return String(info.get("name", id))


static func flat_style(bg: Color, border: Color, width := 2, margin := Vector2(10, 4)) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = bg
	style.border_color = border
	style.set_border_width_all(width)
	style.content_margin_left = margin.x
	style.content_margin_right = margin.x
	style.content_margin_top = margin.y
	style.content_margin_bottom = margin.y
	return style


static func panel_style() -> StyleBoxFlat:
	return flat_style(Color(NAVY, 0.96), CREAM, 2, Vector2(14, 10))


static func button_styles() -> Dictionary:
	if not _button_styles.is_empty():
		return _button_styles
	var focus := flat_style(Color(0, 0, 0, 0), GOLD, 2)
	_flat = not ResourceLoader.exists(PANEL_TEXTURE)
	if _flat:
		_button_styles = {
			"normal": flat_style(NAVY, CREAM),
			"hover": flat_style(NAVY.lightened(0.12), GOLD),
			"pressed": flat_style(GOLD, GOLD),
			"disabled": flat_style(Color(INK, 0.7), LOCKED),
			"focus": focus,
		}
	else:
		_button_styles = {
			"normal": _patch_style(PANEL_TEXTURE, Color.WHITE),
			"hover": _patch_style(PANEL_TEXTURE, Color(1.2, 1.2, 1.1)),
			"pressed": _patch_style(PANEL_TEXTURE_PRESSED, Color.WHITE),
			"disabled": _patch_style(PANEL_TEXTURE, LOCKED),
			"focus": focus,
		}
	return _button_styles


static func _patch_style(path: String, tint: Color) -> StyleBoxTexture:
	var style := StyleBoxTexture.new()
	style.texture = load(path)
	style.texture_margin_left = 6
	style.texture_margin_right = 6
	style.texture_margin_top = 5
	style.texture_margin_bottom = 5
	style.content_margin_left = 12
	style.content_margin_right = 12
	style.content_margin_top = 5
	style.content_margin_bottom = 5
	style.modulate_color = tint
	return style


static func theme() -> Theme:
	if _theme:
		return _theme
	var t := Theme.new()
	var styles := button_styles()
	t.default_font_size = 12
	for state in styles:
		t.set_stylebox(state, "Button", styles[state])
	t.set_font_size("font_size", "Button", 14)
	t.set_constant("outline_size", "Button", 3)
	t.set_color("font_color", "Button", CREAM)
	t.set_color("font_hover_color", "Button", GOLD)
	t.set_color("font_focus_color", "Button", GOLD)
	t.set_color("font_pressed_color", "Button", NAVY if _flat else CREAM)
	t.set_color("font_disabled_color", "Button", GREY)
	t.set_color("font_outline_color", "Button", INK)
	t.set_font_size("font_size", "Label", 12)
	t.set_constant("outline_size", "Label", 3)
	t.set_color("font_color", "Label", CREAM)
	t.set_color("font_outline_color", "Label", INK)
	t.set_stylebox("panel", "Panel", panel_style())
	t.set_stylebox("panel", "PanelContainer", panel_style())
	for state in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		t.set_stylebox(state, "CheckButton", StyleBoxEmpty.new())
	t.set_font_size("font_size", "CheckButton", 13)
	t.set_constant("outline_size", "CheckButton", 3)
	t.set_color("font_color", "CheckButton", CREAM)
	t.set_color("font_hover_color", "CheckButton", GOLD)
	t.set_color("font_pressed_color", "CheckButton", GOLD)
	t.set_color("font_hover_pressed_color", "CheckButton", GOLD)
	t.set_color("font_focus_color", "CheckButton", GOLD)
	t.set_color("font_disabled_color", "CheckButton", GREY)
	t.set_color("font_outline_color", "CheckButton", INK)
	t.set_icon("checked", "CheckButton", check_icon(true))
	t.set_icon("unchecked", "CheckButton", check_icon(false))
	var groove := flat_style(INK, CREAM, 1, Vector2(2, 3))
	t.set_stylebox("slider", "HSlider", groove)
	t.set_stylebox("grabber_area", "HSlider", flat_style(GOLD, GOLD, 0, Vector2(0, 3)))
	t.set_stylebox("grabber_area_highlight", "HSlider", flat_style(ORANGE, ORANGE, 0, Vector2(0, 3)))
	for state in ["grabber", "grabber_highlight", "grabber_disabled"]:
		t.set_icon(state, "HSlider", grabber_icon(GREY if state == "grabber_disabled" else GOLD if state == "grabber" else CREAM))
	_theme = t
	return t


static func grabber_icon(color: Color) -> ImageTexture:
	var size := 10
	var image := Image.create(size, size, false, Image.FORMAT_RGBA8)
	for y in size:
		for x in size:
			var corner: bool = (x == 0 or x == size - 1) and (y == 0 or y == size - 1)
			var edge: bool = x == 0 or y == 0 or x == size - 1 or y == size - 1
			image.set_pixel(x, y, Color(0, 0, 0, 0) if corner else INK if edge else color)
	return ImageTexture.create_from_image(image)


static func check_icon(checked: bool) -> ImageTexture:
	if _check_icons.has(checked):
		return _check_icons[checked]
	var size := 12
	var image := Image.create(size, size, false, Image.FORMAT_RGBA8)
	image.fill(Color(0, 0, 0, 0))
	for y in size:
		for x in size:
			var edge: bool = x == 0 or y == 0 or x == size - 1 or y == size - 1
			image.set_pixel(x, y, CREAM if edge else NAVY)
	if checked:
		var mark := [Vector2i(2, 5), Vector2i(3, 6), Vector2i(4, 7), Vector2i(5, 8), Vector2i(6, 7), Vector2i(7, 6), Vector2i(8, 5), Vector2i(9, 4)]
		for point in mark:
			image.set_pixelv(point, GOLD)
			image.set_pixelv(point + Vector2i(0, -1), GOLD)
	var texture := ImageTexture.create_from_image(image)
	_check_icons[checked] = texture
	return texture


static func label_settings(size: int, color := CREAM, outline := 3) -> LabelSettings:
	var settings := LabelSettings.new()
	settings.font_size = size
	settings.font_color = color
	settings.outline_size = outline
	settings.outline_color = INK
	return settings


static func label(text: String, size := 12, color := CREAM, outline := 3, align := HORIZONTAL_ALIGNMENT_CENTER) -> Label:
	var node := Label.new()
	node.text = text
	node.label_settings = label_settings(size, color, outline)
	node.horizontal_alignment = align
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return node


static func heading(text: String, size := 20) -> Label:
	return label(text, size, GOLD, maxi(3, size / 5))


static func button(text: String, min_size := Vector2(140, 34)) -> Button:
	var node := Button.new()
	node.text = text
	node.custom_minimum_size = min_size
	return node


static func icon_rect(texture: Texture2D, px: int) -> TextureRect:
	var node := TextureRect.new()
	node.texture = texture
	node.custom_minimum_size = Vector2(px, px)
	node.stretch_mode = TextureRect.STRETCH_SCALE
	node.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return node


static func count_row(icon: Texture2D, text: String, px := 16, font := 11) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(icon_rect(icon, px))
	var count := label(text, font, CREAM, 3, HORIZONTAL_ALIGNMENT_LEFT)
	count.name = "Count"
	count.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(count)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return row


static func spacer(vertical: bool, px: int) -> Control:
	var node := Control.new()
	node.custom_minimum_size = Vector2(0, px) if vertical else Vector2(px, 0)
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return node


static func pixel_texture(px := 1, color := Color.WHITE) -> ImageTexture:
	var image := Image.create(px, px, false, Image.FORMAT_RGBA8)
	image.fill(color)
	return ImageTexture.create_from_image(image)


static func gradient_texture(top: Color, bottom: Color) -> GradientTexture2D:
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 1.0])
	gradient.colors = PackedColorArray([top, bottom])
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill_from = Vector2(0, 0)
	texture.fill_to = Vector2(0, 1)
	texture.width = 4
	texture.height = 360
	return texture


static func apply_styles(button: Button, normal: StyleBox, hover: StyleBox, pressed: StyleBox, disabled: StyleBox) -> void:
	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("pressed", pressed)
	button.add_theme_stylebox_override("hover_pressed", pressed)
	button.add_theme_stylebox_override("disabled", disabled)
	button.add_theme_stylebox_override("focus", flat_style(Color(0, 0, 0, 0), GOLD, 2, Vector2(6, 4)))


static func set_locked(node: CanvasItem, locked: bool) -> void:
	node.modulate = LOCKED if locked else Color.WHITE
