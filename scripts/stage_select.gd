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

const BACKGROUND_DIR := "res://Assests/backgrounds/"
const SECTION_COUNT := 5
const STAGES_PER_SECTION := 4
const HEADER_HEIGHT := 56.0

const SECTION_BACKGROUNDS: Array[Dictionary] = [
    {"file": "the_house_earth.png"},
    {"file": "skaia_1920x1080.jpg"},
    {"file": "lowas1.png"},
    {"file": "lowas2.png"},
    {"file": "lowas3.png"}
]

const NODE_LAYOUT: Array[Vector2] = [
    Vector2(0.30, 0.82),
    Vector2(0.70, 0.64),
    Vector2(0.30, 0.46),
    Vector2(0.70, 0.28)
]

const COLOR_LOCKED := Color(0.25, 0.25, 0.3)
const COLOR_OPEN := Color(0.9, 0.9, 0.95)
const COLOR_CURRENT := Color(0.741, 0.651, 0.941, 1.0)
const COLOR_DONE := Color(0.4, 0.85, 0.5)
const COLOR_BOSS_RING := Color(0.298, 0.22, 0.325, 1.0)

var selected_stage: Dictionary = {}
var main_container: VBoxContainer
var stage_scroll: ScrollContainer
var stage_list: VBoxContainer
var character_selection: PanelContainer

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

func _build_header() -> void:
	var header_panel := PanelContainer.new()
	header_panel.add_theme_stylebox_override("panel", _panel_style(PANEL, GREEN, 2))
	main_container.add_child(header_panel)
	var header := HBoxContainer.new()
	header_panel.add_child(header)
	var home_button := _make_button("←  HOME BASE", PANEL_ALT, 190, 48)
	home_button.pressed.connect(_on_home_pressed)
	header.add_child(home_button)
	var title := _make_label("STAGE SELECT", 30, TEXT)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	header.add_child(title)
	var progress_text := _make_label("STAGES: %d / %d" % [clampi(StageData.unlocked_stage + 1, 0, StageData.TOTAL_STAGES), StageData.TOTAL_STAGES], 13, MUTED)
	header.add_child(progress_text)

func _build_stage_list() -> void:
	stage_scroll = ScrollContainer.new()
	stage_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stage_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	main_container.add_child(stage_scroll)
	stage_list = VBoxContainer.new()
	stage_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stage_list.add_theme_constant_override("separation", 16)
	stage_scroll.add_child(stage_list)
	var stages: Array = StageData.stages
	for level_index in range(5):
		_build_level_section(level_index, stages)

func _build_level_section(level_index: int, stages: Array) -> void:
	var accent: Color = LEVEL_COLORS[level_index % LEVEL_COLORS.size()]
	var level_panel := PanelContainer.new()
	level_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	level_panel.add_theme_stylebox_override("panel", _panel_style(PANEL, accent, 2))
	stage_list.add_child(level_panel)
	var content := VBoxContainer.new()
	level_panel.add_child(content)
	content.add_child(_make_label("ZONE %02d" % (level_index + 1), 20, accent))
	var grid := GridContainer.new()
	grid.columns = 2
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_child(grid)
	for stage in stages:
		if int(stage.get("level_index", -1)) != level_index:
			continue
		var stage_index := int(stage.get("stage_index", -1))
		var unlocked := StageData.is_stage_unlocked(stage_index)
		var button := Button.new()
		button.custom_minimum_size = Vector2(0, 84)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.disabled = not unlocked
		button.text = _stage_button_text(stage, unlocked, bool(stage.get("is_boss", false)))
		button.pressed.connect(_on_stage_pressed.bind(stage))
		grid.add_child(button)

func _stage_button_text(stage: Dictionary, unlocked: bool, is_boss: bool) -> String:
	var index_text := "STAGE %02d" % (int(stage.get("stage_index", 0)) + 1)
	var stage_name := str(stage.get("name", "UNKNOWN"))
	if not unlocked:
		return "%s     /     %s\n[ LOCKED ]" % [index_text, stage_name]
	if is_boss:
		return "BOSS ENCOUNTER  /  %s\n%s" % [index_text, stage_name]
	return "%s     /     %s\n[ ENTER ]" % [index_text, stage_name]

    var header := HBoxContainer.new()
    margin.add_child(header)

func _on_stage_pressed(stage: Dictionary) -> void:
	if not StageData.is_stage_unlocked(int(stage.get("stage_index", 0))):
		return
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
	var selection := VBoxContainer.new()
	selection.add_theme_constant_override("separation", 18)
	character_selection.add_child(selection)
	var title := _make_label("SELECT YOUR PLAYER", 28, TEXT)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	selection.add_child(title)
	selection.add_child(_make_label("DEPLOYMENT: %s" % str(selected_stage.get("name", "UNKNOWN")), 13, GREEN))
	var character_row := HBoxContainer.new()
	character_row.alignment = BoxContainer.ALIGNMENT_CENTER
	selection.add_child(character_row)
	for character_name in CharacterProgression.get_character_names():
		var profile = CharacterProgression.get_character_profile(character_name)
		if profile == null:
			continue
		var data: Dictionary = CharacterProgression.get_character_data(character_name)
		var button := Button.new()
		button.custom_minimum_size = Vector2(270, 220)
		button.text = "%s\n\n%s\n\n%s\n\nHP: %d     ATK: %d\n\n[ SELECT ]" % [profile.character_name.to_upper(), profile.character_type.to_upper(), profile.description, int(data.get("max_hp", profile.base_hp)), int(data.get("attack", profile.base_damage))]
		button.pressed.connect(_start_battle.bind(character_name))
		character_row.add_child(button)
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
