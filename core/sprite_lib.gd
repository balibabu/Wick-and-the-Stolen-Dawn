class_name SpriteLib
extends RefCounted

const SPRITES := "res://assets/sprites/"
const UI := "res://assets/ui_sprites/"

const SHEETS := {
	"wick": {
		"path": SPRITES + "player/wick.png", "size": Vector2i(32, 32),
		"anims": {
			"idle": {"row": 0, "count": 4, "fps": 6, "loop": true},
			"run": {"row": 1, "count": 6, "fps": 12, "loop": true},
			"jump": {"row": 2, "count": 2, "fps": 8, "loop": false},
			"fall": {"row": 3, "count": 2, "fps": 8, "loop": true},
			"flash": {"row": 4, "count": 4, "fps": 14, "loop": false},
			"hurt": {"row": 5, "count": 2, "fps": 10, "loop": true},
			"defeat": {"row": 6, "count": 4, "fps": 6, "loop": false},
		},
	},
	"gloomling": {
		"path": SPRITES + "enemies/gloomling.png", "size": Vector2i(32, 32),
		"anims": {
			"walk": {"row": 0, "count": 4, "fps": 8, "loop": true},
			"stunned": {"row": 1, "count": 4, "fps": 8, "loop": true},
		},
	},
	"moth": {
		"path": SPRITES + "enemies/moth.png", "size": Vector2i(32, 32),
		"anims": {
			"fly": {"row": 0, "count": 4, "fps": 10, "loop": true},
			"stunned": {"row": 1, "count": 4, "fps": 8, "loop": true},
		},
	},
	"thornback": {
		"path": SPRITES + "enemies/thornback.png", "size": Vector2i(32, 32),
		"anims": {
			"walk": {"row": 0, "count": 4, "fps": 8, "loop": true},
			"stunned": {"row": 1, "count": 4, "fps": 8, "loop": true},
		},
	},
	"spitter": {
		"path": SPRITES + "enemies/spitter.png", "size": Vector2i(32, 32),
		"anims": {
			"idle": {"row": 0, "count": 4, "fps": 6, "loop": true},
			"spit": {"row": 1, "count": 4, "fps": 8, "loop": false},
		},
	},
	"spit_blob": {
		"path": SPRITES + "enemies/spit_blob.png", "size": Vector2i(16, 16),
		"anims": {"fly": {"row": 0, "count": 4, "fps": 10, "loop": true}},
	},
	"umbra": {
		"path": SPRITES + "enemies/umbra_boss.png", "size": Vector2i(64, 64),
		"anims": {
			"idle": {"row": 0, "count": 4, "fps": 6, "loop": true},
			"attack": {"row": 1, "count": 4, "fps": 8, "loop": false},
			"stunned": {"row": 2, "count": 2, "fps": 10, "loop": true},
			"defeat": {"row": 3, "count": 4, "fps": 5, "loop": false},
		},
	},
	"items": {
		"path": SPRITES + "items/items.png", "size": Vector2i(16, 16),
		"anims": {
			"firefly": {"row": 0, "count": 4, "fps": 8, "loop": true},
			"star": {"row": 1, "count": 4, "fps": 8, "loop": true},
			"heart": {"row": 2, "count": 4, "fps": 8, "loop": true},
			"key": {"row": 3, "count": 4, "fps": 8, "loop": true},
		},
	},
	"checkpoint": {
		"path": SPRITES + "objects/checkpoint.png", "size": Vector2i(32, 32),
		"anims": {"unlit": {"frames": [0], "fps": 8, "loop": false}, "lit": {"frames": [1, 2, 3], "fps": 8, "loop": true}},
	},
	"brazier": {
		"path": SPRITES + "objects/brazier.png", "size": Vector2i(32, 32),
		"anims": {"unlit": {"frames": [0], "fps": 8, "loop": false}, "lit": {"frames": [1, 2, 3], "fps": 8, "loop": true}},
	},
	"mushroom": {
		"path": SPRITES + "objects/bounce_mushroom.png", "size": Vector2i(32, 32),
		"anims": {"idle": {"frames": [0], "fps": 8, "loop": false}, "bounce": {"frames": [1, 2, 3, 0], "fps": 12, "loop": false}},
	},
	"moon_platform": {
		"path": SPRITES + "objects/moon_platform.png", "size": Vector2i(32, 32),
		"anims": {
			"hidden": {"frames": [0], "fps": 8, "loop": false},
			"solid": {"frames": [1], "fps": 8, "loop": false},
			"flicker": {"frames": [2], "fps": 8, "loop": false},
			"glow": {"frames": [3], "fps": 8, "loop": false},
		},
	},
	"spikes": {
		"path": SPRITES + "objects/spikes.png", "size": Vector2i(32, 32),
		"anims": {
			"bramble": {"frames": [0], "fps": 8, "loop": false},
			"crystal": {"frames": [1], "fps": 8, "loop": false},
			"ice": {"frames": [2], "fps": 8, "loop": false},
			"iron": {"frames": [3], "fps": 8, "loop": false},
		},
	},
	"gate": {
		"path": SPRITES + "objects/gate.png", "size": Vector2i(32, 64),
		"anims": {"closed": {"frames": [0], "fps": 8, "loop": false}, "open": {"frames": [0, 1, 2, 3], "fps": 10, "loop": false}},
	},
	"gate_brazier": {
		"path": SPRITES + "objects/gate_brazier.png", "size": Vector2i(32, 64),
		"anims": {"closed": {"frames": [0], "fps": 8, "loop": false}, "open": {"frames": [0, 1, 2, 3], "fps": 10, "loop": false}},
	},
	"beacon": {
		"path": SPRITES + "objects/beacon.png", "size": Vector2i(64, 64),
		"anims": {"unlit": {"frames": [0], "fps": 8, "loop": false}, "lit": {"frames": [1, 2, 3], "fps": 8, "loop": true}},
	},
	"flash_burst": {
		"path": SPRITES + "effects/flash_burst.png", "size": Vector2i(160, 160),
		"anims": {"burst": {"frames": [0, 1, 2, 3], "fps": 14, "loop": false}},
	},
	"poof": {
		"path": SPRITES + "effects/poof.png", "size": Vector2i(32, 32),
		"anims": {"poof": {"frames": [0, 1, 2, 3], "fps": 14, "loop": false}},
	},
}

