class_name LevelButton
extends Button

const SIZE := Vector2(64, 108)
const STARS := 3

var level_id := ""


func setup(info: Dictionary, unlocked: bool, stars: int, completed: bool) -> void:
	level_id = String(info.id)
	name = "Level_%s" % level_id
	tooltip_text = String(info.get("name", level_id))
	custom_minimum_size = SIZE
	disabled = not unlocked
	UIKit.set_locked(self, not unlocked)
	UIKit.apply_styles(
		self,
		UIKit.flat_style(Color(UIKit.NAVY, 0.82), UIKit.CREAM, 2, Vector2(4, 4)),
		UIKit.flat_style(Color(UIKit.NAVY, 0.94), UIKit.GOLD, 2, Vector2(4, 4)),
		UIKit.flat_style(Color(UIKit.GOLD, 0.9), UIKit.GOLD, 2, Vector2(4, 4)),
		UIKit.flat_style(Color(UIKit.INK, 0.72), UIKit.LOCKED, 2, Vector2(4, 4))
	)
	var box := VBoxContainer.new()
	box.name = "Content"
	box.set_anchors_preset(Control.PRESET_FULL_RECT)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 1)
	box.add_child(_make_lamp(completed))
	box.add_child(UIKit.label(str(info.get("index", 1)), 12, UIKit.GOLD if unlocked else UIKit.GREY, 3))
	box.add_child(_make_stars(stars, unlocked))
	add_child(box)


func _make_lamp(completed: bool) -> Control:
	var slot := Control.new()
	slot.custom_minimum_size = Vector2(64, 64)
	slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var lamp := AnimatedSprite2D.new()
	lamp.name = "Lamp"
	lamp.sprite_frames = SpriteLib.frames("checkpoint")
	lamp.animation = "lit" if completed else "unlit"
	lamp.scale = Vector2(2, 2)
	lamp.position = Vector2(32, 34)
	slot.add_child(lamp)
	if completed:
		lamp.play("lit")
	return slot


func _make_stars(stars: int, unlocked: bool) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.name = "Stars"
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 0)
	for i in STARS:
		var lit := unlocked and i < stars
		row.add_child(UIKit.icon_rect(SpriteLib.hud_icon("shard" if lit else "shard_empty"), 16))
	return row
