
extends Node2D

const CELL_WIDTH := 64.0
const CELL_HEIGHT := 32.0
const GRID_WIDTH := 18
const GRID_HEIGHT := 14

const BLOCKED_CELLS: Array[Vector2i] = [
	Vector2i(3, 2), Vector2i(3, 3), Vector2i(3, 4),
	Vector2i(4, 4), Vector2i(5, 4),
	Vector2i(8, 1), Vector2i(9, 1), Vector2i(8, 2),
	Vector2i(12, 3), Vector2i(12, 4), Vector2i(12, 5),
	Vector2i(13, 5), Vector2i(14, 5),
	Vector2i(5, 8), Vector2i(5, 9), Vector2i(6, 9),
	Vector2i(9, 10), Vector2i(10, 10), Vector2i(11, 10),
	Vector2i(14, 8), Vector2i(14, 9), Vector2i(14, 10)
]

var selected_cell := Vector2i(-1, -1)
var player_turn := true
var enemy_turn_running := false
var has_moved := false
var has_attacked := false
var end_turn_button: Button


func _ready() -> void:
	print("OPEN ISOMETRIC LEVEL READY")
	create_end_turn_button()
	queue_redraw()


func create_end_turn_button() -> void:
	var canvas := CanvasLayer.new()
	canvas.name = "TurnUI"
	add_child(canvas)

	end_turn_button = Button.new()
	end_turn_button.name = "EndTurnButton"
	end_turn_button.text = "End Turn"
	end_turn_button.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	end_turn_button.offset_left = -190
	end_turn_button.offset_top = -75
	end_turn_button.offset_right = -20
	end_turn_button.offset_bottom = -20
	end_turn_button.custom_minimum_size = Vector2(170, 55)
	end_turn_button.add_theme_font_size_override("font_size", 20)
	canvas.add_child(end_turn_button)
	end_turn_button.pressed.connect(end_player_turn)


func get_screen_center() -> Vector2:
	return get_viewport_rect().size / 2.0


func get_base_world_position(cell: Vector2i) -> Vector2:
	var x: float = (cell.x - cell.y) * CELL_WIDTH / 2.0
	var y: float = (cell.x + cell.y) * CELL_HEIGHT / 2.0

	var middle_x: float = (GRID_WIDTH - 1) / 2.0
	var middle_y: float = (GRID_HEIGHT - 1) / 2.0

	var center_x: float = (middle_x - middle_y) * CELL_WIDTH / 2.0
	var center_y: float = (middle_x + middle_y) * CELL_HEIGHT / 2.0

	return Vector2(x - center_x, y - center_y)


func get_rotated_world_position(cell: Vector2i) -> Vector2:
	return get_screen_center() + get_base_world_position(cell)


func grid_to_world(cell: Vector2i) -> Vector2:
	return get_rotated_world_position(cell)


func is_cell_inside(cell: Vector2i) -> bool:
	return (
		cell.x >= 0 and cell.x < GRID_WIDTH
		and cell.y >= 0 and cell.y < GRID_HEIGHT
	)


func is_walkable(cell: Vector2i) -> bool:
	return is_cell_inside(cell) and not BLOCKED_CELLS.has(cell)


func get_tile_points(tile_center: Vector2) -> PackedVector2Array:
	return PackedVector2Array([
		tile_center + Vector2(0, -CELL_HEIGHT / 2.0),
		tile_center + Vector2(CELL_WIDTH / 2.0, 0),
		tile_center + Vector2(0, CELL_HEIGHT / 2.0),
		tile_center + Vector2(-CELL_WIDTH / 2.0, 0)
	])


