extends Node

const BattleStatsMenuScript = preload("res://scripts/battle/battle_stats_menu.gd")

var battle: Node2D

var ui_layer: CanvasLayer
var root: Control

var title_label: Label
var info_label: Label
var message_label: Label

var move_button: Button
var attack_button: Button
var end_turn_button: Button
var back_button: Button
var stats_button: Button

var stats_menu: Control

func setup(battle_scene: Node2D) -> void:
    battle = battle_scene
    _build_interface()

func _build_interface() -> void:
    ui_layer = CanvasLayer.new()
    ui_layer.name = "BattleUI"
    battle.add_child(ui_layer)

    root = Control.new()
    root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    root.mouse_filter = Control.MOUSE_FILTER_IGNORE
    ui_layer.add_child(root)

    var top := VBoxContainer.new()
    top.set_anchors_preset(Control.PRESET_TOP_WIDE)
    top.offset_left = 16
    top.offset_right = -16
    top.offset_top = 10
    top.offset_bottom = 90
    top.add_theme_constant_override("separation", 2)
    root.add_child(top)

    title_label = Label.new()
    title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    title_label.add_theme_font_size_override("font_size", 24)
    top.add_child(title_label)

    info_label = Label.new()
    info_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    top.add_child(info_label)

    var bottom := VBoxContainer.new()
    bottom.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
    bottom.offset_left = 12
    bottom.offset_right = -12
    bottom.offset_top = -108
    bottom.offset_bottom = -10
    bottom.add_theme_constant_override("separation", 5)
    root.add_child(bottom)

    message_label = Label.new()
    message_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    message_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    bottom.add_child(message_label)

    var buttons := HBoxContainer.new()
    buttons.alignment = BoxContainer.ALIGNMENT_CENTER
    buttons.add_theme_constant_override("separation", 10)
    bottom.add_child(buttons)

    move_button = _make_button("MOVE", buttons, battle._on_move_pressed)
    attack_button = _make_button("ATTACK", buttons, battle._attack)
    end_turn_button = _make_button("END TURN", buttons, battle._enemy_turn)
    back_button = _make_button("BACK TO STAGES", buttons, battle._return_to_stages)
    stats_button = _make_button("STATS", buttons, battle._toggle_stats_panel)

    stats_menu = BattleStatsMenuScript.new()
    stats_menu.name = "BattleStatsMenu"
    root.add_child(stats_menu)

    stats_menu.configure(
        battle.selected_character,
        battle._get_stats_menu_data()
    )

    stats_menu.stats_changed.connect(battle._on_stats_changed)

func _make_button(
    button_text: String,
    parent: Node,
    callback: Callable
) -> Button:
    var button := Button.new()
    button.text = button_text
    button.custom_minimum_size = Vector2(125, 42)
    button.pressed.connect(callback)
    parent.add_child(button)
    return button

func update_interface() -> void:
    if not is_instance_valid(battle):
        return

    title_label.text = "LEVEL: %s  |  %s" % [
        battle.level_name,
        battle.stage_name
    ]

    title_label.add_theme_color_override(
        "font_color",
        Color("#f0e5f0")
    )

    info_label.text = (
        "%s  |  LV %d  |  %d/%d HP  |  ATK %d  |  "
        + "ENEMIES %d/%d  |  DIFFICULTY %d"
    ) % [
        battle.selected_character.to_upper(),
        CharacterProgression.get_level(battle.selected_character),
        battle.player_health,
        battle.player_max_health,
        battle.player_attack,
        battle._count_living_enemies(),
        battle.enemies.size(),
        battle.difficulty
    ]

    move_button.disabled = battle.battle_over or battle.player_moved

    attack_button.disabled = (
        battle.battle_over
        or battle.player_attacked
        or battle._get_adjacent_enemy_index() == -1
    )

    end_turn_button.disabled = battle.battle_over
    stats_button.disabled = false

func set_message(message: String) -> void:
    if is_instance_valid(message_label):
        message_label.text = message

func configure_stats_menu() -> void:
    if is_instance_valid(stats_menu):
        stats_menu.configure(
            battle.selected_character,
            battle._get_stats_menu_data()
        )

func update_stats_menu() -> void:
    if is_instance_valid(stats_menu):
        stats_menu.update_battle_stats(
            battle._get_stats_menu_data()
        )

func is_stats_menu_open() -> bool:
    return is_instance_valid(stats_menu) and stats_menu.is_open()

func open_stats_menu() -> void:
    if is_instance_valid(stats_menu):
        stats_menu.open_menu()

func close_stats_menu() -> void:
    if is_instance_valid(stats_menu):
        stats_menu.close_menu()
