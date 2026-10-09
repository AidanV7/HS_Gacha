
extends Node2D

const CELL_WIDTH = 96.0
const CELL_HEIGHT = 48.0
const GRID_WIDTH = 8
const GRID_HEIGHT = 6

var selected_cell := Vector2i(-1, -1)
var player_turn := true
var enemy_turn_running := false
var has_moved := false
var has_attacked := false
var end_turn_button: Button


func _ready() -> void:
	print("ISOMETRIC GRID IS RUNNING")
	print("PLAYER TURN")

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
	var x = (cell.x - cell.y) * CELL_WIDTH / 2.0
	var y = (cell.x + cell.y) * CELL_HEIGHT / 2.0

	var middle_x = (GRID_WIDTH - 1) / 2.0
	var middle_y = (GRID_HEIGHT - 1) / 2.0

	var center_x = (middle_x - middle_y) * CELL_WIDTH / 2.0
	var center_y = (middle_x + middle_y) * CELL_HEIGHT / 2.0

	return Vector2(x - center_x, y - center_y)


func get_rotated_world_position(cell: Vector2i) -> Vector2:
	return get_screen_center() + get_base_world_position(cell)


func grid_to_world(cell: Vector2i) -> Vector2:
	return get_rotated_world_position(cell)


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
			var points := get_tile_points(get_base_world_position(cell))

			draw_colored_polygon(points, Color(0.22, 0.22, 0.25))
			draw_polyline(
				points,
				Color(0.55, 0.55, 0.60),
				1.5,
				true
			)

	if selected_cell.x >= 0 and selected_cell.y >= 0:
		var points := get_tile_points(
			get_base_world_position(selected_cell)
		)

		draw_colored_polygon(points, Color(0.2, 0.5, 1.0, 0.45))
		draw_polyline(
			points,
			Color(0.5, 0.75, 1.0),
			2.5,
			true
		)

	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func world_to_grid(world_position: Vector2) -> Vector2i:
	var local_position = world_position - get_screen_center()
	var best_cell := Vector2i(-1, -1)
	var best_distance := INF

	for y in range(GRID_HEIGHT):
		for x in range(GRID_WIDTH):
			var cell := Vector2i(x, y)
			var distance = local_position.distance_to(
				get_base_world_position(cell)
			)

			if distance < best_distance:
				best_distance = distance
				best_cell = cell

	if best_cell.x >= 0:
		var offset = (
			local_position - get_base_world_position(best_cell)
		)

		var normalized_distance = (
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

	if cell.x < 0:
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

		var distance = (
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

	if enemy != null and cell == enemy.grid_position:
		return

	var old_cell = player.grid_position
	player.move_to_cell(cell)

	if player.grid_position != old_cell:
		has_moved = true
		print("Movement used: 1/", player.character_data.movement_range)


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
		var distance = (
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
				else:
					print("Enemy moves closer to the player.")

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
