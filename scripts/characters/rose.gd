extends "res://scripts/characters/character_data.gd"
class_name RoseCharacter

func _init() -> void:
    character_name = "Rose"
    character_type = "Spell Caster"
    description = "A ranged spell caster who channels energy, earth, and fire through magical weapons."

    base_hp = 80
    base_damage = 20
    base_dodge = 15.0
    base_critical = 15.0
    base_movement = 4
    base_defense = 2
    attack_range = 3
