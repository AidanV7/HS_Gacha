extends Control

const HOME_BASE_PATH := "res://scenes/home_base2.tscn"
const SettingsPanelScript = preload("res://scripts/ui/settings_panel.gd")

const HOVER_SCALE := 1.06
const PRESSED_SCALE := 0.94
const ANIMATION_SPEED := 0.12

const NORMAL_COLOR := Color.WHITE
const HOVER_COLOR := Color.WHITE
const PRESSED_COLOR := Color.WHITE

var new_game_button: Button
var load_game_button: Button
var settings_button: Button
var quit_button: Button
var status_label: Label
var settings_panel: PanelContainer
var settings_center: CenterContainer

var button_tweens: Dictionary = {}
var button_scales: Dictionary = {}

func _ready() -> void:
	MusicManager.play_main_theme()
	new_game_button = find_child("NewGameButton", true, false) as TextureButton
	load_game_button = find_child("LoadGameButton", true, false) as TextureButton
	settings_button = find_child("SettingsButton", true, false) as TextureButton
	quit_button = find_child("QuitButton", true, false) as TextureButton
	status_label = find_child("StatusLabel", true, false) as Label

    if new_game_button == null or load_game_button == null:
        push_error("MainMenu: NewGameButton or LoadGameButton is missing.")
        return

    new_game_button.pressed.connect(_on_new_game_pressed)
    load_game_button.pressed.connect(_on_load_game_pressed)

    if settings_button != null:
        settings_button.pressed.connect(_on_settings_pressed)

    if quit_button != null:
        quit_button.pressed.connect(_on_quit_pressed)

    load_game_button.disabled = not SaveManager.has_battle_save()

    _setup_button_animation(new_game_button)
    _setup_button_animation(load_game_button)

    if settings_button != null:
        _setup_button_animation(settings_button)

    if quit_button != null:
        _setup_button_animation(quit_button)

# Button animations.

func _setup_button_animation(button: Button) -> void:
    button_scales[button] = button.scale
    button.resized.connect(_update_pivot.bind(button))
    _update_pivot(button)

    button.mouse_entered.connect(_on_button_hover.bind(button))
    button.mouse_exited.connect(_on_button_exit.bind(button))
    button.button_down.connect(_on_button_down.bind(button))
    button.button_up.connect(_on_button_up.bind(button))

func _update_pivot(button: Button) -> void:
    button.pivot_offset = button.size / 2.0

func _on_button_hover(button: Button) -> void:
    if button.disabled:
        return

    _animate_button(
        button,
        button_scales[button] * HOVER_SCALE,
        HOVER_COLOR
    )

func _on_button_exit(button: Button) -> void:
    if button.disabled:
        return

    _animate_button(
        button,
        button_scales[button],
        NORMAL_COLOR
    )

func _on_button_down(button: Button) -> void:
    if button.disabled:
        return

    _animate_button(
        button,
        button_scales[button] * PRESSED_SCALE,
        PRESSED_COLOR
    )

func _on_button_up(button: Button) -> void:
    if button.disabled:
        return

    if button.get_global_rect().has_point(get_global_mouse_position()):
        _on_button_hover(button)
    else:
        _on_button_exit(button)

func _animate_button(
    button: Button,
    target_scale: Vector2,
    target_color: Color
) -> void:
    if button_tweens.has(button):
        var old_tween: Tween = button_tweens[button]

        if old_tween.is_running():
            old_tween.kill()

    var tween := create_tween()
    button_tweens[button] = tween

    tween.set_parallel(true)
    tween.set_trans(Tween.TRANS_BACK)
    tween.set_ease(Tween.EASE_OUT)

    tween.tween_property(
        button,
        "scale",
        target_scale,
        ANIMATION_SPEED
    )

    tween.tween_property(
        button,
        "modulate",
        target_color,
        ANIMATION_SPEED
    )

# Menu buttons.

func _on_new_game_pressed() -> void:
    if status_label != null:
        status_label.text = "Starting new game..."

    SaveManager.start_new_game()
    _open_home_base()

func _on_load_game_pressed() -> void:
    if status_label != null:
        status_label.text = "Loading home base..."

    if not SaveManager.has_battle_save():
        if status_label != null:
            status_label.text = "No saved game found."
        return

    SaveManager.load_weapon_data()
    SaveManager.load_on_next_battle = false
    _open_home_base()

func _open_home_base() -> void:
    var error := get_tree().change_scene_to_file(HOME_BASE_PATH)

    if error != OK:
        if status_label != null:
            status_label.text = "Could not load home base."

        push_error("Could not load: " + HOME_BASE_PATH)

func _on_settings_pressed() -> void:
    if is_instance_valid(settings_panel):
        settings_panel.queue_free()

    settings_center = CenterContainer.new()
    settings_center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    add_child(settings_center)

    settings_panel = SettingsPanelScript.new()
    settings_panel.closed.connect(_close_settings)
    settings_center.add_child(settings_panel)

func _close_settings() -> void:
    if is_instance_valid(settings_center):
        settings_center.queue_free()
    settings_center = null
    settings_panel = null

func _on_quit_pressed() -> void:
    get_tree().quit()
