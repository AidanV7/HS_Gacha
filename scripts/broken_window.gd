
extends Area2D

@export var jump_distance: float = 220.0

var player_nearby: CharacterBody2D = null


func _ready() -> void:
    body_entered.connect(_on_body_entered)
    body_exited.connect(_on_body_exited)


func _on_body_entered(body: Node2D) -> void:
    if body is CharacterBody2D and body.is_in_group("player"):
        player_nearby = body


func _on_body_exited(body: Node2D) -> void:
    if body == player_nearby:
        player_nearby = null


func _unhandled_input(event: InputEvent) -> void:
    if player_nearby == null:
        return

    if event.is_action_pressed("interact"):
        _jump_through_window()


func _jump_through_window() -> void:
    if player_nearby == null:
        return

    var jump_direction: Vector2 = Vector2.RIGHT.rotated(global_rotation)
    player_nearby.global_position += jump_direction * jump_distance
    player_nearby = null
