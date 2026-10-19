
extends Control

const STAGE_SELECT_SCENE: PackedScene = preload("res://scenes/stage_select.tscn")

@export var main_menu_scene: PackedScene
@export var move_speed: float = 220.0
@export var window_position_ratio: Vector2 = Vector2(0.63, 0.27)
@export var window_interaction_distance: float = 170.0

const CYAN := Color("#36e0cb")
const YELLOW := Color("#f7e733")
const WHITE := Color("#f4efff")

var floor_polygon: PackedVector2Array = PackedVector2Array([
	Vector2(0.462, 0.385),
	Vector2(0.137, 0.627),
	Vector2(0.503, 0.923),
	Vector2(0.840, 0.620)
])

var player: CharacterBody2D
var room_world: Node2D
var status_label: Label
var menu_panel: PanelContainer
var window_area: Area2D
var menu_layout: VBoxContainer
var settings_panel: PanelContainer
var master_volume_slider: HSlider
var fullscreen_button: CheckButton

var menu_open: bool = false
var player_near_window: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	_setup_background()
	_create_player()
	_build_menu()
	_create_status_label()
	_create_window_trigger()

	get_viewport().size_changed.connect(_on_viewport_resized)

	_position_player()
	_update_window_proximity()
	_set_pause_menu(false)


func _process(delta: float) -> void:
	if player == null or menu_open:
		return

	var direction := Vector2.ZERO

	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		direction += Vector2(1.0, -0.5)
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		direction += Vector2(-1.0, 0.5)
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		direction += Vector2(-1.0, -0.5)
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		direction += Vector2(1.0, 0.5)

	if direction != Vector2.ZERO:
		direction = direction.normalized()
		var movement: Vector2 = direction * move_speed * delta
		var candidate: Vector2 = player.position + movement

		if _is_inside_floor(candidate):
			player.position = candidate
		else:
			var candidate_x: Vector2 = player.position + Vector2(movement.x, 0.0)
			if _is_inside_floor(candidate_x):
				player.position.x = candidate_x.x

			var candidate_y: Vector2 = player.position + Vector2(0.0, movement.y)
			if _is_inside_floor(candidate_y):
				player.position.y = candidate_y.y

	_update_window_proximity()


func _unhandled_input(event: InputEvent) -> void:
	if not event is InputEventKey:
		return
	if not event.pressed or event.echo:
		return

	if event.keycode == KEY_ESCAPE:
		_set_pause_menu(not menu_open)
		get_viewport().set_input_as_handled()
		return

	if event.keycode == KEY_E and not menu_open and player_near_window:
		_open_level_select()
		get_viewport().set_input_as_handled()


