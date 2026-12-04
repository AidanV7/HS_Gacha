extends Control

var item: String = "john_basic_hammer"
@onready var stats_label=$TooltipPanel/MarginContainer/ResultLayout/ResultStatsLabel
@onready var name_label=$TooltipPanel/MarginContainer/ResultLayout/NameLabel
@onready var description_label=$TooltipPanel/MarginContainer/ResultLayout/ResultDescriptionLabel
@onready var rarity_label=$TooltipPanel/MarginContainer/ResultLayout/ResultRarityLabel
@onready var craft_button = $TooltipPanel/MarginContainer/ResultLayout/CraftButton
@onready var equip_button = $TooltipPanel/MarginContainer/ResultLayout/EquipButton

const RARITY_COLORS := {
	"Common": Color("#aeb6c4"),
	"Uncommon": Color("#68d391"),
	"Rare": Color("#62a8ff"),
	"Epic": Color("#c084fc"),
	"Legendary": Color("#e4b45d")
}

func _ready() -> void:
	var result=WeaponManager.weapon_data[item]
	var rarity := str(result.get("rarity", "Common"))
	var rarity_color: Color = RARITY_COLORS.get(rarity)
	stats_label.text = "ATK +%s   CRIT +%s%%\nDEF +%s   DODGE +%s%%\nMOVE +%s   RANGE +%s\nABILITY: %s" % [
		str(result.get("attack", 0)),
		str(result.get("critical", 0.0)),
		str(result.get("defense", 0)),
		str(result.get("dodge", 0.0)),
		str(result.get("movement", 0)),
		str(result.get("range", 0)),
		str(result.get("ability", "none")).replace("_", " ").to_upper()
	]
	name_label.text=result["name"]
	rarity_label.text=rarity
	rarity_label.add_theme_color_override("font_color", rarity_color)
	description_label.text=result["description"]
	
	if not item in WeaponManager.inventory:
		craft_button.visible=true
	else:
		equip_button.visible=true
		if item == WeaponManager.equipped[result["character"]]:
			equip_button.disabled=true

		


func _on_close_button_pressed() -> void:
	queue_free()
