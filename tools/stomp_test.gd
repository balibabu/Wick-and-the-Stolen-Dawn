extends Node


func _ready() -> void:
	var runner := preload("res://tools/stomp_runner.gd").new()
	runner.name = "StompRunner"
	get_tree().root.add_child.call_deferred(runner)
