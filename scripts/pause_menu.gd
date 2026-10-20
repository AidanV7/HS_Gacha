
extends Control

const MAIN_MENU_PATH := "res://scenes/main_menu.tscn"

@onready var resume_button: Button = $CenterContainer/PanelContainer/VBoxContainer/ResumeButton
@onready var furniture_button: Button = $CenterContainer/PanelContainer/VBoxContainer/FurnitureButton
@onready var settings_button: Button = $CenterContainer/PanelContainer/VBoxContainer/SettingsButton
@onready var menu_button: Button = $CenterContainer/PanelContainer/VBoxContainer/MenuButton
@onready var quit_button: Button = $CenterContainer/PanelContainer/VBoxContainer/QuitButton


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS

	resume_button.pressed.connect(_on_resume_pressed)
	furniture_button.pressed.connect(_on_furniture_pressed)
	settings_button.pressed.connect(_on_settings_pressed)
	menu_button.pressed.connect(_on_menu_pressed)
	quit_button.pressed.connect(_on_quit_pressed)

	hide()


func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and not event.is_echo():
		if visible:
			close_menu()
		else:
			open_menu()


func open_menu() -> void:
	show()
	get_tree().paused = true


func close_menu() -> void:
	hide()
	get_tree().paused = false


func _on_resume_pressed() -> void:
	close_menu()


func _on_furniture_pressed() -> void:
	print("Furniture menu coming soon")


func _on_settings_pressed() -> void:
	print("Settings menu coming soon")


func _on_menu_pressed() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file(MAIN_MENU_PATH)


func _on_quit_pressed() -> void:
	get_tree().paused = false
	get_tree().quit()
