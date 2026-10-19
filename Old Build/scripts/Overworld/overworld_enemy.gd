extends Area2D

signal encounter_started(enemy: Node)

@export var enemy_name: String = "Forest Creature"
@export var is_boss: bool = false
@export var max_health: int = 50
@export var health: int = 50
@export var attack: int = 10
@export var defense: int = 3


func _ready() -> void:
	var collision := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 15.0
	collision.shape = circle
	add_child(collision)

	collision_layer = 0
	collision_mask = 1
	monitoring = true

	body_entered.connect(_on_body_entered)
	queue_redraw()


func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("player"):
		encounter_started.emit(self)


func _draw() -> void:
	var color := (
		Color(0.76, 0.22, 0.20)
		if not is_boss
		else Color(0.55, 0.10, 0.72)
	)

	var radius: float = 14.0 if not is_boss else 19.0

	draw_circle(Vector2.ZERO, radius, color)
	draw_arc(
		Vector2.ZERO, radius, 0.0, TAU, 24,
		Color(0.08, 0.05, 0.05), 2.0
	)
