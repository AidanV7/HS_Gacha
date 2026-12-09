extends Control

const BATTLE_SCENE: PackedScene = preload("res://scenes/battle_scene.tscn")
const HOME_BASE_PATH := "res://scenes/home_base2.tscn"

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
var map_root: VBoxContainer
var map_area: Control
var link_layer: Control
var node_layer: Control
var tooltip: PanelContainer
var tooltip_label: Label
var selection_layer: Control
var node_points: Array[Vector2] = []

func _ready() -> void:
    var backdrop := ColorRect.new()
    backdrop.color = Color(0.04, 0.04, 0.07)
    backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
    add_child(backdrop)

    _build_map()

func _build_map() -> void:
    map_root = VBoxContainer.new()
    map_root.set_anchors_preset(Control.PRESET_FULL_RECT)
    map_root.add_theme_constant_override("separation", 0)
    add_child(map_root)

    _build_header()

    map_area = Control.new()
    map_area.name = "MapArea"
    map_area.size_flags_vertical = Control.SIZE_EXPAND_FILL
    map_area.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    map_area.clip_contents = true
    map_root.add_child(map_area)

    _build_sections()

    link_layer = Control.new()
    link_layer.name = "LinkLayer"
    link_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
    link_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
    link_layer.draw.connect(_draw_links)
    link_layer.resized.connect(link_layer.queue_redraw)
    map_area.add_child(link_layer)

    node_layer = Control.new()
    node_layer.name = "NodeLayer"
    node_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
    node_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
    map_area.add_child(node_layer)

    _build_nodes()
    _build_tooltip()

func _build_header() -> void:
    var margin := MarginContainer.new()
    margin.custom_minimum_size = Vector2(0, HEADER_HEIGHT)
    margin.add_theme_constant_override("margin_left", 12)
    margin.add_theme_constant_override("margin_right", 12)
    margin.add_theme_constant_override("margin_top", 7)
    margin.add_theme_constant_override("margin_bottom", 7)
    map_root.add_child(margin)

    var header := HBoxContainer.new()
    margin.add_child(header)

    var home_button := Button.new()
    home_button.text = "BACK TO HOME BASE"
    home_button.custom_minimum_size = Vector2(190, 0)
    home_button.pressed.connect(_on_home_pressed)
    header.add_child(home_button)

    var title := Label.new()
    title.text = "SELECT A STAGE"
    title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    title.add_theme_font_size_override("font_size", 28)
    header.add_child(title)

    if SaveManager.has_battle_save():
        var saved_data: Dictionary = SaveManager.get_battle_data()
        var continue_button := Button.new()
        continue_button.name = "ContinueBattleButton"
        continue_button.text = "CONTINUE: %s" % str(saved_data.get("stage_name", "SAVED BATTLE"))
        continue_button.custom_minimum_size = Vector2(190, 0)
        continue_button.pressed.connect(_resume_saved_battle)
        header.add_child(continue_button)
    else:
        var spacer := Control.new()
        spacer.custom_minimum_size = Vector2(190, 0)
        header.add_child(spacer)

func _build_sections() -> void:
    var row := HBoxContainer.new()
    row.name = "Sections"
    row.set_anchors_preset(Control.PRESET_FULL_RECT)
    row.add_theme_constant_override("separation", 0)
    row.mouse_filter = Control.MOUSE_FILTER_IGNORE
    map_area.add_child(row)

    for section_index in range(SECTION_COUNT):
        var section := Control.new()
        section.name = "Section%d" % section_index
        section.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        section.size_flags_vertical = Control.SIZE_EXPAND_FILL
        section.size_flags_stretch_ratio = 1.0
        section.clip_contents = true
        section.mouse_filter = Control.MOUSE_FILTER_IGNORE
        row.add_child(section)

        var info: Dictionary = SECTION_BACKGROUNDS[section_index]
        var picture := TextureRect.new()
        picture.set_anchors_preset(Control.PRESET_FULL_RECT)
        picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
        picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
        picture.mouse_filter = Control.MOUSE_FILTER_IGNORE

        var path: String = BACKGROUND_DIR + str(info["file"])
        if ResourceLoader.exists(path):
            picture.texture = load(path)
        else:
            push_error("Missing background: " + path)
        section.add_child(picture)

        var shade := ColorRect.new()
        shade.color = Color(0, 0, 0, 0.25)
        shade.set_anchors_preset(Control.PRESET_FULL_RECT)
        shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
        section.add_child(shade)

        var strip := ColorRect.new()
        strip.color = Color(0, 0, 0, 0.55)
        strip.set_anchors_preset(Control.PRESET_TOP_WIDE)
        strip.offset_bottom = 44
        strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
        section.add_child(strip)

        var name_label := Label.new()
        name_label.text = _get_section_name(section_index)
        name_label.set_anchors_preset(Control.PRESET_FULL_RECT)
        name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
        name_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
        name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
        name_label.add_theme_font_size_override("font_size", 20)
        name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
        strip.add_child(name_label)

        if section_index > 0:
            var divider := ColorRect.new()
            divider.color = Color(0, 0, 0, 0.8)
            divider.set_anchors_preset(Control.PRESET_LEFT_WIDE)
            divider.offset_right = 2
            divider.mouse_filter = Control.MOUSE_FILTER_IGNORE
            section.add_child(divider)

