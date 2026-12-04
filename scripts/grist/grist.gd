class_name Grist
extends RefCounted
## Grist types, drop tables and the persistent inventory (static, no autoload needed).

const SAVE_PATH := "user://grist_inventory.cfg"

const TYPES := {
	"build": {"name": "Build Grist", "color": Color("#27c3e6"), "icon": "res://assets/grist/build_grist.png"},
	"shale": {"name": "Shale", "color": Color("#8a52c9"), "icon": "res://assets/grist/shale.png"},
	"amber": {"name": "Amber", "color": Color("#f2a91c"), "icon": "res://assets/grist/amber.png"},
	"quartz": {"name": "Quartz", "color": Color("#e6e6f0"), "icon": "res://assets/grist/quartz.png"},
}
const ORDER := ["build", "shale", "amber", "quartz"]

# Per enemy: [min drops, max drops, {type: weight}]. Edit freely.
const DROP_TABLES := {
	"imp": [2, 3, {"build": 6, "quartz": 2}],
	"archer": [2, 3, {"amber": 5, "build": 3}],
	"crawler": [2, 3, {"quartz": 5, "shale": 3}],
	"lusus": [4, 5, {"shale": 4, "amber": 3, "quartz": 2, "build": 2}],
}
const DEFAULT_TABLE := [2, 3, {"build": 1, "shale": 1, "amber": 1, "quartz": 1}]

static var counts: Dictionary = {}
static var _loaded := false
static var _icons: Dictionary = {}


static func _ensure_loaded() -> void:
	if _loaded:
		return
	_loaded = true
	for t in ORDER:
		counts[t] = 0
	var config := ConfigFile.new()
	if config.load(SAVE_PATH) == OK:
		for t in ORDER:
			counts[t] = maxi(0, int(config.get_value("grist", t, 0)))


static func get_count(type: String) -> int:
	_ensure_loaded()
	return int(counts.get(type, 0))


static func add(type: String, amount: int = 1) -> void:
	_ensure_loaded()
	if not TYPES.has(type):
		return
	counts[type] = get_count(type) + amount
	_save()


static func reset() -> void:
	_loaded = true
	for t in ORDER:
		counts[t] = 0
	_save()


static func _save() -> void:
	var config := ConfigFile.new()
	for t in ORDER:
		config.set_value("grist", t, int(counts.get(t, 0)))
	config.save(SAVE_PATH)


static func get_icon(type: String) -> Texture2D:
	if not _icons.has(type):
		_icons[type] = load(TYPES[type]["icon"]) if TYPES.has(type) else null
	return _icons[type]


static func roll_drops(enemy_name: String, rng: RandomNumberGenerator) -> Array[String]:
	var key := enemy_name.to_lower()
	var table: Array = DEFAULT_TABLE
	for k in DROP_TABLES.keys():
		if key.contains(k):
			table = DROP_TABLES[k]
			break
	var weights: Dictionary = table[2]
	var total := 0
	for w in weights.values():
		total += int(w)
	var result: Array[String] = []
	for _i in range(rng.randi_range(int(table[0]), int(table[1]))):
		var roll := rng.randi_range(1, total)
		for t in weights.keys():
			roll -= int(weights[t])
			if roll <= 0:
				result.append(t)
				break
	return result
