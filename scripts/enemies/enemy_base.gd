
extends RefCounted
class_name EnemyBase

var display_name: String = "Imp"
var max_health: int = 100
var health: int = 100
var attack_damage: int = 15
var move_range: int = 1
var attack_range: int = 1

func setup(
    enemy_name: String,
    starting_health: int,
    damage: int,
    movement: int,
    reach: int
) -> void:
    display_name = enemy_name
    max_health = starting_health
    health = starting_health
    attack_damage = damage
    move_range = movement
    attack_range = reach

func take_damage(amount: int) -> void:
    health = maxi(0, health - amount)

func is_alive() -> bool:
    return health > 0
