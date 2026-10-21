
extends Control

signal battle_finished(result: String)

const MAP_COLUMNS: int = 16
const MAP_ROWS: int = 12
const MOVE_RANGE: int = 4

const ImpScript = preload("res://scripts/enemies/imp.gd")
const ArcherScript = preload("res://scripts/enemies/archer.gd")
const SprinterScript = preload("res://scripts/enemies/sprinter.gd")
const LususBruteScript = preload("res://scripts/enemies/lusus_brute.gd")

var stage_name: String = "BROKEN KINGDOM"
var terrain: String = "grass"
var enemy_name: String = "Imp"

var player_health: int = 180
var player_max_health: int = 180
var player_attack: int = 75
var enemy_unit: EnemyBase

var player_tile: Vector2i = Vector2i(2, 2)
var enemy_tile: Vector2i = Vector2i(12, 8)
var obstacles: Array[Vector2i] = []

var player_moved: bool = false
var player_attacked: bool = false
var battle_over: bool = false
var selected_tile: Vector2i = Vector2i(-1, -1)

var tile_width: float = 48.0
var tile_height: float = 24.0

var background_color: Color = Color("#171522")
var grid_color: Color = Color("#756a7c")
var tile_color: Color = Color("#393447")
var alternate_tile_color: Color = Color("#42394b")
var obstacle_color: Color = Color("#6e5967")

var title_label: Label
var info_label: Label
var message_label: Label
var battlefield: Control
var attack_button: Button
var end_turn_button: Button
var move_button: Button
var back_button: Button


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_interface()
	_set_terrain_style()
	_create_enemy(enemy_name)
	_generate_obstacles()
	_update_interface()
	_layout_interface()


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		if is_instance_valid(battlefield):
			_layout_interface()


func setup_stage(selected_stage: Variant) -> void:
	if not selected_stage is Dictionary:
		return

	stage_name = str(selected_stage.get("name", "BATTLE"))
	terrain = str(selected_stage.get("terrain", "grass"))
	enemy_name = str(selected_stage.get("enemy", "Imp"))

	player_health = player_max_health
	player_tile = Vector2i(2, 2)
	enemy_tile = Vector2i(12, 8)

	player_moved = false
	player_attacked = false
	battle_over = false
	selected_tile = Vector2i(-1, -1)

	_create_enemy(enemy_name)
	_set_terrain_style()
	_generate_obstacles()
	_update_interface()


func _create_enemy(requested_name: String) -> void:
	var normalized_name: String = requested_name.to_lower()
	var enemy_script: Script = ImpScript

	if normalized_name.contains("archer") or normalized_name.contains("ranged"):
		enemy_script = ArcherScript
	elif normalized_name.contains("crawler") or normalized_name.contains("sprinter") or normalized_name.contains("quick"):
		enemy_script = SprinterScript
	elif normalized_name.contains("lusus") or normalized_name.contains("brute") or normalized_name.contains("tank"):
		enemy_script = LususBruteScript

	enemy_unit = enemy_script.new() as EnemyBase
	enemy_name = enemy_unit.display_name


func _build_interface() -> void:
	var background := ColorRect.new()
	background.color = background_color
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(background)

	var layout := VBoxContainer.new()
	layout.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layout.add_theme_constant_override("separation", 8)
	layout.add_theme_constant_override("margin_left", 24)
	layout.add_theme_constant_override("margin_right", 24)
	layout.add_theme_constant_override("margin_top", 16)
	layout.add_theme_constant_override("margin_bottom", 16)
	add_child(layout)

	title_label = Label.new()
	title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_label.add_theme_font_size_override("font_size", 26)
	layout.add_child(title_label)

	info_label = Label.new()
	info_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	info_label.add_theme_font_size_override("font_size", 16)
	layout.add_child(info_label)

	battlefield = Control.new()
	battlefield.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	battlefield.size_flags_vertical = Control.SIZE_EXPAND_FILL
	battlefield.custom_minimum_size = Vector2(400, 300)
	battlefield.mouse_filter = Control.MOUSE_FILTER_STOP
	battlefield.draw.connect(_draw_arena)
	battlefield.gui_input.connect(_on_battlefield_input)
	layout.add_child(battlefield)

	message_label = Label.new()
	message_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	message_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	message_label.add_theme_font_size_override("font_size", 16)
	layout.add_child(message_label)

	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override("separation", 12)
	layout.add_child(buttons)

	move_button = Button.new()
	move_button.text = "MOVE"
	move_button.custom_minimum_size = Vector2(120, 42)
	move_button.pressed.connect(_on_move_pressed)
	buttons.add_child(move_button)

	attack_button = Button.new()
	attack_button.text = "ATTACK"
	attack_button.custom_minimum_size = Vector2(120, 42)
	attack_button.pressed.connect(_attack)
	buttons.add_child(attack_button)

	end_turn_button = Button.new()
	end_turn_button.text = "END TURN"
	end_turn_button.custom_minimum_size = Vector2(120, 42)
	end_turn_button.pressed.connect(_enemy_turn)
	buttons.add_child(end_turn_button)

	back_button = Button.new()
	back_button.text = "BACK TO STAGES"
	back_button.custom_minimum_size = Vector2(160, 42)
	back_button.pressed.connect(_return_to_stages)
	buttons.add_child(back_button)


