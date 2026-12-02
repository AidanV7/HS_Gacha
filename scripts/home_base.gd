extends Control

const STAGE_SELECT_PATH := "res://scenes/stage_select.tscn"
const MAIN_MENU_PATH := "res://scenes/main_menu.tscn"
const GACHA_SELECT_PATH := "res://scenes/gacha_pull.tscn"
const PLAYER_SCENE: PackedScene = preload("res://scenes/player_character.tscn")

@export var move_speed: float = 220.0
@export var window_position_ratio: Vector2 = Vector2(0.63, 0.46)
@export var window_interaction_distance: float = 145.0
@export var wardrobe_position_ratio: Vector2 = Vector2(0.30, 0.48)
@export var wardrobe_interaction_distance: float = 125.0
@export var gacha_position_ratio: Vector2 = Vector2(0.81, 0.80)
@export var gacha_interaction_distance: float = 122.00

const WHITE := Color("#f4efff")

var floor_polygon := PackedVector2Array([
    Vector2(0.462, 0.385),
    Vector2(0.137, 0.627),
    Vector2(0.503, 0.923),
    Vector2(0.840, 0.620)
])

var player: CharacterBody2D
var room_world: Node2D
var status_label: Label
var pause_menu: Control
var window_area: Area2D
var wardrobe_area: Area2D
var gacha_area: Area2D
var settings_panel: PanelContainer
var master_volume_slider: HSlider
var fullscreen_button: CheckButton

var menu_open := false
var player_near_window := false
var player_near_wardrobe := false
var player_near_gacha := false


func _ready() -> void:
    process_mode = Node.PROCESS_MODE_ALWAYS
    set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

    _setup_background()
    _create_player()
    _build_menu()
    _create_status_label()
    _create_window_trigger()
    _create_wardrobe_trigger()
    _create_gacha_trigger()

    get_viewport().size_changed.connect(_on_viewport_resized)

    _position_player()
    _update_interaction_proximity()
    _set_pause_menu(false)


func _process(delta: float) -> void:
    if player == null or menu_open or get_tree().paused:
        return

    var direction := Vector2.ZERO

    if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
        direction += Vector2(1, -0.5)
    if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
        direction += Vector2(-1, 0.5)
    if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
        direction += Vector2(-1, -0.5)
    if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
        direction += Vector2(1, 0.5)

    if direction != Vector2.ZERO:
        direction = direction.normalized()
        var movement: Vector2 = direction * move_speed * delta

        # Use Godot's physics collision instead of directly changing position.
        player.move_and_collide(movement)

    _update_interaction_proximity()


func _input(event: InputEvent) -> void:
    if not event is InputEventKey:
        return
    if not event.pressed or event.echo:
        return

    if event.keycode == KEY_ESCAPE:
        _set_pause_menu(not menu_open)
        get_viewport().set_input_as_handled()
        return

    if event.keycode == KEY_E and not menu_open:
        if _is_player_near_window():
            _open_level_select()
        elif _is_player_near_wardrobe():
            _open_character_menu()
        elif _is_player_near_gacha():
            _open_gacha_pull()


func _setup_background() -> void:
    var background := get_node_or_null("Room") as TextureRect

    if background == null:
        background = get_node_or_null("TextureRect") as TextureRect

    if background != null:
        background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
        background.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
        background.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
        background.mouse_filter = Control.MOUSE_FILTER_IGNORE
        background.z_index = -10


func _create_player() -> void:
    room_world = Node2D.new()
    room_world.name = "RoomWorld"
    room_world.z_index = 2
    add_child(room_world)

    var instance: Node = PLAYER_SCENE.instantiate()
    player = instance as CharacterBody2D

    if player == null:
        push_error("The root of player_character.tscn must be CharacterBody2D.")
        instance.free()
        return

    player.name = "Player"
    player.scale = Vector2(1.5, 1.5)
    player.add_to_group("player")
    room_world.add_child(player)


func _create_pause_menu() -> void:
	var instance: Node = PAUSE_MENU_SCENE.instantiate()
	pause_menu = instance as Control

	if pause_menu == null:
		push_error("The root of pause_menu.tscn must be a Control node.")
		instance.free()
		return

	pause_menu.name = "PauseMenu"
	pause_menu.process_mode = Node.PROCESS_MODE_ALWAYS
	pause_menu.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	# Add the menu above the room and player.
	pause_menu.z_index = 100
	pause_menu.hide()
	add_child(pause_menu)

	# Connect the buttons from the scene editor.
	var resume_button := pause_menu.find_child("ResumeButton", true, false) as Button
	var furniture_button := pause_menu.find_child("FurnitureButton", true, false) as Button
	var settings_button := pause_menu.find_child("SettingsButton", true, false) as Button
	var menu_button := pause_menu.find_child("MenuButton", true, false) as Button
	var quit_button := pause_menu.find_child("QuitButton", true, false) as Button

	if resume_button != null and not resume_button.pressed.is_connected(_close_pause_menu):
		resume_button.pressed.connect(_close_pause_menu)

	if furniture_button != null and not furniture_button.pressed.is_connected(_on_furniture_pressed):
		furniture_button.pressed.connect(_on_furniture_pressed)

	if settings_button != null and not settings_button.pressed.is_connected(_on_settings_pressed):
		settings_button.pressed.connect(_on_settings_pressed)

	if menu_button != null and not menu_button.pressed.is_connected(_on_main_menu_pressed):
		menu_button.pressed.connect(_on_main_menu_pressed)

	if quit_button != null and not quit_button.pressed.is_connected(_on_quit_pressed):
		quit_button.pressed.connect(_on_quit_pressed)


