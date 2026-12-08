extends Node

const SAVE_PATH := "user://battle_save.cfg"
const HOME_BASE_FURNITURE_SAVE_PATH := "user://home_base_furniture.cfg"
const HOME_BASE_SCENE_PATH := "res://scenes/home_base.tscn"
const BATTLE_SCENE_PATH := "res://scenes/battle_scene.tscn"

var load_on_next_battle: bool = false


func save_game(current_scene: Node) -> bool:
	if not is_instance_valid(current_scene):
		push_error("Cannot save because there is no active scene.")
		return false

	var scene_path := current_scene.scene_file_path
	if scene_path.is_empty():
		push_error("Cannot save: the active scene has no scene file path.")
		return false

	if current_scene.has_method("save_current_battle"):
		current_scene.save_current_battle()
	elif current_scene.has_method("save_furniture"):
		current_scene.save_furniture()

	# These systems also keep their own save files.
	if is_instance_valid(WeaponManager):
		save_weapon_data(WeaponManager.get_save_data())
	if is_instance_valid(CharacterProgression):
		CharacterProgression.save_progress()
	if is_instance_valid(StageData):
		StageData.save_progress()

	var config := ConfigFile.new()
	var load_error := config.load(SAVE_PATH)
	if load_error != OK and load_error != ERR_FILE_NOT_FOUND:
		push_error("Could not read existing save before saving game.")
		return false

	config.set_value("Game", "last_scene", scene_path)
	config.set_value("Weapons", "data", WeaponManager.get_save_data())

	var error := config.save(SAVE_PATH)
	if error != OK:
		push_error("Could not save game. Error: %s" % error)
		return false

	print("Game saved. Last scene: ", scene_path)
	return true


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
<<<<<<< Updated upstream
=======
	config.set_value("Game", "last_scene", BATTLE_SCENE_PATH)
>>>>>>> Stashed changes

	var error := config.save(SAVE_PATH)

	if error != OK:
		push_error("Could not save battle. Error: %s" % error)
		return false

<<<<<<< Updated upstream
	print("Game and weapon data saved successfully.")
=======
	print("Battle and weapon data saved successfully.")
>>>>>>> Stashed changes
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
<<<<<<< Updated upstream
		return false

	return true
=======
	return error == OK
>>>>>>> Stashed changes


func load_weapon_data() -> void:
	var config := ConfigFile.new()

	if config.load(SAVE_PATH) != OK:
		WeaponManager.reset_for_new_game()
		return

	var weapon_data: Variant = config.get_value("Weapons", "data", {})

	if weapon_data is Dictionary and not weapon_data.is_empty():
		WeaponManager.load_save_data(weapon_data)
	else:
		WeaponManager.reset_for_new_game()


<<<<<<< Updated upstream
func has_battle_save() -> bool:
	return not get_battle_data().is_empty()
=======
func has_game_save() -> bool:
	return not get_last_scene().is_empty()


func get_last_scene() -> String:
	var config := ConfigFile.new()
	if config.load(SAVE_PATH) != OK:
		return ""

	return str(config.get_value("Game", "last_scene", ""))
>>>>>>> Stashed changes


func get_battle_data() -> Dictionary:
	var config := ConfigFile.new()

	if config.load(SAVE_PATH) != OK:
		return {}

	var data: Variant = config.get_value("Battle", "data", {})

	if data is Dictionary:
		return data

	return {}


func has_battle_save() -> bool:
	return not get_battle_data().is_empty()


func clear_battle_save() -> void:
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
<<<<<<< Updated upstream
	clear_battle_save()
=======
	clear_battle_progress()
	clear_home_base_furniture()
>>>>>>> Stashed changes

	if StageData.has_method("reset_progress"):
		StageData.reset_progress()

	CharacterProgression.reset_progress()
	WeaponManager.reset_for_new_game()
<<<<<<< Updated upstream
=======

	var config := ConfigFile.new()
	config.set_value("Game", "last_scene", HOME_BASE_SCENE_PATH)
	config.set_value("Weapons", "data", WeaponManager.get_save_data())
	var error := config.save(SAVE_PATH)
	if error != OK:
		push_error("Could not create new game save.")


func clear_home_base_furniture() -> void:
	var absolute_path := ProjectSettings.globalize_path(HOME_BASE_FURNITURE_SAVE_PATH)

	if not FileAccess.file_exists(HOME_BASE_FURNITURE_SAVE_PATH):
		return

	var error := DirAccess.remove_absolute(absolute_path)
	if error != OK:
		push_error("Could not reset home base furniture. Error: %s" % error)
		return

	print("Home base furniture reset for new game.")
>>>>>>> Stashed changes
