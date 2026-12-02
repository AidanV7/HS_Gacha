
extends Control

const BATTLE_SCENE: PackedScene = preload("res://scenes/battle_scene.tscn")
const HOME_BASE_PATH := "res://scenes/home_base2.tscn"
const TUTORIAL_SCENE_PATH := "res://scenes/tutorial_scene.tscn"

var selected_stage: Dictionary = {}
var home_button: Button
var main_container: VBoxContainer


func _ready() -> void:
	_build_stage_select()


func _build_stage_select() -> void:
	main_container = VBoxContainer.new()
	main_container.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	main_container.add_theme_constant_override("separation", 12)
	main_container.add_theme_constant_override("margin_left", 24)
	main_container.add_theme_constant_override("margin_right", 24)
	main_container.add_theme_constant_override("margin_top", 20)
	main_container.add_theme_constant_override("margin_bottom", 20)
	add_child(main_container)

	var header := HBoxContainer.new()
	main_container.add_child(header)

	home_button = Button.new()
	home_button.text = "BACK TO HOME BASE"
	home_button.custom_minimum_size = Vector2(190, 42)
	home_button.pressed.connect(_on_home_pressed)
	header.add_child(home_button)

	var title := Label.new()
	title.text = "SELECT A STAGE"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 28)
	header.add_child(title)

	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(190, 1)
	header.add_child(spacer)

	_build_stage_list()


func _build_stage_list() -> void:

	# Continue saved battle
	if SaveManager.has_battle_save():
		var saved_data: Dictionary = SaveManager.get_battle_data()

		var continue_button := Button.new()
		continue_button.name = "ContinueBattleButton"
		continue_button.text = "CONTINUE: %s" % str(saved_data.get("stage_name", "SAVED BATTLE"))
		continue_button.custom_minimum_size = Vector2(0, 58)
		continue_button.pressed.connect(_resume_saved_battle)
		main_container.add_child(continue_button)

	# Tutorial button
	var tutorial_button := Button.new()
	tutorial_button.name = "TutorialButton"

	if StageData.has_completed_tutorial():
		tutorial_button.text = "TUTORIAL - COMPLETED (REPLAY)"
	else:
		tutorial_button.text = "TUTORIAL - NOT COMPLETED"

	tutorial_button.custom_minimum_size = Vector2(0, 65)
	tutorial_button.add_theme_font_size_override("font_size", 20)
	tutorial_button.pressed.connect(_on_tutorial_pressed)
	main_container.add_child(tutorial_button)

	# Regular stages
	var scroll := ScrollContainer.new()
	scroll.name = "StageScroll"
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	main_container.add_child(scroll)

	var stage_list := VBoxContainer.new()
	stage_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stage_list.add_theme_constant_override("separation", 14)
	scroll.add_child(stage_list)

	if not StageData.has_method("get_stage"):
		push_error("StageData is missing get_stage().")
		return

	var stages: Array = StageData.stages

	for level_index in range(5):

		var level_box := VBoxContainer.new()
		level_box.add_theme_constant_override("separation", 6)
		stage_list.add_child(level_box)

		var level_title := Label.new()
		level_title.text = "LEVEL %d" % (level_index + 1)
		level_title.add_theme_font_size_override("font_size", 21)
		level_box.add_child(level_title)

		var stage_grid := GridContainer.new()
		stage_grid.columns = 4
		stage_grid.add_theme_constant_override("h_separation", 10)
		stage_grid.add_theme_constant_override("v_separation", 10)
		level_box.add_child(stage_grid)

		for stage in stages:

			if int(stage.get("level_index", 0)) != level_index:
				continue

			var stage_index := int(stage.get("stage_index", 0))
			var stage_button := Button.new()
			var unlocked := StageData.is_stage_unlocked(stage_index)

			stage_button.text = str(stage.get("name", "STAGE"))
			stage_button.custom_minimum_size = Vector2(180, 70)
			stage_button.disabled = not unlocked

			if not unlocked:
				stage_button.text += "\nLOCKED"

			stage_button.pressed.connect(_on_stage_pressed.bind(stage))
			stage_grid.add_child(stage_button)


# Open tutorial
func _on_tutorial_pressed() -> void:

	var error := get_tree().change_scene_to_file(TUTORIAL_SCENE_PATH)

	if error != OK:
		push_error("Could not load tutorial scene: " + TUTORIAL_SCENE_PATH)


