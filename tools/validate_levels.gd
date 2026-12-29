extends SceneTree

const Audit := preload("res://tools/level_audit.gd")
const SOLID := "#I<>"
const STANDABLE := "#=I<>MVxomnEGD"

var errors := 0
var warnings := 0


func _init() -> void:
	for info in LevelData.all():
		_validate(info)
	print("TOTAL errors=%d warnings=%d" % [errors, warnings])
	quit(1 if errors > 0 else 0)


func _validate(info: Dictionary) -> void:
	var tag := "%s %s" % [info.id, info.name]
	var rows: Array = LevelBuilder.normalize_rows(info.rows)
	var h := rows.size()
	var w := String(rows[0]).length()
	var counts := {}
	for y in h:
		for x in w:
			var ch := String(rows[y])[x]
			counts[ch] = int(counts.get(ch, 0)) + 1
	if info.boss:
		_check(counts.get("U", 0) == 1, tag, "boss arena needs exactly one U")
		_check(counts.get("B", 0) == 0, tag, "boss arena must not have a beacon B")
		if w < 16 or w > 30 or h < 9 or h > 14:
			_warn(tag, "boss arena is %dx%d, expected about 20x11" % [w, h])
	else:
		_check(counts.get("P", 0) == 1, tag, "needs exactly one P (has %d)" % counts.get("P", 0))
		_check(counts.get("B", 0) == 1, tag, "needs exactly one B (has %d)" % counts.get("B", 0))
		_check(counts.get("*", 0) == 3, tag, "needs exactly 3 star shards (has %d)" % counts.get("*", 0))
		if w < 40 or w > 170:
			_check(false, tag, "width %d outside 40..170" % w)
		elif w < 80 or w > 150:
			_warn(tag, "width %d outside the recommended 80..150" % w)
		_check(h >= 8, tag, "height %d too small" % h)
		_check(counts.get("C", 0) >= 1, tag, "needs at least one checkpoint C")
	for y in h:
		for x in w:
			var ch := String(rows[y])[x]
			if "gtsxC^RBj1234".contains(ch):
				var below := _at(rows, x, y + 1)
				if not STANDABLE.contains(below):
					_check(false, tag, "%s at (%d,%d) has no floor beneath it" % [ch, x, y])
			if ch == "i":
				_check(_at(rows, x, y - 1) == "#", tag, "icicle at (%d,%d) needs solid ceiling above" % [x, y])
			if ch in ["G", "D"]:
				var above := _at(rows, x, y - 1)
				_check(above == ch or above in [".", "#"], tag, "gate at (%d,%d) has an entity inside its top half" % [x, y])
			if ch == "E" or ch == "n":
				for dy in range(1, 4):
					_check(not SOLID.contains(_at(rows, x, y - dy)), tag, "lift at (%d,%d) blocked %d tiles up" % [x, y, dy])
	if not info.boss:
		if counts.get("G", 0) > 0 and counts.get("R", 0) + counts.get("1", 0) == 0:
			_warn(tag, "gate without any brazier")
		if counts.get("D", 0) > counts.get("K", 0):
			_check(false, tag, "%d locked gates but only %d keys" % [counts.get("D", 0), counts.get("K", 0)])
		_reach(info, rows, tag)


func _reach(info: Dictionary, rows: Array, tag: String) -> void:
	var result: Dictionary = Audit.new().audit(info)
	_check(result.beacon, tag, "beacon is not reachable")
	for entry in result.lost:
		var kind: String = {"*": "shard", "H": "heart", "K": "key", "C": "checkpoint", "f": "firefly"}[entry[0]]
		_check(false, tag, "%s %s cannot be collected" % [kind, entry.substr(1)])
	for entry in result.unlit_or_closed:
		var kind: String = {"R": "brazier", "G": "gate", "D": "locked gate", "1": "brazier", "2": "brazier", "3": "brazier", "4": "brazier"}[entry[0]]
		_check(false, tag, "%s %s is never %s" % [kind, entry.substr(1), "lit" if kind == "brazier" else "opened"])
	if result.tight > 0:
		_warn(tag, "%d cells need an edge-of-tile takeoff" % result.tight)
	print("INFO  %s: %d standing cells reachable" % [tag, result.reachable])


func _at(rows: Array, x: int, y: int) -> String:
	if y < 0 or y >= rows.size() or x < 0 or x >= String(rows[0]).length():
		return "#"
	return String(rows[y])[x]


func _check(ok: bool, tag: String, message: String) -> void:
	if ok:
		return
	errors += 1
	print("ERROR %s: %s" % [tag, message])


func _warn(tag: String, message: String) -> void:
	warnings += 1
	print("WARN  %s: %s" % [tag, message])