func _setup_background() -> void:
	var background := get_node_or_null("Room") as TextureRect
	if background == null:
		background = get_node_or_null("TextureRect") as TextureRect

	if background == null:
		push_warning("Add a TextureRect named Room or TextureRect.")
		return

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

	player = CharacterBody2D.new()
	player.name = "Player"
	player.scale = Vector2(1.5, 1.5)
	player.add_to_group("player")
	player.collision_layer = 1
	player.collision_mask = 0
	room_world.add_child(player)

	var collision := CollisionShape2D.new()
	var capsule := CapsuleShape2D.new()
	capsule.radius = 8.0
	capsule.height = 24.0
	collision.shape = capsule
	player.add_child(collision)

	var shadow := Polygon2D.new()
	shadow.name = "Shadow"
	shadow.color = Color(0, 0, 0, 0.25)
	shadow.polygon = PackedVector2Array([
		Vector2(-15, 0), Vector2(0, -7),
		Vector2(15, 0), Vector2(0, 7)
	])
	player.add_child(shadow)

	var shoes := Polygon2D.new()
	shoes.name = "Shoes"
	shoes.color = Color("#28252b")
	shoes.polygon = PackedVector2Array([
		Vector2(-13, -3), Vector2(-5, -9),
		Vector2(0, -5), Vector2(-5, 1),
		Vector2(5, 1), Vector2(0, -5),
		Vector2(8, -9), Vector2(14, -3),
		Vector2(5, 4), Vector2(-5, 4)
	])
	shoes.position = Vector2(0, -3)
	player.add_child(shoes)

	var body := Polygon2D.new()
	body.name = "Body"
	body.color = Color("#eeeeee")
	body.polygon = PackedVector2Array([
		Vector2(-10, -13), Vector2(-8, -34),
		Vector2(8, -34), Vector2(10, -13)
	])
	player.add_child(body)

	var emblem := Polygon2D.new()
	emblem.name = "Emblem"
	emblem.color = Color("#37c95c")
	emblem.polygon = PackedVector2Array([
		Vector2(0, -30), Vector2(5, -25),
		Vector2(0, -20), Vector2(-5, -25)
	])
	player.add_child(emblem)

	var head := Polygon2D.new()
	head.name = "Head"
	head.color = Color("#e6c7a8")
	var head_points := PackedVector2Array()

	for i in range(20):
		var angle: float = TAU * float(i) / 20.0
		head_points.append(Vector2(cos(angle) * 9.0, sin(angle) * 9.0))

	head.polygon = head_points
	head.position = Vector2(0, -42)
	player.add_child(head)

	var hair := Polygon2D.new()
	hair.name = "Hair"
	hair.color = Color("#171719")
	hair.polygon = PackedVector2Array([
		Vector2(-9, -43), Vector2(-8, -51),
		Vector2(-2, -54), Vector2(5, -51),
		Vector2(9, -45), Vector2(4, -46),
		Vector2(0, -49), Vector2(-4, -45)
	])
	player.add_child(hair)


func _create_window_trigger() -> void:
	window_area = Area2D.new()
	window_area.name = "WindowTrigger"
	window_area.collision_layer = 0
	window_area.collision_mask = 1
	add_child(window_area)

	var shape_node := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(180, 180)
	shape_node.shape = shape
	window_area.add_child(shape_node)

	window_area.body_entered.connect(_on_window_body_entered)
	window_area.body_exited.connect(_on_window_body_exited)
	_position_window_trigger()


func _position_window_trigger() -> void:
	if window_area == null:
		return

	var screen_size := get_viewport_rect().size
	window_area.position = Vector2(
		screen_size.x * window_position_ratio.x,
		screen_size.y * window_position_ratio.y
	)


func _update_window_proximity() -> void:
	if player == null or window_area == null or status_label == null:
		return

	var distance: float = player.global_position.distance_to(window_area.global_position)
	player_near_window = distance <= window_interaction_distance

	if menu_open:
		status_label.text = "GAME PAUSED  |  ESC: RESUME"
	elif player_near_window:
		status_label.text = "E: OPEN LEVEL SELECT  |  ESC: PAUSE"
	else:
		status_label.text = "WASD / ARROWS: MOVE  |  ESC: PAUSE"


func _on_window_body_entered(body: Node2D) -> void:
	if body == player:
		player_near_window = true
		_update_window_proximity()


func _on_window_body_exited(body: Node2D) -> void:
	if body == player:
		_update_window_proximity()


func _open_level_select() -> void:
	get_tree().paused = false
	var error := get_tree().change_scene_to_packed(STAGE_SELECT_SCENE)

	if error != OK:
		get_tree().paused = true
		if status_label != null:
			status_label.text = "Could not open Level Select. Check the scene path."


func _is_inside_floor(point: Vector2) -> bool:
	var screen_size := get_viewport_rect().size
	var polygon_points := PackedVector2Array()

	for normalized_point in floor_polygon:
		polygon_points.append(Vector2(
			normalized_point.x * screen_size.x,
			normalized_point.y * screen_size.y
		))

	return Geometry2D.is_point_in_polygon(point, polygon_points)


