extends Node2D

@export var character_data: CharacterData
@export var movement_speed := 150.0

var health := 100

var grid_position := Vector2i(1, 2)

var target_position := Vector2.ZERO
var moving := false

func _ready() -> void:
	if character_data == null:
		print("No character data assigned to Player.")
		return

	health = character_data.max_health
	update_position()

	print("CHARACTER IS RUNNING")
	print("Name: ", character_data.character_name)
	print("Class: ", character_data.character_class)
	print("Aspect: ", character_data.aspect)
	print("Weapon: ", character_data.weapon)
	print("HP: ", health, "/", character_data.max_health)
	print("Attack: ", character_data.attack)
	print("Defense: ", character_data.defense)
	print("Movement: ", character_data.movement_range)

	queue_redraw()

func _process(delta: float) -> void:
	var grid_manager = get_parent().get_node("GridManager")

	if grid_manager.rotating:
		position = grid_manager.get_rotated_world_position(grid_position)
		target_position = position
		return

	if moving:
		position = position.move_toward(
			target_position,
			movement_speed * delta
		)

		if position.distance_to(target_position) < 1.0:
			position = target_position
			moving = false

func move_to_cell(cell: Vector2i) -> void:
	if character_data == null:
		return

	var distance = abs(cell.x - grid_position.x) + abs(cell.y - grid_position.y)

	if distance <= character_data.movement_range:
		grid_position = cell
		target_position = get_target_world_position()
		moving = true

		print("Moving to: ", cell)
	else:
		print("That square is too far away.")

func attack_enemy(enemy) -> void:
	if character_data == null:
		return

	var damage = max(1, character_data.attack - enemy.defense)

	print(character_data.character_name, " attacks enemy!")
	print("Damage: ", damage)

	enemy.take_damage(damage)

func take_damage(amount: int) -> void:
	if character_data == null:
		return

	var damage = max(1, amount - character_data.defense)

	health -= damage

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
	var grid_manager = get_parent().get_node("GridManager")

	if grid_manager.rotating:
		position = grid_manager.get_rotated_world_position(grid_position)
	else:
		position = get_target_world_position()
		target_position = position

func get_target_world_position() -> Vector2:
	var grid_manager = get_parent().get_node("GridManager")

	return grid_manager.grid_to_world(grid_position)

func _draw() -> void:
	draw_circle(
		Vector2(0, -20),
		20,
		Color.YELLOW
	)

	draw_circle(
		Vector2(0, -20),
		20,
		Color(0.1, 0.1, 0.1),
		false,
		3.0
	)
