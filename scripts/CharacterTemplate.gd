extends Resource
class_name CharacterTemplate

## Static character definition loaded from the chars table.

@export var id: int = 0
@export var name: String = ""

@export var base_hp: float = 0.0
@export var base_atk: float = 0.0
@export var atk_type: String = ""
@export var weaponkind: String = ""
@export var base_speed: float = 0.0

@export var skill1: String = ""
@export var skill2: String = ""
@export_range(0.0, 1.0) var base_crit_chance: float = 0.0

@export var aspect: String = ""
@export var character_class: String = ""
