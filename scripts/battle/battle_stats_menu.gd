
extends Control

signal stats_changed

const BG := Color("#10151e")
const PANEL := Color("#1c2632")
const PANEL_ALT := Color("#263442")
const ACCENT := Color("#70d6ce")
const GOLD := Color("#f5c66b")
const TEXT := Color("#f1eee4")
const MUTED := Color("#aab8c1")
const GREEN := Color("#568b61")
const BORDER := Color("#465968")

var selected_character: String = "John"
var battle_stats: Dictionary = {}

var stats_title_label: Label
var level_label: Label
var points_label: Label
var xp_label: Label
var xp_bar: ProgressBar

var stat_value_labels: Dictionary = {}
var upgrade_buttons: Dictionary = {}


func _ready() -> void:
    set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    _build_menu()
    visible = false


func _build_menu() -> void:
    var overlay := ColorRect.new()
    overlay.name = "Overlay"
    overlay.color = Color(0.015, 0.025, 0.04, 0.88)
    overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    overlay.mouse_filter = Control.MOUSE_FILTER_STOP
    add_child(overlay)

    var center := MarginContainer.new()
    center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

    center.add_theme_constant_override("margin_left", 18)
    center.add_theme_constant_override("margin_right", 18)
    center.add_theme_constant_override("margin_top", 18)
    center.add_theme_constant_override("margin_bottom", 18)

    overlay.add_child(center)

    var panel := PanelContainer.new()
    panel.name = "StatsPanel"
    panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    panel.size_flags_vertical = Control.SIZE_EXPAND_FILL

    panel.add_theme_stylebox_override(
        "panel",
        _style(PANEL, GOLD, 2, 12)
    )

    center.add_child(panel)

    var margin := MarginContainer.new()
    margin.add_theme_constant_override("margin_left", 16)
    margin.add_theme_constant_override("margin_right", 16)
    margin.add_theme_constant_override("margin_top", 12)
    margin.add_theme_constant_override("margin_bottom", 12)
    panel.add_child(margin)

    var content := VBoxContainer.new()
    content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    content.size_flags_vertical = Control.SIZE_EXPAND_FILL
    content.add_theme_constant_override("separation", 7)
    margin.add_child(content)

    _build_header(content)
    _build_character_stats(content)
    _build_upgrade_section(content)
    _build_footer(content)


func _build_header(parent: VBoxContainer) -> void:
    var header := HBoxContainer.new()
    header.add_theme_constant_override("separation", 10)
    parent.add_child(header)

    var title_stack := VBoxContainer.new()
    title_stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    title_stack.add_theme_constant_override("separation", 1)
    header.add_child(title_stack)

    stats_title_label = _label("JOHN", 25, TEXT)
    title_stack.add_child(stats_title_label)

    level_label = _label("CHARACTER LEVEL 1", 11, ACCENT)
    title_stack.add_child(level_label)

    var tag := _label("LEVEL UP", 12, GOLD)
    tag.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    header.add_child(tag)

    var divider := HSeparator.new()
    parent.add_child(divider)


func _build_character_stats(parent: VBoxContainer) -> void:
    var section_header := HBoxContainer.new()
    parent.add_child(section_header)

    var section_title := _label("CHARACTER STATS", 13, ACCENT)
    section_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    section_header.add_child(section_title)

    xp_label = _label("XP: 0 / 100", 11, MUTED)
    section_header.add_child(xp_label)

    xp_bar = ProgressBar.new()
    xp_bar.custom_minimum_size.y = 7
    xp_bar.show_percentage = false

    xp_bar.add_theme_stylebox_override(
        "background",
        _style(PANEL_ALT, BORDER, 0, 4)
    )

    xp_bar.add_theme_stylebox_override(
        "fill",
        _style(ACCENT, ACCENT, 0, 4)
    )

    parent.add_child(xp_bar)

    var grid := GridContainer.new()
    grid.columns = 6
    grid.add_theme_constant_override("h_separation", 6)
    grid.add_theme_constant_override("v_separation", 6)
    parent.add_child(grid)

    var stat_info := [
        ["hp", "HEALTH"],
        ["damage", "DAMAGE"],
        ["dodge", "DODGE"],
        ["critical", "CRITICAL"],
        ["movement", "MOVEMENT"],
        ["defense", "DEFENSE"]
    ]

    for info in stat_info:
        var stat_key: String = info[0]
        var stat_name: String = info[1]

        var card := PanelContainer.new()
        card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        card.add_theme_stylebox_override(
            "panel",
            _style(PANEL_ALT, BORDER, 1, 5)
        )
        grid.add_child(card)

        var card_layout := VBoxContainer.new()
        card_layout.add_theme_constant_override("separation", 1)
        card.add_child(card_layout)

        var name_label := _label(stat_name, 9, MUTED)
        card_layout.add_child(name_label)

        var value_label := _label("-", 16, TEXT)
        card_layout.add_child(value_label)

        stat_value_labels[stat_key] = value_label


