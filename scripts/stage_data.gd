extends Node

const SAVE_PATH := "user://stage_progress.cfg"
const TOTAL_STAGES := 20

var unlocked_stage: int = 0
var stages: Array[Dictionary] = []


func _ready() -> void:
	_build_stages()
	load_progress()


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
			"map_seed": 1000 + i * 137
		})


func get_stage(stage_index: int) -> Dictionary:
	if stage_index < 0 or stage_index >= stages.size():
		return {}

	return stages[stage_index]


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

	var error := config.save(SAVE_PATH)
	if error != OK:
		push_error("StageData: Could not save stage progress.")


func load_progress() -> void:
	var config := ConfigFile.new()
	var error := config.load(SAVE_PATH)

	if error != OK:
		unlocked_stage = 0
		save_progress()
		return

	unlocked_stage = clampi(
		int(config.get_value("progress", "unlocked_stage", 0)),
		0,
		TOTAL_STAGES - 1
	)


func reset_progress() -> void:
	unlocked_stage = 0
	save_progress()
