
extends Control

const HOME_BASE_PATH := "res://scenes/home_base.tscn"

const BG_COLOR := Color("#171323")
const PINK := Color("#ff335f")
const CYAN := Color("#36e0cb")
const YELLOW := Color("#f7e733")
const PURPLE := Color("#a56bff")
const WHITE := Color("#f4efff")

var main_layout: VBoxContainer
var menu_buttons: VBoxContainer
var settings_panel: PanelContainer
var status_label: Label
var master_volume_slider: HSlider
var fullscreen_button: CheckButton


func _ready() -> void:
    set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    _build_background()
    _build_menu()
    _build_settings()
    _show_main_menu()


func _build_background() -> void:
    var background := ColorRect.new()
    background.name = "Background"
    background.color = BG_COLOR
    background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    background.mouse_filter = Control.MOUSE_FILTER_IGNORE
    add_child(background)

    var screen_size := get_viewport_rect().size

    _add_polygon("PinkShape", PackedVector2Array([
        Vector2(0, 0), Vector2(330, 0), Vector2(0, 240)
    ]), PINK)

    _add_polygon("CyanShape", PackedVector2Array([
        Vector2(0, 0), Vector2(150, 0), Vector2(0, 150)
    ]), CYAN)

    _add_polygon("PurpleShape", PackedVector2Array([
        Vector2(screen_size.x, screen_size.y),
        Vector2(screen_size.x - 300, screen_size.y),
        Vector2(screen_size.x, screen_size.y - 220)
    ]), PURPLE)

    _add_polygon("YellowShape", PackedVector2Array([
        Vector2(screen_size.x, screen_size.y),
        Vector2(screen_size.x - 130, screen_size.y),
        Vector2(screen_size.x, screen_size.y - 130)
    ]), YELLOW)

    for i in range(5):
        var line := ColorRect.new()
        line.name = "DecorationLine" + str(i)
        line.color = Color(1, 1, 1, 0.08)
        line.position = Vector2(0, 120 + i * 8)
        line.size = Vector2(screen_size.x, 2)
        line.mouse_filter = Control.MOUSE_FILTER_IGNORE
        add_child(line)


func _add_polygon(
    node_name: String,
    points: PackedVector2Array,
    polygon_color: Color
) -> void:
    var polygon := Polygon2D.new()
    polygon.name = node_name
    polygon.polygon = points
    polygon.color = polygon_color
    add_child(polygon)


func _build_menu() -> void:
    main_layout = VBoxContainer.new()
    main_layout.name = "MainLayout"
    main_layout.set_anchors_preset(Control.PRESET_CENTER)
    main_layout.position = Vector2(-190, -260)
    main_layout.size = Vector2(380, 520)
    main_layout.add_theme_constant_override("separation", 14)
    add_child(main_layout)

    var emblem := Label.new()
    emblem.text = "◆  ◇  ◆"
    emblem.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    emblem.add_theme_font_size_override("font_size", 26)
    emblem.add_theme_color_override("font_color", CYAN)
    main_layout.add_child(emblem)

    var title := Label.new()
    title.name = "GameTitle"
    title.text = "HOMESTUCK"
    title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    title.custom_minimum_size = Vector2(380, 150)
    title.add_theme_font_size_override("font_size", 48)
    title.add_theme_color_override("font_color", YELLOW)
    main_layout.add_child(title)

    var subtitle := Label.new()
    subtitle.text = "A TURN-BASED GACHA RPG"
    subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    subtitle.add_theme_font_size_override("font_size", 14)
    subtitle.add_theme_color_override("font_color", CYAN)
    main_layout.add_child(subtitle)

    var divider := ColorRect.new()
    divider.color = PINK
    divider.custom_minimum_size = Vector2(300, 4)
    divider.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
    main_layout.add_child(divider)

    var prompt := Label.new()
    prompt.text = "CHOOSE YOUR DESTINY"
    prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    prompt.add_theme_font_size_override("font_size", 14)
    prompt.add_theme_color_override("font_color", WHITE)
    main_layout.add_child(prompt)

    menu_buttons = VBoxContainer.new()
    menu_buttons.name = "MenuButtons"
    menu_buttons.add_theme_constant_override("separation", 10)
    main_layout.add_child(menu_buttons)

    _add_menu_button("NEW GAME", PINK, _on_new_game_pressed)
    _add_menu_button("LOAD GAME", CYAN, _on_load_game_pressed)
    _add_menu_button("SETTINGS", YELLOW, _on_settings_pressed)
    _add_menu_button("QUIT", WHITE, _on_quit_pressed)

    status_label = Label.new()
    status_label.name = "StatusLabel"
    status_label.text = ""
    status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    status_label.add_theme_font_size_override("font_size", 12)
    status_label.add_theme_color_override("font_color", WHITE)
    main_layout.add_child(status_label)


