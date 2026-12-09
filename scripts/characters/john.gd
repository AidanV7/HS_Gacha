extends "res://scripts/characters/character_data.gd"
class_name JohnCharacter

func _init() -> void:
    character_name = "John"
    character_type = "Melee"
    description = "High health and damage. Attacks enemies up close."

    base_hp = 180
    base_damage = 75
    base_dodge = 5.0
    base_critical = 5.0
    base_movement = 4
    base_defense = 5
    attack_range = 1