func _position_player() -> void:
	if player == null:
		return

	var screen_size := get_viewport_rect().size
	var start := Vector2(screen_size.x * 0.50, screen_size.y * 0.66)

	if _is_inside_floor(start):
		player.position = start
	else:
		player.position = Vector2(screen_size.x * 0.50, screen_size.y * 0.60)


func _build_menu() -> void:
	var home_ui := get_node_or_null("HomeUI") as CanvasLayer
	if home_ui == null:
		home_ui = CanvasLayer.new()
		home_ui.name = "HomeUI"
		home_ui.process_mode = Node.PROCESS_MODE_ALWAYS
		add_child(home_ui)

	var old_menu := home_ui.get_node_or_null("HomeMenu")
	if old_menu != null:
		old_menu.free()

	menu_panel = PanelContainer.new()
	menu_panel.name = "HomeMenu"
	menu_panel.position = Vector2(24, 24)
	menu_panel.custom_minimum_size = Vector2(300, 0)
	menu_panel.z_index = 10
	menu_panel.visible = false
	menu_panel.process_mode = Node.PROCESS_MODE_ALWAYS

	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color("#202020")
	panel_style.set_corner_radius_all(10)
	panel_style.content_margin_left = 14
	panel_style.content_margin_right = 14
	panel_style.content_margin_top = 14
	panel_style.content_margin_bottom = 14
	menu_panel.add_theme_stylebox_override("panel", panel_style)
	home_ui.add_child(menu_panel)

	menu_layout = VBoxContainer.new()
	menu_layout.name = "MenuLayout"
	menu_layout.add_theme_constant_override("separation", 10)
	menu_panel.add_child(menu_layout)

	var heading := Label.new()
	heading.text = "PAUSED"
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.add_theme_font_size_override("font_size", 24)
	heading.add_theme_color_override("font_color", CYAN)
	menu_layout.add_child(heading)

	_add_menu_button(menu_layout, "ResumeButton", "RESUME", _on_resume_pressed)
	_add_menu_button(menu_layout, "LevelSelectButton", "LEVEL SELECT", _on_level_select_pressed)
	_add_menu_button(menu_layout, "CharacterButton", "CHARACTERS", _on_character_pressed)
	_add_menu_button(menu_layout, "FurnitureButton", "FURNITURE", _on_furniture_pressed)
	_add_menu_button(menu_layout, "SettingsButton", "SETTINGS", _on_settings_pressed)
	_add_menu_button(menu_layout, "MainMenuButton", "MAIN MENU", _on_main_menu_pressed)
	_add_menu_button(menu_layout, "QuitButton", "QUIT GAME", _on_quit_pressed)

	_build_settings_panel(home_ui)


func _add_menu_button(
	layout: VBoxContainer,
	node_name: String,
	button_text: String,
	callback: Callable
) -> void:
	var button := Button.new()
	button.name = node_name
	button.text = button_text
	button.custom_minimum_size = Vector2(270, 44)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.focus_mode = Control.FOCUS_ALL
	button.add_theme_font_size_override("font_size", 16)

	var normal := StyleBoxFlat.new()
	normal.bg_color = Color("#383838")
	normal.set_corner_radius_all(5)
	button.add_theme_stylebox_override("normal", normal)

	var hover := StyleBoxFlat.new()
	hover.bg_color = Color("#555555")
	hover.set_corner_radius_all(5)
	button.add_theme_stylebox_override("hover", hover)

	var pressed := StyleBoxFlat.new()
	pressed.bg_color = Color("#292929")
	pressed.set_corner_radius_all(5)
	button.add_theme_stylebox_override("pressed", pressed)

	button.pressed.connect(callback)
	layout.add_child(button)


