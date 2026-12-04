class_name Grist
extends RefCounted
## Grist static data: types, drop tables, icons. Amounts live in the GristInventory autoload.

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

static var _icons: Dictionary = {}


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
