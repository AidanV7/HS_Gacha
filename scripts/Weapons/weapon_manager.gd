extends Node

# Add this script as an Autoload named WeaponManager.

const ROLL_COST := 50

var grist: int = 0
var gacha_free_roll_available: bool = true
var gacha_tutorial_completed: bool = false
var blueprint_inventory: Array[String] = []
var inventory: Array[String] = []
var equipped: Dictionary = {
	"John": "john_basic_hammer",
	"Rose": "rose_basic_wand"
}
#cost in order of grist types; build -> shale -> amber ->quartz
var weapon_data: Dictionary = {
	"john_basic_hammer": {
		"name": "Basic Hammer", "character": "John", "rarity": "Common",
		"attack": 0, "critical": 0.0, "defense": 0, "dodge": 0.0,
		"movement": 0, "range": 0, "ability": "none",
		"description": "A reliable starting hammer.", 
		"image": "res://assets/weapons/Hammer.webp",
		"cost": [0, 0, 0, 0]
	},
	"john_sledgehammer": {
		"name": "Sledgehammer", "character": "John", "rarity": "Common",
		"attack": 8, "critical": 0.0, "defense": 0, "dodge": 0.0,
		"movement": 0, "range": 0, "ability": "none",
		"description": "A bigger hammer with more damage.", 
		"image": "res://assets/weapons/Sledgehammer.webp",
		"cost": [0, 10, 5, 0]
	},
	"john_pogohammer": {
		"name": "Pogohammer", "character": "John", "rarity": "Uncommon",
		"attack": 3, "critical": 8.0, "defense": 0, "dodge": 3.0,
		"movement": 0, "range": 0, "ability": "none",
		"description": "Bouncy hammer with a higher critical chance.",
		"image": "res://assets/weapons/Pogohammer.webp",
		"cost": [0, 10, 5, 0]
	},
	"john_sassacrusher": {
		"name": "Sassacrusher", "character": "John", "rarity": "Rare",
		"attack": 20, "critical": 0.0, "defense": 2, "dodge": -2.0,
		"movement": -1, "range": 0, "ability": "heavy_strike",
		"description": "Special: Heavy Strike deals 75% extra damage.",
		"image": "res://assets/weapons/Sassacrusher.webp",
		"cost": [0, 20, 10, 0]
	},
	"john_wrinkler": {
		"name": "Big Iron", "character": "John", "rarity": "Epic",
		"attack": 15, "critical": 10.0, "defense": 5, "dodge": 0.0,
		"movement": 0, "range": 0, "ability": "life_steal",
		"description": "Special: Life Steal restores 35% of damage dealt as health.",
		"image": "res://assets/weapons/Wrinklefucker.webp",
		"cost": [0, 10, 5, 2]
	},
	"rose_basic_wand": {
		"name": "Basic Wand", "character": "Rose", "rarity": "Common",
		"attack": 0, "critical": 0.0, "defense": 0, "dodge": 0.0,
		"movement": 0, "range": 0, "ability": "none",
		"description": "A reliable starting wand."
	},
	"rose_crystal_wand": {
		"name": "Crystal Wand", "character": "Rose", "rarity": "Common",
		"attack": 5, "critical": 2.0, "defense": 0, "dodge": 0.0,
		"movement": 0, "range": 0, "ability": "none",
		"description": "A wand that improves ranged damage."
	},
	"rose_grimoire": {
		"name": "Grimoire", "character": "Rose", "rarity": "Uncommon",
		"attack": 3, "critical": 10.0, "defense": 0, "dodge": 0.0,
		"movement": 0, "range": 0, "ability": "none",
		"description": "A book that improves critical chance."
	},
	"rose_dark_tome": {
		"name": "Dark Tome", "character": "Rose", "rarity": "Rare",
		"attack": 10, "critical": 5.0, "defense": 0, "dodge": 3.0,
		"movement": 0, "range": 0, "ability": "double_strike",
		"description": "Special: Double Strike hits a second time for 70% damage."
	},
	"rose_void_staff": {
		"name": "Void Staff", "character": "Rose", "rarity": "Epic",
		"attack": 18, "critical": 8.0, "defense": 0, "dodge": 0.0,
		"movement": 0, "range": 1, "ability": "heavy_strike",
		"description": "Special: Heavy Strike deals 75% extra arcane damage."
	}
}

