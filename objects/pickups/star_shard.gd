extends "res://objects/pickups/pickup.gd"

const SPARKLE_SCALE := 0.4

@export var shard_index := -1


func _ready() -> void:
	if shard_index < 0:
		shard_index = _auto_index()
	if GameManager.run_shards.has(shard_index):
		set_process(false)
		queue_free()
		return
	super()


func _auto_index() -> int:
	var parent := get_parent()
	if parent == null:
		return 0
	var index := 0
	for sibling in parent.get_children():
		if sibling == self:
			break
		if sibling.scene_file_path == scene_file_path:
			index += 1
	return index


func _anim() -> String:
	return "star"


func _sfx() -> String:
	return "shard"


func _glow_color() -> Color:
	return Color(1.0, 0.85, 0.45)


func _collect(player: Node) -> void:
	player.collect_shard(shard_index)
	var sparkle := SpriteLib.spawn_effect("flash_burst", get_parent(), global_position)
	sparkle.scale = Vector2.ONE * SPARKLE_SCALE
