
extends Node

# Save file location
const SAVE_PATH := "user://battle_save.cfg"

# Used when loading a saved battle
var load_on_next_battle: bool = false


# Save battle data
func save_battle(data: Dictionary) -> bool:
	if data.is_empty():
		push_error("Cannot save empty battle data.")
		return false

	var config := ConfigFile.new()
	config.set_value("Battle", "data", data)

	var error := config.save(SAVE_PATH)

	if error != OK:
		push_error("Could not save game. Error: %s" % error)
		return false

	print("Game saved successfully.")
	return true


# Check if a saved battle exists
func has_battle_save() -> bool:
	return not get_battle_data().is_empty()


# Get saved battle data
func get_battle_data() -> Dictionary:
	var config := ConfigFile.new()
	var error := config.load(SAVE_PATH)

	if error != OK:
		return {}

	var data: Variant = config.get_value("Battle", "data", {})

	if data is Dictionary:
		return data

	return {}


# Delete saved battle data
func clear_battle_save() -> void:
	var config := ConfigFile.new()
	config.set_value("Battle", "data", {})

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
