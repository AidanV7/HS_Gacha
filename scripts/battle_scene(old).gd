
extends Control

signal battle_finished(result: String)

const MAP_COLUMNS: int = 24
const MAP_ROWS: int = 18
const MOVE_RANGE: int = 4
const MAX_MAP_ATTEMPTS: int = 15

const ImpScript = preload("res://scripts/enemies/imp.gd")
const ArcherScript = preload("res://scripts/enemies/archer.gd")
const SprinterScript = preload("res://scripts/enemies/sprinter.gd")
const LususBruteScript = preload("res://scripts/enemies/lusus_brute.gd")

var stage_name: String = "BROKEN KINGDOM"
var terrain: String = "ruins"
var enemy_name: String = "Imp"
var difficulty: int = 1

var player_health: int = 180
var player_max_health: int = 180
var player_attack: int = 75
var player_tile: Vector2i = Vector2i(2, 2)

var enemies: Array[Dictionary] = []
var obstacles: Array[Vector2i] = []
var obstacle_styles: Dictionary = {}

var player_moved: bool = false
var player_attacked: bool = false
var battle_over: bool = false
var selected_tile: Vector2i = Vector2i(-1, -1)

var tile_width: float = 32.0
var tile_height: float = 16.0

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
	_generate_battlefield()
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
	terrain = str(selected_stage.get("terrain", "ruins"))
	enemy_name = str(selected_stage.get("enemy", "Imp"))
	difficulty = _get_stage_difficulty(selected_stage)

	player_health = player_max_health
	player_tile = Vector2i(2, 2)
	player_moved = false
	player_attacked = false
	battle_over = false
	selected_tile = Vector2i(-1, -1)

	_set_terrain_style()
	_generate_battlefield()
	_update_interface()


func _get_stage_difficulty(stage: Dictionary) -> int:
	if stage.has("difficulty"):
		return maxi(1, int(stage["difficulty"]))

	var name: String = str(stage.get("name", "")).to_lower()

	if name.contains("broken kingdom"):
		return 1
	if name.contains("deep"):
		return 2
	if name.contains("eternal strife"):
		return 3
	if name.contains("wild path"):
		return 4

	return 1


func _create_enemy(requested_name: String) -> EnemyBase:
	var normalized_name: String = requested_name.to_lower()
	var enemy_script: Script = ImpScript

	if normalized_name.contains("archer") or normalized_name.contains("ranged"):
		enemy_script = ArcherScript
	elif normalized_name.contains("crawler") or normalized_name.contains("sprinter") or normalized_name.contains("quick"):
		enemy_script = SprinterScript
	elif normalized_name.contains("lusus") or normalized_name.contains("brute") or normalized_name.contains("tank"):
		enemy_script = LususBruteScript

	var unit: EnemyBase = enemy_script.new() as EnemyBase

	# Later stages make each enemy more dangerous.
	if unit != null and difficulty > 1:
		var health_bonus: int = (difficulty - 1) * 12
		var damage_bonus: int = (difficulty - 1) * 3

		unit.max_health += health_bonus
		unit.health = unit.max_health
		unit.attack_damage += damage_bonus

	return unit


func _get_enemy_pool() -> Array[String]:
	var pool: Array[String] = ["Imp"]

	if difficulty >= 2:
		pool.append("Archer-kind")
		pool.append("Crawler")

	if difficulty >= 3:
		pool.append("Lusus Brute")

	if difficulty >= 4:
		pool.append("Lusus Brute")
		pool.append("Archer-kind")

	return pool


func _generate_battlefield() -> void:
	obstacles.clear()
	obstacle_styles.clear()
	enemies.clear()

	player_tile = Vector2i(2, 2)

	# Try different obstacle layouts until the map has reachable paths.
	var map_generated: bool = false

	for attempt in range(MAX_MAP_ATTEMPTS):
		obstacles.clear()
		obstacle_styles.clear()
		_generate_random_obstacles()

		var far_corner: Vector2i = Vector2i(MAP_COLUMNS - 3, MAP_ROWS - 3)

		if not _find_path(player_tile, far_corner).is_empty():
			map_generated = true
			break

	if not map_generated:
		# Always leave the player a clear route into the battlefield.
		obstacles.clear()
		obstacle_styles.clear()

	_spawn_enemies()
	_update_interface()