func _layout_interface() -> void:
	if not is_instance_valid(battlefield):
		return

	var available_width: float = battlefield.size.x
	var available_height: float = battlefield.size.y

	if available_width <= 0.0 or available_height <= 0.0:
		return

	var board_width_units: float = float(MAP_COLUMNS + MAP_ROWS)
	var board_height_units: float = float(MAP_COLUMNS + MAP_ROWS) * 0.5

	var scale_x: float = available_width / (board_width_units + 1.0)
	var scale_y: float = available_height / (board_height_units + 1.0)
	var scale_factor: float = min(scale_x, scale_y)

	tile_width = scale_factor
	tile_height = scale_factor * 0.5
	battlefield.queue_redraw()


func _set_terrain_style() -> void:
	match terrain.to_lower():
		"forest":
			tile_color = Color("#294638")
			alternate_tile_color = Color("#355440")
			grid_color = Color("#66836b")
			obstacle_color = Color("#172e28")
			background_color = Color("#101e1a")
		"desert":
			tile_color = Color("#9c784d")
			alternate_tile_color = Color("#b38c5d")
			grid_color = Color("#e0bd83")
			obstacle_color = Color("#68513d")
			background_color = Color("#30251d")
		"water", "deep", "ocean":
			tile_color = Color("#24445e")
			alternate_tile_color = Color("#2e536e")
			grid_color = Color("#6289a1")
			obstacle_color = Color("#172d43")
			background_color = Color("#111d2b")
		"ruins", "broken kingdom":
			tile_color = Color("#49404b")
			alternate_tile_color = Color("#5b4b56")
			grid_color = Color("#93808d")
			obstacle_color = Color("#2c2734")
			background_color = Color("#191520")
		_:
			tile_color = Color("#393447")
			alternate_tile_color = Color("#494052")
			grid_color = Color("#82758a")
			obstacle_color = Color("#272331")
			background_color = Color("#171522")

	if is_instance_valid(battlefield):
		battlefield.queue_redraw()


func _generate_obstacles() -> void:
	obstacles.clear()

	var candidates: Array[Vector2i] = [
		Vector2i(5, 3),
		Vector2i(6, 3),
		Vector2i(5, 4),
		Vector2i(8, 5),
		Vector2i(9, 5),
		Vector2i(10, 5),
		Vector2i(4, 8),
		Vector2i(5, 8),
		Vector2i(10, 9),
		Vector2i(11, 9)
	]

	for tile in candidates:
		if tile.distance_to(player_tile) > 2 and tile.distance_to(enemy_tile) > 2:
			obstacles.append(tile)


func _draw_arena() -> void:
	var center_x: float = battlefield.size.x * 0.5
	var center_y: float = battlefield.size.y * 0.5

	for y in range(MAP_ROWS):
		for x in range(MAP_COLUMNS):
			var tile := Vector2i(x, y)
			var points: PackedVector2Array = _tile_polygon(tile, center_x, center_y)

			var color: Color = tile_color
			if (x + y) % 2 == 1:
				color = alternate_tile_color

			if tile == selected_tile and not player_moved:
				color = Color("#7e713d")

			battlefield.draw_colored_polygon(points, color)
			battlefield.draw_polyline(
				PackedVector2Array([
					points[0], points[1], points[2], points[3], points[0]
				]),
				grid_color,
				1.0
			)

	_draw_obstacles(center_x, center_y)
	_draw_character(player_tile, center_x, center_y, Color("#62d6d0"), "YOU")

	if enemy_unit != null and enemy_unit.is_alive():
		_draw_character(
			enemy_tile,
			center_x,
			center_y,
			_get_enemy_color(),
			enemy_unit.display_name
		)


func _tile_polygon(
	tile: Vector2i,
	center_x: float,
	center_y: float
) -> PackedVector2Array:
	var center: Vector2 = _tile_to_screen(tile, center_x, center_y)

	return PackedVector2Array([
		Vector2(center.x, center.y - tile_height * 0.5),
		Vector2(center.x + tile_width * 0.5, center.y),
		Vector2(center.x, center.y + tile_height * 0.5),
		Vector2(center.x - tile_width * 0.5, center.y)
	])