func _get_section_name(section_index: int) -> String:
    var first_stage: Dictionary = StageData.get_stage(section_index * STAGES_PER_SECTION)
    return str(first_stage.get("level_name", "SECTION %d" % (section_index + 1)))

func _get_node_point(stage_index: int) -> Vector2:
    var section_index: int = stage_index / STAGES_PER_SECTION
    var slot: int = stage_index % STAGES_PER_SECTION
    var local: Vector2 = NODE_LAYOUT[slot]

    if section_index % 2 == 1:
        local = NODE_LAYOUT[STAGES_PER_SECTION - 1 - slot]

    return Vector2((section_index + local.x) / float(SECTION_COUNT), local.y)

func _build_nodes() -> void:
    node_points.clear()

    for stage in StageData.stages:
        var stage_index := int(stage.get("stage_index", 0))
        node_points.append(_get_node_point(stage_index))

    for stage in StageData.stages:
        var stage_index := int(stage.get("stage_index", 0))
        var point: Vector2 = node_points[stage_index]
        var is_boss := bool(stage.get("is_boss", false))
        var unlocked := StageData.is_stage_unlocked(stage_index)
        var diameter := 50.0 if is_boss else 34.0

        var button := Button.new()
        button.name = "Stage%d" % stage_index
        button.focus_mode = Control.FOCUS_NONE
        button.custom_minimum_size = Vector2(diameter, diameter)
        button.anchor_left = point.x
        button.anchor_right = point.x
        button.anchor_top = point.y
        button.anchor_bottom = point.y
        button.offset_left = -diameter / 2.0
        button.offset_right = diameter / 2.0
        button.offset_top = -diameter / 2.0
        button.offset_bottom = diameter / 2.0
        button.grow_horizontal = Control.GROW_DIRECTION_BOTH
        button.grow_vertical = Control.GROW_DIRECTION_BOTH
        button.mouse_default_cursor_shape = (
            Control.CURSOR_POINTING_HAND if unlocked else Control.CURSOR_ARROW
        )

        _style_node(button, stage_index, is_boss, diameter)

        button.mouse_entered.connect(_on_node_hovered.bind(button, stage))
        button.mouse_exited.connect(_on_node_unhovered)
        button.pressed.connect(_on_stage_pressed.bind(stage))
        node_layer.add_child(button)

func _style_node(button: Button, stage_index: int, is_boss: bool, diameter: float) -> void:
    var fill := COLOR_LOCKED
    if stage_index < StageData.unlocked_stage:
        fill = COLOR_DONE
    elif stage_index == StageData.unlocked_stage:
        fill = COLOR_CURRENT
    elif StageData.is_stage_unlocked(stage_index):
        fill = COLOR_OPEN

    var border := COLOR_BOSS_RING if is_boss else Color(0, 0, 0, 0.85)
    var radius := int(diameter / 2.0)

    button.add_theme_stylebox_override("normal", _make_circle(fill, border, radius, 4))
    button.add_theme_stylebox_override("hover", _make_circle(fill.lightened(0.35), Color.WHITE, radius, 4))
    button.add_theme_stylebox_override("pressed", _make_circle(fill.darkened(0.2), Color.WHITE, radius, 4))
    button.add_theme_stylebox_override("disabled", _make_circle(fill, border, radius, 4))