func _generate_random_obstacles() -> void:
	var rng := RandomNumberGenerator.new()
	rng.randomize()

	# Generate irregular clusters of obstacles.
	var cluster_count: int = 14 + difficulty * 3

	for cluster_index in range(cluster_count):
		var center_x: int = rng.randi_range(3, MAP_COLUMNS - 4)
		var center_y: int = rng.randi_range(2, MAP_ROWS - 3)
		var cluster_size: int = rng.randi_range(2, 5)

		for point_index in range(cluster_size):
			var tile: Vector2i = Vector2i(
				center_x + rng.randi_range(-1, 1),
				center_y + rng.randi_range(-1, 1)
			)

			if not _is_inside_board(tile):
				continue

			# Keep the player's starting area clear.
			if tile.distance_to(player_tile) < 4.0:
				continue

			# Keep the outer edge relatively open for alternate routes.
			if tile.x < 2 or tile.x >= MAP_COLUMNS - 2:
				continue
			if tile.y < 2 or tile.y >= MAP_ROWS - 2:
				continue

			if obstacles.has(tile):
				continue

			# Avoid making dense, impassable blocks.
			var adjacent_count: int = 0
			for direction in _get_directions():
				if obstacles.has(tile + direction):
					adjacent_count += 1

			if adjacent_count >= 3:
				continue

			obstacles.append(tile)
			obstacle_styles[tile] = rng.randi_range(0, 2)


func _spawn_enemies() -> void:
	var rng := RandomNumberGenerator.new()
	rng.randomize()

	var pool: Array[String] = _get_enemy_pool()
	var enemy_count: int = 1 + difficulty

	for i in range(enemy_count):
		var chosen_name: String

		# Guarantee a mix of enemy types when the stage unlocks them.
		if i < pool.size():
			chosen_name = pool[i]
		else:
			chosen_name = pool[rng.randi_range(0, pool.size() - 1)]

		var spawn_tile: Vector2i = _find_enemy_spawn()

		if spawn_tile == Vector2i(-1, -1):
			continue

		var unit: EnemyBase = _create_enemy(chosen_name)

		if unit == null:
			continue

		enemies.append({
			"unit": unit,
			"tile": spawn_tile
		})


func _find_enemy_spawn() -> Vector2i:
	var rng := RandomNumberGenerator.new()
	rng.randomize()

	var candidates: Array[Vector2i] = []

	for y in range(MAP_ROWS):
		for x in range(MAP_COLUMNS):
			var tile: Vector2i = Vector2i(x, y)

			if obstacles.has(tile):
				continue
			if tile == player_tile:
				continue

			var distance: int = _manhattan_distance(player_tile, tile)

			if distance < 8:
				continue

			var occupied: bool = false

			for enemy in enemies:
				if enemy["tile"] == tile:
					occupied = true
					break

			if occupied:
				continue

			if _find_path(player_tile, tile).is_empty():
				continue

			candidates.append(tile)

	if candidates.is_empty():
		return Vector2i(-1, -1)

	return candidates[rng.randi_range(0, candidates.size() - 1)]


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

	# Fit the larger isometric board to the available screen area.
	var board_width: float = float(MAP_COLUMNS + MAP_ROWS) * 0.5
	var board_height: float = float(MAP_COLUMNS + MAP_ROWS) * 0.25

	var scale_x: float = available_width / (board_width + 1.0)
	var scale_y: float = available_height / (board_height + 1.0)
	var scale_factor: float = minf(scale_x, scale_y)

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


