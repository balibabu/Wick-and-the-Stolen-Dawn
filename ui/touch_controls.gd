extends CanvasLayer

const BUTTONS := {
	"Left": {"texture": "left", "action": "move_left", "passby": true},
	"Right": {"texture": "right", "action": "move_right", "passby": true},
	"Jump": {"texture": "jump", "action": "jump", "passby": false},
	"Flash": {"texture": "flash", "action": "flash", "passby": false},
	"Pause": {"texture": "pause", "action": "pause", "passby": false},
}
const SHAPE_RADIUS := 40.0
const PAD_SIZE := 400.0
const PAD_ALPHA := 0.45
const PAD_SIDE := 96.0
const PAD_BOTTOM := 64.0

@export var force_visible := false


func _ready() -> void:
	if not force_visible and not UIKit.is_mobile():
		visible = false
		return
	var root: Control = get_node("Root")
	for left in [true, false]:
		var pad := _make_pad(left)
		root.add_child(pad)
		root.move_child(pad, 0)
	for slot_name in BUTTONS:
		var spec: Dictionary = BUTTONS[slot_name]
		get_node("Root/" + slot_name).add_child(_make_button(spec.texture, spec.action, spec.passby))


func _make_pad(left: bool) -> TextureRect:
	var pad := TextureRect.new()
	pad.name = "PadLeft" if left else "PadRight"
	pad.texture = _pad_texture()
	pad.stretch_mode = TextureRect.STRETCH_SCALE
	pad.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pad.set_anchors_preset(Control.PRESET_BOTTOM_LEFT if left else Control.PRESET_BOTTOM_RIGHT)
	var side := PAD_SIDE if left else -PAD_SIDE
	pad.offset_left = side - PAD_SIZE / 2.0
	pad.offset_right = side + PAD_SIZE / 2.0
	pad.offset_top = -PAD_BOTTOM - PAD_SIZE / 2.0
	pad.offset_bottom = -PAD_BOTTOM + PAD_SIZE / 2.0
	return pad


func _pad_texture() -> GradientTexture2D:
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
	gradient.colors = PackedColorArray([Color(0, 0, 0, PAD_ALPHA), Color(0, 0, 0, PAD_ALPHA * 0.75), Color(0, 0, 0, 0)])
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(0.5, 0.0)
	texture.width = 128
	texture.height = 128
	return texture


func _make_button(texture: String, action: String, passby: bool) -> TouchScreenButton:
	var button := TouchScreenButton.new()
	button.name = texture.capitalize()
	button.texture_normal = SpriteLib.button_texture(texture)
	button.texture_pressed = SpriteLib.button_texture(texture, true)
	button.action = action
	button.passby_press = passby
	button.shape = CircleShape2D.new()
	button.shape.radius = SHAPE_RADIUS
	button.shape_visible = false
	button.position = Vector2.ZERO
	if action == "pause":
		button.pressed.connect(UIKit.click)
	return button
