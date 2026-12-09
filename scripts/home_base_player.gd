extends CharacterBody2D
class_name HomeBasePlayer

@export var move_speed: float = 185.0
var movement_bounds: Rect2 = Rect2(-500, -300, 1000, 600)
var movement_enabled: bool = true

func _ready() -> void:
    z_index = 20
    collision_layer = 0
    collision_mask = 0
    queue_redraw()

func _physics_process(_delta: float) -> void:
    if not movement_enabled:
        velocity = Vector2.ZERO
        return

    var direction := Vector2.ZERO
    if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
        direction.x -= 1.0
    if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
        direction.x += 1.0
    if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
        direction.y -= 1.0
    if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
        direction.y += 1.0

    velocity = direction.normalized() * move_speed
    move_and_slide()
    global_position.x = clampf(global_position.x, movement_bounds.position.x, movement_bounds.end.x)
    global_position.y = clampf(global_position.y, movement_bounds.position.y, movement_bounds.end.y)

func _draw() -> void:
    # Temporary character until a proper player sprite is added.
    draw_colored_polygon(PackedVector2Array([Vector2(-12, 13), Vector2(-8, 9), Vector2(8, 9), Vector2(12, 13), Vector2(8, 16), Vector2(-8, 16)]), Color(0.05, 0.08, 0.12, 0.35))
    draw_colored_polygon(PackedVector2Array([
        Vector2(-9, -2), Vector2(-7, -17), Vector2(0, -23),
        Vector2(7, -17), Vector2(9, -2), Vector2(7, 10), Vector2(-7, 10)
    ]), Color("#83bdf0"))
    draw_colored_polygon(PackedVector2Array([
        Vector2(-8, -15), Vector2(-5, -24), Vector2(5, -24),
        Vector2(8, -15), Vector2(0, -18)
    ]), Color("#f4f1df"))
    draw_circle(Vector2(-3, -12), 1.5, Color("#142b33"))
    draw_circle(Vector2(3, -12), 1.5, Color("#142b33"))
    draw_line(Vector2(-5, 2), Vector2(-8, 11), Color("#263b55"), 4.0)
    draw_line(Vector2(5, 2), Vector2(8, 11), Color("#263b55"), 4.0)
    draw_line(Vector2(-5, -3), Vector2(-12, 4), Color("#f4f1df"), 3.0)
    draw_line(Vector2(5, -3), Vector2(12, 4), Color("#f4f1df"), 3.0)
