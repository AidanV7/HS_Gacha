extends Node

const SAVE_PATH := "user://stage_progress.cfg"
const TOTAL_STAGES := 20

var unlocked_stage: int = 0
var battle_tutorial_completed: bool = false
var gacha_tutorial_completed: bool = false
var tutorial_completed: bool = false
var stages: Array[Dictionary] = []
var map_rng := RandomNumberGenerator.new()

const DIALOGUES := {
    0: [
        {"name": "John", "side": "left", "text_color" : "#0715cd", "name_color" : "#0715cd", "sprite": "res://Assets 2/sprites/john-dialog-sprite.png", "text": "gamzee... where the hell are we?!"},
        {"name": "Gamzee", "side": "right", "text_color" : "#2B0057", "name_color" : "#2B0057", "sprite": "res://Assets 2/sprites/gamzee_dialogue_sprite.png", "text": "rElaX dUdE"},
        {"name": "Gamzee", "side" : "right", "text_color" : "#2B0057", "name_color" : "#2B0057", "sprite": "res://Assets 2/sprites/gamzee_dialogue_sprite.png", "text": "jUsT eNjoY tHe mOmeNt wHilE yOu caN :O)"},
        {"name": "John", "side": "left", "text_color" : "#0715cd", "name_color" : "#0715cd", "sprite": "res://Assets 2/sprites/john-dialog-sprite.png", "text": ". . ."},
    ]
}

func _ready() -> void:
    map_rng.randomize()
    _build_stages()
    load_progress()
    
func get_stage_dialogue(stage_index: int) -> Array:
    return DIALOGUES.get(stage_index, [])

func _build_stages() -> void:
    stages.clear()

    var stage_names: Array[String] = [
        "FIRST BLOOD",
        "BROKEN ROAD",
        "ABANDONED CAMP",
        "OUTSKIRTS ELITE",
        "FALLEN WALLS",
        "RUINED COURTYARD",
        "KINGDOM DEPTHS",
        "THE GUARDIAN",
        "FROSTBITE",
        "FROZEN PASS",
        "ICEBOUND RUINS",
        "FROST BOSS",
        "CORRUPTED GROUND",
        "DARK FOREST",
        "TWISTED FORTRESS",
        "CORRUPTION BOSS",
        "FINAL APPROACH",
        "ENDLESS WAR",
        "THE LAST DEFENSE",
        "ETERNAL STRIFE"
    ]

    var level_names: Array[String] = [
        "THE OUTSKIRTS",
        "BROKEN KINGDOM",
        "THE DEEP",
        "CORRUPTED LANDS",
        "ETERNAL STRIFE"
    ]

    for i in range(TOTAL_STAGES):
        var level_index: int = int(i / 4)
        var stage_in_level: int = i % 4
        var difficulty: int = level_index + 1

        var terrain: String = "ruins"
        match level_index:
            1:
                terrain = "ruins"
            2:
                terrain = "deep"
            3:
                terrain = "forest"
            4:
                terrain = "ruins"

        var enemy: String = "Imp"
        if difficulty >= 2:
            enemy = "Archer"
        if difficulty >= 3:
            enemy = "Crawler"
        if difficulty >= 4:
            enemy = "Lusus Brute"

        var boss: bool = stage_in_level == 3
        if i == TOTAL_STAGES - 1:
            enemy = "Vriska"

        stages.append({
            "stage_index": i,
            "level_index": level_index,
            "stage_in_level": stage_in_level,
            "level_name": level_names[level_index],
            "name": stage_names[i],
            "enemy": enemy,
            "terrain": terrain,
            "difficulty": difficulty,
            "map_columns": 16 + level_index * 2,
            "map_rows": 12 + level_index,
            "enemy_count": 2 + level_index + stage_in_level,
            "obstacle_density": 0.04 + float(level_index) * 0.025,
            "is_boss": boss,
            "map_seed": map_rng.randi()
        })


func get_stage(stage_index: int) -> Dictionary:
    if stage_index < 0 or stage_index >= stages.size():
        return {}

    return stages[stage_index]


