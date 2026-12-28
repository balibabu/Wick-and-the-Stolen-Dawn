extends Area2D

@export var size := Vector2(32, 32)


func _ready() -> void:
	collision_layer = 16
	collision_mask = 0
	monitorable = true
	var rect := RectangleShape2D.new()
	rect.size = size
	$Shape.shape = rect
