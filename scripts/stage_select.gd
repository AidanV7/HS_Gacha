extends Control

const BATTLE_SCENE: PackedScene = preload("res://scenes/battle_scene.tscn")
const HOME_BASE_PATH: String = "res://scenes/home_base2.tscn"

const BG := Color("#090b10")
const PANEL := Color("#171b22")
const PANEL_ALT := Color("#222832")
const TEXT := Color("#f2f2f2")
const MUTED := Color("#aeb5c0")
const GREEN := Color("#00e371")
const LEVEL_COLORS: Array[Color] = [
	Color("#0715cd"),
	Color("#008c45"),
	Color("#b536da"),
	Color("#e34b4b"),
	Color("#f2a400")
]

var selected_stage: Dictionary = {}
var main_container: VBoxContainer
var stage_scroll: ScrollContainer
var stage_list: VBoxContainer
var character_selection: PanelContainer
var continue_button: Button


func _ready() -> void:
	MusicManager.play_main_theme()
	_build_interface()


func _build_interface() -> void:
	for child in get_children():
		child.queue_free()

	var background := ColorRect.new()
	background.color = BG
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(background)

	var top_accent := ColorRect.new()
	top_accent.color = GREEN
	top_accent.anchor_right = 1.0
	top_accent.offset_bottom = 5.0
	top_accent.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(top_accent)

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 34)
	margin.add_theme_constant_override("margin_right", 34)
	margin.add_theme_constant_override("margin_top", 22)
	margin.add_theme_constant_override("margin_bottom", 24)
	add_child(margin)

	main_container = VBoxContainer.new()
	main_container.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	main_container.size_flags_vertical = Control.SIZE_EXPAND_FILL
	main_container.add_theme_constant_override("separation", 18)
	margin.add_child(main_container)

	_build_header()
	_build_stage_list()


func _reset_stage_scroll() -> void:
	if is_instance_valid(stage_scroll):
		stage_scroll.scroll_vertical = 0
		stage_scroll.scroll_horizontal = 0


func _build_header() -> void:
	var header_panel := PanelContainer.new()
	header_panel.add_theme_stylebox_override("panel", _panel_style(PANEL, GREEN, 2))
	main_container.add_child(header_panel)

	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 18)
	header_panel.add_child(header)

	var home_button := _make_button("←  HOME BASE", PANEL_ALT, 190, 48)
	home_button.pressed.connect(_on_home_pressed)
	header.add_child(home_button)

	var title_stack := VBoxContainer.new()
	title_stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_stack.alignment = BoxContainer.ALIGNMENT_CENTER
	title_stack.add_theme_constant_override("separation", 2)
	header.add_child(title_stack)

	var title := _make_label("STAGE SELECT", 30, TEXT)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_stack.add_child(title)

	var subtitle := _make_label("CHOOSE YOUR NEXT DEPLOYMENT", 11, GREEN)
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_stack.add_child(subtitle)

	var progress_text := _make_label(
		"STAGES: %d / %d" % [clampi(StageData.unlocked_stage + 1, 0, StageData.TOTAL_STAGES), StageData.TOTAL_STAGES],
		13,
		MUTED
	)
	progress_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	progress_text.custom_minimum_size.x = 190
	header.add_child(progress_text)


func _build_stage_list() -> void:
	if SaveManager.has_battle_save():
		var saved_data: Dictionary = SaveManager.get_battle_data()
		var continue_panel := PanelContainer.new()
		continue_panel.add_theme_stylebox_override("panel", _panel_style(Color("#202c2b"), GREEN, 1))
		main_container.add_child(continue_panel)

		var continue_row := HBoxContainer.new()
		continue_row.add_theme_constant_override("separation", 14)
		continue_panel.add_child(continue_row)

		var continue_info := VBoxContainer.new()
		continue_info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		continue_row.add_child(continue_info)
		continue_info.add_child(_make_label("BATTLE IN PROGRESS", 14, GREEN))
		continue_info.add_child(_make_label(str(saved_data.get("stage_name", "SAVED BATTLE")), 18, TEXT))

		var resume_button := _make_button("CONTINUE BATTLE  →", Color("#145c3b"), 220, 48)
		resume_button.pressed.connect(_resume_saved_battle)
		continue_row.add_child(resume_button)

	stage_scroll = ScrollContainer.new()
	stage_scroll.name = "StageScroll"
	stage_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stage_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stage_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	main_container.add_child(stage_scroll)

	# Keep the stage column centered and prevent it from exceeding the viewport.
	var stage_center := CenterContainer.new()
	stage_center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stage_center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stage_scroll.add_child(stage_center)

	stage_list = VBoxContainer.new()
	stage_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stage_list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stage_list.add_theme_constant_override("separation", 16)
	stage_center.add_child(stage_list)
	call_deferred("_reset_stage_scroll")

	if not StageData.has_method("get_stage"):
		push_error("StageData is missing get_stage().")
		return

	var stages: Array = StageData.stages
	for level_index in range(5):
		_build_level_section(level_index, stages)


