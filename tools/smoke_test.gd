extends Node


func _ready() -> void:
	var failures := 0
	for key in SpriteLib.SHEETS:
		var frames := SpriteLib.frames(key)
		var names := frames.get_animation_names()
		if names.is_empty():
			failures += 1
			print("ERROR frames for ", key)
	print("sheets ok: ", SpriteLib.SHEETS.size())
	for info in LevelData.all():
		var level: Node2D = load("res://core/level_template.tscn").instantiate()
		var result: Dictionary = LevelBuilder.build(level, info)
		var entities := level.get_node("World/Entities")
		var ground: TileMapLayer = level.get_node("World/Ground")
		var kinds := {}
		for cell in ground.get_used_cells():
			var data := ground.get_cell_tile_data(cell)
			if data == null:
				continue
			var kind: int = data.get_custom_data("kind")
			kinds[kind] = int(kinds.get(kind, 0)) + 1
		print("%s %-20s %dx%d spawn=%s entities=%d tiles=%s" % [info.id, info.name, result.width / 32, result.height / 32, result.spawn, entities.get_child_count(), kinds])
		if result.spawn == Vector2(96, 0):
			failures += 1
			print("  ERROR no spawn point")
		if not info.boss and result.beacon == null and ResourceLoader.exists("res://objects/beacon.tscn"):
			failures += 1
			print("  ERROR no beacon")
		if not info.boss:
			var shards := 0
			for row in info.rows:
				shards += String(row).count("*")
			if shards != 3:
				failures += 1
				print("  ERROR shards=", shards)
		level.free()
	print("FAILURES: ", failures)
	get_tree().quit(1 if failures > 0 else 0)
