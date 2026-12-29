class_name Mechanics
extends RefCounted

const HINTS := {
	"dark": {"prio": 0, "title": "Darkness", "text": "Flash burns light, it refills slowly", "action": "flash", "icon": "sheet:wick:idle"},
	"flash": {"prio": 1, "title": "Flash", "text": "Stuns creatures, lights braziers", "action": "flash", "icon": "sheet:wick:flash"},
	"g": {"prio": 2, "title": "Gloomling", "text": "Stomp it from above", "action": "jump", "icon": "sheet:gloomling:walk"},
	"U": {"prio": 2, "title": "Umbra", "text": "Flash to stun, then stomp", "action": "flash", "icon": "sheet:umbra:idle"},
	"t": {"prio": 3, "title": "Thornback", "text": "Flash stuns it, then stomp", "action": "flash", "icon": "sheet:thornback:walk"},
	"s": {"prio": 3, "title": "Spitter", "text": "Stomp it from above", "action": "jump", "icon": "sheet:spitter:idle"},
	"h": {"prio": 4, "title": "Moth", "text": "Bounce on it to reach higher", "action": "jump", "icon": "sheet:moth:fly"},
	"Z": {"prio": 4, "title": "Run!", "text": "It is right behind you", "icon": "draw:chaser"},
	"x": {"prio": 5, "title": "Mushroom", "text": "Bounces you high", "action": "jump", "icon": "sheet:mushroom:idle"},
	"o": {"prio": 5, "title": "Moon platform", "text": "Flash makes it solid for a while", "action": "flash", "icon": "sheet:moon_platform:glow"},
	"R": {"prio": 6, "title": "Brazier", "text": "Flash it to open the gate", "action": "flash", "icon": "sheet:brazier:lit"},
	"1": {"prio": 6, "title": "Braziers", "text": "Light them in order 1 2 3 4", "action": "flash", "icon": "sheet:brazier:lit"},
	"E": {"prio": 6, "title": "Elevator", "text": "Light its brazier to raise it", "action": "flash", "icon": "tile:ONEWAY"},
	"D": {"prio": 7, "title": "Locked gate", "text": "Find the key", "icon": "sheet:gate:closed"},
	"K": {"prio": 7, "title": "Key", "text": "Opens a locked gate", "icon": "item:key"},
	"G": {"prio": 7, "title": "Gate", "text": "Opens when a brazier is lit", "icon": "sheet:gate_brazier:closed"},
	"C": {"prio": 8, "title": "Checkpoint", "text": "Touch the lamp to save your spot", "icon": "sheet:checkpoint:lit"},
	"M": {"prio": 9, "title": "Crumbling ledge", "text": "Falls soon after you land", "icon": "tile:CRUMBLE"},
	"V": {"prio": 9, "title": "Vanishing brick", "text": "Blinks on and off, time your jump", "icon": "tile:VANISH"},
	"i": {"prio": 9, "title": "Icicle", "text": "Drops when you pass below", "icon": "draw:icicle"},
	"j": {"prio": 9, "title": "Fire jet", "text": "Erupts every few seconds", "icon": "draw:fire"},
	"Y": {"prio": 10, "title": "Updraft", "text": "Ride the wind upward", "icon": "draw:wind"},
	"k": {"prio": 10, "title": "Gust", "text": "Pushes you sideways", "icon": "draw:wind"},
	"q": {"prio": 10, "title": "Gust", "text": "Pushes you sideways", "icon": "draw:wind"},
	"=": {"prio": 11, "title": "One-way platform", "text": "Jump through from below", "icon": "tile:ONEWAY"},
	"I": {"prio": 11, "title": "Ice", "text": "Slippery, brake early", "icon": "tile:ICE"},
	"<": {"prio": 11, "title": "Conveyor", "text": "Carries you along", "icon": "tile:CONV_L"},
	">": {"prio": 11, "title": "Conveyor", "text": "Carries you along", "icon": "tile:CONV_R"},
	"m": {"prio": 12, "title": "Moving platform", "text": "Ride it", "icon": "tile:ONEWAY"},
	"n": {"prio": 12, "title": "Moving platform", "text": "Ride it", "icon": "tile:ONEWAY"},
	"*": {"prio": 13, "title": "Star shard", "text": "Three per level earn three stars", "icon": "item:star"},
	"H": {"prio": 13, "title": "Heart", "text": "Restores a heart", "icon": "item:heart"},
	"f": {"prio": 14, "title": "Firefly", "text": "Collect them all for a bonus", "icon": "item:firefly"},
}
const FLASH_GLYPHS := "R1oEtU"
const MAX_HINTS := 3
const ITEM_FRAMES := {"firefly": 0, "star": 4, "heart": 8, "key": 12}
const STREAKS := {4: [3, 12], 8: [1, 13], 12: [5, 11]}

