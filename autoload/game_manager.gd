extends Node

signal settings_changed

const SAVE_PATH := "user://wick_save.cfg"
const LEVEL_SCENE := "res://levels/%s.tscn"

var unlocked_count := 1
var best_stars := {}
var best_fireflies := {}
var music_on := true
var sfx_on := true
var music_volume := 0.8
var sfx_volume := 0.9

var current_level_id := "1-1"
var selected_world := 1
var last_result := {}
var run_shards := []
var run_fireflies := 0
var run_keys := 0
var checkpoint := Vector2.ZERO
var checkpoint_set := false


func _ready() -> void:
	load_game()


func level_info(id: String = "") -> Dictionary:
	if id.is_empty():
		id = current_level_id
	return LevelData.get_level(id)


func is_unlocked(id: String) -> bool:
	return LevelData.index_of(id) < unlocked_count


func is_world_unlocked(world: int) -> bool:
	return world == 1 or unlocked_count > (world - 1) * 8


func world_stars(world: int) -> int:
	var total := 0
	for info in LevelData.world_levels(world):
		total += int(best_stars.get(info.id, 0))
	return total


func world_fireflies(world: int) -> int:
	var total := 0
	for info in LevelData.world_levels(world):
		total += int(best_fireflies.get(info.id, 0))
	return total


func total_stars() -> int:
	var total := 0
	for info in LevelData.all():
		total += int(best_stars.get(info.id, 0))
	return total


func total_fireflies() -> int:
	var total := 0
	for info in LevelData.all():
		total += int(best_fireflies.get(info.id, 0))
	return total


func reset_run() -> void:
	run_shards.clear()
	run_fireflies = 0
	run_keys = 0
	checkpoint_set = false
	checkpoint = Vector2.ZERO


func start_level(id: String) -> void:
	current_level_id = id
	reset_run()
	SceneChanger.change_scene(LEVEL_SCENE % id)


func restart_level() -> void:
	reset_run()
	SceneChanger.change_scene(LEVEL_SCENE % current_level_id)


func next_level_id() -> String:
	var next := LevelData.index_of(current_level_id) + 1
	if next >= LevelData.total():
		return ""
	return LevelData.id_at(next)


func complete_level(stars: int, fireflies: int) -> void:
	var id := current_level_id
	var index := LevelData.index_of(id)
	unlocked_count = max(unlocked_count, min(index + 2, LevelData.total() + 1))
	best_stars[id] = max(int(best_stars.get(id, 0)), stars)
	best_fireflies[id] = max(int(best_fireflies.get(id, 0)), fireflies)
	last_result = {
		"level_id": id,
		"stars": stars,
		"fireflies": fireflies,
		"next_id": next_level_id(),
		"world": level_info(id).world,
	}
	save_game()


func set_music(on: bool) -> void:
	music_on = on
	AudioManager.refresh_settings()
	settings_changed.emit()
	save_game()


func set_sfx(on: bool) -> void:
	sfx_on = on
	AudioManager.refresh_settings()
	settings_changed.emit()
	save_game()


func set_music_volume(value: float) -> void:
	music_volume = clampf(value, 0.0, 1.0)
	AudioManager.refresh_settings()
	save_game()


func set_sfx_volume(value: float) -> void:
	sfx_volume = clampf(value, 0.0, 1.0)
	AudioManager.refresh_settings()
	save_game()


func save_game() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("progress", "unlocked", unlocked_count)
	cfg.set_value("progress", "stars", best_stars)
	cfg.set_value("progress", "fireflies", best_fireflies)
	cfg.set_value("settings", "music", music_on)
	cfg.set_value("settings", "sound", sfx_on)
	cfg.set_value("settings", "music_volume", music_volume)
	cfg.set_value("settings", "sound_volume", sfx_volume)
	cfg.save(SAVE_PATH)


func load_game() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) != OK:
		return
	unlocked_count = int(cfg.get_value("progress", "unlocked", 1))
	best_stars = cfg.get_value("progress", "stars", {})
	best_fireflies = cfg.get_value("progress", "fireflies", {})
	music_on = bool(cfg.get_value("settings", "music", true))
	sfx_on = bool(cfg.get_value("settings", "sound", true))
	music_volume = clampf(float(cfg.get_value("settings", "music_volume", 0.8)), 0.0, 1.0)
	sfx_volume = clampf(float(cfg.get_value("settings", "sound_volume", 0.9)), 0.0, 1.0)
