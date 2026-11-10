extends Control

const HOME_BASE_PATH := "res://scenes/home_base.tscn"
const LOGIN_SCENE_PATH := "res://scenes/login_scene.tscn"

var new_game_button: Button
var load_game_button: Button
var settings_button: Button
var quit_button: Button
var status_label: Label

var login_button: Button
var username_label: Label


func _ready() -> void:
    new_game_button = find_child("NewGameButton", true, false) as Button
    load_game_button = find_child("LoadGameButton", true, false) as Button
    settings_button = find_child("SettingsButton", true, false) as Button
    quit_button = find_child("QuitButton", true, false) as Button
    status_label = find_child("StatusLabel", true, false) as Label

    login_button = find_child("LoginButton", true, false) as Button
    username_label = find_child("UsernameLabel", true, false) as Label

    if new_game_button == null or load_game_button == null:
        push_error("MainMenu: NewGameButton or LoadGameButton is missing.")
        return

    new_game_button.pressed.connect(_on_new_game_pressed)
    load_game_button.pressed.connect(_on_load_game_pressed)

    if settings_button != null:
        settings_button.pressed.connect(_on_settings_pressed)

    if quit_button != null:
        quit_button.pressed.connect(_on_quit_pressed)

    if login_button != null:
        login_button.pressed.connect(_on_login_pressed)

    var is_logged_in := not DBClient.access_token.is_empty()
    if login_button != null:
        login_button.text = "LOG OUT" if is_logged_in else "LOG IN"
    if username_label != null:
        username_label.text = str(DBClient.current_user.get("username", "Guest")) if is_logged_in else "Guest"

    load_game_button.disabled = not SaveManager.has_battle_save()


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

    # Open the home base, not the battle scene.
    SaveManager.load_on_next_battle = false
    _open_home_base()

func _on_login_pressed() -> void:
    if not DBClient.access_token.is_empty():
        login_button.disabled = true
        var result: Dictionary = await DBClient.logout()
        login_button.disabled = false
        login_button.text = "LOG IN"
        if username_label != null:
            username_label.text = "Guest"
        if status_label != null:
            status_label.text = "Logged out." if result.get("ok", false) else "Signed out locally; server logout failed."
        return

    var error := get_tree().change_scene_to_file(LOGIN_SCENE_PATH)
    if error != OK:
        push_error("MainMenu: Could not open login scene.")

func _open_home_base() -> void:
    var error := get_tree().change_scene_to_file(HOME_BASE_PATH)

    if error != OK:
        if status_label != null:
            status_label.text = "Could not load home base."
        push_error("Could not load: " + HOME_BASE_PATH)


func _on_settings_pressed() -> void:
    if status_label != null:
        status_label.text = "Settings coming soon."


func _on_quit_pressed() -> void:
    get_tree().quit()