func _build_level_section(level_index: int, stages: Array) -> void:
	var accent: Color = LEVEL_COLORS[level_index % LEVEL_COLORS.size()]
	var level_panel := PanelContainer.new()
	level_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	level_panel.add_theme_stylebox_override("panel", _panel_style(PANEL, accent, 2))
	stage_list.add_child(level_panel)

	var level_content := VBoxContainer.new()
	level_content.add_theme_constant_override("separation", 10)
	level_panel.add_child(level_content)

	var heading_column := VBoxContainer.new()
	heading_column.add_theme_constant_override("separation", 4)
	level_content.add_child(heading_column)

	var heading_row := HBoxContainer.new()
	heading_column.add_child(heading_row)

	var level_title := _make_label("ZONE %02d" % (level_index + 1), 20, accent)
	level_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	heading_row.add_child(level_title)

	var level_name := ""
	var level_unlocked := 0
	var level_total := 0
	for stage in stages:
		if int(stage.get("level_index", -1)) == level_index:
			level_total += 1
			if StageData.is_stage_unlocked(int(stage.get("stage_index", -1))):
				level_unlocked += 1
			if level_name.is_empty():
				level_name = str(stage.get("level_name", "UNKNOWN ZONE"))

	var level_meta := HBoxContainer.new()
	level_meta.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	heading_column.add_child(level_meta)
	var level_name_label := _make_label(level_name.to_upper(), 12, MUTED)
	level_name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	level_meta.add_child(level_name_label)
	var level_progress := _make_label("%d / %d OPEN" % [level_unlocked, level_total], 11, TEXT)
	level_progress.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	level_meta.add_child(level_progress)

	var separator := ColorRect.new()
	separator.color = accent
	separator.custom_minimum_size.y = 2
	separator.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	level_content.add_child(separator)

	var grid_center := CenterContainer.new()
	grid_center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	level_content.add_child(grid_center)

	var grid := GridContainer.new()
	# Two flexible columns keep long stage names inside the available window width.
	grid.columns = 2
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	grid_center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid_center.add_child(grid)

	for stage in stages:
		if int(stage.get("level_index", -1)) != level_index:
			continue

		var stage_index := int(stage.get("stage_index", -1))
		var unlocked := StageData.is_stage_unlocked(stage_index)
		var is_boss := bool(stage.get("is_boss", false))
		var stage_button := Button.new()
		stage_button.custom_minimum_size = Vector2(0, 84)
		stage_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		stage_button.disabled = not unlocked
		stage_button.text = _stage_button_text(stage, unlocked, is_boss)
		stage_button.add_theme_font_size_override("font_size", 15)
		stage_button.add_theme_color_override("font_color", TEXT if unlocked else Color("#78808d"))
		stage_button.add_theme_color_override("font_hover_color", TEXT)
		stage_button.add_theme_stylebox_override("normal", _panel_style(PANEL_ALT if unlocked else Color("#141820"), accent if unlocked else Color("#343a46"), 1))
		stage_button.add_theme_stylebox_override("hover", _panel_style(Color("#2b3441"), GREEN, 2))
		stage_button.add_theme_stylebox_override("pressed", _panel_style(Color("#14261f"), GREEN, 2))
		stage_button.add_theme_stylebox_override("disabled", _panel_style(Color("#141820"), Color("#343a46"), 1))
		stage_button.pressed.connect(_on_stage_pressed.bind(stage))
		grid.add_child(stage_button)


func _stage_button_text(stage: Dictionary, unlocked: bool, is_boss: bool) -> String:
	var index_text := "STAGE %02d" % (int(stage.get("stage_index", 0)) + 1)
	var stage_name := str(stage.get("name", "UNKNOWN"))
	if not unlocked:
		return "%s     /     %s\n[ LOCKED ]" % [index_text, stage_name]
	if is_boss:
		return "BOSS ENCOUNTER  /  %s\n%s" % [index_text, stage_name]
	return "%s     /     %s\n[ ENTER ]" % [index_text, stage_name]


