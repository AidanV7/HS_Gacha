extends Resource
class_name EnemyTemplate

## static enemy definition loaded from the enemies table.
## enemies do not need player-owned persistent instances.

@export var id: int = 0
@export var name: String = ""

@export var hp: float = 0.0
@export var atk: float = 0.0
@export var atk_type: String = ""
@export var weaponkind: String = ""
@export var speed: float = 0.0

@export var skill1: String = ""
@export var skill2: String = ""
@export_range(0.0, 1.0) var crit_chance: float = 0.0

@export var aspect: String = ""
@export var enemy_class: String = ""
