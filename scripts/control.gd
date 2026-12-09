extends Control

const PANEL_COLOR := Color("#202331")
const PANEL_INNER := Color("#2b3042")
const BORDER_COLOR := Color("#596078")
const ACCENT_RED := Color("#e34f5f")
const ACCENT_CYAN := Color("#56d6d0")
const TEXT_COLOR := Color("#f2f0e8")

func _ready() -> void:
    _apply_interface_style()

func _apply_interface_style() -> void:
    var inventory := get_node_or_null("Inventory") as PanelContainer
    if inventory != null:
        inventory.add_theme_stylebox_override("panel", _panel_style(PANEL_COLOR, BORDER_COLOR, 2, 10))
        inventory.custom_minimum_size = Vector2(444, 368)
        var title := inventory.get_node_or_null("VBoxContainer/Label") as Label
        if title != null:
            title.text = "BUILD MENU"
            title.add_theme_color_override("font_color", ACCENT_CYAN)
            title.add_theme_font_size_override("font_size", 22)
            title.add_theme_constant_override("outline_size", 2)
            title.add_theme_color_override("font_outline_color", Color("#10121b"))

    var place_button := get_node_or_null("PlaceButton") as Button
    var revise_button := get_node_or_null("ReviseButton") as Button
    _style_action_button(place_button, ACCENT_CYAN, "Open furniture inventory")
    _style_action_button(revise_button, ACCENT_RED, "Move placed furniture")

    var confirmation := get_node_or_null("ReviseConfirmation") as PanelContainer
    if confirmation != null:
        confirmation.add_theme_stylebox_override("panel", _panel_style(PANEL_COLOR, ACCENT_RED, 2, 8))
        confirmation.custom_minimum_size = Vector2(210, 115)
        var confirm_title := confirmation.get_node_or_null("VBoxContainer/Label") as Label
        if confirm_title != null:
            confirm_title.add_theme_color_override("font_color", TEXT_COLOR)
            confirm_title.add_theme_font_size_override("font_size", 16)
        for button_name in ["AcceptButton", "DeclineButton"]:
            var button := confirmation.find_child(button_name, true, false) as Button
            if button != null:
                _style_action_button(button, ACCENT_CYAN if button_name == "AcceptButton" else ACCENT_RED)

    var title_label := get_node_or_null("Label") as Label
    if title_label != null:
        title_label.text = "HOME BASE"
        title_label.add_theme_color_override("font_color", TEXT_COLOR)
        title_label.add_theme_font_size_override("font_size", 26)
        title_label.add_theme_color_override("font_outline_color", Color("#10121b"))
        title_label.add_theme_constant_override("outline_size", 4)

    var status := get_node_or_null("Status") as Label
    if status != null:
        status.add_theme_color_override("font_color", TEXT_COLOR)
        status.add_theme_color_override("font_shadow_color", Color("#10121b"))
        status.add_theme_constant_override("shadow_offset_x", 2)
        status.add_theme_constant_override("shadow_offset_y", 2)
        status.add_theme_font_size_override("font_size", 16)

func _style_action_button(button: Button, accent: Color, tooltip: String = "") -> void:
    if button == null:
        return
    button.tooltip_text = tooltip
    button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
    button.add_theme_stylebox_override("normal", _panel_style(PANEL_INNER, BORDER_COLOR, 2, 8))
    button.add_theme_stylebox_override("hover", _panel_style(Color("#3a4055"), accent, 2, 8))
    button.add_theme_stylebox_override("pressed", _panel_style(Color("#171a25"), accent, 3, 8))
    button.add_theme_stylebox_override("focus", _panel_style(PANEL_INNER, accent, 2, 8))
    button.add_theme_color_override("font_color", TEXT_COLOR)
    button.add_theme_color_override("font_hover_color", accent)
    button.add_theme_font_size_override("font_size", 14)

func _panel_style(fill: Color, border: Color, border_width: int, radius: int) -> StyleBoxFlat:
    var style := StyleBoxFlat.new()
    style.bg_color = fill
    style.border_color = border
    style.set_border_width_all(border_width)
    style.set_corner_radius_all(radius)
    style.content_margin_left = 12
    style.content_margin_right = 12
    style.content_margin_top = 10
    style.content_margin_bottom = 10
    return style

func _on_place_button_pressed() -> void:
    $Inventory.visible = not $Inventory.visible

func _on_inventory_item_clicked(_id: String) -> void:
    $Inventory.visible = false