func _draw() -> void:
	draw_set_transform(get_screen_center(), 0.0, Vector2.ONE)

	for y in range(GRID_HEIGHT):
		for x in range(GRID_WIDTH):
			var cell := Vector2i(x, y)
			var center: Vector2 = get_base_world_position(cell)
			var points: PackedVector2Array = get_tile_points(center)

			var variation: int = (x * 7 + y * 13) % 4
			var terrain_color: Color = Color(0.24, 0.38, 0.25)

			if variation == 1:
				terrain_color = Color(0.27, 0.41, 0.27)
			elif variation == 2:
				terrain_color = Color(0.30, 0.42, 0.28)
			elif variation == 3:
				terrain_color = Color(0.22, 0.35, 0.24)

			if BLOCKED_CELLS.has(cell):
				terrain_color = Color(0.32, 0.30, 0.28)

			draw_colored_polygon(points, terrain_color)
			draw_polyline(
				points,
				Color(0.12, 0.23, 0.15),
				1.0,
				true
			)

			if BLOCKED_CELLS.has(cell):
				draw_circle(
					center + Vector2(0, -5),
					9.0,
					Color(0.43, 0.42, 0.39)
				)
				draw_arc(
					center + Vector2(0, -5),
					9.0,
					0.0,
					TAU,
					20,
					Color(0.20, 0.20, 0.19),
					2.0
				)

	if selected_cell != Vector2i(-1, -1):
		var selected_points: PackedVector2Array = get_tile_points(
			get_base_world_position(selected_cell)
		)
		draw_colored_polygon(
			selected_points,
			Color(0.2, 0.5, 1.0, 0.35)
		)
		draw_polyline(
			selected_points,
			Color(0.5, 0.75, 1.0),
			2.0,
			true
		)

	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func world_to_grid(world_position: Vector2) -> Vector2i:
	var local_position: Vector2 = world_position - get_screen_center()
	var best_cell := Vector2i(-1, -1)
	var best_distance: float = INF

	for y in range(GRID_HEIGHT):
		for x in range(GRID_WIDTH):
			var cell := Vector2i(x, y)
			var distance: float = local_position.distance_to(
				get_base_world_position(cell)
			)

			if distance < best_distance:
				best_distance = distance
				best_cell = cell

	if best_cell != Vector2i(-1, -1):
		var offset: Vector2 = (
			local_position - get_base_world_position(best_cell)
		)

		var normalized_distance: float = (
			abs(offset.x) / (CELL_WIDTH / 2.0)
			+ abs(offset.y) / (CELL_HEIGHT / 2.0)
		)

		if normalized_distance <= 1.0:
			return best_cell

	return Vector2i(-1, -1)


func _input(event: InputEvent) -> void:
	if not event is InputEventMouseButton:
		return
	if event.button_index != MOUSE_BUTTON_LEFT or not event.pressed:
		return
	if not player_turn or enemy_turn_running:
		return

	var player = get_parent().get_node_or_null("Player")
	if player == null or player.moving:
		return

	var cell := world_to_grid(event.position)
	if cell == Vector2i(-1, -1):
		return

	selected_cell = cell
	interact_with_enemy(cell)
	queue_redraw()


func interact_with_enemy(cell: Vector2i) -> void:
	var player = get_parent().get_node_or_null("Player")
	var enemy = get_parent().get_node_or_null("Enemy")

	if player == null:
		return

	if enemy != null and cell == enemy.grid_position:
		if has_attacked:
			print("You have already attacked this turn.")
			return

		var distance: int = (
			abs(enemy.grid_position.x - player.grid_position.x)
			+ abs(enemy.grid_position.y - player.grid_position.y)
		)

		if distance <= 1:
			player.attack_enemy(enemy)
			has_attacked = true
			print("Attack used: 1/1")
		else:
			print("Enemy is too far away to attack.")
		return

	if has_moved:
		print("You have already moved this turn.")
		return

	if not is_walkable(cell):
		print("That area is blocked.")
		return

	var old_cell: Vector2i = player.grid_position
	player.move_to_cell(cell)

	if player.grid_position != old_cell:
		has_moved = true
		print("Movement used this turn.")


func end_player_turn() -> void:
	if not player_turn or enemy_turn_running:
		return

	player_turn = false
	enemy_turn_running = true
	end_turn_button.disabled = true
	end_turn_button.text = "Enemy Turn"

	print("ENEMY TURN")

	var player = get_parent().get_node_or_null("Player")

	if player != null:
		while player.moving:
			await get_tree().process_frame

	await get_tree().create_timer(0.5).timeout
	await enemy_turn()


func enemy_turn() -> void:
	var player = get_parent().get_node_or_null("Player")
	var enemy = get_parent().get_node_or_null("Enemy")

	if enemy != null and is_instance_valid(player):
		var distance: int = (
			abs(enemy.grid_position.x - player.grid_position.x)
			+ abs(enemy.grid_position.y - player.grid_position.y)
		)

		if distance <= 1:
			enemy_attack_player(enemy, player)
		else:
			await enemy.move_toward_player(player)

			if is_instance_valid(enemy) and is_instance_valid(player):
				distance = (
					abs(enemy.grid_position.x - player.grid_position.x)
					+ abs(enemy.grid_position.y - player.grid_position.y)
				)

				if distance <= 1:
					enemy_attack_player(enemy, player)

	await get_tree().create_timer(0.5).timeout
	start_player_turn()


func enemy_attack_player(enemy, player) -> void:
	if not is_instance_valid(enemy) or not is_instance_valid(player):
		return

	print("Enemy attacks!")
	player.take_damage(enemy.attack)


func start_player_turn() -> void:
	enemy_turn_running = false
	player_turn = true
	has_moved = false
	has_attacked = false

	end_turn_button.disabled = false
	end_turn_button.text = "End Turn"

	print("PLAYER TURN")
	print("Movement and attack refreshed.")
