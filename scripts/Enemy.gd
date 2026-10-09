
extends Node2D

@export var max_health := 50
@export var attack := 10
@export var defense := 5
@export var movement_speed := 65.0

var health := 50
var grid_position := Vector2i(5, 3)
var moving := false


func _ready() -> void:
	health = max_health
	update_position()
	queue_redraw()


func update_position() -> void:
	position = get_parent().get_node(
        "GridManager"
	).get_rotated_world_position(grid_position)


func move_toward_player(player) -> void:
	if moving or not is_instance_valid(player):
		return

	var difference = player.grid_position - grid_position
	var possible_moves: Array[Vector2i] = []

	if abs(difference.x) >= abs(difference.y):
		if difference.x != 0:
			possible_moves.append(
				grid_position + Vector2i(signi(difference.x), 0)
			)

		if difference.y != 0:
			possible_moves.append(
				grid_position + Vector2i(0, signi(difference.y))
			)
	else:
		if difference.y != 0:
			possible_moves.append(
				grid_position + Vector2i(0, signi(difference.y))
			)

		if difference.x != 0:
			possible_moves.append(
				grid_position + Vector2i(signi(difference.x), 0)
			)

	var next_cell := grid_position

	for candidate in possible_moves:
		if candidate.x < 0 or candidate.x >= 8:
			continue

		if candidate.y < 0 or candidate.y >= 6:
			continue

		if candidate == player.grid_position:
			continue

		next_cell = candidate
		break

	if next_cell == grid_position:
		print("Enemy cannot move closer.")
		return

	grid_position = next_cell
	moving = true

	var grid_manager = get_parent().get_node("GridManager")
	var target_position = grid_manager.get_rotated_world_position(
		grid_position
	)

	var distance = position.distance_to(target_position)
	var duration = distance / maxf(movement_speed, 1.0)

	var tween = create_tween()
	tween.tween_property(
		self,
		"position",
		target_position,
		duration
	).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

	await tween.finished

	moving = false
	print("Enemy moves to: ", grid_position)


func take_damage(amount: int) -> void:
	var damage = max(1, amount - defense)
	health -= damage

	print(
		"Enemy took ",
		damage,
		" damage. HP: ",
		health,
		"/",
		max_health
	)

	queue_redraw()

	if health <= 0:
		die()


func die() -> void:
	print("Enemy defeated!")
	queue_free()


func _draw() -> void:
	draw_circle(Vector2(0, -20), 20, Color.RED)
	draw_circle(
		Vector2(0, -20),
		20,
		Color(0.1, 0.1, 0.1),
		false,
		3.0
	)