# Select regular stage
func _on_stage_pressed(stage: Dictionary) -> void:

	selected_stage = stage

	var scroll := main_container.get_node_or_null("StageScroll")

	if scroll:
		scroll.queue_free()

	var tutorial_button := main_container.get_node_or_null("TutorialButton")
	if tutorial_button:
		tutorial_button.queue_free()

	var continue_button := main_container.get_node_or_null("ContinueBattleButton")
	if continue_button:
		continue_button.queue_free()

	_show_character_selection()


# Character selection
func _show_character_selection() -> void:

	var selection := VBoxContainer.new()
	selection.name = "CharacterSelection"
	selection.size_flags_vertical = Control.SIZE_EXPAND_FILL
	selection.alignment = BoxContainer.ALIGNMENT_CENTER
	selection.add_theme_constant_override("separation", 20)
	main_container.add_child(selection)

	var title := Label.new()
	title.text = "CHOOSE YOUR CHARACTER"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 32)
	selection.add_child(title)

	var stage_label := Label.new()
	stage_label.text = "STAGE: " + str(selected_stage.get("name", "UNKNOWN"))
	stage_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	selection.add_child(stage_label)

	var saved_data: Dictionary = SaveManager.get_battle_data()

	if not saved_data.is_empty() and int(saved_data.get("stage_index", -1)) == int(selected_stage.get("stage_index", -2)):

		var restart_note := Label.new()
		restart_note.text = "A saved battle exists for this stage. Choosing a character will restart it from the beginning."
		restart_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		restart_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		selection.add_child(restart_note)

	var character_row := HBoxContainer.new()
	character_row.alignment = BoxContainer.ALIGNMENT_CENTER
	character_row.add_theme_constant_override("separation", 30)
	selection.add_child(character_row)

	for character_name in CharacterProgression.get_character_names():

		var profile := CharacterProgression.get_character_profile(character_name)

		if profile == null:
			continue

		var data: Dictionary = CharacterProgression.get_character_data(character_name)

		var character_button := Button.new()

		character_button.text = (
			"%s\n\n%s\n\n%s\n\nHP: %d  ATK: %d" % [
				profile.character_name.to_upper(),
				profile.character_type.to_upper(),
				profile.description,
				int(data.get("max_hp", profile.base_hp)),
				int(data.get("attack", profile.base_damage))
			]
		)

		character_button.custom_minimum_size = Vector2(250, 220)
		character_button.add_theme_font_size_override("font_size", 18)
		character_button.pressed.connect(_start_battle.bind(character_name))
		character_row.add_child(character_button)

	var back_button := Button.new()
	back_button.text = "BACK TO STAGES"
	back_button.custom_minimum_size = Vector2(220, 50)
	back_button.pressed.connect(_back_to_stages)
	selection.add_child(back_button)


func _back_to_stages() -> void:

	var selection := main_container.get_node_or_null("CharacterSelection")

	if selection:
		selection.queue_free()

	_build_stage_list()


# Start regular battle
func _start_battle(character_name: String) -> void:

	SaveManager.clear_battle_progress()
	SaveManager.load_on_next_battle = false

	var battle := BATTLE_SCENE.instantiate()

	if battle == null:
		push_error("Could not create battle scene.")
		return

	get_tree().root.add_child(battle)

	if not battle.has_method("setup_stage"):
		push_error("Battle scene is missing setup_stage().")
		battle.queue_free()
		return

	if not battle.has_method("setup_character"):
		push_error("Battle scene is missing setup_character().")
		battle.queue_free()
		return

	battle.setup_stage(selected_stage)
	battle.setup_character(character_name)

	get_tree().current_scene = battle
	queue_free()


# Continue saved battle
func _resume_saved_battle() -> void:

	var saved_data: Dictionary = SaveManager.get_battle_data()

	if saved_data.is_empty():
		return

	var saved_stage_index := int(saved_data.get("stage_index", -1))
	var saved_stage: Dictionary = StageData.get_stage(saved_stage_index)

	if saved_stage.is_empty():
		push_error("The saved stage could not be found.")
		return

	var character_name := str(saved_data.get("selected_character", "John"))

	var battle := BATTLE_SCENE.instantiate()

	if battle == null:
		push_error("Could not create battle scene.")
		return

	get_tree().root.add_child(battle)

	battle.setup_stage(saved_stage)
	battle.setup_character(character_name)
	battle.restore_saved_battle(saved_data)

	get_tree().current_scene = battle
	queue_free()


# Return home
func _on_home_pressed() -> void:

	var error := get_tree().change_scene_to_file(HOME_BASE_PATH)

	if error != OK:
		push_error("Could not return to home base: " + HOME_BASE_PATH)
