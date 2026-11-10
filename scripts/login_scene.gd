extends Control

const MAIN_MENU_PATH := "res://scenes/main_menu.tscn"

@onready var username_input: LineEdit = $CenterContainer/PanelContainer/MarginContainer/VBoxContainer/Username
@onready var password_input: LineEdit = $CenterContainer/PanelContainer/MarginContainer/VBoxContainer/Password
@onready var confirm_password_input: LineEdit = $CenterContainer/PanelContainer/MarginContainer/VBoxContainer/ConfirmPassword
@onready var login_mode_button: Button = $CenterContainer/PanelContainer/MarginContainer/VBoxContainer/ModeContainer/LoginModeButton
@onready var register_mode_button: Button = $CenterContainer/PanelContainer/MarginContainer/VBoxContainer/ModeContainer/RegisterModeButton
@onready var submit_button: Button = $CenterContainer/PanelContainer/MarginContainer/VBoxContainer/SubmitButton
@onready var status_label: Label = $CenterContainer/PanelContainer/MarginContainer/VBoxContainer/StatusLabel
@onready var back_button: Button = $CenterContainer/PanelContainer/MarginContainer/VBoxContainer/BackButton

var registering := false


func _ready() -> void:
	login_mode_button.pressed.connect(_set_registering.bind(false))
	register_mode_button.pressed.connect(_set_registering.bind(true))
	submit_button.pressed.connect(_on_submit_pressed)
	back_button.pressed.connect(_on_back_pressed)
	_set_registering(false)


func _set_registering(enabled: bool) -> void:
	registering = enabled
	login_mode_button.button_pressed = not enabled
	register_mode_button.button_pressed = enabled
	confirm_password_input.visible = enabled
	password_input.secret = not enabled
	submit_button.text = "CREATE ACCOUNT" if enabled else "LOG IN"
	status_label.text = ""


func _on_submit_pressed() -> void:
	var username := username_input.text.strip_edges()
	var password := password_input.text

	if username.is_empty() or password.is_empty():
		status_label.text = "Enter your username and password."
		return

	if registering:
		if username.length() < 3:
			status_label.text = "Username must be at least 3 characters."
			return
		if password.length() < 12:
			status_label.text = "Password must be at least 12 characters."
			return
		if password != confirm_password_input.text:
			status_label.text = "Passwords do not match."
			return

	submit_button.disabled = true
	login_mode_button.disabled = true
	register_mode_button.disabled = true
	status_label.text = "Creating account..." if registering else "Logging in..."

	var result: Dictionary
	if registering:
		result = await DBClient.register_account(username, password)
		if result.get("ok", false):
			status_label.text = "Account created. Signing in..."
			result = await DBClient.login(username, password)
	else:
		result = await DBClient.login(username, password)

	submit_button.disabled = false
	login_mode_button.disabled = false
	register_mode_button.disabled = false

	if not result.get("ok", false):
		status_label.text = _error_message(result)
		return

	get_tree().change_scene_to_file(MAIN_MENU_PATH)


func _error_message(result: Dictionary) -> String:
	var data: Variant = result.get("data", {})
	if data is Dictionary:
		var detail: Variant = data.get("detail", "Request failed.")
		if detail is Array:
			return "Please check the entered information."
		return str(detail)
	return "Request failed. Please try again."


func _on_back_pressed() -> void:
	get_tree().change_scene_to_file(MAIN_MENU_PATH)