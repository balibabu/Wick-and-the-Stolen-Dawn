extends CanvasLayer

const HEARTS := 3
const SHARDS := 3
const ICON := 32
const LIGHT_FULL := 100.0
const LOW_LIGHT := 25.0
const FILL_WIDTH := 98.0
const SHAKE := 1.5

@onready var _hearts: HBoxContainer = $Root/Hearts
@onready var _bar: Control = $Root/LightBar
@onready var _fill: ColorRect = $Root/LightBar/Fill
@onready var _shards: HBoxContainer = $Root/Shards
@onready var _fireflies: Label = $Root/Fireflies/Count
@onready var _keys: HBoxContainer = $Root/Keys
@onready var _key_count: Label = $Root/Keys/Count

var _player: Node
var _low := false
var _time := 0.0
var _bar_home := Vector2.ZERO
var _heart_icons: Array[TextureRect] = []
var _shard_icons: Array[TextureRect] = []


func _ready() -> void:
	$Root.theme = UIKit.theme()
	_bar_home = _bar.position
	$Root/LightBar/Frame.add_theme_stylebox_override("panel", UIKit.flat_style(Color(UIKit.INK, 0.85), UIKit.CREAM, 1, Vector2.ZERO))
	for i in HEARTS:
		_heart_icons.append(_add_icon(_hearts, SpriteLib.hud_icon("heart_full")))
	for i in SHARDS:
		_shard_icons.append(_add_icon(_shards, SpriteLib.hud_icon("shard_empty")))
	_add_icon($Root/Fireflies, SpriteLib.hud_icon("firefly"))
	_add_icon(_keys, SpriteLib.atlas("items", UIKit.KEY_ICON_FRAME))
	_fill.size = Vector2(FILL_WIDTH, _fill.size.y)


func bind(player: Node) -> void:
	_player = player
	if _player == null:
		return
	_player.hearts_changed.connect(_on_hearts)
	_player.light_changed.connect(_on_light)
	_player.shards_changed.connect(_on_shards)
	_player.fireflies_changed.connect(_on_fireflies)
	_player.keys_changed.connect(_on_keys)
	_on_hearts(int(_player.hearts))
	_on_light(float(_player.light))
	_on_shards(GameManager.run_shards.size())
	_on_fireflies(GameManager.run_fireflies)
	_on_keys(GameManager.run_keys)


func _process(delta: float) -> void:
	if not _low:
		return
	_time += delta
	_bar.position = _bar_home + Vector2(roundf(sin(_time * 45.0) * SHAKE), roundf(cos(_time * 37.0) * SHAKE))
	_fill.modulate.a = 0.72 + 0.28 * (0.5 + 0.5 * sin(_time * 14.0))


func _add_icon(row: Control, texture: Texture2D) -> TextureRect:
	var rect := UIKit.icon_rect(texture, ICON)
	row.add_child(rect)
	row.move_child(rect, 0)
	return rect


func _on_hearts(hearts: int) -> void:
	for i in HEARTS:
		_heart_icons[i].texture = SpriteLib.hud_icon("heart_full" if i < hearts else "heart_empty")


func _on_light(light: float) -> void:
	_fill.size.x = FILL_WIDTH * clampf(light / LIGHT_FULL, 0.0, 1.0)
	var low := light < LOW_LIGHT
	if low == _low:
		return
	_low = low
	_fill.color = UIKit.RED if low else UIKit.ORANGE
	if not low:
		_bar.position = _bar_home
		_fill.modulate.a = 1.0
		_time = 0.0


func _on_shards(count: int) -> void:
	var collected: Array = GameManager.run_shards
	for i in SHARDS:
		var lit: bool = collected.has(i) if not collected.is_empty() else i < count
		_shard_icons[i].texture = SpriteLib.hud_icon("shard" if lit else "shard_empty")


func _on_fireflies(count: int) -> void:
	_fireflies.text = str(count)


func _on_keys(count: int) -> void:
	_keys.visible = count > 0
	_key_count.text = str(count)
