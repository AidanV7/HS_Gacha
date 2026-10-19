
extends Control

const STAGE_SELECT_SCENE: PackedScene = preload("res://scenes/stage_select.tscn")

@export var move_speed: float = 220.0

# Normalized coordinates for the walkable floor.
# Adjust these if you change the room artwork.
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
var menu_open: bool = true
var player_near_window: bool = false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	_setup_background()
	_create_player()
	_build_menu()
	_create_status_label()
	_create_window_trigger()

	get_viewport().size_changed.connect(_on_viewport_resized)
	_position_player()


func _process(delta: float) -> void:
	if player == null:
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

	if direction == Vector2.ZERO:
		return

	direction = direction.normalized()
	var movement: Vector2 = direction * move_speed * delta
	var candidate: Vector2 = player.position + movement

	if _is_inside_floor(candidate):
		player.position = candidate
	else:
		var candidate_x := player.position + Vector2(movement.x, 0.0)
		if _is_inside_floor(candidate_x):
			player.position.x = candidate_x.x

		var candidate_y := player.position + Vector2(0.0, movement.y)
		if _is_inside_floor(candidate_y):
			player.position.y = candidate_y.y

	_update_window_proximity()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("interact") or (
		event is InputEventKey
		and event.pressed
		and not event.echo
		and event.keycode == KEY_E
	):
		if player_near_window:
			_jump_through_window()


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
	collision.name = "CollisionShape2D"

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
		var angle := TAU * float(i) / 20.0
		head_points.append(Vector2(
			cos(angle) * 9.0,
			sin(angle) * 9.0
		))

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
	# A separate trigger is used because the player is created in code.
	# Change these normalized coordinates to match your window.
	window_area = Area2D.new()
	window_area.name = "WindowTrigger"
	window_area.collision_layer = 0
	window_area.collision_mask = 1
	add_child(window_area)

	var shape_node := CollisionShape2D.new()
	shape_node.name = "CollisionShape2D"

	var shape := RectangleShape2D.new()
	shape.size = Vector2(100, 100)
	shape_node.shape = shape
	window_area.add_child(shape_node)

	window_area.body_entered.connect(_on_window_body_entered)
	window_area.body_exited.connect(_on_window_body_exited)

	_position_window_trigger()


func _position_window_trigger() -> void:
	if window_area == null:
		return

	var screen_size := get_viewport_rect().size

	# Approximate position of the window in the room image.
	window_area.position = Vector2(
		screen_size.x * 0.625,
		screen_size.y * 0.235
	)


func _update_window_proximity() -> void:
	if player == null or window_area == null:
		return

	var distance := player.global_position.distance_to(
		window_area.global_position
	)

	player_near_window = distance < 100.0

	if player_near_window:
		status_label.text = "E: JUMP THROUGH WINDOW"
	else:
		status_label.text = "WASD / ARROWS: MOVE"


func _on_window_body_entered(body: Node2D) -> void:
	if body == player:
		player_near_window = true
		status_label.text = "E: JUMP THROUGH WINDOW"


func _on_window_body_exited(body: Node2D) -> void:
	if body == player:
		player_near_window = false
		status_label.text = "WASD / ARROWS: MOVE"


func _jump_through_window() -> void:
	# Temporary destination on the other side of the window.
	# Replace this with a scene transition when the other room exists.
	var screen_size := get_viewport_rect().size

	var destination := Vector2(
		screen_size.x * 0.70,
		screen_size.y * 0.48
	)

	if not _is_inside_floor(destination):
		destination = Vector2(
			screen_size.x * 0.50,
			screen_size.y * 0.60
		)

	player.position = destination
	player_near_window = false
	status_label.text = "You jumped through the broken window."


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
	var start := Vector2(
		screen_size.x * 0.50,
		screen_size.y * 0.66
	)

	if _is_inside_floor(start):
		player.position = start
	else:
		player.position = Vector2(
			screen_size.x * 0.50,
			screen_size.y * 0.60
		)


func _build_menu() -> void:
	var home_ui := get_node_or_null("HomeUI") as CanvasLayer

	if home_ui == null:
		home_ui = CanvasLayer.new()
		home_ui.name = "HomeUI"
		add_child(home_ui)

	var old_menu := home_ui.get_node_or_null("Menu")
	if old_menu != null:
		old_menu.queue_free()

	var old_home_menu := home_ui.get_node_or_null("HomeMenu")
	if old_home_menu != null:
		old_home_menu.queue_free()

	menu_panel = PanelContainer.new()
	menu_panel.name = "HomeMenu"
	menu_panel.position = Vector2(24, 24)
	menu_panel.custom_minimum_size = Vector2(280, 0)
	menu_panel.z_index = 10

	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color("#202020")
	panel_style.set_corner_radius_all(10)
	panel_style.content_margin_left = 14
	panel_style.content_margin_right = 14
	panel_style.content_margin_top = 14
	panel_style.content_margin_bottom = 14
	menu_panel.add_theme_stylebox_override("panel", panel_style)
	home_ui.add_child(menu_panel)

	var layout := VBoxContainer.new()
	layout.name = "MenuLayout"
	layout.add_theme_constant_override("separation", 10)
	menu_panel.add_child(layout)

	var heading := Label.new()
	heading.text = "HOME BASE"
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.add_theme_font_size_override("font_size", 22)
	layout.add_child(heading)

	_add_menu_button(layout, "LevelSelectButton", "LEVEL SELECT", _on_level_select_pressed)
	_add_menu_button(layout, "CharacterButton", "CHARACTERS", _on_character_pressed)
	_add_menu_button(layout, "FurnitureButton", "FURNITURE", _on_furniture_pressed)
	_add_menu_button(layout, "SettingsButton", "SETTINGS", _on_settings_pressed)


func _add_menu_button(
	layout: VBoxContainer,
	node_name: String,
	button_text: String,
	callback: Callable
) -> void:
	var button := Button.new()
	button.name = node_name
	button.text = button_text
	button.custom_minimum_size = Vector2(250, 44)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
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


func _create_status_label() -> void:
	var home_ui := get_node_or_null("HomeUI") as CanvasLayer

	if home_ui == null:
		home_ui = CanvasLayer.new()
		home_ui.name = "HomeUI"
		add_child(home_ui)

	var old_label := home_ui.get_node_or_null("StatusLabel")
	if old_label != null:
		old_label.queue_free()

	status_label = Label.new()
	status_label.name = "StatusLabel"
	status_label.add_theme_font_size_override("font_size", 17)
	status_label.add_theme_color_override("font_color", Color.WHITE)
	status_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	status_label.text = "WASD / ARROWS: MOVE"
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


func _on_level_select_pressed() -> void:
	var error := get_tree().change_scene_to_packed(STAGE_SELECT_SCENE)

	if error != OK:
		status_label.text = "Could not open level selection. Check the scene path."


func _on_character_pressed() -> void:
	status_label.text = "CHARACTER SELECT — COMING SOON"


func _on_furniture_pressed() -> void:
	status_label.text = "FURNITURE MODE — COMING SOON"


func _on_settings_pressed() -> void:
	status_label.text = "SETTINGS — COMING SOON"
