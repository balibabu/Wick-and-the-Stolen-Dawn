extends RefCounted

const TILE := 32
const DT := 1.0 / 60.0
const RUN := 140.0
const ACCEL := 900.0
const FRICTION := 1200.0
const ICE_ACCEL := 300.0
const ICE_FRICTION := 200.0
const G_UP := 900.0
const G_DOWN := 1300.0
const JUMP := 360.0
const HOP := 0.45
const MAX_FALL := 500.0
const MUSHROOM := 520.0
const MOTH := 480.0
const UPDRAFT := 80.0
const WIND := 80.0
const CONVEYOR := 60.0
const HALF_W := 7.0
const HEIGHT := 22.0
const FLASH_RANGE := 96.0
const LIFT := 3
const MAX_TIME := 3.0
const BLOCK := "#I<>"
const ONE_WAY := "=MV"
const ITEMS := "*HKCf"

var grid: PackedStringArray
var w := 0
var h := 0
var opened := {}
var lit := {}
var raised := {}
var sweeps := {}
var lifts := {}
var braziers := {}
var gate_cells := {}
var items := {}
var moths: Array[Vector2] = []
var start := Vector2i.ZERO
var standing_total := 0


func audit(info: Dictionary) -> Dictionary:
	_setup(info)
	var explored := {}
	for iteration in 6:
		explored = _explore()
		if not _apply_progress(explored.touched):
			break
	explored = _explore()
	_apply_progress(explored.touched)
	explored = _explore()
	return _report(explored)


func _setup(info: Dictionary) -> void:
	grid.clear()
	for row in LevelBuilder.normalize_rows(info.rows):
		grid.append(String(row))
	h = grid.size()
	w = grid[0].length()
	opened.clear()
	lit.clear()
	raised.clear()
	sweeps.clear()
	lifts.clear()
	braziers.clear()
	gate_cells.clear()
	items.clear()
	moths.clear()
	standing_total = 0
	for y in h:
		for x in w:
			var ch := grid[y][x]
			var cell := Vector2i(x, y)
			match ch:
				"P":
					start = cell
				"R", "1", "2", "3", "4":
					braziers[cell] = ch
				"G", "D":
					gate_cells[cell] = ch
				"m":
					for dx in LIFT + 1:
						sweeps[Vector2i(x + dx, y)] = true
				"n", "E":
					lifts[cell] = ch
				"h":
					moths.append(Vector2(x * TILE + 16, y * TILE + 16))
			if ITEMS.contains(ch):
				items[cell] = ch
	for y in h:
		for x in w:
			if _is_standing(x, y):
				standing_total += 1


func _apply_progress(touched: Dictionary) -> bool:
	var changed := false
	var keys := 0
	for cell in items:
		if items[cell] == "K" and touched.has(cell):
			keys += 1
	var unlocked := 0
	for cell in gate_cells:
		if gate_cells[cell] == "D" and opened.has(cell):
			unlocked += 1
	if keys > unlocked:
		for cell in gate_cells:
			if gate_cells[cell] == "D" and not opened.has(cell):
				_open_gate(cell)
				return true
	for cell in braziers:
		if not lit.has(cell) and touched.has(cell):
			lit[cell] = true
			changed = true
	if _group_lit() and not changed:
		for cell in braziers:
			if braziers[cell] == "4" and lit.has(cell):
				changed = _notify(cell) or changed
	for cell in braziers:
		if braziers[cell] == "R" and lit.has(cell):
			changed = _notify(cell) or changed
	return changed


func _group_lit() -> bool:
	for cell in braziers:
		if braziers[cell] in ["1", "2", "3", "4"] and not lit.has(cell):
			return false
	return true


func _notify(brazier: Vector2i) -> bool:
	var target := _target_of(brazier)
	if target == Vector2i(-1, -1):
		return false
	if lifts.has(target) and lifts[target] == "E":
		if raised.has(target):
			return false
		raised[target] = true
		return true
	if gate_cells.has(target) and not opened.has(target):
		_open_gate(target)
		return true
	return false