func _on_stage_pressed(stage: Dictionary) -> void:
	selected_stage = stage
	if is_instance_valid(stage_scroll):
		stage_scroll.visible = false
	_show_character_selection()


func _show_character_selection() -> void:
	if is_instance_valid(character_selection):
		character_selection.queue_free()

	character_selection = PanelContainer.new()
	character_selection.name = "CharacterSelection"
	character_selection.size_flags_vertical = Control.SIZE_EXPAND_FILL
	character_selection.add_theme_stylebox_override("panel", _panel_style(PANEL, GREEN, 2))
	main_container.add_child(character_selection)

	var center := CenterContainer.new()
	center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	character_selection.add_child(center)

	var selection := VBoxContainer.new()
	selection.custom_minimum_size = Vector2(620, 0)
	selection.add_theme_constant_override("separation", 18)
	center.add_child(selection)

	var title := _make_label("SELECT YOUR PLAYER", 28, TEXT)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	selection.add_child(title)

	var stage_label := _make_label(
		"DEPLOYMENT: %s" % str(selected_stage.get("name", "UNKNOWN")),
		13,
		GREEN
	)
	stage_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	selection.add_child(stage_label)

	var saved_data: Dictionary = SaveManager.get_battle_data()
	if not saved_data.is_empty() and int(saved_data.get("stage_index", -1)) == int(selected_stage.get("stage_index", -2)):
		var restart_note := _make_label("A saved battle exists for this stage. Selecting a player restarts it.", 12, MUTED)
		restart_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		restart_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		selection.add_child(restart_note)

	var character_row := HBoxContainer.new()
	character_row.alignment = BoxContainer.ALIGNMENT_CENTER
	character_row.add_theme_constant_override("separation", 18)
	selection.add_child(character_row)

	for character_name in CharacterProgression.get_character_names():
		var profile = CharacterProgression.get_character_profile(character_name)
		if profile == null:
			continue

		var data: Dictionary = CharacterProgression.get_character_data(character_name)
		var is_john := str(character_name).to_lower() == "john"
		var character_color := Color("#0715cd") if is_john else Color("#b536da")

		var character_button := Button.new()
		character_button.custom_minimum_size = Vector2(270, 220)
		character_button.text = "%s\n\n%s\n\n%s\n\nHP: %d     ATK: %d\n\n[ SELECT ]" % [
			profile.character_name.to_upper(),
			profile.character_type.to_upper(),
			profile.description,
			int(data.get("max_hp", profile.base_hp)),
			int(data.get("attack", profile.base_damage))
		]
		character_button.add_theme_font_size_override("font_size", 15)
		character_button.add_theme_color_override("font_color", TEXT)
		character_button.add_theme_stylebox_override("normal", _panel_style(PANEL_ALT, character_color, 2))
		character_button.add_theme_stylebox_override("hover", _panel_style(Color("#30394a"), character_color.lightened(0.25), 3))
		character_button.add_theme_stylebox_override("pressed", _panel_style(Color("#172c2a"), GREEN, 2))
		character_button.pressed.connect(_start_battle.bind(character_name))
		character_row.add_child(character_button)

	var back_button := _make_button("←  BACK TO STAGES", PANEL_ALT, 230, 46)
	back_button.pressed.connect(_back_to_stages)
	selection.add_child(back_button)


func _back_to_stages() -> void:
	if is_instance_valid(character_selection):
		character_selection.queue_free()
		character_selection = null
	if is_instance_valid(stage_scroll):
		stage_scroll.visible = true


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


func _on_home_pressed() -> void:
	var error := get_tree().change_scene_to_file(HOME_BASE_PATH)
	if error != OK:
		push_error("Could not return to home base: " + HOME_BASE_PATH)


func _make_label(value: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = value
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	return label


func _make_button(value: String, color: Color, width: float, height: float) -> Button:
	var button := Button.new()
	button.text = value
	button.custom_minimum_size = Vector2(width, height)
	button.add_theme_font_size_override("font_size", 13)
	button.add_theme_color_override("font_color", TEXT)
	button.add_theme_stylebox_override("normal", _panel_style(color, color.lightened(0.12), 1))
	button.add_theme_stylebox_override("hover", _panel_style(color.lightened(0.12), GREEN, 2))
	button.add_theme_stylebox_override("pressed", _panel_style(color.darkened(0.15), GREEN, 2))
	return button


func _panel_style(fill: Color, border: Color, border_width: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.set_border_width_all(border_width)
	style.set_corner_radius_all(0)
	style.content_margin_left = 14
	style.content_margin_right = 14
	style.content_margin_top = 12
	style.content_margin_bottom = 12
	return style
