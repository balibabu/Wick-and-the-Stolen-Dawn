class_name LevelData
extends RefCounted

const WORLD_FILES := [
	"res://core/levels/w1.gd",
	"res://core/levels/w2.gd",
	"res://core/levels/w3.gd",
	"res://core/levels/w4.gd",
	"res://core/levels/w5.gd",
]
const WORLD_NAMES := ["Mosswood", "Glimmer Caves", "Frostpeak", "Ember Forge", "Umbra Citadel"]
const LEVELS_PER_WORLD := 8

static var _levels := []
static var _by_id := {}


static func all() -> Array:
	if _levels.is_empty():
		for i in WORLD_FILES.size():
			var script: GDScript = load(WORLD_FILES[i])
			for entry in script.new().levels():
				var info: Dictionary = entry.duplicate()
				info["world"] = i + 1
				info["index"] = _levels.size() % LEVELS_PER_WORLD + 1
				info["boss"] = bool(info.get("boss", String(info.id).ends_with("-8")))
				info["dark"] = bool(info.get("dark", false))
				info["skin"] = int(info.get("skin", mini(i, 3)))
				info["music"] = info.get("music", "boss" if info.boss else "w%d" % (i + 1))
				_levels.append(info)
				_by_id[info.id] = info
	return _levels


static func get_level(id: String) -> Dictionary:
	all()
	return _by_id.get(id, {})


static func has_level(id: String) -> bool:
	all()
	return _by_id.has(id)


static func index_of(id: String) -> int:
	all()
	for i in _levels.size():
		if _levels[i].id == id:
			return i
	return -1


static func id_at(index: int) -> String:
	all()
	if index < 0 or index >= _levels.size():
		return ""
	return _levels[index].id


static func world_levels(world: int) -> Array:
	var result := []
	for info in all():
		if info.world == world:
			result.append(info)
	return result


static func total() -> int:
	return all().size()
