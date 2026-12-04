extends Node

# Save file location
const SAVE_PATH := "user://battle_save.cfg"

# Used when loading a saved battle
var load_on_next_battle: bool = false

func _open_config() -> ConfigFile:
	var config := ConfigFile.new()
	config.load(SAVE_PATH)
	return config
# Save battle data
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

	print("Game saved successfully.")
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


# Check if a saved battle exists
func load_weapon_data() -> void:
	var config := ConfigFile.new()
	if config.load(SAVE_PATH) != OK:
		WeaponManager.reset_for_new_game()
		return

	var data: Variant = config.get_value("Weapons", "data", {})
	if data is Dictionary and not data.is_empty():
		WeaponManager.load_save_data(data)
	else:
		# Existing saves made before the weapon system receive starter equipment.
		WeaponManager.reset_for_new_game()


func has_battle_save() -> bool:
	return not get_battle_data().is_empty()

func save_grist(counts: Dictionary) -> void:
	var config := _open_config()
	config.set_value("save", "grist", counts)

	var error := config.save(SAVE_PATH)
	if error != OK:
		push_error("Could not save grist. Error: %s" % error)


func get_grist_data() -> Dictionary:
	var config := ConfigFile.new()
	if config.load(SAVE_PATH) != OK:
		return {}

	var data: Variant = config.get_value("save", "grist", {})
	if data is Dictionary:
		return data

	return {}

# Get saved battle data
func get_battle_data() -> Dictionary:
	var config := ConfigFile.new()
	var error := config.load(SAVE_PATH)

	if error != OK:
		if config.load(SAVE_PATH) != OK:
			return {}

	var data: Variant = config.get_value("Battle", "data", {})

	if data is Dictionary:
		return data

	return {}


# Delete saved battle data
func clear_battle_save() -> void:
	var config := ConfigFile.new()
	config.set_value("Battle", "data", {})

	config.set_value("Weapons", "data", {})
	var error := config.save(SAVE_PATH)

	if error != OK:
		push_error("Could not clear saved game. Error: %s" % error)
		return

	print("Saved game cleared.")


# Start a new game
func start_new_game() -> void:
	load_on_next_battle = false
	clear_battle_save()

	if StageData.has_method("reset_progress"):
		StageData.reset_progress()

	CharacterProgression.reset_progress()
	WeaponManager.reset_for_new_game()
