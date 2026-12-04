extends Node

const SAVE_PATH := "user://battle_save.cfg"
var load_on_next_battle: bool = false

func save_battle(data: Dictionary) -> bool:
    if data.is_empty():
        push_error("Cannot save empty battle data.")
        return false

    var config := ConfigFile.new()
    var load_error := config.load(SAVE_PATH)
    if load_error != OK and load_error != ERR_FILE_NOT_FOUND:
        push_error("Could not read existing save before saving battle.")
        return false

    config.set_value("Battle", "data", data)
    config.set_value("Weapons", "data", WeaponManager.get_save_data())

    var error := config.save(SAVE_PATH)
    if error != OK:
        push_error("Could not save game. Error: %s" % error)
        return false

    print("Game and weapon data saved successfully.")
    return true

func save_weapon_data(data: Dictionary) -> bool:
    var config := ConfigFile.new()
    var load_error := config.load(SAVE_PATH)
    if load_error != OK and load_error != ERR_FILE_NOT_FOUND:
        push_error("Could not read save before saving weapon data.")
        return false

    config.set_value("Weapons", "data", data)
    var error := config.save(SAVE_PATH)
    if error != OK:
        push_error("Could not save weapon data. Error: %s" % error)
        return false
    return true

func load_weapon_data() -> void:
    var config := ConfigFile.new()
    if config.load(SAVE_PATH) != OK:
        WeaponManager.reset_for_new_game()
        return

    var data: Variant = config.get_value("Weapons", "data", {})
    if data is Dictionary and not data.is_empty():
        WeaponManager.load_save_data(data)
    else:
        # Give older saves the starter weapons.
        WeaponManager.reset_for_new_game()

func has_battle_save() -> bool:
    return not get_battle_data().is_empty()

func get_battle_data() -> Dictionary:
    var config := ConfigFile.new()
    if config.load(SAVE_PATH) != OK:
        return {}

    var data: Variant = config.get_value("Battle", "data", {})
    if data is Dictionary:
        return data
    return {}

func clear_battle_save() -> void:
    # Clear the battle save but keep weapons.
    clear_battle_progress()

func clear_battle_progress() -> void:
    var config := ConfigFile.new()
    var load_error := config.load(SAVE_PATH)
    if load_error != OK and load_error != ERR_FILE_NOT_FOUND:
        push_error("Could not read save before clearing battle progress.")
        return

    config.set_value("Battle", "data", {})
    var error := config.save(SAVE_PATH)
    if error != OK:
        push_error("Could not clear battle progress. Error: %s" % error)
        return
    print("Battle checkpoint cleared. Weapon data preserved.")

func start_new_game() -> void:
    load_on_next_battle = false
    clear_battle_save()

    if StageData.has_method("reset_progress"):
        StageData.reset_progress()

    CharacterProgression.reset_progress()
    WeaponManager.reset_for_new_game()
