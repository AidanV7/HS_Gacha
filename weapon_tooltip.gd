extends Control

var item: String ="john_basic_hammer"
var result
@onready var stats_label=$TooltipPanel/MarginContainer/ResultLayout/ResultStatsLabel
@onready var name_label=$TooltipPanel/MarginContainer/ResultLayout/NameLabel
@onready var description_label=$TooltipPanel/MarginContainer/ResultLayout/ResultDescriptionLabel
@onready var rarity_label=$TooltipPanel/MarginContainer/ResultLayout/ResultRarityLabel
@onready var craft_button = $TooltipPanel/MarginContainer/ResultLayout/CraftButton
@onready var equip_button = $TooltipPanel/MarginContainer/ResultLayout/EquipButton
@onready var craft_text=$TooltipPanel/MarginContainer/ResultLayout/CraftButton/RichTextLabel

const RARITY_COLORS := {
	"Common": Color("#aeb6c4"),
	"Uncommon": Color("#68d391"),
	"Rare": Color("#62a8ff"),
	"Epic": Color("#c084fc"),
	"Legendary": Color("#e4b45d")
}

func _ready() -> void:
	result=WeaponManager.weapon_data[item]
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
	#forming the cost thing using bbcode
	craft_text.append_text("Craft: ")
	if "cost" in result.keys():
		var cost: Array=result.get("cost")
		craft_text.add_image(ImageTexture.create_from_image(Image.load_from_file("res://assets/grist/build_grist.png")), 16, 16)
		craft_text.append_text(str(cost[0])+ " ")
		craft_text.add_image(ImageTexture.create_from_image(Image.load_from_file("res://assets/grist/shale.png")), 16, 16)
		craft_text.append_text(str(cost[1])+ " ")
		craft_text.add_image(ImageTexture.create_from_image(Image.load_from_file("res://assets/grist/amber.png")), 16, 16)
		craft_text.append_text(str(cost[2])+ " ")
		craft_text.add_image(ImageTexture.create_from_image(Image.load_from_file("res://assets/grist/quartz.png")), 16, 16)
		craft_text.append_text(str(cost[3])+ " ")
	
	
	update_buttons()
	
		
func update_buttons():
	if not item in WeaponManager.inventory:
		print(WeaponManager.inventory)
		craft_button.visible=true
	else:
		craft_button.visible=false
		equip_button.visible=true
		if item == WeaponManager.equipped[result["character"]]:
			equip_button.disabled=true
	print(WeaponManager.equipped)
	print(WeaponManager.inventory)

func _on_close_button_pressed() -> void:
	queue_free()


func _on_craft_button_pressed() -> void:
	var cost = result.get("cost", [])
	if cost:
		if GristInventory.get_count("build")>=cost[0] and GristInventory.get_count("shale")>=cost[1] and GristInventory.get_count("amber")>=cost[2] and GristInventory.get_count("quartz")>=cost[3]:
			GristInventory.spend("build", cost[0])	
			GristInventory.spend("shale", cost[1])	
			GristInventory.spend("amber", cost[2])	
			GristInventory.spend("quartz", cost[3])	
			WeaponManager.inventory.append(item)
	update_buttons()


func _on_equip_button_pressed() -> void:
	WeaponManager.equipped.set(result["character"], item)
	update_buttons()
