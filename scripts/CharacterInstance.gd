extends Resource
class_name CharacterInstance

## One player's owned copy of a character.
## template_id refers to CharacterTemplate.id / chars.id.
## The instance stats are independent of the template's base stats.

@export var id: int = 0
@export var owner_user_id: int = 0
@export var template_id: int = 0

@export var level: int = 1
@export var experience: int = 0

@export var hp: float = 0.0
@export var atk: float = 0.0
@export var speed: float = 0.0
@export_range(0.0, 1.0) var crit_chance: float = 0.0

@export var obtained_at: String = ""

## initialize a newly awarded instance from its static template
static func create_from_template(
        template: CharacterTemplate,
        player_id: int
) -> CharacterInstance:
    var instance := CharacterInstance.new()
    instance.owner_user_id = player_id
    instance.template_id = template.id
    instance.level = 1
    instance.experience = 0
    instance.hp = template.base_hp
    instance.atk = template.base_atk
    instance.speed = template.base_speed
    instance.crit_chance = template.base_crit_chance
    return instance
