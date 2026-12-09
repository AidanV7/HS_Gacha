extends Node

const SAVE_PATH := "user://character_progression.cfg"
const MAX_LEVEL := 20
const POINTS_PER_LEVEL := 3

const STAT_LIMITS := {
    "hp": 50,
    "damage": 50,
    "dodge": 25,
    "critical": 25,
    "movement": 4,
    "defense": 50
}

const CHARACTER_SCRIPTS := {
    "John": preload("res://scripts/characters/john.gd"),
    "Rose": preload("res://scripts/characters/rose.gd")
}

var characters: Dictionary = {}


func _ready() -> void:
    _build_characters()
    load_progress()
    _recalculate_all_stats()


func _build_characters() -> void:
    characters.clear()

    for character_name in CHARACTER_SCRIPTS.keys():
        var character_script: Script = CHARACTER_SCRIPTS[character_name]
        var profile = character_script.new()

        characters[character_name] = {
            "level": 1,
            "xp": 0,
            "xp_next": 100,
            "points": 0,

            "base_hp": profile.base_hp,
            "base_damage": profile.base_damage,
            "base_dodge": profile.base_dodge,
            "base_critical": profile.base_critical,
            "base_movement": profile.base_movement,
            "base_defense": profile.base_defense,
            "attack_range": profile.attack_range,

            "character_type": profile.character_type,
            "description": profile.description,

            "hp": 0,
            "damage": 0,
            "dodge": 0,
            "critical": 0,
            "movement": 0,
            "defense": 0,

            "max_hp": profile.base_hp,
            "attack": profile.base_damage,
            "dodge_chance": profile.base_dodge,
            "critical_chance": profile.base_critical,
            "move_range": profile.base_movement,
            "defense_value": profile.base_defense
        }


func get_character_names() -> Array[String]:
    var result: Array[String] = []

    for character_name in characters.keys():
        result.append(str(character_name))

    return result


func get_character_profile(character_name: String) -> CharacterData:
    if not CHARACTER_SCRIPTS.has(character_name):
        return null

    var character_script: Script = CHARACTER_SCRIPTS[character_name]
    return character_script.new() as CharacterData


func get_xp_required(level: int) -> int:
    return 100 + (level - 1) * 50


func award_xp(character_name: String, amount: int) -> bool:
    if not characters.has(character_name):
        return false

    var character: Dictionary = characters[character_name]

    if int(character["level"]) >= MAX_LEVEL:
        return false

    character["xp"] += maxi(0, amount)
    var leveled_up := false

    while (
        int(character["level"]) < MAX_LEVEL
        and int(character["xp"]) >= int(character["xp_next"])
    ):
        character["xp"] -= int(character["xp_next"])
        character["level"] += 1
        character["points"] += POINTS_PER_LEVEL
        character["xp_next"] = get_xp_required(
            int(character["level"])
        )
        leveled_up = true

    if int(character["level"]) >= MAX_LEVEL:
        character["xp"] = 0

    _recalculate_stats(character_name)
    save_progress()
    return leveled_up


func spend_point(character_name: String, stat_name: String) -> bool:
    if not characters.has(character_name):
        return false

    if not STAT_LIMITS.has(stat_name):
        return false

    var character: Dictionary = characters[character_name]

    if int(character["points"]) <= 0:
        return false

    if int(character[stat_name]) >= int(STAT_LIMITS[stat_name]):
        return false

    character["points"] += -1
    character[stat_name] += 1

    _recalculate_stats(character_name)
    save_progress()
    return true


func get_level(character_name: String) -> int:
    return int(characters.get(character_name, {}).get("level", 1))


func get_xp(character_name: String) -> int:
    return int(characters.get(character_name, {}).get("xp", 0))


func get_xp_next(character_name: String) -> int:
    return int(characters.get(character_name, {}).get("xp_next", 100))


func get_available_points(character_name: String) -> int:
    return int(characters.get(character_name, {}).get("points", 0))


func get_stat(character_name: String, stat_name: String) -> int:
    if not characters.has(character_name):
        return 0

    return int(characters[character_name].get(stat_name, 0))


func get_character_data(character_name: String) -> Dictionary:
    if not characters.has(character_name):
        return {}

    return characters[character_name].duplicate(true)


func _recalculate_all_stats() -> void:
    for character_name in characters.keys():
        _recalculate_stats(str(character_name))


func _recalculate_stats(character_name: String) -> void:
    if not characters.has(character_name):
        return

    var c: Dictionary = characters[character_name]

    c["max_hp"] = (
        int(c["base_hp"])
        + int(c["hp"]) * 10
        + (int(c["level"]) - 1) * 8
    )

    c["attack"] = (
        int(c["base_damage"])
        + int(c["damage"]) * 3
        + (int(c["level"]) - 1) * 2
    )

    c["dodge_chance"] = minf(
        float(c["base_dodge"]) + float(c["dodge"]) * 2.0,
        60.0
    )

    c["critical_chance"] = minf(
        float(c["base_critical"]) + float(c["critical"]) * 2.0,
        60.0
    )

    c["move_range"] = (
        int(c["base_movement"]) + int(c["movement"])
    )

    c["defense_value"] = (
        int(c["base_defense"]) + int(c["defense"]) * 2
    )


func save_progress() -> void:
    var config := ConfigFile.new()

    for character_name in characters.keys():
        config.set_value(
            "characters",
            character_name,
            characters[character_name]
        )

    var error := config.save(SAVE_PATH)

    if error != OK:
        push_error("Could not save character progression.")


func load_progress() -> void:
    var config := ConfigFile.new()

    if config.load(SAVE_PATH) != OK:
        return

    for character_name in characters.keys():
        var saved: Variant = config.get_value(
            "characters",
            character_name,
            null
        )

        if saved is Dictionary:
            var current: Dictionary = characters[character_name]

            for key in saved.keys():
                if current.has(key) and not str(key).begins_with("base_"):
                    current[key] = saved[key]

        var character: Dictionary = characters[character_name]

        character["level"] = clampi(
            int(character["level"]),
            1,
            MAX_LEVEL
        )

        character["points"] = maxi(
            0,
            int(character["points"])
        )

        character["xp"] = maxi(
            0,
            int(character["xp"])
        )

        character["xp_next"] = get_xp_required(
            int(character["level"])
        )

        if int(character["level"]) >= MAX_LEVEL:
            character["xp"] = 0


func reset_progress() -> void:
    for character_name in characters.keys():
        var character: Dictionary = characters[character_name]

        character["level"] = 1
        character["xp"] = 0
        character["xp_next"] = 100
        character["points"] = 0

        for stat in [
            "hp",
            "damage",
            "dodge",
            "critical",
            "movement",
            "defense"
        ]:
            character[stat] = 0

    _recalculate_all_stats()
    save_progress()