func _target_of(brazier: Vector2i) -> Vector2i:
	var best := Vector2i(-1, -1)
	var best_dist := INF
	var bx := brazier.x * TILE + 16
	for cell in gate_cells:
		if cell.y > 0 and gate_cells.has(cell + Vector2i(0, -1)):
			continue
		var dist: float = abs(cell.x * TILE - bx) + abs(cell.y - brazier.y) * TILE * 0.25
		if cell.x * TILE >= bx - TILE / 2.0 and dist < best_dist:
			best_dist = dist
			best = cell
	for cell in lifts:
		var dist: float = abs(cell.x * TILE - bx) + abs(cell.y - brazier.y) * TILE * 0.25
		if cell.x * TILE >= bx - TILE / 2.0 and dist < best_dist:
			best_dist = dist
			best = cell
	return best


func _open_gate(cell: Vector2i) -> void:
	opened[cell] = true
	if gate_cells.has(cell + Vector2i(0, -1)):
		opened[cell + Vector2i(0, -1)] = true
	if gate_cells.has(cell + Vector2i(0, 1)):
		opened[cell + Vector2i(0, 1)] = true


func _report(explored: Dictionary) -> Dictionary:
	var touched: Dictionary = explored.touched
	var lost := []
	var unlocked := []
	for cell in items:
		if not touched.has(cell):
			lost.append("%s(%d,%d)" % [items[cell], cell.x, cell.y])
	for cell in braziers:
		if not lit.has(cell):
			unlocked.append("%s(%d,%d)" % [braziers[cell], cell.x, cell.y])
	for cell in gate_cells:
		if not opened.has(cell) and not touched.has(cell + Vector2i(0, 1)) and not touched.has(cell):
			unlocked.append("%s(%d,%d)" % [gate_cells[cell], cell.x, cell.y])
	return {
		"beacon": touched.has(_beacon()),
		"lost": lost,
		"unlit_or_closed": unlocked,
		"reachable": explored.visited.size(),
		"standing": standing_total,
	}


func _beacon() -> Vector2i:
	for y in h:
		for x in w:
			if grid[y][x] == "B":
				return Vector2i(x, y)
	return Vector2i(-1, -1)


func _explore() -> Dictionary:
	var visited := {start: true}
	var queue: Array[Vector2i] = [start]
	var touched := {}
	while not queue.is_empty():
		var cell: Vector2i = queue.pop_back()
		var feet := Vector2(cell.x * TILE + 16.0, (cell.y + 1) * TILE)
		for attempt in _attempts(cell):
			var result := _simulate(feet, attempt[0], attempt[1], attempt[2])
			touched.merge(result.touched)
			var landed: Vector2i = result.landed
			if landed.x >= 0 and not visited.has(landed):
				visited[landed] = true
				queue.append(landed)
		for ride in _rides(cell):
			if not visited.has(ride):
				visited[ride] = true
				queue.append(ride)
	return {"visited": visited, "touched": touched}


func _attempts(cell: Vector2i) -> Array:
	var result := []
	for dir in [-1, 1]:
		result.append([Vector2.ZERO, dir, false])
	for dir in [-1, 0, 1]:
		var speeds := [0.0]
		if dir != 0 and _is_standing(cell.x - dir, cell.y):
			speeds.append(RUN)
		for speed in speeds:
			result.append([Vector2(dir * speed, -JUMP), dir, false])
			if dir == 0:
				result.append([Vector2.ZERO, 0, true])
	return result


func _rides(cell: Vector2i) -> Array:
	var result := []
	var below := cell + Vector2i(0, 1)
	if not lifts.has(below):
		return result
	if lifts[below] == "E" and not raised.has(below):
		return result
	for dy in range(1, LIFT + 1):
		var target := Vector2i(cell.x, cell.y - dy)
		if _blocked(target.x, target.y):
			break
		result.append(target)
	return result


