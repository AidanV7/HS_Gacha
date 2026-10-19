extends Node2D

signal battle_finished(enemy: Node, result: String)

const CELL_SIZE: int = 48
const GRID_W: int = 8
const GRID_H: int = 6

var player: Node
var enemy: Node

var player_cell: Vector2i = Vector2i(1, 3)
var enemy_cell: Vector2i = Vector2i(6, 3)

var player_turn: bool = true
var moved_this_turn: bool = false
var attacked_this_turn: bool = false
var battle_over: bool = false

var obstacles: Array[Vector2i] = []

var status_label: Label
var stats_label: Label
var attack_button: Button
var end_turn_button: Button
var escape_button: Button
var ui_layer: CanvasLayer


func _ready() -> void:
	obstacles = [
		Vector2i(3, 1),
		Vector2i(3, 2),
		Vector2i(3, 4),
		Vector2i(4, 4)
	]

	_build_ui()
	queue_redraw()


func setup(player_ref: Node, enemy_ref: Node) -> void:
	player = player_ref
	enemy = enemy_ref

	if is_instance_valid(enemy):
		var enemy_title: String = str(enemy.enemy_name)

		if enemy_title == "Cave Beast":
			obstacles = [
				Vector2i(2, 1),
				Vector2i(2, 2),
				Vector2i(4, 3),
				Vector2i(5, 3)
			]

		elif enemy_title == "Ruins Guard" or enemy_title == "Stone Warrior":
			obstacles = [
				Vector2i(2, 2),
				Vector2i(3, 2),
				Vector2i(5, 1),
				Vector2i(5, 2)
			]

		elif enemy_title == "Ancient Guardian":
			obstacles = [
				Vector2i(2, 1),
				Vector2i(2, 2),
				Vector2i(4, 1),
				Vector2i(4, 4),
				Vector2i(5, 4)
			]

	_refresh_ui()
	queue_redraw()


func _build_ui() -> void:
	ui_layer = CanvasLayer.new()
	add_child(ui_layer)

	var panel := PanelContainer.new()
	panel.position = Vector2(20, 20)
	panel.size = Vector2(330, 210)
	ui_layer.add_child(panel)

	var column := VBoxContainer.new()
	panel.add_child(column)

	var title := Label.new()
	title.text = "BATTLE"
	title.add_theme_font_size_override("font_size", 24)
	column.add_child(title)

	stats_label = Label.new()
	column.add_child(stats_label)

	status_label = Label.new()
	status_label.text = "Click a tile within 3 spaces to move. Get next to the enemy to attack."
	status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(status_label)

	attack_button = Button.new()
	attack_button.text = "Attack"
	attack_button.pressed.connect(_attack)
	column.add_child(attack_button)

	end_turn_button = Button.new()
	end_turn_button.text = "End Turn"
	end_turn_button.pressed.connect(_end_turn)
	column.add_child(end_turn_button)

	escape_button = Button.new()
	escape_button.text = "Escape"
	escape_button.pressed.connect(_escape)
	column.add_child(escape_button)


func _draw() -> void:
	var origin := Vector2(390, 110)

	for y in range(GRID_H):
		for x in range(GRID_W):
			var cell := Vector2i(x, y)

			var rect := Rect2(
				origin + Vector2(x * CELL_SIZE, y * CELL_SIZE),
				Vector2(CELL_SIZE - 2, CELL_SIZE - 2)
			)

			var color := (
				Color(0.27, 0.31, 0.28)
				if (x + y) % 2 == 0
				else Color(0.32, 0.36, 0.32)
			)

			if _is_blocked(cell):
				color = Color(0.18, 0.17, 0.18)

			elif (
				player_turn
				and not moved_this_turn
				and _manhattan(player_cell, cell) > 0
				and _manhattan(player_cell, cell) <= 3
			):
				color = Color(0.20, 0.40, 0.58)

			draw_rect(rect, color, true)
			draw_rect(rect, Color(0.08, 0.09, 0.08), false, 1.0)

	for cell in obstacles:
		var obstacle_rect := Rect2(
			origin + Vector2(
				cell.x * CELL_SIZE + 7,
				cell.y * CELL_SIZE + 7
			),
			Vector2(CELL_SIZE - 16, CELL_SIZE - 16)
		)

		draw_rect(obstacle_rect, Color(0.48, 0.43, 0.37), true)
		draw_rect(obstacle_rect, Color(0.15, 0.13, 0.12), false, 2.0)

	draw_circle(
		origin + Vector2(
			player_cell.x * CELL_SIZE + CELL_SIZE / 2.0,
			player_cell.y * CELL_SIZE + CELL_SIZE / 2.0
		),
		15.0,
		Color(0.15, 0.62, 0.95)
	)

	draw_circle(
		origin + Vector2(
			enemy_cell.x * CELL_SIZE + CELL_SIZE / 2.0,
			enemy_cell.y * CELL_SIZE + CELL_SIZE / 2.0
		),
		15.0,
		Color(0.82, 0.22, 0.18)
	)


func _unhandled_input(event: InputEvent) -> void:
	if battle_over or not player_turn:
		return

	if (
		event is InputEventMouseButton
		and event.button_index == MOUSE_BUTTON_LEFT
		and event.pressed
	):
		var origin := Vector2(390, 110)
		var local_position: Vector2 = event.position - origin

		var cell := Vector2i(
			floori(local_position.x / CELL_SIZE),
			floori(local_position.y / CELL_SIZE)
		)

		if (
			cell.x >= 0
			and cell.y >= 0
			and cell.x < GRID_W
			and cell.y < GRID_H
		):
			if cell == enemy_cell:
				_attack()
			else:
				_move_player(cell)


