extends Node

const SHOT_DIR := "/tmp/wick_shots"
const GALLERY := ["1-1", "1-4", "1-8", "2-1", "2-8", "3-1", "4-1", "4-8", "5-1", "5-8"]


func _ready() -> void:
	await _run()
	get_tree().quit()


func _run() -> void:
	GameManager.unlocked_count = 40
	GameManager.best_stars = {"1-1": 3, "1-2": 2, "1-3": 1}
	GameManager.best_fireflies = {"1-1": 7}
	if OS.get_environment("FLOW_BOSS_ONLY") == "1":
		for id in ["1-8", "5-8"]:
			await _fight_boss(id)
		await _finish_level("1-1")
		print("FLOW DONE")
		return
	if OS.get_environment("FLOW_GALLERY") == "1":
		for info in LevelData.all():
			GameManager.start_level(info.id)
			await _wait(1.3)
			await _shot("10_" + info.id)
		print("FLOW DONE")
		return
	if OS.get_environment("FLOW_MOBILE") == "1":
		DisplayServer.window_set_size(Vector2i(1920, 864))
		await _wait(0.5)
		for id in ["1-1", "2-1", "2-7", "4-1"]:
			GameManager.start_level(id)
			await _wait(1.5)
			await _shot("60_mobile_start_" + id)
			var level := get_tree().current_scene
			var player: Node2D = level.get("player")
			var cam: Camera2D = level.get("camera")
			print(id, " view=", get_viewport().get_visible_rect().size, " player=", player.global_position, " cam=", cam.get_screen_center_position())
		print("FLOW DONE")
		return
	SceneChanger.change_scene("res://ui/title.tscn")
	await _wait(1.2)
	await _shot("01_title")
	_press("Menu/Guide")
	await _wait(0.5)
	await _shot("01b_guide")
	var guide: Control = get_tree().current_scene.get_node_or_null("GuidePanel")
	if guide:
		guide.close_guide()
	await _wait(0.2)
	_press("Menu/Settings")
	await _wait(0.4)
	await _shot("01c_settings")
	var settings: Control = get_tree().current_scene.get_node_or_null("SettingsPopup")
	if settings:
		settings.get_node("Center/Panel/VBox/MusicVolume").value = 0.4
		settings.get_node("Center/Panel/VBox/SoundVolume").value = 0.4
	await _wait(0.3)
	print("music bus: ", AudioServer.get_bus_volume_db(AudioServer.get_bus_index("Music")), " sfx bus: ", AudioServer.get_bus_volume_db(AudioServer.get_bus_index("SFX")))
	settings.get_node("Center/Panel/VBox/MusicVolume").value = 0.8
	settings.get_node("Center/Panel/VBox/SoundVolume").value = 0.9
	var title := get_tree().current_scene
	title.get_node("SettingsPopup/Center/Panel/VBox/Close").pressed.emit()
	await _wait(0.3)
	_press("Menu/Play")
	await _wait(1.2)
	print("after play: ", get_tree().current_scene.scene_file_path)
	await _shot("02_world_map")
	var islands := get_tree().current_scene.get_node_or_null("Islands")
	if islands:
		for child in islands.get_children():
			if child is Button:
				child.pressed.emit()
				break
	await _wait(1.2)
	print("after island: ", get_tree().current_scene.scene_file_path)
	await _shot("03_level_select")
	var lamps: Array = get_tree().current_scene.find_children("*", "LevelButton", true, false)
	print("lamps: ", lamps.size())
	if lamps.size() >= 4:
		lamps[3].pressed.emit()
	else:
		SceneChanger.change_scene("res://levels/1-4.tscn")
	await _wait(1.5)
	print("level: ", get_tree().current_scene.scene_file_path)
	await _shot("04_level_1-4_start")
	var level := get_tree().current_scene
	var player: Node2D = level.get("player")
	var start_x: float = player.global_position.x if player else -1.0
	Input.action_press("move_right")
	for i in 8:
		if i % 3 == 1:
			Input.action_press("jump")
		else:
			Input.action_release("jump")
		if i == 4:
			Input.action_press("flash")
		else:
			Input.action_release("flash")
		await _wait(0.4)
		await _shot("05_play_%02d" % i)
	Input.action_release("move_right")
	Input.action_release("jump")
	if player:
		print("player moved: ", start_x, " -> ", player.global_position.x, " hearts=", player.hearts, " light=", player.light)
	var pause_menu: Node = level.get("pause_menu")
	if pause_menu:
		pause_menu.open()
		await _wait(0.3)
		await _shot("06_pause")
		pause_menu.close()
	var touch: CanvasLayer = load("res://ui/touch_controls.tscn").instantiate()
	touch.force_visible = true
	level.add_child(touch)
	await _wait(0.3)
	await _shot("07_touch_controls")
	touch.queue_free()
	for id in GALLERY:
		GameManager.start_level(id)
		await _wait(1.4)
		await _shot("10_" + id)
		print("loaded ", id, " scene=", get_tree().current_scene.scene_file_path)
	for id in ["1-8", "5-8"]:
		await _fight_boss(id)
	GameManager.last_result = {"level_id": "1-4", "stars": 2, "fireflies": 5, "next_id": "1-5", "world": 1}
	SceneChanger.change_scene("res://ui/results.tscn")
	await _wait(1.6)
	await _shot("20_results")
	print("FLOW DONE")