func _simulate(feet: Vector2, velocity: Vector2, dir: int, hop: bool) -> Dictionary:
	var pos := feet
	var vel := velocity
	var on_floor := vel.y >= 0.0
	if not on_floor:
		pos.y -= 1.0
	var touched := {}
	var released := not hop
	var t := 0.0
	var landed := Vector2i(-1, -1)
	if on_floor:
		_touch(touched, pos)
	while t < MAX_TIME:
		var on_ice := on_floor and _feet_kind(pos) == "I"
		var accel := (ICE_ACCEL if on_ice else ACCEL) if dir != 0 else (ICE_FRICTION if on_ice else FRICTION)
		vel.x = move_toward(vel.x, dir * RUN, accel * DT)
		if not on_floor:
			vel.y = minf(vel.y + (G_UP if vel.y < 0.0 else G_DOWN) * DT, MAX_FALL)
		if not released and t >= 0.1 and vel.y < 0.0:
			vel.y *= HOP
			released = true
		var extra := Vector2.ZERO
		var hits := _cells(pos, 0.0)
		for cell in hits:
			match _ch(cell.x, cell.y):
				"Y":
					vel.y = minf(vel.y, -UPDRAFT)
				"k":
					extra.x += WIND
				"q":
					extra.x -= WIND
				"L", "W":
					return {"landed": landed, "touched": touched, "dead": true}
				"^":
					if pos.y > cell.y * TILE + 22.0:
						return {"landed": landed, "touched": touched, "dead": true}
		if on_floor:
			match _ch(int(pos.x / TILE), int(pos.y / TILE)):
				">":
					extra.x += CONVEYOR
				"<":
					extra.x -= CONVEYOR
		var new_x := pos.x + vel.x * DT
		if _hits_block(new_x, pos.y):
			var columns := _blocked_columns(new_x, pos.y)
			new_x = (columns[0] * TILE - HALF_W - 0.01) if vel.x > 0.0 else ((columns[1] + 1) * TILE + HALF_W + 0.01)
			vel.x = 0.0
		pos.x = new_x
		if on_floor:
			if vel.y < 0.0:
				on_floor = false
				pos.y += vel.y * DT
			elif not _supported(pos):
				on_floor = false
		if not on_floor:
			var previous := pos.y
			var new_y := pos.y + vel.y * DT
			if vel.y > 0.0:
				var surface := _landing(pos.x, previous, new_y)
				if surface.x >= 0:
					pos.y = surface.y
					vel.y = 0.0
					on_floor = true
				else:
					pos.y = new_y
			else:
				var ceiling := _ceiling(pos.x, previous - HEIGHT, new_y - HEIGHT)
				if ceiling.x >= 0:
					pos.y = ceiling.y + HEIGHT + 0.01
					vel.y = 0.0
				else:
					pos.y = new_y
			if not on_floor and vel.y > 0.0:
				for moth in moths:
					if absf(pos.x - moth.x) < HALF_W + 8.0 and pos.y >= moth.y - 2.0 and previous < moth.y + 10.0:
						vel.y = -MOTH
						touched[Vector2i(int(moth.x / TILE), int(moth.y / TILE))] = true
						break
		pos += extra * DT
		for cell in _cells(pos, 0.0):
			if _ch(cell.x, cell.y) == "x" and absf(pos.x - (cell.x * TILE + 16)) < HALF_W + 6.0 and pos.y > cell.y * TILE + 4.0:
				vel.y = -MUSHROOM
				on_floor = false
				touched[cell] = true
		if pos.y > (h + 2) * TILE:
			break
		_touch(touched, pos)
		t += DT
		if on_floor and t > 0.05:
			landed = Vector2i(int(floor(pos.x / TILE)), int(floor((pos.y - 1.0) / TILE)))
			break
	return {"landed": landed, "touched": touched, "dead": false}


func _touch(touched: Dictionary, pos: Vector2) -> void:
	var centre := Vector2(pos.x, pos.y - HEIGHT / 2.0)
	for cell in _cells(pos, 8.0):
		touched[cell] = true
	for cell in braziers:
		if cell.distance_to(Vector2i(centre)) < 10000.0:
			var bc := Vector2(cell.x * TILE + 16.0, cell.y * TILE + 24.0)
			if bc.distance_to(centre) <= FLASH_RANGE:
				touched[cell] = true


func _cells(pos: Vector2, pad: float) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	var x0 := int(floor((pos.x - HALF_W - pad) / TILE))
	var x1 := int(floor((pos.x + HALF_W + pad) / TILE))
	var y0 := int(floor((pos.y - HEIGHT - pad) / TILE))
	var y1 := int(floor((pos.y + pad) / TILE))
	for y in range(y0, y1 + 1):
		for x in range(x0, x1 + 1):
			result.append(Vector2i(x, y))
	return result


