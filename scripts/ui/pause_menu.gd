extends Control

const MAIN_MENU_PATH := "res://scenes/main_menu.tscn"
const HOME_BASE_PATH := "res://scenes/home_base2.tscn"
const BATTLE_SCENE_PATH := "res://scenes/battle_scene.tscn"
const SettingsPanelScript = preload("res://scripts/ui/settings_panel.gd")

# Menu layout.
const BUTTON_WIDTH := 290.0
const BUTTON_HEIGHT := 56.0
const BUTTON_SEPARATION := 8
const PANEL_WIDTH := 330.0
const PANEL_PADDING := 18.0

# Button animations.
const HOVER_SCALE := 1.05
const PRESSED_SCALE := 0.94
const ANIMATION_SPEED := 0.12

var menu_container: VBoxContainer
var panel: PanelContainer
var center_container: CenterContainer

var title_label: Label
var status_label: Label
var settings_panel: PanelContainer
var settings_center: CenterContainer

var resume_button: BaseButton
var save_button: BaseButton
var load_button: BaseButton
var settings_button: BaseButton
var main_menu_button: BaseButton
var quit_button: BaseButton

var button_tweens: Dictionary = {}
var button_scales: Dictionary = {}

func _ready() -> void:
    process_mode = Node.PROCESS_MODE_ALWAYS
    # Make the pause menu fill the screen.

    set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    offset_left = 0.0
    offset_top = 0.0
    offset_right = 0.0
    offset_bottom = 0.0
    add_to_group("pause_menu")

    # Find the menu layout.
    center_container = find_child("CenterContainer", true, false) as CenterContainer
    panel = find_child("PanelContainer", true, false) as PanelContainer
    menu_container = find_child("VBoxContainer", true, false) as VBoxContainer

    if menu_container == null:
        push_error("PauseMenu: VBoxContainer was not found.")
        return

    title_label = menu_container.get_node_or_null("Title") as Label
    status_label = menu_container.get_node_or_null("StatusLabel") as Label

    # Find or create the buttons.
    resume_button = _get_or_create_button("ResumeButton", "RESUME")
    save_button = _get_or_create_button("SaveButton", "SAVE GAME")
    load_button = _get_or_create_button("LoadButton", "LOAD GAME")
    settings_button = _get_or_create_button("SettingsButton", "SETTINGS")
    main_menu_button = _get_or_create_button("MenuButton", "MAIN MENU")
    quit_button = _get_or_create_button("QuitButton", "QUIT GAME")

    # Remove buttons that are not used.
    _remove_button_if_present("SettingsButton2")
    _remove_button_if_present("FurnitureButton")
    _remove_button_if_present("LevelSelectButton")
    _remove_button_if_present("HomeBaseButton")
    _remove_button_if_present("DeleteSaveButton")

    # Set the button order.
    var ordered_buttons: Array[BaseButton] = [
        resume_button,
        save_button,
        load_button,
        settings_button,
        main_menu_button,
        quit_button
    ]

    for button in ordered_buttons:
        if button.get_parent() == menu_container:
            menu_container.remove_child(button)

    for button in ordered_buttons:
        _style_button(button)
        menu_container.add_child(button)

    # Set up the layout.
    menu_container.add_theme_constant_override(
        "separation",
        BUTTON_SEPARATION
    )

    menu_container.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
    menu_container.size_flags_vertical = Control.SIZE_SHRINK_CENTER

    # Add the title.
    if title_label != null:
        title_label.text = "PAUSED"
        title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
        title_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
        title_label.add_theme_font_size_override("font_size", 30)
        title_label.add_theme_color_override("font_color", Color("#00e676"))
        title_label.add_theme_color_override("font_shadow_color", Color("#003b24"))
        title_label.custom_minimum_size.y = 44

    # Set the panel style.
    if panel != null:
        panel.custom_minimum_size = Vector2(PANEL_WIDTH, 0)
        panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
        panel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
        panel.add_theme_stylebox_override(
            "panel",
            _make_panel_style()
        )

    # Make the panel fill the screen.
    if center_container != null:
        center_container.set_anchors_and_offsets_preset(
            Control.PRESET_FULL_RECT
        )

    # Connect the buttons.
    _connect_button(resume_button, _on_resume_pressed)
    _connect_button(save_button, _on_save_pressed)
    _connect_button(load_button, _on_load_pressed)
    _connect_button(settings_button, _on_settings_pressed)
    _connect_button(main_menu_button, _on_main_menu_pressed)
    _connect_button(quit_button, _on_quit_pressed)

    # Set up button animations.
    for button in ordered_buttons:
        _setup_button_animation(button)

    _update_load_button()

    hide()

