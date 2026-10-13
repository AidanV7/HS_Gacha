
extends Area2D

signal encounter_started(enemy: Node)

@export var enemy_name: String = "Enemy"
@export var max_health: int = 50
@export var attack: int = 10
@export var defense: int = 3
@export var is_boss: bool = false

var health: int = 50
var triggered: bool = false


func _ready() -> void:
	health = max_health
	collision_layer = 0
	collision_mask = 1
	monitoring = true
	monitorable = false

	var collision := CollisionShape2D.new()
	var shape := CircleShape2D.new()
	shape.radius = 15.0 if is_boss else 12.0
	collision.shape = shape
	add_child(collision)

	body_entered.connect(_on_body_entered)
	queue_redraw()


func _on_body_entered(body: Node2D) -> void:
	if triggered or body.name != "Player":
		return

	triggered = true
	encounter_started.emit(self)


func _draw() -> void:
	var radius: float = 20.0 if is_boss else 12.0
	var color: Color = Color(0.65, 0.12, 0.15)

	if is_boss:
		color = Color(0.55, 0.15, 0.75)

	draw_circle(Vector2.ZERO, radius, color)
	draw_arc(
		Vector2.ZERO,
		radius,
		0.0,
		TAU,
		32,
		Color(0.12, 0.08, 0.08),
		3.0
	)

	if is_boss:
		draw_circle(Vector2(-6, -4), 3.0, Color.YELLOW)
		draw_circle(Vector2(6, -4), 3.0, Color.YELLOW)
	else:
		draw_circle(Vector2(-4, -3), 2.0, Color.WHITE)
		draw_circle(Vector2(4, -3), 2.0, Color.WHITE)