# Get the saved random seed for a stage.
func get_stage_seed(stage_index: int) -> int:
    if stage_index < 0 or stage_index >= stages.size():
        return 0

    return int(stages[stage_index].get("map_seed", 0))


# Give a stage a new board seed after the player dies.
func regenerate_stage_map(stage_index: int) -> int:
    if stage_index < 0 or stage_index >= stages.size():
        return 0

    var new_seed := map_rng.randi()
    stages[stage_index]["map_seed"] = new_seed
    save_progress()

    print("Generated a new map seed for stage %d: %d" % [stage_index, new_seed])
    return new_seed


func has_completed_battle_tutorial() -> bool:
    return battle_tutorial_completed


func complete_battle_tutorial() -> void:
    battle_tutorial_completed = true
    _update_tutorial_completion()
    save_progress()


func has_completed_gacha_tutorial() -> bool:
    return gacha_tutorial_completed


func complete_gacha_tutorial() -> void:
    gacha_tutorial_completed = true
    _update_tutorial_completion()
    save_progress()


func has_completed_tutorial() -> bool:
    return tutorial_completed


func _update_tutorial_completion() -> void:
    tutorial_completed = battle_tutorial_completed and gacha_tutorial_completed


func reset_tutorial_progress() -> void:
    battle_tutorial_completed = false
    gacha_tutorial_completed = false
    tutorial_completed = false
    save_progress()


func is_stage_unlocked(stage_index: int) -> bool:
    return stage_index >= 0 and stage_index <= unlocked_stage


func unlock_next_stage(completed_stage_index: int) -> void:
    var next_stage: int = completed_stage_index + 1

    if next_stage > unlocked_stage and next_stage < TOTAL_STAGES:
        unlocked_stage = next_stage
        save_progress()


func save_progress() -> void:
    var config := ConfigFile.new()
    config.set_value("progress", "unlocked_stage", unlocked_stage)
    config.set_value("progress", "battle_tutorial_completed", battle_tutorial_completed)
    config.set_value("progress", "gacha_tutorial_completed", gacha_tutorial_completed)
    config.set_value("progress", "tutorial_completed", tutorial_completed)

    # Save each stage's map seed so its board stays the same.
    for i in range(stages.size()):
        config.set_value("stage_seeds", str(i), int(stages[i].get("map_seed", 0)))

    var error := config.save(SAVE_PATH)
    if error != OK:
        push_error("StageData: Could not save stage progress.")


func load_progress() -> void:
    var config := ConfigFile.new()
    var error := config.load(SAVE_PATH)

    if error != OK:
        unlocked_stage = 0
        battle_tutorial_completed = false
        gacha_tutorial_completed = false
        tutorial_completed = false
        save_progress()
        return
        
        unlocked_stage = clampi(
            int(config.get_value("progress", "unlocked_stage", 0)),
            0,
            TOTAL_STAGES - 1
            )
    var old_tutorial_completed: bool = bool(config.get_value("progress", "tutorial_completed", false))
    battle_tutorial_completed = bool(config.get_value("progress", "battle_tutorial_completed", old_tutorial_completed))
    gacha_tutorial_completed = bool(config.get_value("progress", "gacha_tutorial_completed", old_tutorial_completed))
    tutorial_completed = battle_tutorial_completed and gacha_tutorial_completed

    # Load saved map seeds. Older save files get new random seeds once.
    for i in range(stages.size()):
        var saved_seed: int = int(config.get_value("stage_seeds", str(i), 0))
        if saved_seed != 0:
            stages[i]["map_seed"] = saved_seed

    # Write any newly created seeds to the save file.
    save_progress()


func unlock_all_stages() -> void:
    unlocked_stage = TOTAL_STAGES - 1
    save_progress()
    print("StageData: All %d stages unlocked." % TOTAL_STAGES)


func reset_progress() -> void:
    unlocked_stage = 0
    battle_tutorial_completed = false
    gacha_tutorial_completed = false
    tutorial_completed = false
    save_progress()
