extends Node


func _ready() -> void:
	await _run()
	get_tree().quit()


func _run() -> void:
	GameManager.unlocked_count = 40
	for drop in [40.0, 90.0, 160.0, 300.0]:
		print("PROBE ", await _drop_test(drop))
	print("PROBE ", await _side_test())
	print("PROBE ", await _apex_test())


func _load() -> Dictionary:
	GameManager.start_level("1-3")
	await _wait(1.2)
	var level := get_tree().current_scene
	var enemy: Node2D = null
	for child in level.get_node("World/Entities").get_children():
		if child.scene_file_path.ends_with("gloomling.tscn"):
			enemy = child
	if enemy:
		enemy.speed = 0.0
	return {"player": level.get("player"), "enemy": enemy}


func _drop_test(height: float) -> String:
	var ctx := await _load()
	var player: CharacterBody2D = ctx.player
	var enemy: Node2D = ctx.enemy
	if enemy == null:
		return "no enemy"
	var hearts0: int = player.hearts
	player.global_position = enemy.global_position + Vector2(0, -height)
	player.velocity = Vector2(0, 500)
	for i in 60:
		await get_tree().physics_frame
		if not is_instance_valid(enemy):
			break
	return "drop from %3d px: stomped=%s hearts=%d->%d bounce vy=%.0f" % [int(height), str(not is_instance_valid(enemy)), hearts0, player.hearts, player.velocity.y]


func _side_test() -> String:
	var ctx := await _load()
	var player: CharacterBody2D = ctx.player
	var enemy: Node2D = ctx.enemy
	if enemy == null:
		return "no enemy"
	var hearts0: int = player.hearts
	player.global_position = enemy.global_position + Vector2(-44, 0)
	player.velocity = Vector2.ZERO
	Input.action_press("move_right")
	for i in 60:
		await get_tree().physics_frame
		if player.hearts < hearts0:
			break
	Input.action_release("move_right")
	return "side contact: hearts=%d->%d enemy_alive=%s" % [hearts0, player.hearts, str(is_instance_valid(enemy))]


func _apex_test() -> String:
	var ctx := await _load()
	var player: CharacterBody2D = ctx.player
	var enemy: Node2D = ctx.enemy
	if enemy == null:
		return "no enemy"
	var hearts0: int = player.hearts
	player.global_position = enemy.global_position + Vector2(0, -10)
	player.velocity = Vector2(0, -40)
	for i in 60:
		await get_tree().physics_frame
		if not is_instance_valid(enemy):
			break
	return "rising, feet 6 px above centre: stomped=%s hearts=%d->%d" % [str(not is_instance_valid(enemy)), hearts0, player.hearts]


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds, true, false, true).timeout
