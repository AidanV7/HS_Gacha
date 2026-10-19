extends CharacterBody2D

@export var movement_speed: float = 220.0
@export var max_health: int = 100
@export var health: int = 100
@export var attack: int = 18
@export var defense: int = 5

var can_move: bool = true
var camera_offset: Vector2 = Vector2.ZERO
var camera: Camera2D


func _ready() -> void:
	add_to_group("player")

	var collision := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 12.0
	collision.shape = circle
	add_child(collision)

	camera = Camera2D.new()
	camera.name = "OverworldCamera"
	camera.position_smoothing_enabled = true
	camera.position_smoothing_speed = 6.0
	camera.zoom = Vector2(2.0, 2.0)
	add_child(camera)
	camera.make_current()

	queue_redraw()


func _physics_process(delta: float) -> void:
	handle_camera_movement(delta)

	if not can_move or Input.is_key_pressed(KEY_TAB):
		velocity = Vector2.ZERO
		move_and_slide()
		return

	var direction := Vector2.ZERO

	if Input.is_key_pressed(KEY_A) or Input.is_action_pressed("ui_left"):
		direction.x -= 1.0
	if Input.is_key_pressed(KEY_D) or Input.is_action_pressed("ui_right"):
		direction.x += 1.0
	if Input.is_key_pressed(KEY_W) or Input.is_action_pressed("ui_up"):
		direction.y -= 1.0
	if Input.is_key_pressed(KEY_S) or Input.is_action_pressed("ui_down"):
		direction.y += 1.0

	velocity = direction.normalized() * movement_speed
	move_and_slide()


func handle_camera_movement(delta: float) -> void:
	if camera == null or not Input.is_key_pressed(KEY_TAB):
		return

	var direction := Vector2.ZERO

	if Input.is_key_pressed(KEY_A):
		direction.x -= 1.0
	if Input.is_key_pressed(KEY_D):
		direction.x += 1.0
	if Input.is_key_pressed(KEY_W):
		direction.y -= 1.0
	if Input.is_key_pressed(KEY_S):
		direction.y += 1.0

	camera_offset += direction.normalized() * 500.0 * delta
	camera.position = camera_offset


func _unhandled_input(event: InputEvent) -> void:
	if camera == null:
		return

	if event is InputEventPanGesture:
		if Input.is_key_pressed(KEY_TAB):
			camera_offset += event.delta * 20.0
			camera.position = camera_offset
		else:
			change_zoom(-event.delta.y * 0.04)

		get_viewport().set_input_as_handled()

	elif event is InputEventMagnifyGesture:
		change_zoom((event.factor - 1.0) * 2.0)
		get_viewport().set_input_as_handled()


func change_zoom(amount: float) -> void:
	var z: float = clampf(camera.zoom.x + amount, 0.75, 3.5)
	camera.zoom = Vector2(z, z)


func take_damage(amount: int) -> void:
	health = maxi(0, health - amount)


func _draw() -> void:
	draw_circle(Vector2.ZERO, 12.0, Color(0.12, 0.62, 0.95))
	draw_arc(
		Vector2.ZERO, 12.0, 0.0, TAU, 24,
		Color(0.04, 0.12, 0.20), 2.0
	)
