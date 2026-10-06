extends Node2D

@export var max_health := 50
@export var attack := 10
@export var defense := 5

var health := 50
var grid_position := Vector2i(5, 3)

func _ready() -> void:
	health = max_health
	update_position()
	queue_redraw()

func _process(_delta: float) -> void:
	var grid_manager = get_parent().get_node("GridManager")

	if grid_manager.rotating:
		position = grid_manager.get_rotated_world_position(grid_position)

func update_position() -> void:
	var grid_manager = get_parent().get_node("GridManager")

	if grid_manager.rotating:
		position = grid_manager.get_rotated_world_position(grid_position)
	else:
		position = grid_manager.grid_to_world(grid_position)

func take_damage(amount: int) -> void:
	health -= amount

	print("Enemy took ", amount, " damage. HP: ", health, "/", max_health)

	queue_redraw()

	if health <= 0:
		die()

func die() -> void:
	print("Enemy defeated!")
	queue_free()

func _draw() -> void:
	draw_circle(
		Vector2(0, -20),
		20,
		Color.RED
	)

	draw_circle(
		Vector2(0, -20),
		20,
		Color(0.1, 0.1, 0.1),
		false,
		3.0
	)