func _hits_block(x: float, feet: float) -> bool:
	var x0 := int(floor((x - HALF_W) / TILE))
	var x1 := int(floor((x + HALF_W) / TILE))
	var y0 := int(floor((feet - HEIGHT) / TILE))
	var y1 := int(floor((feet - 0.01) / TILE))
	for cy in range(y0, y1 + 1):
		for cx in range(x0, x1 + 1):
			if _blocked(cx, cy):
				return true
	return false


func _blocked_columns(x: float, feet: float) -> Array:
	var x0 := int(floor((x - HALF_W) / TILE))
	var x1 := int(floor((x + HALF_W) / TILE))
	var y0 := int(floor((feet - HEIGHT) / TILE))
	var y1 := int(floor((feet - 0.01) / TILE))
	var lo := x1
	var hi := x0
	for cy in range(y0, y1 + 1):
		for cx in range(x0, x1 + 1):
			if _blocked(cx, cy):
				lo = mini(lo, cx)
				hi = maxi(hi, cx)
	return [lo, hi]


func _landing(x: float, previous: float, new_y: float) -> Vector2:
	var x0 := int(floor((x - HALF_W) / TILE))
	var x1 := int(floor((x + HALF_W) / TILE))
	var best := -1.0
	for cx in range(x0, x1 + 1):
		for cy in range(maxi(0, int(floor((previous - 0.01) / TILE))), int(floor(new_y / TILE)) + 1):
			var top := cy * TILE
			if top > previous - 0.01 and top <= new_y and (_blocked(cx, cy) or _top(cx, cy)):
				best = top if best < 0.0 else minf(best, top)
	if best < 0.0:
		return Vector2(-1, -1)
	return Vector2(1, best)


func _ceiling(x: float, previous_head: float, new_head: float) -> Vector2:
	var x0 := int(floor((x - HALF_W) / TILE))
	var x1 := int(floor((x + HALF_W) / TILE))
	var best := -1.0
	for cx in range(x0, x1 + 1):
		for cy in range(maxi(0, int(floor(new_head / TILE))), int(floor((previous_head - 0.01) / TILE)) + 1):
			if _blocked(cx, cy):
				var bottom := (cy + 1) * TILE
				if bottom > previous_head - 0.01 and bottom <= new_head + HEIGHT and best < bottom:
					best = bottom
	if best < 0.0:
		return Vector2(-1, -1)
	return Vector2(1, best)


func _supported(pos: Vector2) -> bool:
	var x0 := int(floor((pos.x - HALF_W) / TILE))
	var x1 := int(floor((pos.x + HALF_W) / TILE))
	var cy := int(floor((pos.y + 0.5) / TILE))
	for cx in range(x0, x1 + 1):
		if _blocked(cx, cy) or _top(cx, cy):
			return true
	return false


func _feet_kind(pos: Vector2) -> String:
	return _ch(int(pos.x / TILE), int(floor((pos.y + 0.5) / TILE)))


func _top(x: int, y: int) -> bool:
	if y < 0 or y >= h:
		return false
	if x < 0 or x >= w:
		return false
	var cell := Vector2i(x, y)
	return ONE_WAY.contains(grid[y][x]) or grid[y][x] == "o" or sweeps.has(cell) or lifts.has(cell)


func _blocked(x: int, y: int) -> bool:
	if y < 0:
		return false
	if y >= h:
		return false
	if x < 0 or x >= w:
		return true
	var ch := grid[y][x]
	if BLOCK.contains(ch):
		return true
	return (ch == "G" or ch == "D") and not opened.has(Vector2i(x, y))


func _ch(x: int, y: int) -> String:
	if y < 0 or y >= h or x < 0 or x >= w:
		return "."
	return grid[y][x]


func _is_standing(x: int, y: int) -> bool:
	if _blocked(x, y) or BLOCK.contains(_ch(x, y)):
		return false
	var ch := _ch(x, y)
	if "LW^GDUxhiZ".contains(ch):
		return false
	if y + 1 < h:
		var below := _ch(x, y + 1)
		if _blocked(x, y + 1) or ONE_WAY.contains(below) or below == "o" or sweeps.has(Vector2i(x, y + 1)) or lifts.has(Vector2i(x, y + 1)):
			return true
	return false
