extends Control

const HOME_BASE_PATH := "res://scenes/home_base.tscn"
const BATTLE_SCENE_PATH := "res://scenes/battle_scene.tscn"

var new_game_button: Button
var load_game_button: Button
var settings_button: Button
var quit_button: Button
var status_label: Label


func _ready() -> void:
	new_game_button = find_child("NewGameButton", true, false) as Button
	load_game_button = find_child("LoadGameButton", true, false) as Button
	settings_button = find_child("SettingsButton", true, false) as Button
	quit_button = find_child("QuitButton", true, false) as Button
	status_label = find_child("StatusLabel", true, false) as Label

	if new_game_button == null:
		push_error("MainMenu: Add a Button named NewGameButton.")
		return

	if load_game_button == null:
		push_error("MainMenu: Add a Button named LoadGameButton.")
		return

	if settings_button == null:
		push_error("MainMenu: Add a Button named SettingsButton.")
		return

	if quit_button == null:
		push_error("MainMenu: Add a Button named QuitButton.")
		return

	new_game_button.pressed.connect(_on_new_game_pressed)
	load_game_button.pressed.connect(_on_load_game_pressed)
	settings_button.pressed.connect(_on_settings_pressed)
	quit_button.pressed.connect(_on_quit_pressed)

	load_game_button.disabled = not SaveManager.has_battle_save()


func _on_new_game_pressed() -> void:
	if status_label != null:
		status_label.text = "Starting a new game..."

	SaveManager.start_new_game()

	var error := get_tree().change_scene_to_file(HOME_BASE_PATH)

	if error != OK:
		if status_label != null:
			status_label.text = "Could not load the home base."

		push_error("Failed to load: " + HOME_BASE_PATH)


func _on_load_game_pressed() -> void:
	if not SaveManager.has_battle_save():
		if status_label != null:
			status_label.text = "No saved game found."
		return

	if status_label != null:
		status_label.text = "Loading home base..."

	SaveManager.load_on_next_battle = false

	var error := get_tree().change_scene_to_file(
		"res://scenes/home_base.tscn"
	)

	if error != OK:
		if status_label != null:
			status_label.text = "Could not load home base."
		push_error("Could not load home base scene.")

func _on_settings_pressed() -> void:
	if status_label != null:
		status_label.text = "Settings coming soon."


func _on_quit_pressed() -> void:
	get_tree().quit()