const HUD_ICONS := {
	"heart_full": 0,
	"heart_empty": 1,
	"firefly": 2,
	"shard": 3,
	"shard_empty": 4,
}

static var _cache := {}


static func frames(key: String) -> SpriteFrames:
	if _cache.has(key):
		return _cache[key]
	var def: Dictionary = SHEETS[key]
	var tex: Texture2D = load(def.path)
	var size: Vector2i = def.size
	var cols := int(tex.get_width() / float(size.x))
	var sf := SpriteFrames.new()
	for anim_name in def.anims:
		var anim: Dictionary = def.anims[anim_name]
		sf.add_animation(anim_name)
		sf.set_animation_speed(anim_name, anim.fps)
		sf.set_animation_loop(anim_name, anim.loop)
		var total: int = int(anim.get("count", anim.get("frames", []).size()))
		for i in total:
			var index: int = int(anim.get("row", 0)) * cols + i
			if anim.has("frames"):
				index = anim.frames[i]
			sf.add_frame(anim_name, atlas(key, index))
	if sf.has_animation("default"):
		sf.remove_animation("default")
	_cache[key] = sf
	return sf


static func atlas(key: String, frame: int) -> AtlasTexture:
	var def: Dictionary = SHEETS[key]
	var tex: Texture2D = load(def.path)
	var size: Vector2i = def.size
	var cols := int(tex.get_width() / float(size.x))
	var at := AtlasTexture.new()
	at.atlas = tex
	at.region = Rect2((frame % cols) * size.x, (frame / cols) * size.y, size.x, size.y)
	return at


static func hud_icon(icon: String) -> AtlasTexture:
	return _ui_atlas(HUD_ICONS[icon])


static func _ui_atlas(frame: int) -> AtlasTexture:
	var at := AtlasTexture.new()
	at.atlas = load(UI + "hud_icons.png")
	at.region = Rect2(frame * 16, 0, 16, 16)
	return at


static func button_texture(button: String, pressed := false) -> Texture2D:
	var suffix := "_pressed" if pressed else ""
	return load(UI + "btn_" + button + suffix + ".png")


static func spawn_effect(key: String, parent: Node, pos: Vector2, anim := "") -> AnimatedSprite2D:
	var sprite := AnimatedSprite2D.new()
	sprite.sprite_frames = frames(key)
	sprite.animation = anim if not anim.is_empty() else frames(key).get_animation_names()[0]
	sprite.position = pos
	sprite.z_index = 20
	parent.add_child(sprite)
	sprite.play()
	sprite.animation_finished.connect(sprite.queue_free)
	return sprite