func _create_window_trigger() -> void:
    window_area = Area2D.new()
    window_area.name = "WindowInteractionPoint"
    add_child(window_area)
    _position_window_trigger()


func _create_wardrobe_trigger() -> void:
    wardrobe_area = Area2D.new()
    wardrobe_area.name = "WardrobeInteractionPoint"
    add_child(wardrobe_area)
    _position_wardrobe_trigger()

func _create_gacha_trigger() -> void:
    gacha_area = Area2D.new()
    gacha_area.name = "GachaInteractionPoint"
    add_child(gacha_area)
    _position_gacha_trigger()

func _position_window_trigger() -> void:
    if window_area == null:
        return

    var screen_size := get_viewport_rect().size
    window_area.position = Vector2(
        screen_size.x * window_position_ratio.x,
        screen_size.y * window_position_ratio.y
    )


func _position_wardrobe_trigger() -> void:
    if wardrobe_area == null:
        return

    var screen_size := get_viewport_rect().size
    wardrobe_area.position = Vector2(
        screen_size.x * wardrobe_position_ratio.x,
        screen_size.y * wardrobe_position_ratio.y
    )
    
func _position_gacha_trigger() -> void:
    if gacha_area == null:
        return

    var screen_size := get_viewport_rect().size
    gacha_area.position = Vector2(
        screen_size.x * gacha_position_ratio.x,
        screen_size.y * gacha_position_ratio.y
    )

func _is_player_near_window() -> bool:
    if player == null or window_area == null:
        return false

    return player.global_position.distance_to(
        window_area.global_position
    ) <= window_interaction_distance


func _is_player_near_wardrobe() -> bool:
    if player == null or wardrobe_area == null:
        return false

    return player.global_position.distance_to(
        wardrobe_area.global_position
    ) <= wardrobe_interaction_distance

func _is_player_near_gacha() -> bool:
    if player == null or gacha_area == null:
        return false

    return player.global_position.distance_to(
        gacha_area.global_position
    ) <= gacha_interaction_distance

func _update_interaction_proximity() -> void:
    if status_label == null:
        return

    player_near_window = _is_player_near_window()
    player_near_wardrobe = _is_player_near_wardrobe()
    player_near_gacha = _is_player_near_gacha()

    if menu_open:
        status_label.text = "PAUSED | ESC: RESUME"
    elif player_near_window:
        status_label.text = "E: OPEN LEVEL SELECT | ESC: PAUSE"
    elif player_near_wardrobe:
        status_label.text = "E: CHANGE CHARACTER | ESC: PAUSE"
    elif player_near_gacha:
        status_label.text = "E: OPEN THE FRIDGE | ESC: PAUSE"
    else:
        status_label.text = "WASD / ARROWS: MOVE | ESC: PAUSE"


func _is_inside_floor(point: Vector2) -> bool:
    var screen_size := get_viewport_rect().size
    var points := PackedVector2Array()

    for normalized_point in floor_polygon:
        points.append(Vector2(
            normalized_point.x * screen_size.x,
            normalized_point.y * screen_size.y
        ))

    return Geometry2D.is_point_in_polygon(point, points)



func _position_player() -> void:
    if player == null:
        return

    var screen_size := get_viewport_rect().size
    player.position = Vector2(
        screen_size.x * 0.50,
        screen_size.y * 0.68
    )


