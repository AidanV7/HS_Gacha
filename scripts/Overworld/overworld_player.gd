
extends CharacterBody2D

@export var movement_speed: float = 220.0
@export var max_health: int = 100
@export var health: int = 100
@export var attack: int = 15
@export var defense: int = 5

@export var camera_speed: float = 500.0
@export var min_camera_zoom: float = 0.75
@export var max_camera_zoom: float = 3.5
@export var camera_zoom_step: float = 0.15

var can_move: bool = true
var camera_offset: Vector2 = Vector2.ZERO
var camera: Camera2D
var collision_shape: CollisionShape2D


func _ready() -> void:
	add_to_group("player")

	collision_shape = get_node_or_null("CollisionShape2D") as CollisionShape2D

	if collision_shape == null:
		collision_shape = CollisionShape2D.new()
		collision_shape.name = "CollisionShape2D"

		var circle := CircleShape2D.new()
		circle.radius = 12.0
		collision_shape.shape = circle
		add_child(collision_shape)

	camera = get_node_or_null("OverworldCamera") as Camera2D

	if camera == null:
		camera = Camera2D.new()
		camera.name = "OverworldCamera"
		add_child(camera)

	camera.position = camera_offset
	camera.enabled = true
	camera.position_smoothing_enabled = true
	camera.position_smoothing_speed = 6.0
	camera.zoom = Vector2(2.0, 2.0)
	camera.make_current()

	queue_redraw()


func _physics_process(delta: float) -> void:
	if camera != null and Input.is_key_pressed(KEY_TAB):
		var camera_direction := Vector2.ZERO

		if Input.is_key_pressed(KEY_A):
			camera_direction.x -= 1.0
		if Input.is_key_pressed(KEY_D):
			camera_direction.x += 1.0
		if Input.is_key_pressed(KEY_W):
			camera_direction.y -= 1.0
		if Input.is_key_pressed(KEY_S):
			camera_direction.y += 1.0

		camera_offset += camera_direction.normalized() * camera_speed * delta
		camera.position = camera_offset

		velocity = Vector2.ZERO
		move_and_slide()
		return

	if not can_move:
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


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_R:
			recenter_camera()
			get_viewport().set_input_as_handled()
			return

	if camera == null:
		return

	if event is InputEventPanGesture:
		if Input.is_key_pressed(KEY_TAB):
			camera_offset += event.delta * 20.0
			camera.position = camera_offset
		else:
			change_camera_zoom(-event.delta.y * 0.1)

		get_viewport().set_input_as_handled()

	elif event is InputEventMagnifyGesture:
		change_camera_zoom((event.factor - 1.0) * 2.0)
		get_viewport().set_input_as_handled()

	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			change_camera_zoom(camera_zoom_step)
			get_viewport().set_input_as_handled()
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			change_camera_zoom(-camera_zoom_step)
			get_viewport().set_input_as_handled()


func recenter_camera() -> void:
	if camera == null:
		return

	camera_offset = Vector2.ZERO
	camera.position = Vector2.ZERO
	camera.reset_smoothing()


func change_camera_zoom(amount: float) -> void:
	var new_zoom: float = clampf(
		camera.zoom.x + amount,
		min_camera_zoom,
		max_camera_zoom
	)

	camera.zoom = Vector2(new_zoom, new_zoom)


func take_damage(amount: int) -> void:
	health = maxi(0, health - amount)

	if health <= 0:
		die()


func die() -> void:
	can_move = false
	velocity = Vector2.ZERO
	print("Player defeated.")


func _draw() -> void:
	draw_circle(Vector2.ZERO, 12.0, Color(0.12, 0.62, 0.95))
	draw_arc(
		Vector2.ZERO,
		12.0,
		0.0,
		TAU,
		24,
		Color(0.04, 0.12, 0.20),
		2.0
	)