func _tile_to_screen(
	tile: Vector2i,
	center_x: float,
	center_y: float
) -> Vector2:
	var origin_x: float = center_x - float(MAP_COLUMNS - MAP_ROWS) * tile_width * 0.25
	var origin_y: float = center_y - float(MAP_COLUMNS + MAP_ROWS) * tile_height * 0.25

	var screen_x: float = origin_x + float(tile.x - tile.y) * tile_width * 0.5
	var screen_y: float = origin_y + float(tile.x + tile.y) * tile_height * 0.5

	return Vector2(screen_x, screen_y)


func _draw_obstacles(center_x: float, center_y: float) -> void:
	for tile in obstacles:
		var center: Vector2 = _tile_to_screen(tile, center_x, center_y)
		var points: PackedVector2Array = _tile_polygon(tile, center_x, center_y)

		battlefield.draw_colored_polygon(points, obstacle_color)

		var block_size: float = min(tile_width * 0.38, 18.0)
		var top: Vector2 = center + Vector2(0, -block_size * 0.8)

		battlefield.draw_rect(
			Rect2(top.x - block_size * 0.5, top.y, block_size, block_size),
			Color("#201d29")
		)

		battlefield.draw_line(
			Vector2(top.x - block_size * 0.5, top.y),
			Vector2(top.x, top.y - block_size * 0.4),
			grid_color,
			2.0
		)


func _draw_character(
	tile: Vector2i,
	center_x: float,
	center_y: float,
	character_color: Color,
	label_text: String
) -> void:
	var center: Vector2 = _tile_to_screen(tile, center_x, center_y)
	var size: float = clamp(tile_width * 0.28, 7.0, 18.0)

	battlefield.draw_colored_polygon(
		PackedVector2Array([
			center + Vector2(-size * 0.8, 0),
			center + Vector2(0, size * 0.45),
			center + Vector2(size * 0.8, 0),
			center + Vector2(0, -size * 0.45)
		]),
		Color("#17131d")
	)

	var body_center: Vector2 = center + Vector2(0, -size * 0.8)
	battlefield.draw_circle(body_center, size * 0.55, character_color)
	battlefield.draw_circle(
		body_center + Vector2(-size * 0.16, -size * 0.08),
		size * 0.10,
		Color("#ffffff")
	)
	battlefield.draw_circle(
		body_center + Vector2(size * 0.16, -size * 0.08),
		size * 0.10,
		Color("#ffffff")
	)

	var label_width: float = max(tile_width * 2.0, 70.0)
	battlefield.draw_string(
		ThemeDB.fallback_font,
		Vector2(center.x - label_width * 0.5, center.y - size * 2.5 + 12),
		label_text,
		HORIZONTAL_ALIGNMENT_CENTER,
		label_width,
		10,
		Color("#ffffff")
	)


func _get_enemy_color() -> Color:
	if enemy_unit is ArcherScript:
		return Color("#e6c15a")
	if enemy_unit is SprinterScript:
		return Color("#9be36a")
	if enemy_unit is LususBruteScript:
		return Color("#b27bea")

	return Color("#e86a78")


func _on_battlefield_input(event: InputEvent) -> void:
	if battle_over:
		return

	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			var clicked_tile: Vector2i = _screen_to_tile(event.position)
			if _is_inside_board(clicked_tile):
				selected_tile = clicked_tile
				if not player_moved:
					_try_move_player(clicked_tile)
				battlefield.queue_redraw()


func _screen_to_tile(position: Vector2) -> Vector2i:
	var center_x: float = battlefield.size.x * 0.5
	var center_y: float = battlefield.size.y * 0.5

	var origin_x: float = center_x - float(MAP_COLUMNS - MAP_ROWS) * tile_width * 0.25
	var origin_y: float = center_y - float(MAP_COLUMNS + MAP_ROWS) * tile_height * 0.25

	var local_x: float = position.x - origin_x
	var local_y: float = position.y - origin_y

	var grid_x: float = local_x / tile_width + local_y / tile_height
	var grid_y: float = local_y / tile_height - local_x / tile_width

	return Vector2i(roundi(grid_x), roundi(grid_y))


func _is_inside_board(tile: Vector2i) -> bool:
	return (
		tile.x >= 0
		and tile.x < MAP_COLUMNS
		and tile.y >= 0
		and tile.y < MAP_ROWS
	)


func _on_move_pressed() -> void:
	if battle_over:
		return

	if player_moved:
		message_label.text = "You have already moved this turn."
	else:
		message_label.text = "Select a tile within your movement range."


