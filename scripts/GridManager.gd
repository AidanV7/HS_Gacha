extends Node2D

const CELL_WIDTH = 96
const CELL_HEIGHT = 48

const GRID_WIDTH = 8
const GRID_HEIGHT = 6

@export var rotation_speed := 2.5

var selected_cell := Vector2i(-1, -1)

var grid_rotation := 0

var rotating := false
var target_rotation := 0
var rotation_amount := 0.0

var player_turn := true
var action_taken := false


func _ready() -> void:
	print("ISOMETRIC GRID IS RUNNING")
	print("PLAYER TURN")
	queue_redraw()


func _process(delta: float) -> void:
	if rotating:
		rotation_amount = move_toward(
			rotation_amount,
			1.0,
			rotation_speed * delta
		)

		if rotation_amount >= 1.0:
			rotation_amount = 1.0
			grid_rotation = target_rotation
			rotating = false
			rotation_amount = 0.0

		queue_redraw()

		var player = get_parent().get_node("Player")
		player.update_position()

		var enemy = get_parent().get_node_or_null("Enemy")

		if enemy != null:
			enemy.update_position()


func rotate_grid(direction: int) -> void:
	if rotating:
		return

	target_rotation = grid_rotation + direction

	if target_rotation < 0:
		target_rotation = 3

	if target_rotation > 3:
		target_rotation = 0

	rotating = true

	print("Rotating grid")


func grid_to_world(cell: Vector2i) -> Vector2:
	var rotated_cell = rotate_cell(cell)

	var x = (rotated_cell.x - rotated_cell.y) * (CELL_WIDTH / 2.0)
	var y = (rotated_cell.x + rotated_cell.y) * (CELL_HEIGHT / 2.0)

	return Vector2(x + 400, y + 100)


func get_rotated_world_position(cell: Vector2i) -> Vector2:
	if not rotating:
		return grid_to_world(cell)

	var old_rotation = grid_rotation
	var old_position = grid_to_world(cell)

	grid_rotation = target_rotation

	var new_position = grid_to_world(cell)

	grid_rotation = old_rotation

	return old_position.lerp(new_position, rotation_amount)


func rotate_cell(cell: Vector2i) -> Vector2i:
	match grid_rotation:
		0:
			return cell

		1:
			return Vector2i(
				GRID_HEIGHT - 1 - cell.y,
				cell.x
			)

		2:
			return Vector2i(
				GRID_WIDTH - 1 - cell.x,
				GRID_HEIGHT - 1 - cell.y
			)

		3:
			return Vector2i(
				cell.y,
				GRID_WIDTH - 1 - cell.x
			)

	return cell


func _draw() -> void:
	for y in range(GRID_HEIGHT):
		for x in range(GRID_WIDTH):
			var cell = Vector2i(x, y)
			var center = get_rotated_world_position(cell)

			var points = PackedVector2Array([
				center + Vector2(0, -CELL_HEIGHT / 2.0),
				center + Vector2(CELL_WIDTH / 2.0, 0),
				center + Vector2(0, CELL_HEIGHT / 2.0),
				center + Vector2(-CELL_WIDTH / 2.0, 0)
			])

			draw_colored_polygon(
				points,
				Color(0.15, 0.15, 0.15)
			)

			draw_polyline(
				points,
				Color.WHITE,
				2.0
			)

	if selected_cell.x >= 0:
		var center = get_rotated_world_position(selected_cell)

		var selected_points = PackedVector2Array([
			center + Vector2(0, -CELL_HEIGHT / 2.0),
			center + Vector2(CELL_WIDTH / 2.0, 0),
			center + Vector2(0, CELL_HEIGHT / 2.0),
			center + Vector2(-CELL_WIDTH / 2.0, 0)
		])

		draw_colored_polygon(
			selected_points,
			Color(0.2, 0.5, 1.0)
		)

		draw_polyline(
			selected_points,
			Color.WHITE,
			2.0
		)


func _input(event: InputEvent) -> void:
	if event is InputEventKey:
		if event.pressed and not event.echo:
			if event.keycode == KEY_Q:
				rotate_grid(-1)

			elif event.keycode == KEY_E:
				rotate_grid(1)

	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			if not player_turn:
				return

			if action_taken:
				print("You already used your action this turn.")
				return

			var cell = world_to_grid(event.position)

			if cell.x >= 0 and cell.x < GRID_WIDTH and cell.y >= 0 and cell.y < GRID_HEIGHT:
				selected_cell = cell

				print("Selected cell: ", cell)

				interact_with_enemy(cell)

				queue_redraw()


func world_to_grid(world_position: Vector2) -> Vector2i:
	var best_cell := Vector2i(-1, -1)
	var best_distance := 999999.0

	for y in range(GRID_HEIGHT):
		for x in range(GRID_WIDTH):
			var cell = Vector2i(x, y)
			var center = get_rotated_world_position(cell)
			var distance = world_position.distance_to(center)

			if distance < best_distance:
				best_distance = distance
				best_cell = cell

	if best_distance <= CELL_WIDTH / 2.0:
		return best_cell

	return Vector2i(-1, -1)


func interact_with_enemy(cell: Vector2i) -> void:
	var player = get_parent().get_node("Player")
	var enemy = get_parent().get_node_or_null("Enemy")

	if enemy == null:
		player.move_to_cell(cell)
		action_taken = true
		end_player_turn()
		return

	if cell == enemy.grid_position:
		var distance = abs(
			enemy.grid_position.x - player.grid_position.x
		) + abs(
			enemy.grid_position.y - player.grid_position.y
		)

		if distance <= 1:
			player.attack_enemy(enemy)
			action_taken = true

			await get_tree().create_timer(0.3).timeout

			if is_instance_valid(enemy):
				enemy_turn()
			else:
				player_turn = true
				action_taken = false
				print("PLAYER TURN")

		else:
			print("Enemy is too far away to attack.")

		return

	player.move_to_cell(cell)
	action_taken = true

	end_player_turn()


func end_player_turn() -> void:
	if not player_turn:
		return

	player_turn = false
	action_taken = false

	print("PLAYER TURN ENDED")
	print("ENEMY TURN")

	await get_tree().create_timer(0.3).timeout

	enemy_turn()


func enemy_turn() -> void:
	var player = get_parent().get_node("Player")
	var enemy = get_parent().get_node_or_null("Enemy")

	if enemy == null:
		start_player_turn()
		return

	var distance = abs(
		enemy.grid_position.x - player.grid_position.x
	) + abs(
		enemy.grid_position.y - player.grid_position.y
	)

	if distance <= 1:
		var damage = max(
			1,
			enemy.attack - player.character_data.defense
		)

		print("Enemy attacks player!")
		print("Damage: ", damage)

		player.take_damage(damage)
	else:
		print("Enemy is too far away to attack.")

	await get_tree().create_timer(0.5).timeout

	start_player_turn()


func start_player_turn() -> void:
	player_turn = true
	action_taken = false

	print("PLAYER TURN")