# Create the buttons.

func _get_or_create_button(
    button_name: String,
    button_text: String
) -> BaseButton:

    var button := menu_container.get_node_or_null(button_name) as BaseButton

    if button == null:
        var new_button := Button.new()
        new_button.name = button_name
        new_button.text = button_text
        button = new_button
        menu_container.add_child(button)

    _set_button_text(button, button_text)

    return button

func _set_button_text(button: BaseButton, button_text: String) -> void:
    if button is Button:
        (button as Button).text = button_text

    var label := button.get_node_or_null("Label") as Label

    if label != null:
        label.text = button_text
        label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
        label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
        label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
        label.mouse_filter = Control.MOUSE_FILTER_IGNORE
        label.add_theme_font_size_override("font_size", 19)
        label.add_theme_color_override("font_color", Color("#f2f2f2"))
        label.add_theme_color_override("font_shadow_color", Color("#07150e"))

func _remove_button_if_present(button_name: String) -> void:
    var button := menu_container.get_node_or_null(button_name)

    if button != null:
        button.queue_free()

func _style_button(button: BaseButton) -> void:
    button.custom_minimum_size = Vector2(
        BUTTON_WIDTH,
        BUTTON_HEIGHT
    )

    button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
    button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
    button.focus_mode = Control.FOCUS_ALL
    button.mouse_filter = Control.MOUSE_FILTER_STOP

    if button is Button:
        var regular_button := button as Button
        regular_button.add_theme_font_size_override("font_size", 19)

    _setup_button_label(button)

func _setup_button_label(button: BaseButton) -> void:
    var label := button.get_node_or_null("Label") as Label

    if label != null:
        label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
        label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
        label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
        label.mouse_filter = Control.MOUSE_FILTER_IGNORE

func _make_panel_style() -> StyleBoxFlat:
    var style := StyleBoxFlat.new()

    style.bg_color = Color("#101820")
    style.border_color = Color("#00e676")
    style.set_border_width_all(3)
    style.set_corner_radius_all(4)
    style.shadow_color = Color(0.0, 0.0, 0.0, 0.55)
    style.shadow_size = 14

    style.content_margin_left = PANEL_PADDING
    style.content_margin_right = PANEL_PADDING
    style.content_margin_top = PANEL_PADDING
    style.content_margin_bottom = PANEL_PADDING

    return style

# Button animations.

func _setup_button_animation(button: BaseButton) -> void:
    button.pivot_offset = button.size / 2.0
    button_scales[button] = button.scale

    button.mouse_entered.connect(
        _on_button_hover.bind(button)
    )

    button.mouse_exited.connect(
        _on_button_exit.bind(button)
    )

    button.button_down.connect(
        _on_button_down.bind(button)
    )

    button.button_up.connect(
        _on_button_up.bind(button)
    )

func _on_button_hover(button: BaseButton) -> void:
    if button.disabled:
        return

    _animate_button(
        button,
        button_scales[button] * HOVER_SCALE,
        Color(1.15, 1.15, 1.15, 1.0)
    )

func _on_button_exit(button: BaseButton) -> void:
    if button.disabled:
        return

    _animate_button(
        button,
        button_scales[button],
        Color.WHITE
    )

func _on_button_down(button: BaseButton) -> void:
    if button.disabled:
        return

    _animate_button(
        button,
        button_scales[button] * PRESSED_SCALE,
        Color(0.75, 0.75, 0.75, 1.0)
    )

func _on_button_up(button: BaseButton) -> void:
    if button.disabled:
        return

    if button.get_global_rect().has_point(
        get_global_mouse_position()
    ):
        _on_button_hover(button)
    else:
        _on_button_exit(button)

