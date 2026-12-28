extends SceneTree

const SOLID := "#I<>"
const STANDABLE := "#=I<>MVxomnEGD"
const HAZARD := "LW^"
const JUMP_UP := 2
const JUMP_FAR := 3
const JUMP_GAP := 4
const MUSHROOM_UP := 4
const MUSHROOM_FAR := 4
const MOTH_UP := 5
const MOTH_FAR := 3
const LIFT_UP := 8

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
	var h := rows.size()
	var w := String(rows[0]).length()
	var start := Vector2i(-1, -1)
	for y in h:
		for x in w:
			if String(rows[y])[x] == "P":
				start = Vector2i(x, y)
	var visited := {}
	var queue: Array[Vector2i] = [start]
	visited[start] = true
	while not queue.is_empty():
		var cell: Vector2i = queue.pop_back()
		for next in _neighbours(rows, cell, w, h):
			if not visited.has(next):
				visited[next] = true
				queue.append(next)
	var reachable_cells := {}
	for cell in visited:
		for dx in range(-1, 2):
			for dy in range(0, 3):
				reachable_cells[Vector2i(cell.x + dx, cell.y + dy)] = true
		reachable_cells[cell + Vector2i(0, -1)] = true
	var lost_fireflies := []
	for y in h:
		for x in w:
			var ch := String(rows[y])[x]
			if ch == "B" and not visited.has(Vector2i(x, y)) and not visited.has(Vector2i(x - 1, y)) and not visited.has(Vector2i(x + 1, y)):
				_check(false, tag, "beacon at (%d,%d) is not reachable" % [x, y])
			elif ch in ["*", "C", "K", "H"] and not _touchable(rows, visited, Vector2i(x, y)):
				if ch == "K":
					_check(false, tag, "key at (%d,%d) is not reachable" % [x, y])
				else:
					_warn(tag, "%s at (%d,%d) looks unreachable" % [{"*": "shard", "C": "checkpoint", "H": "heart"}[ch], x, y])
			elif ch == "f" and not _touchable(rows, visited, Vector2i(x, y), 2):
				lost_fireflies.append("(%d,%d)" % [x, y])
	if not lost_fireflies.is_empty():
		_warn(tag, "fireflies look unreachable: %s" % ", ".join(lost_fireflies))
	if visited.size() < w:
		_warn(tag, "only %d standing cells reachable (map width %d)" % [visited.size(), w])


func _touchable(rows: Array, visited: Dictionary, cell: Vector2i, reach := 1) -> bool:
	for dx in range(-reach, reach + 1):
		for dy in range(-1, 3):
			if visited.has(cell + Vector2i(dx, dy)):
				return true
	for dx in range(-2, 3):
		for dy in range(3, 9):
			var stand := cell + Vector2i(dx, dy)
			if not visited.has(stand):
				continue
			if _bounce_between(rows, cell, stand):
				return true
	return false


func _bounce_between(rows: Array, cell: Vector2i, stand: Vector2i) -> bool:
	if _at(rows, stand.x, stand.y + 1) == "x" and stand.y - cell.y <= 6:
		return true
	for y in range(cell.y, stand.y):
		if _at(rows, cell.x, y) == "h" or _at(rows, stand.x, y) == "h":
			return true
	return false


func _neighbours(rows: Array, cell: Vector2i, w: int, h: int) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	for sx in [-1, 1]:
		var side := Vector2i(cell.x + sx, cell.y)
		if side.x < 0 or side.x >= w:
			continue
		if _is_standing(rows, side, h):
			result.append(side)
		elif _is_air(rows, side, h):
			var landing := _landing(rows, side, h)
			if landing.x >= 0:
				result.append(landing)
	var max_up := JUMP_UP
	var max_far := JUMP_FAR
	if _at(rows, cell.x, cell.y + 1) == "x":
		max_up = MUSHROOM_UP
		max_far = MUSHROOM_FAR
	elif _moth_above(rows, cell):
		max_up = MOTH_UP
		max_far = MOTH_FAR
	var lift := 0
	if _at(rows, cell.x, cell.y) == "Y":
		lift = LIFT_UP
	for dx in range(-max_far, max_far + 1):
		if dx == 0:
			continue
		for up in range(0, max_up + 1):
			var target := Vector2i(cell.x + dx, cell.y - up)
			if _is_standing(rows, target, h) and _jump_path_clear(rows, cell, target):
				result.append(target)
	if _at(rows, cell.x, cell.y + 1) != "x":
		for dx in [-JUMP_GAP, JUMP_GAP]:
			var target := Vector2i(cell.x + dx, cell.y)
			if _is_standing(rows, target, h) and _jump_path_clear(rows, cell, target):
				result.append(target)
	if lift > 0:
		for up in range(1, lift + 1):
			var target := Vector2i(cell.x, cell.y - up)
			if SOLID.contains(_at(rows, target.x, target.y)):
				break
			if _is_standing(rows, target, h):
				result.append(target)
			for dx in [-1, 1]:
				var side := Vector2i(cell.x + dx, cell.y - up)
				if _is_standing(rows, side, h):
					result.append(side)
	return result


func _moth_above(rows: Array, cell: Vector2i) -> bool:
	for dx in [-1, 0, 1]:
		for dy in range(1, 4):
			if _at(rows, cell.x + dx, cell.y - dy) == "h":
				return true
	return false


func _jump_path_clear(rows: Array, from: Vector2i, to: Vector2i) -> bool:
	var rise := from.y - to.y
	for up in range(1, rise + 1):
		if not _is_air(rows, Vector2i(from.x, from.y - up), rows.size()):
			return false
	var sx := 1 if to.x > from.x else -1
	var x := from.x + sx
	while x != to.x:
		if not _is_air(rows, Vector2i(x, to.y), rows.size()):
			return false
		x += sx
	return true


func _landing(rows: Array, from: Vector2i, h: int) -> Vector2i:
	var y := from.y + 1
	while y < h:
		var ch := _at(rows, from.x, y)
		if HAZARD.contains(ch):
			return Vector2i(-1, -1)
		if STANDABLE.contains(ch):
			return Vector2i(from.x, y - 1)
		if SOLID.contains(ch):
			return Vector2i(-1, -1)
		y += 1
	return Vector2i(-1, -1)


func _is_standing(rows: Array, cell: Vector2i, h: int) -> bool:
	if cell.y < 0 or cell.y >= h:
		return false
	return _is_air(rows, cell, h) and STANDABLE.contains(_at(rows, cell.x, cell.y + 1))


func _is_air(rows: Array, cell: Vector2i, h: int) -> bool:
	if cell.x < 0 or cell.x >= String(rows[0]).length() or cell.y < 0 or cell.y >= h:
		return false
	var ch := _at(rows, cell.x, cell.y)
	return not SOLID.contains(ch) and not HAZARD.contains(ch)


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
