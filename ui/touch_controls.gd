extends CanvasLayer

const BUTTONS := {
	"Left": {"texture": "left", "action": "move_left", "passby": true},
	"Right": {"texture": "right", "action": "move_right", "passby": true},
	"Jump": {"texture": "jump", "action": "jump", "passby": false},
	"Flash": {"texture": "flash", "action": "flash", "passby": false},
	"Pause": {"texture": "pause", "action": "pause", "passby": false},
}
const SHAPE_RADIUS := 40.0

@export var force_visible := false


func _ready() -> void:
	if not force_visible and not UIKit.is_mobile():
		visible = false
		return
	var root: Control = get_node("Root")
	for slot_name in BUTTONS:
		var spec: Dictionary = BUTTONS[slot_name]
		get_node("Root/" + slot_name).add_child(_make_button(spec.texture, spec.action, spec.passby))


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
