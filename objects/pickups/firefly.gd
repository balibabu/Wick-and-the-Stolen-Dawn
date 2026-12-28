extends "res://objects/pickups/pickup.gd"

const LIGHT_GAIN := 10.0


func _anim() -> String:
	return "firefly"


func _sfx() -> String:
	return "firefly"


func _glow_color() -> Color:
	return Color(1.0, 0.92, 0.5)


func _collect(player: Node) -> void:
	player.collect_firefly()
	player.add_light(LIGHT_GAIN)