func _draw_arena() -> void:
	var center_x: float = battlefield.size.x * 0.5
	var center_y: float = battlefield.size.y * 0.5

	for y in range(MAP_ROWS):
		for x in range(MAP_COLUMNS):
			var tile: Vector2i = Vector2i(x, y)
			var points: PackedVector2Array = _tile_polygon(
				tile, center_x, center_y
			)

			var color: Color = tile_color

			if (x + y) % 2 == 1:
				color = alternate_tile_color

			if tile == selected_tile and not player_moved:
				color = Color("#7e713d")

			battlefield.draw_colored_polygon(points, color)
			battlefield.draw_polyline(
				PackedVector2Array([
					points[0], points[1], points[2],
					points[3], points[0]
				]),
				grid_color,
				1.0
			)

	_draw_obstacles(center_x, center_y)
	_draw_character(player_tile, center_x, center_y, Color("#62d6d0"), "YOU")

	for enemy in enemies:
		var unit: EnemyBase = enemy["unit"] as EnemyBase

		if unit != null and unit.is_alive():
			_draw_character(
				enemy["tile"],
				center_x,
				center_y,
				_get_enemy_color(unit),
				unit.display_name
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

	return Vector2(
		origin_x + float(tile.x - tile.y) * tile_width * 0.5,
		origin_y + float(tile.x + tile.y) * tile_height * 0.5
	)


func _draw_obstacles(center_x: float, center_y: float) -> void:
	for tile in obstacles:
		var center: Vector2 = _tile_to_screen(tile, center_x, center_y)
		var points: PackedVector2Array = _tile_polygon(
			tile, center_x, center_y
		)

		battlefield.draw_colored_polygon(points, obstacle_color)

		var style: int = int(obstacle_styles.get(tile, 0))
		var block_size: float = minf(tile_width * 0.38, 18.0)

		match style:
			0:
				# Stone pillar.
				battlefield.draw_rect(
					Rect2(
						center.x - block_size * 0.35,
						center.y - block_size * 1.1,
						block_size * 0.7,
						block_size * 1.1
					),
					Color("#28232e")
				)
				battlefield.draw_line(
					center + Vector2(-block_size * 0.35, -block_size * 1.1),
					center + Vector2(0, -block_size * 1.35),
					grid_color,
					2.0
				)
			1:
				# Crumbled rock.
				battlefield.draw_colored_polygon(
					PackedVector2Array([
						center + Vector2(-block_size * 0.55, 0),
						center + Vector2(-block_size * 0.35, -block_size * 0.8),
						center + Vector2(block_size * 0.25, -block_size),
						center + Vector2(block_size * 0.65, -block_size * 0.2),
						center + Vector2(block_size * 0.45, block_size * 0.15)
					]),
					Color("#28232e")
				)
			_:
				# Dark stump or jagged debris.
				battlefield.draw_colored_polygon(
					PackedVector2Array([
						center + Vector2(-block_size * 0.4, 0),
						center + Vector2(-block_size * 0.2, -block_size),
						center + Vector2(0, -block_size * 0.65),
						center + Vector2(block_size * 0.25, -block_size * 1.15),
						center + Vector2(block_size * 0.5, 0)
					]),
					Color("#28232e")
				)


func _draw_character(
	tile: Vector2i,
	center_x: float,
	center_y: float,
	character_color: Color,
	label_text: String
) -> void:
	var center: Vector2 = _tile_to_screen(tile, center_x, center_y)
	var size: float = clampf(tile_width * 0.28, 5.0, 15.0)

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
		Color.WHITE
	)
	battlefield.draw_circle(
		body_center + Vector2(size * 0.16, -size * 0.08),
		size * 0.10,
		Color.WHITE
	)

	var label_width: float = maxf(tile_width * 2.0, 70.0)

	battlefield.draw_string(
		ThemeDB.fallback_font,
		Vector2(center.x - label_width * 0.5, center.y - size * 2.5 + 12),
		label_text,
		HORIZONTAL_ALIGNMENT_CENTER,
		label_width,
		10,
		Color.WHITE
	)


func _get_enemy_color(unit: EnemyBase) -> Color:
	if unit is ArcherScript:
		return Color("#e6c15a")
	if unit is SprinterScript:
		return Color("#9be36a")
	if unit is LususBruteScript:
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