const RARITY_CHANCES := [
	{"rarity": "Common", "weight": 50},
	{"rarity": "Uncommon", "weight": 30},
	{"rarity": "Rare", "weight": 15},
	{"rarity": "Epic", "weight": 4},
	{"rarity": "Legendary", "weight": 1}
]


func _ready() -> void:
	# SaveManager loads the selected save from the main menu.
	# Initialize defaults only; do not read a separate global weapon save.
	reset_for_new_game()


func _add_starting_weapons() -> void:
	if not inventory.has("john_basic_hammer"):
		inventory.append("john_basic_hammer")
	if not inventory.has("rose_basic_wand"):
		inventory.append("rose_basic_wand")


func add_grist(amount: int) -> void:
	if amount <= 0:
		return
	grist += amount
	_save_data()


func spend_grist(amount: int) -> bool:
	if amount <= 0 or grist < amount:
		return false
	grist -= amount
	_save_data()
	return true


func roll_tutorial_weapon(character: String) -> Dictionary:
	if character != "John" and character != "Rose":
		return {"success": false, "message": "Choose John or Rose first."}

	if not gacha_free_roll_available:
		return {"success": false, "message": "The free first summon has already been claimed."}

	var guaranteed_id := "john_sassacrusher" if character == "John" else "rose_dark_tome"
	if not weapon_data.has(guaranteed_id):
		return {"success": false, "message": "The tutorial weapon is missing."}

	gacha_free_roll_available = false
	var result: Dictionary = weapon_data[guaranteed_id].duplicate(true)
	result["id"] = guaranteed_id
	result["success"] = true
	result["duplicate"] = inventory.has(guaranteed_id)
	blueprint_inventory.append(guaranteed_id)
	_save_data()
	return result


func roll_weapon(character: String) -> Dictionary:
	if character != "John" and character != "Rose":
		return {"success": false, "message": "Choose John or Rose first."}

	if not spend_grist(ROLL_COST):
		return {"success": false, "message": "Not enough Grist. A roll costs %d." % ROLL_COST}

	var rarity := _roll_rarity()
	var possible_weapons: Array[String] = []

	for weapon_id in weapon_data.keys():
		var data: Dictionary = weapon_data[weapon_id]
		if data["character"] == character and data["rarity"] == rarity:
			possible_weapons.append(str(weapon_id))

	# If no weapon exists for a rolled rarity yet, use the next available lower tier.
	if possible_weapons.is_empty():
		for fallback in ["Rare", "Uncommon", "Common"]:
			for weapon_id in weapon_data.keys():
				var data: Dictionary = weapon_data[weapon_id]
				if data["character"] == character and data["rarity"] == fallback:
					possible_weapons.append(str(weapon_id))
			if not possible_weapons.is_empty():
				break

	if possible_weapons.is_empty():
		add_grist(ROLL_COST)
		return {"success": false, "message": "No weapons are configured for this character."}

	var result_id: String = possible_weapons.pick_random()
	var was_duplicate := blueprint_inventory.has(result_id)
	blueprint_inventory.append(result_id)
	_save_data()

	var result: Dictionary = weapon_data[result_id].duplicate(true)
	result["id"] = result_id
	result["success"] = true
	result["duplicate"] = was_duplicate
	return result


func _roll_rarity() -> String:
	var roll := randi_range(1, 100)
	var total := 0
	for entry in RARITY_CHANCES:
		total += int(entry["weight"])
		if roll <= total:
			return str(entry["rarity"])
	return "Common"