func _build_upgrade_section(parent: VBoxContainer) -> void:
    var divider := HSeparator.new()
    parent.add_child(divider)

    var header := HBoxContainer.new()
    parent.add_child(header)

    var title := _label("UPGRADE CHARACTER", 15, GOLD)
    title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    header.add_child(title)

    points_label = _label("3 POINTS AVAILABLE", 11, ACCENT)
    points_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    header.add_child(points_label)

    # This section scrolls when the window is too small.
    var scroll := ScrollContainer.new()
    scroll.name = "UpgradeScroll"
    scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
    scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
    parent.add_child(scroll)

    var grid := GridContainer.new()
    grid.columns = 2
    grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    grid.add_theme_constant_override("h_separation", 8)
    grid.add_theme_constant_override("v_separation", 6)
    scroll.add_child(grid)

    var upgrade_stats := [
        ["hp", "HEALTH", "+10 HP"],
        ["damage", "DAMAGE", "+3 DAMAGE"],
        ["dodge", "DODGE", "+2% DODGE"],
        ["critical", "CRITICAL", "+2% CRITICAL"],
        ["movement", "MOVEMENT", "+1 MOVEMENT"],
        ["defense", "DEFENSE", "+2 DEFENSE"]
    ]

    for info in upgrade_stats:
        var stat_key: String = info[0]
        var stat_name: String = info[1]
        var description: String = info[2]

        var card := PanelContainer.new()
        card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        card.add_theme_stylebox_override(
            "panel",
            _style(PANEL_ALT, BORDER, 1, 5)
        )
        grid.add_child(card)

        var row := HBoxContainer.new()
        row.add_theme_constant_override("separation", 5)
        card.add_child(row)

        var labels := VBoxContainer.new()
        labels.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        labels.add_theme_constant_override("separation", 1)
        row.add_child(labels)

        var name_label := _label(stat_name, 11, TEXT)
        labels.add_child(name_label)

        var description_label := _label(description, 9, MUTED)
        labels.add_child(description_label)

        var button := Button.new()
        button.text = "UPGRADE"
        button.custom_minimum_size = Vector2(88, 32)
        button.add_theme_font_size_override("font_size", 10)
        button.add_theme_color_override("font_color", TEXT)

        button.add_theme_stylebox_override(
            "normal",
            _style(GREEN, GREEN, 1, 5)
        )

        button.add_theme_stylebox_override(
            "hover",
            _style(GREEN.lightened(0.15), ACCENT, 1, 5)
        )

        button.add_theme_stylebox_override(
            "pressed",
            _style(GREEN.darkened(0.2), ACCENT, 1, 5)
        )

        button.pressed.connect(_upgrade_stat.bind(stat_key))
        row.add_child(button)

        upgrade_buttons[stat_key] = button


func _build_footer(parent: VBoxContainer) -> void:
    var divider := HSeparator.new()
    parent.add_child(divider)

    var footer := HBoxContainer.new()
    footer.add_theme_constant_override("separation", 10)
    parent.add_child(footer)

    var hint := _label(
        "Spend points to improve your character.",
        10,
        MUTED
    )

    hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    footer.add_child(hint)

    var close_button := Button.new()
    close_button.text = "CLOSE"
    close_button.custom_minimum_size = Vector2(105, 36)
    close_button.add_theme_font_size_override("font_size", 12)
    close_button.add_theme_color_override("font_color", TEXT)

    close_button.add_theme_stylebox_override(
        "normal",
        _style(PANEL, BORDER, 1, 5)
    )

    close_button.add_theme_stylebox_override(
        "hover",
        _style(PANEL_ALT, ACCENT, 1, 5)
    )

    close_button.pressed.connect(close_menu)
    footer.add_child(close_button)


func configure(character_name: String, current_stats: Dictionary) -> void:
    selected_character = character_name
    battle_stats = current_stats.duplicate(true)
    _refresh_menu()


func update_battle_stats(current_stats: Dictionary) -> void:
    battle_stats = current_stats.duplicate(true)
    _refresh_menu()


func open_menu() -> void:
    _refresh_menu()
    visible = true


func close_menu() -> void:
    visible = false


func is_open() -> bool:
    return visible


func _refresh_menu() -> void:
    if not is_instance_valid(stats_title_label):
        return

    var data: Dictionary = CharacterProgression.get_character_data(
        selected_character
    )

    var level := int(data.get("level", 1))
    var xp := int(data.get("xp", 0))
    var xp_next := int(data.get("xp_next", 100))
    var points := int(data.get("points", 0))

    stats_title_label.text = selected_character.to_upper()
    level_label.text = "CHARACTER LEVEL %d" % level
    xp_label.text = "XP: %d / %d" % [xp, xp_next]

    xp_bar.max_value = maxf(float(xp_next), 1.0)
    xp_bar.value = xp

    points_label.text = "%d POINTS AVAILABLE" % points

    var values := {
        "hp": "%d / %d" % [
            int(battle_stats.get("health", 0)),
            int(battle_stats.get("max_hp", 0))
        ],
        "damage": str(int(battle_stats.get("attack", 0))),
        "dodge": "%.0f%%" % float(battle_stats.get("dodge", 0.0)),
        "critical": "%.0f%%" % float(battle_stats.get("critical", 0.0)),
        "movement": str(int(battle_stats.get("movement", 0))),
        "defense": str(int(battle_stats.get("defense", 0)))
    }

    for stat_key in values:
        if stat_value_labels.has(stat_key):
            stat_value_labels[stat_key].text = values[stat_key]

    for stat_key in upgrade_buttons:
        upgrade_buttons[stat_key].disabled = points <= 0


func _upgrade_stat(stat_name: String) -> void:
    if CharacterProgression.spend_point(selected_character, stat_name):
        stats_changed.emit()
        _refresh_menu()
    else:
        points_label.text = "NO POINTS AVAILABLE OR STAT LIMIT REACHED"


func _label(value: String, size: int, color: Color) -> Label:
    var label := Label.new()
    label.text = value
    label.add_theme_font_size_override("font_size", size)
    label.add_theme_color_override("font_color", color)
    return label


func _style(
    fill: Color,
    border: Color,
    width: int,
    radius: int = 0
) -> StyleBoxFlat:
    var style := StyleBoxFlat.new()
    style.bg_color = fill
    style.border_color = border
    style.set_border_width_all(width)
    style.set_corner_radius_all(radius)
    style.content_margin_left = 8
    style.content_margin_right = 8
    style.content_margin_top = 5
    style.content_margin_bottom = 5
    return style
