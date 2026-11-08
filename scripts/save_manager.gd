extends Node

const SAVE_PATH := "user://game_save.cfg"

var load_on_next_battle: bool = false


func save_battle(data: Dictionary) -> void:
	var config := ConfigFile.new()
	config.set_value("save", "battle", data)

	var error := config.save(SAVE_PATH)
	if error != OK:
		push_error("Could not save game. Error: %s" % error)


func has_battle_save() -> bool:
	var config := ConfigFile.new()

	if config.load(SAVE_PATH) != OK:
		return false

	var data: Variant = config.get_value("save", "battle", {})
	return data is Dictionary and not data.is_empty()


func get_battle_data() -> Dictionary:
	var config := ConfigFile.new()

	if config.load(SAVE_PATH) != OK:
		return {}

	var data: Variant = config.get_value("save", "battle", {})

	if data is Dictionary:
		return data

	return {}


func clear_battle_save() -> void:
	var config := ConfigFile.new()
	config.set_value("save", "battle", {})

	var error := config.save(SAVE_PATH)
	if error != OK:
		push_error("Could not clear saved game.")


func start_new_game() -> void:
	load_on_next_battle = false
	clear_battle_save()

	if StageData.has_method("reset_progress"):
		StageData.reset_progress()

	CharacterProgression.reset_progress()
