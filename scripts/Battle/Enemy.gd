
extends Node2D

@export var max_health: int = 50
@export var attack: int = 10
@export var defense: int = 5
@export var movement_speed: float = 65.0

var health: int = 50
var grid_position: Vector2i = Vector2i(5, 3)
var moving: bool = false


func _ready() -> void:
	health = max_health
	update_position()
	queue_redraw()


func update_position() -> void:
	var grid_manager: Node = get_parent().get_node_or_null("GridManager")

	if grid_manager == null:
		return

	position = grid_manager.get_rotated_world_position(grid_position)


func move_toward_player(player: Node2D) -> void:
	if moving or not is_instance_valid(player):
		return

	var grid_manager: Node = get_parent().get_node_or_null("GridManager")

	if grid_manager == null:
		return

	var difference: Vector2i = player.grid_position - grid_position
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

	var next_cell: Vector2i = grid_position

	for candidate: Vector2i in possible_moves:
		if not grid_manager.is_walkable(candidate):
			continue

		if candidate == player.grid_position:
			continue

		var other_enemy: Node = get_parent().get_node_or_null("Enemy")

		if other_enemy != null and other_enemy != self:
			if candidate == other_enemy.grid_position:
				continue

		next_cell = candidate
		break

	if next_cell == grid_position:
		print("Enemy cannot move closer.")
		return

	grid_position = next_cell
	moving = true

	var target_world_position: Vector2 = (
		grid_manager.get_rotated_world_position(grid_position)
	)

	var distance: float = position.distance_to(target_world_position)
	var duration: float = distance / maxf(movement_speed, 1.0)

	var tween: Tween = create_tween()
	tween.tween_property(
		self,
		"position",
		target_world_position,
		duration
	).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

	await tween.finished

	moving = false
	print("Enemy moves to: ", grid_position)


func take_damage(amount: int) -> void:
	var damage: int = maxi(1, amount - defense)
	health = maxi(health - damage, 0)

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
	draw_circle(Vector2(0, -20), 20.0, Color.RED)
	draw_circle(
		Vector2(0, -20),
		20.0,
		Color(0.1, 0.1, 0.1),
		false,
		3.0
	)