func _is_blocked(tile: Vector2i) -> bool:
	if not _is_inside_board(tile):
		return true

	if obstacles.has(tile):
		return true

	for enemy in enemies:
		var unit: EnemyBase = enemy["unit"] as EnemyBase

		if unit != null and unit.is_alive() and enemy["tile"] == tile:
			return true

	return false


func _get_directions() -> Array[Vector2i]:
	return [
		Vector2i(1, 0),
		Vector2i(-1, 0),
		Vector2i(0, 1),
		Vector2i(0, -1)
	]


func _manhattan_distance(a: Vector2i, b: Vector2i) -> int:
	return absi(a.x - b.x) + absi(a.y - b.y)


func _find_path(start: Vector2i, goal: Vector2i) -> Array[Vector2i]:
	var frontier: Array[Vector2i] = [start]
	var came_from: Dictionary = {}
	var visited: Dictionary = {start: true}

	while not frontier.is_empty():
		var current: Vector2i = frontier.pop_front()

		if current == goal:
			var path: Array[Vector2i] = [goal]

			while path.back() != start:
				path.append(came_from[path.back()])

			path.reverse()
			return path

		for direction in _get_directions():
			var next: Vector2i = current + direction

			if not _is_inside_board(next):
				continue
			if obstacles.has(next):
				continue
			if visited.has(next):
				continue

			visited[next] = true
			came_from[next] = current
			frontier.append(next)

	return []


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

	if _is_enemy_at(destination):
		message_label.text = "You cannot move onto an enemy."
		return

	var distance: int = _manhattan_distance(player_tile, destination)

	if distance > MOVE_RANGE:
		message_label.text = "You can move up to %d tiles." % MOVE_RANGE
		return

	# Check that the destination is reachable without crossing obstacles.
	var path: Array[Vector2i] = _find_path(player_tile, destination)

	if path.is_empty():
		message_label.text = "No path reaches that tile."
		return

	if path.size() - 1 > MOVE_RANGE:
		message_label.text = "That route is too far to travel this turn."
		return

	player_tile = destination
	player_moved = true
	selected_tile = destination
	message_label.text = "Moved. Attack or end your turn."
	_update_interface()


func _is_enemy_at(tile: Vector2i) -> bool:
	for enemy in enemies:
		var unit: EnemyBase = enemy["unit"] as EnemyBase

		if unit != null and unit.is_alive() and enemy["tile"] == tile:
			return true

	return false


func _get_adjacent_enemy_index() -> int:
	var best_index: int = -1
	var best_distance: int = 999

	for i in range(enemies.size()):
		var unit: EnemyBase = enemies[i]["unit"] as EnemyBase

		if unit == null or not unit.is_alive():
			continue

		var distance: int = _manhattan_distance(
			player_tile,
			enemies[i]["tile"]
		)

		if distance <= 1 and distance < best_distance:
			best_index = i
			best_distance = distance

	return best_index


func _attack() -> void:
	if battle_over or player_attacked:
		return

	var enemy_index: int = _get_adjacent_enemy_index()

	if enemy_index == -1:
		message_label.text = "Move next to an enemy to attack."
		return

	var unit: EnemyBase = enemies[enemy_index]["unit"] as EnemyBase
	unit.take_damage(player_attack)
	player_attacked = true

	if not unit.is_alive():
		message_label.text = "You defeated %s!" % unit.display_name
	else:
		message_label.text = "You dealt %d damage to %s." % [
			player_attack,
			unit.display_name
		]

	if _count_living_enemies() == 0:
		battle_over = true
		message_label.text = "Victory! You defeated every enemy."

	_update_interface()


