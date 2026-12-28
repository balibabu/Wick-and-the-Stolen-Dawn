extends "res://objects/pickups/pickup.gd"


func _anim() -> String:
	return "key"


func _sfx() -> String:
	return "key"


func _glow_color() -> Color:
	return Color(1.0, 0.86, 0.5)


func _collect(player: Node) -> void:
	player.add_key()