func _try_move_player(destination: Vector2i) -> void:
	if destination == player_tile:
		return

	if not _is_inside_board(destination):
		message_label.text = "That tile is outside the battlefield."
		return

	if obstacles.has(destination):
		message_label.text = "An obstacle blocks that tile."
		return

	if destination == enemy_tile:
		message_label.text = "You cannot move onto the enemy."
		return

	var distance: int = absi(destination.x - player_tile.x) + absi(destination.y - player_tile.y)

	if distance > MOVE_RANGE:
		message_label.text = "You can move up to %d tiles." % MOVE_RANGE
		return

	player_tile = destination
	player_moved = true
	selected_tile = destination
	message_label.text = "Moved. Attack or end your turn."
	_update_interface()


func _attack() -> void:
	if battle_over or player_attacked:
		return

	if enemy_unit == null or not enemy_unit.is_alive():
		return

	var distance: int = absi(player_tile.x - enemy_tile.x) + absi(player_tile.y - enemy_tile.y)

	if distance > 1:
		message_label.text = "Move next to the enemy to attack."
		return

	enemy_unit.take_damage(player_attack)
	player_attacked = true

	if not enemy_unit.is_alive():
		battle_over = true
		message_label.text = "Victory! You defeated %s." % enemy_unit.display_name
	else:
		message_label.text = "You dealt %d damage." % player_attack

	_update_interface()


func _enemy_turn() -> void:
	if battle_over or enemy_unit == null or not enemy_unit.is_alive():
		return

	var distance: int = absi(player_tile.x - enemy_tile.x) + absi(player_tile.y - enemy_tile.y)

	if distance <= enemy_unit.attack_range:
		player_health = max(0, player_health - enemy_unit.attack_damage)
		message_label.text = "%s dealt %d damage!" % [
			enemy_unit.display_name,
			enemy_unit.attack_damage
		]
	else:
		var steps: int = enemy_unit.move_range

		while steps > 0:
			distance = absi(player_tile.x - enemy_tile.x) + absi(player_tile.y - enemy_tile.y)
			if distance <= enemy_unit.attack_range:
				break

			var next_tile: Vector2i = _get_enemy_step_toward_player()
			if next_tile == enemy_tile:
				break

			enemy_tile = next_tile
			steps -= 1

		distance = absi(player_tile.x - enemy_tile.x) + absi(player_tile.y - enemy_tile.y)

		if distance <= enemy_unit.attack_range:
			player_health = max(0, player_health - enemy_unit.attack_damage)
			message_label.text = "%s moved and attacked for %d damage!" % [
				enemy_unit.display_name,
				enemy_unit.attack_damage
			]
		else:
			message_label.text = "%s moved closer." % enemy_unit.display_name

	if player_health <= 0:
		battle_over = true
		message_label.text = "Defeat! You were defeated by %s." % enemy_unit.display_name
	else:
		player_moved = false
		player_attacked = false

	_update_interface()


func _get_enemy_step_toward_player() -> Vector2i:
	var directions: Array[Vector2i] = [
		Vector2i(1, 0),
		Vector2i(-1, 0),
		Vector2i(0, 1),
		Vector2i(0, -1)
	]

	var best_tile: Vector2i = enemy_tile
	var best_distance: int = absi(player_tile.x - enemy_tile.x) + absi(player_tile.y - enemy_tile.y)

	for direction in directions:
		var candidate: Vector2i = enemy_tile + direction

		if not _is_inside_board(candidate):
			continue
		if obstacles.has(candidate):
			continue
		if candidate == player_tile:
			continue

		var candidate_distance: int = absi(player_tile.x - candidate.x) + absi(player_tile.y - candidate.y)

		if candidate_distance < best_distance:
			best_distance = candidate_distance
			best_tile = candidate

	return best_tile


func _update_interface() -> void:
	if not is_instance_valid(title_label):
		return

	title_label.text = stage_name
	title_label.add_theme_color_override("font_color", Color("#f0e5f0"))

	var enemy_health_text: String = "Defeated"
	if enemy_unit != null and enemy_unit.is_alive():
		enemy_health_text = "%d/%d HP" % [enemy_unit.health, enemy_unit.max_health]

	info_label.text = "YOU: %d/%d HP     |     %s: %s     |     Terrain: %s" % [
		player_health,
		player_max_health,
		enemy_name,
		enemy_health_text,
		terrain
	]

	attack_button.disabled = battle_over or player_attacked or enemy_unit == null or not enemy_unit.is_alive()
	end_turn_button.disabled = battle_over
	move_button.disabled = battle_over or player_moved

	battlefield.queue_redraw()


func _return_to_stages() -> void:
	battle_finished.emit("escaped")