static var _intro := {}
static var _drawn := {}


static func introduced_in(info: Dictionary) -> Array:
	_ensure()
	var result := []
	for ch in _intro:
		if _intro[ch] == info.id:
			result.append(String(ch))
	result.sort_custom(func(a, b): return int(HINTS[a].prio) < int(HINTS[b].prio))
	var titles := {}
	var unique := []
	for ch in result:
		var title: String = HINTS[ch].title
		if not titles.has(title):
			titles[title] = true
			unique.append(ch)
	return unique.slice(0, MAX_HINTS)


static func icon(key: String, world: int) -> Texture2D:
	var parts: PackedStringArray = key.split(":")
	match parts[0]:
		"tile":
			return TileSetFactory.tile_texture(world, TileSetFactory.KIND_CELLS[TileSetFactory.Kind[parts[1]]])
		"item":
			return SpriteLib.atlas("items", ITEM_FRAMES[parts[1]])
		"draw":
			return _pixel_icon(parts[1])
		_:
			return SpriteLib.frames(parts[1]).get_frame_texture(parts[2], 0)


static func _ensure() -> void:
	if not _intro.is_empty():
		return
	for info in LevelData.all():
		var found := {}
		for row in info.rows:
			for ch in String(row):
				if HINTS.has(ch):
					found[ch] = true
		if info.dark:
			found["dark"] = true
		for ch in FLASH_GLYPHS:
			if found.has(ch):
				found["flash"] = true
		for ch in found:
			if not _intro.has(ch):
				_intro[ch] = info.id


static func _pixel_icon(kind: String) -> Texture2D:
	if _drawn.has(kind):
		return _drawn[kind]
	var image := Image.create(16, 16, false, Image.FORMAT_RGBA8)
	for y in 16:
		for x in 16:
			image.set_pixel(x, y, _pixel(kind, x, y))
	var texture := ImageTexture.create_from_image(image)
	_drawn[kind] = texture
	return texture


static func _pixel(kind: String, x: int, y: int) -> Color:
	var dx := absf(x - 7.5)
	match kind:
		"icicle":
			if dx < 6.0 * (1.0 - y / 15.0) + 0.5:
				return Color(1, 1, 1) if x < 7 else Color(0.75, 0.92, 1.0)
		"fire":
			if y > 1.0 + dx * 1.6 and y > 4.0:
				return Color(1.0, 0.9, 0.4) if (y > 10 and dx < 2.5) else Color(1.0, 0.55, 0.1)
		"wind":
			if STREAKS.has(y) and x >= STREAKS[y][0] and x <= STREAKS[y][1]:
				return Color(1, 1, 1, 0.9)
		"chaser":
			var inside: bool = x >= 2 and x <= 13 and y >= 2 and y <= 13
			var eye: bool = (x == 5 or x == 6 or x == 9 or x == 10) and (y == 7 or y == 8)
			if eye:
				return Color(0.8, 0.5, 1.0)
			if inside:
				return Color(0.3, 0.12, 0.45)
	return Color(0, 0, 0, 0)
