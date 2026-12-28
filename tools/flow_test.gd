extends Node

const SHOT_DIR := "/tmp/wick_shots"


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(SHOT_DIR)
	var runner := preload("res://tools/flow_runner.gd").new()
	runner.name = "FlowRunner"
	get_tree().root.add_child.call_deferred(runner)
