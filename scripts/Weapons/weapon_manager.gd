extends Node

# Add this script as an Autoload called WeaponManager.

const ROLL_COST := 50

var grist: int = 0
var gacha_free_roll_available: bool = true
var gacha_tutorial_completed: bool = false
var inventory: Array[String] = []
var equipped: Dictionary = {
	"John": "john_basic_hammer",
	"Rose": "rose_basic_wand"
}

var weapon_data: Dictionary = {
	"john_basic_hammer": {
		"name": "Basic Hammer", "character": "John", "rarity": "Common",
		"attack": 0, "critical": 0.0, "defense": 0, "dodge": 0.0,
		"movement": 0, "range": 0, "ability": "none",
		"description": "A reliable starting hammer."
	},
	"john_sword": {
		"name": "Iron Sword", "character": "John", "rarity": "Common",
		"attack": 8, "critical": 0.0, "defense": 0, "dodge": 0.0,
		"movement": 0, "range": 0, "ability": "none",
		"description": "A simple sword with a little extra damage."
	},
	"john_dual_daggers": {
		"name": "Dual Daggers", "character": "John", "rarity": "Uncommon",
		"attack": 3, "critical": 8.0, "defense": 0, "dodge": 3.0,
		"movement": 0, "range": 0, "ability": "none",
		"description": "Fast blades with a higher critical chance."
	},
	"john_greatsword": {
		"name": "Greatsword", "character": "John", "rarity": "Rare",
		"attack": 20, "critical": 0.0, "defense": 2, "dodge": -2.0,
		"movement": -1, "range": 0, "ability": "heavy_strike",
		"description": "Special: Heavy Strike deals 75% extra damage."
	},
	"john_soul_hammer": {
		"name": "Soul Hammer", "character": "John", "rarity": "Epic",
		"attack": 15, "critical": 10.0, "defense": 5, "dodge": 0.0,
		"movement": 0, "range": 0, "ability": "life_steal",
		"description": "Special: Life Steal restores 35% of damage dealt as health."
	},
	"rose_basic_wand": {
		"name": "Apprentice Focus", "character": "Rose", "rarity": "Common",
		"attack": 0, "critical": 0.0, "defense": 0, "dodge": 0.0,
		"movement": 0, "range": 0, "ability": "energy_bolt",
		"element": "energy", "weapon_visual": "energy_focus",
		"description": "A simple crystal focus that channels concentrated energy."
	},
	"rose_crystal_wand": {
		"name": "Prism Staff", "character": "Rose", "rarity": "Common",
		"attack": 5, "critical": 2.0, "defense": 0, "dodge": 0.0,
		"movement": 0, "range": 0, "ability": "quick_cast",
		"element": "energy", "weapon_visual": "energy_staff",
		"description": "A crystal staff that fires focused energy."
	},
	"rose_grimoire": {
		"name": "Seismic Grimoire", "character": "Rose", "rarity": "Uncommon",
		"attack": 3, "critical": 10.0, "defense": 0, "dodge": 0.0,
		"movement": 0, "range": 0, "ability": "earth_spike",
		"element": "earth", "weapon_visual": "earth_grimoire",
		"description": "A heavy spellbook that calls stone from beneath the battlefield."
	},
	"rose_dark_tome": {
		"name": "Cinder Codex", "character": "Rose", "rarity": "Rare",
		"attack": 10, "critical": 5.0, "defense": 0, "dodge": 3.0,
		"movement": 0, "range": 1, "ability": "fire_burst",
		"element": "fire", "weapon_visual": "fire_codex",
		"description": "A rare codex that releases a burst of fire."
	},
	"rose_void_staff": {
		"name": "Inferno Staff", "character": "Rose", "rarity": "Epic",
		"attack": 18, "critical": 8.0, "defense": 0, "dodge": 0.0,
		"movement": 0, "range": 1, "ability": "fire_burst",
		"element": "fire", "weapon_visual": "inferno_staff",
		"description": "A staff infused with intense flame."
	},

	"john_starforged_maul": {
		"name": "Starforged Maul", "character": "John", "rarity": "Legendary",
		"attack": 25, "critical": 8.0, "defense": 4, "dodge": -2.0,
		"movement": -1, "range": 0, "ability": "heavy_strike",
		"description": "A massive weapon forged from a fallen star. Heavy Strike hits especially hard."
	},
	"rose_oracle_codex": {
		"name": "Astral Conduit", "character": "Rose", "rarity": "Legendary",
		"attack": 22, "critical": 12.0, "defense": 2, "dodge": 2.0,
		"movement": 0, "range": 2, "ability": "energy_bolt",
		"element": "energy", "weapon_visual": "astral_conduit",
		"description": "A legendary conduit that focuses raw astral energy."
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
	# Load the active save.
	# Set default values without loading a separate weapon save.
	reset_for_new_game()

func _add_starting_weapons() -> void:
	_add_weapon_to_inventory("john_basic_hammer")
	_add_weapon_to_inventory("rose_basic_wand")

# Remove duplicate weapons from the collection.
func _add_weapon_to_inventory(weapon_id: String) -> void:
	if weapon_data.has(weapon_id) and not inventory.has(weapon_id):
		inventory.append(weapon_id)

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

	var guaranteed_id := "john_greatsword" if character == "John" else "rose_dark_tome"
	if not weapon_data.has(guaranteed_id):
		return {"success": false, "message": "The tutorial weapon is missing."}

	gacha_free_roll_available = false
	var result: Dictionary = weapon_data[guaranteed_id].duplicate(true)
	result["id"] = guaranteed_id
	result["success"] = true
	result["duplicate"] = inventory.has(guaranteed_id)
	_add_weapon_to_inventory(guaranteed_id)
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

	# Use the next lower rarity if this rarity has no weapons.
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
	var was_duplicate := inventory.has(result_id)
	_add_weapon_to_inventory(result_id)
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
		"ability": str(weapon.get("ability", "none")),
		"element": str(weapon.get("element", "none")),
		"weapon_visual": str(weapon.get("weapon_visual", ""))
	}

func get_inventory_for(character: String) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var seen_ids: Dictionary = {}

	for weapon_id in inventory:
		if seen_ids.has(weapon_id):
			continue
		seen_ids[weapon_id] = true

		if not weapon_data.has(weapon_id):
			continue

		var data: Dictionary = weapon_data[weapon_id]
		if str(data["character"]) == character:
			var item: Dictionary = data.duplicate(true)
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

	var saved_inventory: Variant = data.get("inventory", [])
	if saved_inventory is Array:
		for weapon_id in saved_inventory:
			var id := str(weapon_id)
			if weapon_data.has(id) and not inventory.has(id):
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

func add_all_weapons() -> void:
	for weapon_id in weapon_data.keys():
		if not inventory.has(str(weapon_id)):
			inventory.append(str(weapon_id))
	_save_data()

func reset_inventory() -> void:
	inventory.clear()
	equipped = {
		"John": "john_basic_hammer",
		"Rose": "rose_basic_wand"
	}
	_add_starting_weapons()
	_save_data()

func save_tutorial_progress() -> void:
	_save_data()

func _save_data() -> void:
	# Save weapon data with the active game.
	if is_instance_valid(SaveManager):
		SaveManager.save_weapon_data(get_save_data())