func _enemy_turn() -> void:
	if battle_over:
		return

	if _count_living_enemies() == 0:
		battle_over = true
		message_label.text = "Victory! You defeated every enemy."
		_update_interface()
		return

	var messages: Array[String] = []

	for i in range(enemies.size()):
		var unit: EnemyBase = enemies[i]["unit"] as EnemyBase

		if unit == null or not unit.is_alive():
			continue

		var enemy_position: Vector2i = enemies[i]["tile"]
		var distance: int = _manhattan_distance(player_tile, enemy_position)

		if distance <= unit.attack_range:
			player_health = maxi(0, player_health - unit.attack_damage)
			messages.append("%s attacked for %d damage." % [
				unit.display_name,
				unit.attack_damage
			])
		else:
			enemy_position = _move_enemy_toward_player(
				enemy_position,
				unit.move_range,
				i
			)
			enemies[i]["tile"] = enemy_position

			distance = _manhattan_distance(player_tile, enemy_position)

			if distance <= unit.attack_range:
				player_health = maxi(0, player_health - unit.attack_damage)
				messages.append("%s moved and attacked for %d damage." % [
					unit.display_name,
					unit.attack_damage
				])

		if player_health <= 0:
			break

	if player_health <= 0:
		battle_over = true
		message_label.text = "Defeat! You were overwhelmed."
	else:
		player_moved = false
		player_attacked = false

		if messages.is_empty():
			message_label.text = "The enemies advance. Your turn."
		else:
			message_label.text = " ".join(messages)

	_update_interface()


func _move_enemy_toward_player(
	start: Vector2i,
	move_range: int,
	enemy_index: int
) -> Vector2i:
	var current: Vector2i = start

	for step in range(move_range):
		var path: Array[Vector2i] = _find_enemy_path(
			current,
			player_tile,
			enemy_index
		)

		if path.size() < 2:
			break

		current = path[1]

		if _manhattan_distance(current, player_tile) <= 1:
			break

	return current


func _find_enemy_path(
	start: Vector2i,
	goal: Vector2i,
	enemy_index: int
) -> Array[Vector2i]:
	var frontier: Array[Vector2i] = [start]
	var came_from: Dictionary = {}
	var visited: Dictionary = {start: true}

	while not frontier.is_empty():
		var current: Vector2i = frontier.pop_front()

		if current == goal:
			var path: Array[Vector2i] = [goal]

			while path.back() != start:
				path.append(came_from[path.back()])

			path.reverse()
			return path

		for direction in _get_directions():
			var next: Vector2i = current + direction

			if not _is_inside_board(next):
				continue
			if obstacles.has(next):
				continue
			if visited.has(next):
				continue

			# Enemies cannot move through other living enemies.
			var blocked_by_enemy: bool = false

			for other_index in range(enemies.size()):
				if other_index == enemy_index:
					continue

				var other_unit: EnemyBase = enemies[other_index]["unit"] as EnemyBase

				if other_unit != null and other_unit.is_alive() and enemies[other_index]["tile"] == next:
					blocked_by_enemy = true
					break

			if blocked_by_enemy and next != goal:
				continue

			visited[next] = true
			came_from[next] = current
			frontier.append(next)

	return []


func _count_living_enemies() -> int:
	var count: int = 0

	for enemy in enemies:
		var unit: EnemyBase = enemy["unit"] as EnemyBase

		if unit != null and unit.is_alive():
			count += 1

	return count


func _update_interface() -> void:
	if not is_instance_valid(title_label):
		return

	title_label.text = stage_name
	title_label.add_theme_color_override("font_color", Color("#f0e5f0"))

	var living_count: int = _count_living_enemies()
	var total_count: int = enemies.size()

	info_label.text = "YOU: %d/%d HP     |     ENEMIES: %d/%d     |     STAGE: %d" % [
		player_health,
		player_max_health,
		living_count,
		total_count,
		difficulty
	]

	attack_button.disabled = (
		battle_over
		or player_attacked
		or _get_adjacent_enemy_index() == -1
	)

	end_turn_button.disabled = battle_over
	move_button.disabled = battle_over or player_moved

	if is_instance_valid(battlefield):
		battlefield.queue_redraw()


func _return_to_stages() -> void:
	battle_finished.emit("escaped")