func _fight_boss(id: String) -> void:
	GameManager.start_level(id)
	await _wait(1.5)
	var level := get_tree().current_scene
	var boss: Node = level.get("boss")
	var player: Node2D = level.get("player")
	if boss == null or player == null:
		print("BOSS MISSING in ", id)
		return
	var states: Dictionary = load("res://actors/enemies/umbra_boss.gd").State
	await _shot("30_" + id + "_hover")
	for hit in 5:
		if not is_instance_valid(boss) or not is_instance_valid(player) or boss.state == states.DYING:
			break
		boss._enter_stunned()
		await _wait(0.5)
		if not is_instance_valid(player) or not is_instance_valid(boss):
			break
		player.global_position = boss.global_position + Vector2(0, -34)
		player.velocity = Vector2(0, 120)
		boss.player_touched(player)
		await _wait(1.8)
	await _wait(0.5)
	await _shot("31_" + id + "_after")
	if id == "5-8":
		for step in 7:
			await _wait(1.0)
			await _shot("32_sunrise_%d" % step)
	await _wait(1.0)
	print("after boss ", id, ": scene=", get_tree().current_scene.scene_file_path, " result=", GameManager.last_result)


func _finish_level(id: String) -> void:
	GameManager.start_level(id)
	await _wait(1.5)
	var level := get_tree().current_scene
	var player: Node2D = level.get("player")
	var beacon: Node2D = level.get_node_or_null("World/Entities/Beacon")
	if beacon == null:
		for child in level.get_node("World/Entities").get_children():
			if child.scene_file_path.ends_with("beacon.tscn"):
				beacon = child
	if player == null or beacon == null:
		print("BEACON MISSING in ", id)
		return
	player.global_position = beacon.global_position + Vector2(-48, -8)
	Input.action_press("move_right")
	await _wait(1.2)
	Input.action_release("move_right")
	await _shot("50_beacon")
	await _wait(2.5)
	print("after beacon ", id, ": scene=", get_tree().current_scene.scene_file_path, " result=", GameManager.last_result)


func _press(path: String) -> void:
	var node: Node = get_tree().current_scene.get_node_or_null(path)
	if node is BaseButton:
		node.pressed.emit()
	else:
		print("button not found: ", path, " in ", get_tree().current_scene.scene_file_path)


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds, true, false, true).timeout


func _shot(shot_name: String) -> void:
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	image.save_png(SHOT_DIR + "/" + shot_name + ".png")