func _move_player(target: Vector2i) -> void:
	if moved_this_turn:
		status_label.text = "You already moved this turn."
		return

	if _is_blocked(target) or target == enemy_cell:
		status_label.text = "That tile is blocked."
		return

	if _manhattan(player_cell, target) > 3:
		status_label.text = "Move up to 3 tiles."
		return

	if not _has_path(player_cell, target):
		status_label.text = "An obstacle blocks the way."
		return

	player_cell = target
	moved_this_turn = true
	status_label.text = "Moved. Attack if you are next to the enemy."
	queue_redraw()


func _has_path(start: Vector2i, target: Vector2i) -> bool:
	var queue: Array[Vector2i] = [start]
	var visited: Dictionary = {start: 0}

	var directions: Array[Vector2i] = [
		Vector2i(1, 0),
		Vector2i(-1, 0),
		Vector2i(0, 1),
		Vector2i(0, -1)
	]

	while not queue.is_empty():
		var current: Vector2i = queue.pop_front()

		if current == target:
			return true

		var distance: int = int(visited[current])

		if distance >= 3:
			continue

		for direction in directions:
			var next_cell: Vector2i = current + direction

			if (
				_is_blocked(next_cell)
				or next_cell == enemy_cell
				or visited.has(next_cell)
			):
				continue

			visited[next_cell] = distance + 1
			queue.append(next_cell)

	return false


func _attack() -> void:
	if battle_over or not player_turn or attacked_this_turn:
		return

	if _manhattan(player_cell, enemy_cell) > 1:
		status_label.text = "Move next to the enemy first."
		return

	if not is_instance_valid(player) or not is_instance_valid(enemy):
		return

	attacked_this_turn = true

	var damage: int = maxi(
		1,
		int(player.attack) - int(enemy.defense)
	)

	enemy.health = maxi(0, int(enemy.health) - damage)

	if enemy.health <= 0:
		battle_over = true
		status_label.text = "Victory! Enemy defeated."

		attack_button.disabled = true
		end_turn_button.disabled = true

		escape_button.text = "Return to Overworld"
		escape_button.pressed.disconnect(_escape)
		escape_button.pressed.connect(_return_victory)

	else:
		status_label.text = "You dealt %d damage." % damage

	_refresh_ui()
	queue_redraw()


func _end_turn() -> void:
	if battle_over or not player_turn:
		return

	player_turn = false

	await get_tree().create_timer(0.25).timeout

	if not is_instance_valid(player) or not is_instance_valid(enemy):
		return

	if _manhattan(player_cell, enemy_cell) > 1:
		var next_cell: Vector2i = _next_enemy_cell()

		if next_cell != enemy_cell:
			enemy_cell = next_cell

	if _manhattan(player_cell, enemy_cell) <= 1:
		var damage: int = maxi(
			1,
			int(enemy.attack) - int(player.defense)
		)

		player.health = maxi(0, int(player.health) - damage)

		if player.health <= 0:
			battle_over = true
			status_label.text = "Defeat. You were defeated."

			attack_button.disabled = true
			end_turn_button.disabled = true

			escape_button.text = "Return to Overworld"
			escape_button.pressed.disconnect(_escape)
			escape_button.pressed.connect(_return_defeat)

			_refresh_ui()
			queue_redraw()
			return

		status_label.text = "Enemy attacked for %d damage." % damage

	else:
		status_label.text = "Enemy moved closer."

	player_turn = true
	moved_this_turn = false
	attacked_this_turn = false

	_refresh_ui()
	queue_redraw()


func _next_enemy_cell() -> Vector2i:
	var directions: Array[Vector2i] = [
		Vector2i(1, 0),
		Vector2i(-1, 0),
		Vector2i(0, 1),
		Vector2i(0, -1)
	]

	var queue: Array[Vector2i] = [enemy_cell]
	var previous: Dictionary = {enemy_cell: enemy_cell}
	var destination: Vector2i = enemy_cell

	while not queue.is_empty():
		var current: Vector2i = queue.pop_front()

		if _manhattan(current, player_cell) == 1:
			destination = current
			break

		for direction in directions:
			var next_cell: Vector2i = current + direction

			if (
				_is_blocked(next_cell)
				or next_cell == player_cell
				or previous.has(next_cell)
			):
				continue

			previous[next_cell] = current
			queue.append(next_cell)

	if destination == enemy_cell:
		return enemy_cell

	var step: Vector2i = destination

	while (
		previous.has(step)
		and previous[step] != enemy_cell
	):
		step = previous[step]

	return step


func _is_blocked(cell: Vector2i) -> bool:
	if (
		cell.x < 0
		or cell.y < 0
		or cell.x >= GRID_W
		or cell.y >= GRID_H
	):
		return true

	return obstacles.has(cell)


func _manhattan(a: Vector2i, b: Vector2i) -> int:
	return absi(a.x - b.x) + absi(a.y - b.y)


func _refresh_ui() -> void:
	if stats_label == null:
		return

	if is_instance_valid(player) and is_instance_valid(enemy):
		stats_label.text = (
            "Player HP: %d/%d\nEnemy: %s\nEnemy HP: %d/%d"
			% [
				player.health,
				player.max_health,
				enemy.enemy_name,
				enemy.health,
				enemy.max_health
			]
		)

	else:
		stats_label.text = "Player HP: --\nEnemy HP: --"


func _escape() -> void:
	if not battle_over:
		battle_finished.emit(enemy, "escaped")


func _return_victory() -> void:
	battle_finished.emit(enemy, "victory")


func _return_defeat() -> void:
	battle_finished.emit(enemy, "defeat")