func _add_menu_button(
    button_text: String,
    button_color: Color,
    callback: Callable
) -> void:
    var button := Button.new()
    button.name = button_text.replace(" ", "") + "Button"
    button.text = button_text
    button.custom_minimum_size = Vector2(320, 44)
    button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
    button.focus_mode = Control.FOCUS_ALL

    button.add_theme_font_size_override("font_size", 18)
    button.add_theme_color_override("font_color", BG_COLOR)
    button.add_theme_color_override("font_hover_color", BG_COLOR)
    button.add_theme_color_override("font_pressed_color", WHITE)
    button.add_theme_color_override("font_focus_color", BG_COLOR)

    var normal := StyleBoxFlat.new()
    normal.bg_color = button_color
    normal.set_corner_radius_all(3)
    normal.border_width_left = 5
    normal.border_color = BG_COLOR
    normal.content_margin_left = 12
    normal.content_margin_right = 12
    button.add_theme_stylebox_override("normal", normal)

    var hover := StyleBoxFlat.new()
    hover.bg_color = WHITE
    hover.set_corner_radius_all(3)
    hover.border_width_left = 8
    hover.border_color = button_color
    button.add_theme_stylebox_override("hover", hover)

    var pressed := StyleBoxFlat.new()
    pressed.bg_color = button_color.darkened(0.3)
    pressed.set_corner_radius_all(3)
    button.add_theme_stylebox_override("pressed", pressed)

    var focus := StyleBoxFlat.new()
    focus.bg_color = button_color
    focus.set_corner_radius_all(3)
    focus.border_width_left = 8
    focus.border_width_right = 3
    focus.border_width_top = 3
    focus.border_width_bottom = 3
    focus.border_color = WHITE
    button.add_theme_stylebox_override("focus", focus)

    button.pressed.connect(callback)
    menu_buttons.add_child(button)


func _build_settings() -> void:
    settings_panel = PanelContainer.new()
    settings_panel.name = "SettingsPanel"
    settings_panel.set_anchors_preset(Control.PRESET_CENTER)
    settings_panel.position = Vector2(-190, -150)
    settings_panel.size = Vector2(380, 300)
    settings_panel.visible = false
    settings_panel.z_index = 10

    var panel_style := StyleBoxFlat.new()
    panel_style.bg_color = Color("#262039")
    panel_style.border_color = CYAN
    panel_style.set_border_width_all(3)
    panel_style.set_corner_radius_all(6)
    panel_style.content_margin_left = 20
    panel_style.content_margin_right = 20
    panel_style.content_margin_top = 20
    panel_style.content_margin_bottom = 20
    settings_panel.add_theme_stylebox_override("panel", panel_style)
    add_child(settings_panel)

    var layout := VBoxContainer.new()
    layout.add_theme_constant_override("separation", 16)
    settings_panel.add_child(layout)

    var heading := Label.new()
    heading.text = "SETTINGS"
    heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    heading.add_theme_font_size_override("font_size", 28)
    heading.add_theme_color_override("font_color", YELLOW)
    layout.add_child(heading)

    var volume_label := Label.new()
    volume_label.text = "MASTER VOLUME"
    volume_label.add_theme_color_override("font_color", WHITE)
    layout.add_child(volume_label)

    master_volume_slider = HSlider.new()
    master_volume_slider.min_value = 0.0
    master_volume_slider.max_value = 1.0
    master_volume_slider.step = 0.05
    master_volume_slider.value = 1.0
    master_volume_slider.custom_minimum_size = Vector2(300, 24)
    master_volume_slider.value_changed.connect(_on_volume_changed)
    layout.add_child(master_volume_slider)

    fullscreen_button = CheckButton.new()
    fullscreen_button.text = "FULLSCREEN"
    fullscreen_button.button_pressed = (
        DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
    )
    fullscreen_button.toggled.connect(_on_fullscreen_toggled)
    layout.add_child(fullscreen_button)

    var back_button := Button.new()
    back_button.text = "BACK TO MENU"
    back_button.custom_minimum_size = Vector2(300, 42)
    back_button.pressed.connect(_on_settings_back_pressed)
    layout.add_child(back_button)


func _show_main_menu() -> void:
    main_layout.visible = true
    settings_panel.visible = false


func _on_new_game_pressed() -> void:
    status_label.text = "Loading home base..."
    var error := get_tree().change_scene_to_file(HOME_BASE_PATH)
    if error != OK:
        status_label.text = "Could not load: " + HOME_BASE_PATH


func _on_load_game_pressed() -> void:
    status_label.text = "No saved game found."


func _on_settings_pressed() -> void:
    main_layout.visible = false
    settings_panel.visible = true


func _on_settings_back_pressed() -> void:
    status_label.text = ""
    _show_main_menu()


func _on_volume_changed(value: float) -> void:
    var bus_index := AudioServer.get_bus_index("Master")
    if bus_index < 0:
        return

    AudioServer.set_bus_mute(bus_index, value <= 0.0)
    if value > 0.0:
        AudioServer.set_bus_volume_linear(bus_index, value)


func _on_fullscreen_toggled(enabled: bool) -> void:
    if enabled:
        DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
    else:
        DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)


func _on_quit_pressed() -> void:
    get_tree().quit()
