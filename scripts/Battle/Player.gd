
extends Node2D

@export var character_data: CharacterData
@export var movement_speed: float = 150.0

var health: int = 100
var grid_position: Vector2i = Vector2i(1, 2)
var target_position: Vector2 = Vector2.ZERO
var moving: bool = false


func _ready() -> void:
	if character_data == null:
		print("No character data assigned to Player.")
		return

	health = character_data.max_health
	update_position()

	print("CHARACTER IS RUNNING")
	print("Name: ", character_data.character_name)
	print("HP: ", health, "/", character_data.max_health)

	queue_redraw()


func _process(delta: float) -> void:
	if moving:
		position = position.move_toward(
			target_position,
			movement_speed * delta
		)

		if position.distance_to(target_position) < 1.0:
			position = target_position
			moving = false


func move_to_cell(cell: Vector2i) -> void:
	if character_data == null or moving:
		return

	var grid_manager: Node = get_parent().get_node_or_null("GridManager")

	if grid_manager == null:
		return

	if not grid_manager.is_walkable(cell):
		print("That cell is blocked or outside the map.")
		return

	var enemy: Node = get_parent().get_node_or_null("Enemy")

	if enemy != null and is_instance_valid(enemy):
		if cell == enemy.grid_position:
			print("That square is occupied by the enemy.")
			return

	var distance: int = (
		absi(cell.x - grid_position.x)
		+ absi(cell.y - grid_position.y)
	)

	if distance == 0:
		return

	if distance <= character_data.movement_range:
		grid_position = cell
		target_position = get_target_world_position()
		moving = true
		print("Moving to: ", cell)
	else:
		print("That square is too far away.")


func attack_enemy(enemy: Node) -> void:
	if character_data == null or not is_instance_valid(enemy):
		return

	var distance: int = (
		absi(enemy.grid_position.x - grid_position.x)
		+ absi(enemy.grid_position.y - grid_position.y)
	)

	if distance > 1:
		print("Enemy is too far away to attack.")
		return

	var damage: int = maxi(
		1,
		character_data.attack - enemy.defense
	)

	print(character_data.character_name, " attacks enemy!")
	print("Damage: ", damage)

	enemy.take_damage(character_data.attack)


func take_damage(amount: int) -> void:
	if character_data == null:
		return

	var damage: int = maxi(
		1,
		amount - character_data.defense
	)

	health = maxi(health - damage, 0)

	print(
		character_data.character_name,
		" took ",
		damage,
		" damage. HP: ",
		health,
		"/",
		character_data.max_health
	)

	queue_redraw()

	if health <= 0:
		die()


func die() -> void:
	if character_data != null:
		print(character_data.character_name, " defeated!")


func update_position() -> void:
	position = get_target_world_position()
	target_position = position
	moving = false


func get_target_world_position() -> Vector2:
	var grid_manager: Node = get_parent().get_node_or_null("GridManager")

	if grid_manager == null:
		return position

	return grid_manager.get_rotated_world_position(grid_position)


func _draw() -> void:
	draw_circle(Vector2(0, -20), 20.0, Color.YELLOW)
	draw_circle(
		Vector2(0, -20),
		20.0,
		Color(0.1, 0.1, 0.1),
		false,
		3.0
	)