func _make_circle(fill: Color, border: Color, radius: int, border_width: int) -> StyleBoxFlat:
    var style := StyleBoxFlat.new()
    style.bg_color = fill
    style.border_color = border
    style.set_border_width_all(border_width)
    style.set_corner_radius_all(radius)
    style.anti_aliasing = true
    return style

func _build_tooltip() -> void:
    tooltip = PanelContainer.new()
    tooltip.visible = false
    tooltip.z_index = 20
    tooltip.mouse_filter = Control.MOUSE_FILTER_IGNORE

    var style := StyleBoxFlat.new()
    style.bg_color = Color(0, 0, 0, 0.85)
    style.set_corner_radius_all(4)
    style.content_margin_left = 10
    style.content_margin_right = 10
    style.content_margin_top = 6
    style.content_margin_bottom = 6
    tooltip.add_theme_stylebox_override("panel", style)

    tooltip_label = Label.new()
    tooltip_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    tooltip_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
    tooltip.add_child(tooltip_label)

    map_area.add_child(tooltip)

func _on_node_hovered(button: Button, stage: Dictionary) -> void:
    var text := str(stage.get("name", "STAGE"))
    if not StageData.is_stage_unlocked(int(stage.get("stage_index", 0))):
        text += "\nLOCKED"

    tooltip_label.text = text
    tooltip.reset_size()
    tooltip.visible = true

    var tip_size: Vector2 = tooltip.get_combined_minimum_size()
    var center: Vector2 = button.global_position - map_area.global_position + button.size / 2.0
    var position_x: float = center.x - tip_size.x / 2.0
    var position_y: float = center.y - button.size.y / 2.0 - tip_size.y - 8.0

    if position_y < 48.0:
        position_y = center.y + button.size.y / 2.0 + 8.0

    position_x = clampf(position_x, 4.0, maxf(4.0, map_area.size.x - tip_size.x - 4.0))
    tooltip.position = Vector2(position_x, position_y)

func _on_node_unhovered() -> void:
    tooltip.visible = false

func _draw_links() -> void:
    var area: Vector2 = link_layer.size

    for i in range(node_points.size() - 1):
        var from_point: Vector2 = node_points[i] * area
        var to_point: Vector2 = node_points[i + 1] * area
        var open := StageData.is_stage_unlocked(i + 1)

        link_layer.draw_line(from_point, to_point, Color(0, 0, 0, 0.6), 9.0, true)

        if open:
            link_layer.draw_line(from_point, to_point, Color(1, 1, 1, 0.9), 4.0, true)
        else:
            link_layer.draw_dashed_line(from_point, to_point, Color(1, 1, 1, 0.35), 3.0, 10.0, true)

func _on_stage_pressed(stage: Dictionary) -> void:
    if not StageData.is_stage_unlocked(int(stage.get("stage_index", 0))):
        return

    selected_stage = stage
    tooltip.visible = false
    map_root.visible = false
    _show_character_selection()

func _show_character_selection() -> void:
    selection_layer = Control.new()
    selection_layer.name = "SelectionLayer"
    selection_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
    add_child(selection_layer)

    var center := CenterContainer.new()
    center.set_anchors_preset(Control.PRESET_FULL_RECT)
    selection_layer.add_child(center)

    var selection := VBoxContainer.new()
    selection.name = "CharacterSelection"
    selection.alignment = BoxContainer.ALIGNMENT_CENTER
    selection.add_theme_constant_override("separation", 20)
    center.add_child(selection)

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
        restart_note.custom_minimum_size = Vector2(500, 0)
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
    if selection_layer:
        selection_layer.queue_free()
        selection_layer = null

    map_root.visible = true

func _start_battle(character_name: String) -> void:
    # Start the stage over.
    SaveManager.clear_battle_progress()
    SaveManager.load_on_next_battle = false

    var battle := BATTLE_SCENE.instantiate()

    if battle == null:
        push_error("Could not create battle scene.")
        return

    get_tree().root.add_child(battle)

    if not battle.has_method("setup_stage"):
        push_error("Battle scene is missing setup_stage(). Check the script attached to battle_scene.tscn.")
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
    battle.play_intro_dialogue()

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
    battle.play_intro_dialogue()

func _on_home_pressed() -> void:
    var error := get_tree().change_scene_to_file(HOME_BASE_PATH)

    if error != OK:
        push_error("Could not return to home base: " + HOME_BASE_PATH)
