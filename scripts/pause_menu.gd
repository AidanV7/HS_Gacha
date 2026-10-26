extends Control

const MAIN_MENU_PATH := "res://scenes/main_menu.tscn"
const HOME_BASE_PATH := "res://scenes/home_base.tscn"
const BATTLE_SCENE_PATH := "res://scenes/battle_scene.tscn"

var menu_container: VBoxContainer
var title_label: Label
var status_label: Label

var resume_button: Button
var save_button: Button
var load_button: Button
var settings_button: Button
var main_menu_button: Button
var quit_button: Button


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS

	menu_container = get_node_or_null(
		"CenterContainer/PanelContainer/VBoxContainer"
	) as VBoxContainer

	if menu_container == null:
		push_error("PauseMenu: VBoxContainer was not found. Check the scene tree.")
		return

	title_label = menu_container.get_node_or_null("Title") as Label
	status_label = menu_container.get_node_or_null("StatusLabel") as Label

	# Find existing buttons or create them if missing.
	resume_button = _get_or_create_button("ResumeButton", "RESUME")
	save_button = _get_or_create_button("SaveButton", "SAVE GAME")
	load_button = _get_or_create_button("LoadButton", "LOAD GAME")
	settings_button = _get_or_create_button("SettingsButton", "SETTINGS")
	main_menu_button = _get_or_create_button("MenuButton", "MAIN MENU")
	quit_button = _get_or_create_button("QuitButton", "QUIT GAME")

	# Remove buttons that are no longer wanted.
	_remove_button_if_present("SettingsButton2")
	_remove_button_if_present("FurnitureButton")
	_remove_button_if_present("LevelSelectButton")
	_remove_button_if_present("HomeBaseButton")
	_remove_button_if_present("DeleteSaveButton")

	# Arrange the menu in the requested order.
	var ordered_buttons: Array[Button] = [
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

	menu_container.add_theme_constant_override("separation", 10)

	_connect_button(resume_button, _on_resume_pressed)
	_connect_button(save_button, _on_save_pressed)
	_connect_button(load_button, _on_load_pressed)
	_connect_button(settings_button, _on_settings_pressed)
	_connect_button(main_menu_button, _on_main_menu_pressed)
	_connect_button(quit_button, _on_quit_pressed)

	if title_label != null:
		title_label.text = "PAUSED"
		title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		title_label.add_theme_font_size_override("font_size", 25)

	var panel := get_node_or_null(
		"CenterContainer/PanelContainer"
	) as PanelContainer

	if panel != null:
		panel.custom_minimum_size = Vector2(330, 0)
		panel.add_theme_stylebox_override("panel", _make_panel_style())

	_update_load_button()
	hide()


func _get_or_create_button(button_name: String, button_text: String) -> Button:
	var button := menu_container.get_node_or_null(button_name) as Button

	if button == null:
		button = Button.new()
		button.name = button_name
		button.text = button_text
		menu_container.add_child(button)

	button.text = button_text
	return button


func _remove_button_if_present(button_name: String) -> void:
	var button := menu_container.get_node_or_null(button_name)

	if button != null:
		button.queue_free()


func _style_button(button: Button) -> void:
	button.custom_minimum_size = Vector2(290, 48)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.add_theme_font_size_override("font_size", 19)
	button.focus_mode = Control.FOCUS_ALL


func _make_panel_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.12, 0.12, 0.14, 0.90)
	style.set_corner_radius_all(12)
	style.set_content_margin_all(18.0)
	return style


func _connect_button(button: Button, callback: Callable) -> void:
	if not button.pressed.is_connected(callback):
		button.pressed.connect(callback)


func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and not event.is_echo():
		if visible:
			close_menu()
		else:
			open_menu()


func open_menu() -> void:
	show()
	get_tree().paused = true
	_update_load_button()


func close_menu() -> void:
	hide()
	get_tree().paused = false


func _on_resume_pressed() -> void:
	close_menu()


func _on_save_pressed() -> void:
	var current_scene := get_tree().current_scene

	if current_scene != null and current_scene.has_method("save_current_battle"):
		current_scene.save_current_battle()
		_show_status("Game saved.")
		_update_load_button()
	else:
		_show_status("There is no active battle to save.")


func _on_load_pressed() -> void:
	if not SaveManager.has_battle_save():
		_show_status("No saved battle found.")
		_update_load_button()
		return

	get_tree().paused = false
	SaveManager.load_on_next_battle = true

	var error := get_tree().change_scene_to_file(BATTLE_SCENE_PATH)

	if error != OK:
		SaveManager.load_on_next_battle = false
		_show_status("Could not load the saved battle.")
		push_error("Could not load saved battle: " + BATTLE_SCENE_PATH)


func _on_settings_pressed() -> void:
	_show_status("Settings coming soon.")


func _on_main_menu_pressed() -> void:
	get_tree().paused = false

	var error := get_tree().change_scene_to_file(MAIN_MENU_PATH)

	if error != OK:
		push_error("Could not open Main Menu.")


func _on_quit_pressed() -> void:
	get_tree().paused = false
	get_tree().quit()


func _update_load_button() -> void:
	if load_button != null:
		load_button.disabled = not SaveManager.has_battle_save()


func _show_status(message: String) -> void:
	print(message)

	if status_label != null:
		status_label.text = message