func _animate_button(
    button: BaseButton,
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

# Pause menu controls.

func _input(event: InputEvent) -> void:
    if not visible:
        return

    if event is InputEventKey and event.pressed and not event.echo:
        if event.keycode == KEY_ESCAPE:
            if is_instance_valid(settings_center):
                _close_settings()
            else:
                close_menu()

            get_viewport().set_input_as_handled()

func open_menu() -> void:
    show()
    get_tree().paused = true
    _update_load_button()

func close_menu() -> void:
    hide()
    get_tree().paused = false

# Button actions.

func _on_resume_pressed() -> void:
    close_menu()

func _on_save_pressed() -> void:
    var current_scene := get_tree().current_scene

    if SaveManager.save_game(current_scene):
        _show_status("Game saved.")
    else:
        _show_status("Could not save game.")

    _update_load_button()


func _on_load_pressed() -> void:
    var saved_scene := SaveManager.get_last_scene()

    # Support older saves that only contain battle data.
    if saved_scene.is_empty() and SaveManager.has_battle_save():
        saved_scene = BATTLE_SCENE_PATH

    if saved_scene.is_empty():
        _show_status("No saved game found.")
        _update_load_button()
        return

    get_tree().paused = false
    load_on_saved_scene(saved_scene)


func load_on_saved_scene(saved_scene: String) -> void:
    if saved_scene == BATTLE_SCENE_PATH:
        _load_saved_battle()
        return

    if not ResourceLoader.exists(saved_scene):
        _show_status("The saved scene could not be found.")
        push_error("Saved scene does not exist: " + saved_scene)
        return

    var error := get_tree().change_scene_to_file(saved_scene)
    if error != OK:
        _show_status("Could not load the saved game.")
        push_error("Could not load saved scene: " + saved_scene)


func _load_saved_battle() -> void:
    var saved_data: Dictionary = SaveManager.get_battle_data()
    if saved_data.is_empty():
        _show_status("No saved battle found.")
        return

    var stage_index := int(saved_data.get("stage_index", -1))
    var saved_stage: Dictionary = StageData.get_stage(stage_index)
    if saved_stage.is_empty():
        _show_status("The saved stage could not be found.")
        push_error("Could not find saved stage: %d" % stage_index)
        return

    var battle_scene := load(BATTLE_SCENE_PATH) as PackedScene
    if battle_scene == null:
        _show_status("Could not load the battle scene.")
        return

    var battle := battle_scene.instantiate()
    if battle == null:
        _show_status("Could not create the saved battle.")
        return

    if not battle.has_method("setup_stage") or not battle.has_method("setup_character") or not battle.has_method("restore_saved_battle"):
        battle.queue_free()
        _show_status("Battle scene is missing save/load functions.")
        push_error("Battle scene does not support restoring saved battles.")
        return

    var character_name := str(saved_data.get("selected_character", "John"))
    var old_scene := get_tree().current_scene

    # Add it first so the battle scene can create its board and save component.
    get_tree().root.add_child(battle)
    battle.setup_stage(saved_stage)
    battle.setup_character(character_name)
    battle.restore_saved_battle(saved_data)
    get_tree().current_scene = battle

    if is_instance_valid(old_scene):
        old_scene.queue_free()

    _show_status("Game loaded.")

func _on_settings_pressed() -> void:
    if is_instance_valid(settings_panel):
        settings_panel.queue_free()

    settings_center = CenterContainer.new()
    settings_center.name = "SettingsOverlay"
    settings_center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    settings_center.offset_left = 0.0
    settings_center.offset_top = 0.0
    settings_center.offset_right = 0.0
    settings_center.offset_bottom = 0.0
    settings_center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    settings_center.size_flags_vertical = Control.SIZE_EXPAND_FILL
    settings_center.process_mode = Node.PROCESS_MODE_ALWAYS
    settings_center.mouse_filter = Control.MOUSE_FILTER_STOP
    settings_center.z_index = 100
    add_child(settings_center)

    settings_panel = SettingsPanelScript.new()
    settings_panel.custom_minimum_size = Vector2(520, 590)
    settings_panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
    settings_panel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
    settings_panel.closed.connect(_close_settings)
    settings_center.add_child(settings_panel)
    menu_container.hide()

func _close_settings() -> void:
    if is_instance_valid(settings_center):
        settings_center.queue_free()
    settings_center = null
    settings_panel = null
    menu_container.show()

func _on_main_menu_pressed() -> void:
    get_tree().paused = false

    var error := get_tree().change_scene_to_file(
        MAIN_MENU_PATH
    )

    if error != OK:
        push_error("Could not open Main Menu.")

func _on_quit_pressed() -> void:
    get_tree().paused = false
    get_tree().quit()

# Status and save data.

func _update_load_button() -> void:
    if load_button != null:
        load_button.disabled = not (
            SaveManager.has_game_save()
            or SaveManager.has_battle_save()
        )

func _show_status(message: String) -> void:
    print(message)

    if status_label != null:
        status_label.text = message

func _connect_button(
    button: BaseButton,
    callback: Callable
) -> void:

    if not button.pressed.is_connected(callback):
        button.pressed.connect(callback)
