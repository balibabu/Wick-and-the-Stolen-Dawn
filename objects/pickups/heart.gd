extends "res://objects/pickups/pickup.gd"


func _anim() -> String:
	return "heart"


func _sfx() -> String:
	return "heart"


func _glow_color() -> Color:
	return Color(1.0, 0.62, 0.62)


func _collect(player: Node) -> void:
	player.heal()