func equip_weapon(character: String, weapon_id: String) -> bool:
	if not weapon_data.has(weapon_id):
		return false
	if not inventory.has(weapon_id):
		return false
	if str(weapon_data[weapon_id]["character"]) != character:
		return false

	equipped[character] = weapon_id
	_save_data()
	return true


func get_equipped_weapon(character: String) -> Dictionary:
	var weapon_id := str(equipped.get(character, ""))
	if weapon_data.has(weapon_id):
		var data: Dictionary = weapon_data[weapon_id].duplicate(true)
		data["id"] = weapon_id
		return data
	return {}


func get_weapon_bonuses(character: String) -> Dictionary:
	var weapon := get_equipped_weapon(character)
	if weapon.is_empty():
		return {}
	return {
		"attack": int(weapon.get("attack", 0)),
		"critical": float(weapon.get("critical", 0.0)),
		"defense": int(weapon.get("defense", 0)),
		"dodge": float(weapon.get("dodge", 0.0)),
		"movement": int(weapon.get("movement", 0)),
		"range": int(weapon.get("range", 0)),
		"ability": str(weapon.get("ability", "none"))
	}


func get_inventory_for(character: String) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for weapon_id in inventory:
		if not weapon_data.has(weapon_id):
			continue
		var data: Dictionary = weapon_data[weapon_id]
		if str(data["character"]) == character:
			var item := data.duplicate(true)
			item["id"] = weapon_id
			result.append(item)
	return result


func get_weapon_name(weapon_id: String) -> String:
	if weapon_data.has(weapon_id):
		return str(weapon_data[weapon_id]["name"])
	return "No Weapon"


func get_save_data() -> Dictionary:
	return {
		"grist": grist,
		"blueprint_inventory": blueprint_inventory.duplicate(),
		"inventory": inventory.duplicate(),
		"equipped": equipped.duplicate(true),
		"gacha_free_roll_available": gacha_free_roll_available,
		"gacha_tutorial_completed": gacha_tutorial_completed
	}


func load_save_data(data: Dictionary) -> void:
	grist = maxi(0, int(data.get("grist", 0)))
	gacha_free_roll_available = bool(data.get("gacha_free_roll_available", true))
	gacha_tutorial_completed = bool(data.get("gacha_tutorial_completed", false))
	inventory.clear()
	var saved_blueprint_inventory: Variant = data.get("blueprint_inventory", [])
	if saved_blueprint_inventory is Array:
		for weapon_id in saved_blueprint_inventory:
			var id := str(weapon_id)
			if weapon_data.has(id):
				saved_blueprint_inventory.append(id)
				
	var saved_inventory: Variant = data.get("inventory", [])
	if saved_inventory is Array:
		for weapon_id in saved_inventory:
			var id := str(weapon_id)
			if weapon_data.has(id):
				inventory.append(id)

	equipped = {
		"John": "john_basic_hammer",
		"Rose": "rose_basic_wand"
	}

	var saved_equipped: Variant = data.get("equipped", {})
	if saved_equipped is Dictionary:
		for character in ["John", "Rose"]:
			var weapon_id := str(saved_equipped.get(character, equipped[character]))
			if weapon_data.has(weapon_id):
				if str(weapon_data[weapon_id]["character"]) == character and inventory.has(weapon_id):
					equipped[character] = weapon_id

	_add_starting_weapons()


func reset_for_new_game() -> void:
	grist = 0
	gacha_free_roll_available = true
	gacha_tutorial_completed = false
	inventory.clear()
	equipped = {
		"John": "john_basic_hammer",
		"Rose": "rose_basic_wand"
	}
	_add_starting_weapons()


func save_tutorial_progress() -> void:
	_save_data()


func _save_data() -> void:
	# Weapon data is stored inside the active game's save file.
	if is_instance_valid(SaveManager):
		SaveManager.save_weapon_data(get_save_data())
