extends Node

const SAVE_PATH := "user://battle_save.cfg"

var battle: Node


func setup(battle_scene: Node) -> void:
	battle = battle_scene


func save_current_battle() -> void:
	if not is_instance_valid(battle):
		push_error("BattleSave is not connected to battle_scene.")
		return

	var saved_data: Dictionary = {
		"stage_name": battle.get("stage_name"),
		"level_name": battle.get("level_name"),
		"terrain": battle.get("terrain"),
		"enemy_name": battle.get("enemy_name"),
		"difficulty": battle.get("difficulty"),
		"stage_index": battle.get("stage_index"),
		"stage_completed": battle.get("stage_completed"),
		"map_seed": battle.get("map_seed"),
		"map_columns": battle.get("map_columns"),
		"map_rows": battle.get("map_rows"),
		"enemy_count": battle.get("enemy_count"),
		"obstacle_density": battle.get("obstacle_density"),
		"is_boss_stage": battle.get("is_boss_stage"),
		"player_health": battle.get("player_health"),
		"player_max_health": battle.get("player_max_health"),
		"player_attack": battle.get("player_attack"),
		"player_tile": battle.get("player_tile"),
		"selected_character": battle.get("selected_character"),
		"player_dodge_chance": battle.get("player_dodge_chance"),
		"player_critical_chance": battle.get("player_critical_chance"),
		"player_defense": battle.get("player_defense"),
		"player_move_range": battle.get("player_move_range"),
		"player_attack_range": battle.get("player_attack_range"),
		"player_moved": battle.get("player_moved"),
		"player_attacked": battle.get("player_attacked"),
		"battle_over": battle.get("battle_over"),
		"obstacles": battle.get("obstacles"),
		"enemies": _get_enemy_data()
	}

	var config := ConfigFile.new()
	var error := config.load(SAVE_PATH)

	if error != OK and error != ERR_FILE_NOT_FOUND:
		push_error("Could not open battle save file.")
		return

	config.set_value("Battle", "data", saved_data)

	error = config.save(SAVE_PATH)

	if error != OK:
		push_error("Could not save battle data.")
		return

	print("Battle saved successfully.")


func _get_enemy_data() -> Array[Dictionary]:
	var enemy_data: Array[Dictionary] = []
	var battle_enemies = battle.get("enemies")

	for enemy in battle_enemies:
		if not enemy.has("unit"):
			continue

		var unit = enemy["unit"]

		if not is_instance_valid(unit):
			continue

		var script_path := ""

		if unit.get_script() != null:
			script_path = unit.get_script().resource_path

		enemy_data.append({
			"script_path": script_path,
			"health": unit.get("health"),
			"max_health": unit.get("max_health"),
			"attack_damage": unit.get("attack_damage"),
			"tile": enemy.get("tile", Vector2i.ZERO)
		})

	return enemy_data


func load_saved_battle() -> Dictionary:
	var config := ConfigFile.new()
	var error := config.load(SAVE_PATH)

	if error != OK:
		return {}

	var data = config.get_value("Battle", "data", {})

	if data is Dictionary:
		return data

	return {}


func restore_saved_battle(data: Dictionary) -> void:
	if not is_instance_valid(battle):
		push_error("BattleSave is not connected to battle_scene.")
		return

	if data.is_empty():
		data = load_saved_battle()

	if data.is_empty():
		push_warning("No saved battle found.")
		return

	for key in data:
		if key == "enemies" or key == "obstacles":
			continue

		battle.set(key, data[key])

	print("Battle data restored.")


func delete_saved_battle() -> void:
	if FileAccess.file_exists(SAVE_PATH):
		var absolute_path := ProjectSettings.globalize_path(SAVE_PATH)
		DirAccess.remove_absolute(absolute_path)

	print("Battle save deleted.")