func _build_settings_panel(home_ui: CanvasLayer) -> void:
	settings_panel = PanelContainer.new()
	settings_panel.name = "PauseSettings"
	settings_panel.position = Vector2(350, 24)
	settings_panel.custom_minimum_size = Vector2(300, 0)
	settings_panel.visible = false
	settings_panel.z_index = 11
	settings_panel.process_mode = Node.PROCESS_MODE_ALWAYS

	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color("#202020")
	panel_style.set_corner_radius_all(10)
	panel_style.content_margin_left = 18
	panel_style.content_margin_right = 18
	panel_style.content_margin_top = 18
	panel_style.content_margin_bottom = 18
	settings_panel.add_theme_stylebox_override("panel", panel_style)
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
	volume_label.add_theme_color_override("font_color", WHITE)
	layout.add_child(volume_label)

	master_volume_slider = HSlider.new()
	master_volume_slider.min_value = 0.0
	master_volume_slider.max_value = 1.0
	master_volume_slider.step = 0.05
	master_volume_slider.value = 1.0
	master_volume_slider.custom_minimum_size = Vector2(250, 24)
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
	back_button.custom_minimum_size = Vector2(250, 40)
	back_button.pressed.connect(_on_settings_back_pressed)
	layout.add_child(back_button)


func _create_status_label() -> void:
	var home_ui := get_node_or_null("HomeUI") as CanvasLayer
	if home_ui == null:
		home_ui = CanvasLayer.new()
		home_ui.name = "HomeUI"
		home_ui.process_mode = Node.PROCESS_MODE_ALWAYS
		add_child(home_ui)

	var old_label := home_ui.get_node_or_null("StatusLabel")
	if old_label != null:
		old_label.free()

	status_label = Label.new()
	status_label.name = "StatusLabel"
	status_label.add_theme_font_size_override("font_size", 17)
	status_label.add_theme_color_override("font_color", Color.WHITE)
	status_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	status_label.process_mode = Node.PROCESS_MODE_ALWAYS
	home_ui.add_child(status_label)

	_position_status_label()


func _position_status_label() -> void:
	if status_label == null:
		return

	var screen_size := get_viewport_rect().size
	status_label.position = Vector2(24, screen_size.y - 42)
	status_label.size = Vector2(screen_size.x - 48, 30)


func _on_viewport_resized() -> void:
	_position_status_label()
	_position_window_trigger()

	if player != null and not _is_inside_floor(player.position):
		_position_player()

	_update_window_proximity()


func _set_pause_menu(open: bool) -> void:
	menu_open = open

	if menu_panel != null:
		menu_panel.visible = open
	if settings_panel != null:
		settings_panel.visible = false

	get_tree().paused = open

	if status_label != null:
		if open:
			status_label.text = "GAME PAUSED  |  ESC: RESUME"
		else:
			_update_window_proximity()


func _on_resume_pressed() -> void:
	_set_pause_menu(false)


func _on_level_select_pressed() -> void:
	_open_level_select()


func _on_character_pressed() -> void:
	status_label.text = "CHARACTER SELECT — COMING SOON"


func _on_furniture_pressed() -> void:
	status_label.text = "FURNITURE MODE — COMING SOON"


func _on_settings_pressed() -> void:
	menu_panel.visible = false
	settings_panel.visible = true


func _on_settings_back_pressed() -> void:
	settings_panel.visible = false
	menu_panel.visible = true
	status_label.text = "GAME PAUSED  |  ESC: RESUME"


func _on_volume_changed(value: float) -> void:
	var bus_index := AudioServer.get_bus_index("Master")
	if bus_index >= 0:
		if value <= 0.0:
			AudioServer.set_bus_mute(bus_index, true)
		else:
			AudioServer.set_bus_mute(bus_index, false)
			AudioServer.set_bus_volume_linear(bus_index, value)


func _on_fullscreen_toggled(enabled: bool) -> void:
	if enabled:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	else:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)


func _on_main_menu_pressed() -> void:
	if main_menu_scene == null:
		status_label.text = "Assign Main Menu Scene in the Inspector."
		return

	get_tree().paused = false
	var error := get_tree().change_scene_to_packed(main_menu_scene)

	if error != OK:
		get_tree().paused = true
		status_label.text = "Could not open Main Menu."


func _on_quit_pressed() -> void:
	get_tree().paused = false
	get_tree().quit()
