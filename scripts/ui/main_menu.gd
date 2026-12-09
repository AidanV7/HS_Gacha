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
    MusicManager.play_music("res://audio/music/windy.mp3")
    
    new_game_button = find_child("NewGameButton", true, false) as Button
    load_game_button = find_child("LoadGameButton", true, false) as Button
    settings_button = find_child("SettingsButton", true, false) as Button
    quit_button = find_child("QuitButton", true, false) as Button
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

    load_game_button.disabled = not (SaveManager.has_game_save() or SaveManager.has_battle_save())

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
    # A button can emit button_up while the menu is being replaced.
    # Do not query mouse position after this control leaves the scene tree.
    if not is_instance_valid(button) or not button.is_inside_tree():
        return
    if button.disabled or not is_inside_tree():
        return

    var viewport := get_viewport()
    if viewport == null:
        return

    var mouse_position: Vector2 = viewport.get_mouse_position()
    if button.get_global_rect().has_point(mouse_position):
        _on_button_hover(button)
    else:
        _on_button_exit(button)

func _animate_button(
    button: Button,
    target_scale: Vector2,
    target_color: Color
) -> void:
    if not is_instance_valid(button) or not button.is_inside_tree():
        return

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

# Menu button actions.

func _on_new_game_pressed() -> void:
    if status_label != null:
        status_label.text = "Starting new game..."

    SaveManager.start_new_game()
    _open_home_base()

func _on_load_game_pressed() -> void:
    if not (SaveManager.has_game_save() or SaveManager.has_battle_save()):
        if status_label != null:
            status_label.text = "No saved game found."
        return

    SaveManager.load_weapon_data()
    SaveManager.load_on_next_battle = false

    var saved_scene := SaveManager.get_last_scene()
    if saved_scene.is_empty() and SaveManager.has_battle_save():
        saved_scene = SaveManager.BATTLE_SCENE_PATH

    if saved_scene.is_empty():
        if status_label != null:
            status_label.text = "No saved game found."
        return

    if saved_scene == SaveManager.BATTLE_SCENE_PATH:
        _load_saved_battle()
    else:
        _open_saved_scene(saved_scene)


func _open_saved_scene(saved_scene: String) -> void:
    if not ResourceLoader.exists(saved_scene):
        if status_label != null:
            status_label.text = "Saved scene could not be found."
        push_error("Saved scene does not exist: " + saved_scene)
        return

    var error := get_tree().change_scene_to_file(saved_scene)
    if error != OK:
        if status_label != null:
            status_label.text = "Could not load saved game."
        push_error("Could not load saved scene: " + saved_scene)


func _load_saved_battle() -> void:
    var saved_data: Dictionary = SaveManager.get_battle_data()
    if saved_data.is_empty():
        if status_label != null:
            status_label.text = "No saved battle found."
        return

    var stage_index := int(saved_data.get("stage_index", -1))
    var saved_stage: Dictionary = StageData.get_stage(stage_index)
    if saved_stage.is_empty():
        if status_label != null:
            status_label.text = "Saved stage could not be found."
        return

    var battle_scene := load(SaveManager.BATTLE_SCENE_PATH) as PackedScene
    if battle_scene == null:
        push_error("Could not load battle scene.")
        return

    var battle := battle_scene.instantiate()
    if battle == null:
        push_error("Could not create saved battle.")
        return

    var old_scene := get_tree().current_scene
    get_tree().root.add_child(battle)
    battle.setup_stage(saved_stage)
    battle.setup_character(str(saved_data.get("selected_character", "John")))
    battle.restore_saved_battle(saved_data)
    get_tree().current_scene = battle
    if is_instance_valid(old_scene):
        old_scene.queue_free()

    if status_label != null:
        status_label.text = "Game loaded."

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