func _build_menu() -> void:
    var home_ui := CanvasLayer.new()
    home_ui.name = "HomeUI"
    home_ui.process_mode = Node.PROCESS_MODE_ALWAYS
    add_child(home_ui)

    menu_panel = PanelContainer.new()
    menu_panel.name = "PauseMenu"
    menu_panel.position = Vector2(32, 32)
    menu_panel.custom_minimum_size = Vector2(320, 0)
    menu_panel.visible = false
    menu_panel.process_mode = Node.PROCESS_MODE_ALWAYS

    var panel_style := StyleBoxFlat.new()
    panel_style.bg_color = Color("#202020")
    panel_style.set_corner_radius_all(10)
    panel_style.content_margin_left = 16
    panel_style.content_margin_right = 16
    panel_style.content_margin_top = 16
    panel_style.content_margin_bottom = 16
    menu_panel.add_theme_stylebox_override("panel", panel_style)
    home_ui.add_child(menu_panel)

    var layout := VBoxContainer.new()
    layout.add_theme_constant_override("separation", 10)
    menu_panel.add_child(layout)

    var heading := Label.new()
    heading.text = "PAUSED"
    heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    heading.add_theme_font_size_override("font_size", 26)
    heading.add_theme_color_override("font_color", CYAN)
    layout.add_child(heading)

    _add_button(layout, "RESUME", _on_resume_pressed)
    _add_button(layout, "FURNITURE", _on_furniture_pressed)
    _add_button(layout, "SETTINGS", _on_settings_pressed)
    _add_button(layout, "MAIN MENU", _on_main_menu_pressed)
    _add_button(layout, "QUIT GAME", _on_quit_pressed)

    _build_settings_panel(home_ui)


func _add_button(
    layout: VBoxContainer,
    button_text: String,
    callback: Callable
) -> void:
    var button := Button.new()
    button.text = button_text
    button.custom_minimum_size = Vector2(280, 44)
    button.add_theme_font_size_override("font_size", 16)
    button.pressed.connect(callback)
    layout.add_child(button)


func _build_settings_panel(home_ui: CanvasLayer) -> void:
    settings_panel = PanelContainer.new()
    settings_panel.name = "SettingsPanel"
    settings_panel.position = Vector2(370, 32)
    settings_panel.custom_minimum_size = Vector2(300, 0)
    settings_panel.visible = false
    settings_panel.process_mode = Node.PROCESS_MODE_ALWAYS
    home_ui.add_child(settings_panel)

    var layout := VBoxContainer.new()
    layout.add_theme_constant_override("separation", 12)
    settings_panel.add_child(layout)

    var heading := Label.new()
    heading.text = "SETTINGS"
    heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    heading.add_theme_font_size_override("font_size", 22)
    heading.add_theme_color_override("font_color", YELLOW)
    layout.add_child(heading)

    var volume_label := Label.new()
    volume_label.text = "MASTER VOLUME"
    layout.add_child(volume_label)

    master_volume_slider = HSlider.new()
    master_volume_slider.min_value = 0.0
    master_volume_slider.max_value = 1.0
    master_volume_slider.step = 0.05
    master_volume_slider.value = 1.0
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
    back_button.text = "BACK"
    back_button.pressed.connect(_on_settings_back_pressed)
    layout.add_child(back_button)


func _create_status_label() -> void:
    status_label = Label.new()
    status_label.name = "StatusLabel"
    status_label.position = Vector2(24, get_viewport_rect().size.y - 42)
    status_label.size = Vector2(get_viewport_rect().size.x - 48, 30)
    status_label.add_theme_font_size_override("font_size", 17)
    status_label.add_theme_color_override("font_color", WHITE)
    status_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
    status_label.process_mode = Node.PROCESS_MODE_ALWAYS
    status_label.z_index = 50
    add_child(status_label)


func _on_viewport_resized() -> void:
    if status_label != null:
        var screen_size := get_viewport_rect().size
        status_label.position = Vector2(24, screen_size.y - 42)
        status_label.size = Vector2(screen_size.x - 48, 30)

    _position_window_trigger()
    _position_wardrobe_trigger()
    _position_gacha_trigger()


func _set_pause_menu(open: bool) -> void:
    menu_open = open
    menu_panel.visible = open
    settings_panel.visible = false
    get_tree().paused = open
    _update_interaction_proximity()


func _on_resume_pressed() -> void:
    _set_pause_menu(false)


func _on_furniture_pressed() -> void:
    status_label.text = "FURNITURE — COMING SOON"


func _open_character_menu() -> void:
    status_label.text = "WARDROBE — CHARACTER CUSTOMIZATION COMING SOON"

func _on_settings_pressed() -> void:
    menu_panel.visible = false
    settings_panel.visible = true


func _on_settings_back_pressed() -> void:
    settings_panel.visible = false
    menu_panel.visible = true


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


func _on_main_menu_pressed() -> void:
    get_tree().paused = false
    var error := get_tree().change_scene_to_file(MAIN_MENU_PATH)

    if error != OK:
        status_label.text = "Could not open Main Menu: " + MAIN_MENU_PATH


func _on_quit_pressed() -> void:
    get_tree().paused = false
    get_tree().quit()


func _open_level_select() -> void:
    get_tree().paused = false

    var error := get_tree().change_scene_to_file(STAGE_SELECT_PATH)

    if error != OK:
        if status_label != null:
            status_label.text = "Could not open Level Select. Check stage_select.tscn"
            
func _open_gacha_pull() -> void:
    get_tree().paused = false

    var error := get_tree().change_scene_to_file(GACHA_SELECT_PATH)

    if error != OK:
        if status_label != null:
            status_label.text = "Could not open Level Select. Check gacha_pull.tscn"
