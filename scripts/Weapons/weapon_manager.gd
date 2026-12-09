extends Node

# Add this script as an Autoload called WeaponManager.

var weapon_data: Dictionary = {
    "john_basic_hammer": {
        "impact_vfx": "Impact",
        "name": "Basic Hammer", "character": "John", "rarity": "Common",
        "attack": 0, "critical": 0.0, "defense": 0, "dodge": 0.0,
        "movement": 0, "range": 0, "ability": "none",
        "description": "A reliable starting hammer."
    },
    "john_sword": {
        "impact_vfx": "Impact",
        "name": "Reinforced Hammer", "character": "John", "rarity": "Common",
        "attack": 8, "critical": 0.0, "defense": 0, "dodge": 0.0,
        "movement": 0, "range": 0, "ability": "none",
        "description": "A reinforced hammer that deals increased damage."
    },
    "john_dual_daggers": {
        "impact_vfx": "BloodImpact",
        "name": "Swift Hammer", "character": "John", "rarity": "Uncommon",
        "attack": 3, "critical": 8.0, "defense": 0, "dodge": 3.0,
        "movement": 0, "range": 0, "ability": "none",
        "description": "A lighter hammer designed for quick, critical strikes."
    },
    "john_greatsword": {
        "impact_vfx": "BigHit",
        "name": "War Hammer", "character": "John", "rarity": "Rare",
        "attack": 20, "critical": 0.0, "defense": 2, "dodge": -2.0,
        "movement": -1, "range": 0, "ability": "heavy_strike",
        "description": "A heavy war hammer. Special: Heavy Strike deals 75% extra damage."
    },
    "john_soul_hammer": {
        "impact_vfx": "BloodImpact",
        "name": "Soul Hammer", "character": "John", "rarity": "Epic",
        "attack": 15, "critical": 10.0, "defense": 5, "dodge": 0.0,
        "movement": 0, "range": 0, "ability": "life_steal",
        "description": "Special: Life Steal restores 35% of damage dealt as health."
    },
    "rose_basic_wand": {
        "impact_vfx": "Constellation",
        "name": "Apprentice Focus", "character": "Rose", "rarity": "Common",
        "attack": 0, "critical": 0.0, "defense": 0, "dodge": 0.0,
        "movement": 0, "range": 0, "ability": "energy_bolt",
        "element": "energy", "weapon_visual": "energy_focus",
        "description": "A simple crystal focus that channels concentrated energy."
    },
    "rose_crystal_wand": {
        "impact_vfx": "Constellation",
        "name": "Prism Staff", "character": "Rose", "rarity": "Common",
        "attack": 5, "critical": 2.0, "defense": 0, "dodge": 0.0,
        "movement": 0, "range": 0, "ability": "quick_cast",
        "element": "energy", "weapon_visual": "energy_staff",
        "description": "A crystal staff that fires focused energy."
    },
    "rose_grimoire": {
        "impact_vfx": "Magma",
        "name": "Seismic Grimoire", "character": "Rose", "rarity": "Uncommon",
        "attack": 3, "critical": 10.0, "defense": 0, "dodge": 0.0,
        "movement": 0, "range": 0, "ability": "earth_spike",
        "element": "earth", "weapon_visual": "earth_grimoire",
        "description": "A heavy spellbook that calls stone from beneath the battlefield."
    },
    "rose_dark_tome": {
        "impact_vfx": "EldenRing",
        "name": "Cinder Codex", "character": "Rose", "rarity": "Rare",
        "attack": 10, "critical": 5.0, "defense": 0, "dodge": 3.0,
        "movement": 0, "range": 1, "ability": "fire_burst",
        "element": "fire", "weapon_visual": "fire_codex",
        "description": "A rare codex that releases a burst of fire."
    },
    "rose_void_staff": {
        "impact_vfx": "Explosion2",
        "name": "Inferno Staff", "character": "Rose", "rarity": "Epic",
        "attack": 18, "critical": 8.0, "defense": 0, "dodge": 0.0,
        "movement": 0, "range": 1, "ability": "fire_burst",
        "element": "fire", "weapon_visual": "inferno_staff",
        "description": "A staff infused with intense flame."
    },

    "john_starforged_maul": {
        "impact_vfx": "BigHit",
        "name": "Starforged Maul", "character": "John", "rarity": "Legendary",
        "attack": 25, "critical": 8.0, "defense": 4, "dodge": -2.0,
        "movement": -1, "range": 0, "ability": "heavy_strike",
        "description": "A massive weapon forged from a fallen star. Heavy Strike hits especially hard."
    },
    "rose_oracle_codex": {
        "impact_vfx": "TheVortex",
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

const BLUEPRINT_ROLL_COST := 30
const CURRENCY_SYSTEM_VERSION := 2

const CRAFTING_COSTS := {
    "Common": 20,
    "Uncommon": 35,
    "Rare": 60,
    "Epic": 100,
    "Legendary": 150
}

# Enemy rewards. These can be balanced later without changing the systems.
const BUILD_GRIST_PER_ENEMY := 10
const BLUEPRINT_GRIST_PER_ENEMY := 8
const CRAFTING_GRIST_PER_ENEMY := 12

# Enemies in boss stages give larger rewards.
const BOSS_BUILD_GRIST_PER_ENEMY := 10
const BOSS_BLUEPRINT_GRIST_PER_ENEMY := 16
const BOSS_CRAFTING_GRIST_PER_ENEMY := 24

var build_grist: int = 0
var blueprint_grist: int = 0
var crafting_grist: int = 0

# Compatibility with older scripts and older saves that still use "grist".
var grist: int:
    get:
        return build_grist
    set(value):
        build_grist = maxi(0, value)

var gacha_free_roll_available: bool = true
var gacha_tutorial_completed: bool = false
var inventory: Array[String] = []
var blueprints: Array[String] = []
var equipped: Dictionary = {
    "John": "john_basic_hammer",
    "Rose": "rose_basic_wand"
}

func _ready() -> void:
    SaveManager.load_weapon_data()

func _add_starting_weapons() -> void:
    _add_weapon_to_inventory("john_basic_hammer")
    _add_weapon_to_inventory("rose_basic_wand")

func _add_weapon_to_inventory(weapon_id: String) -> void:
    if weapon_data.has(weapon_id) and not inventory.has(weapon_id):
        inventory.append(weapon_id)

func _add_blueprint(weapon_id: String) -> void:
    if weapon_data.has(weapon_id) and not blueprints.has(weapon_id):
        blueprints.append(weapon_id)

func add_build_grist(amount: int) -> void:
    if amount <= 0:
        return
    build_grist += amount
    _save_data()

func spend_build_grist(amount: int) -> bool:
    if amount <= 0 or build_grist < amount:
        return false
    build_grist -= amount
    _save_data()
    return true

func add_blueprint_grist(amount: int) -> void:
    if amount <= 0:
        return
    blueprint_grist += amount
    _save_data()

func spend_blueprint_grist(amount: int) -> bool:
    if amount <= 0 or blueprint_grist < amount:
        return false
    blueprint_grist -= amount
    _save_data()
    return true

func add_crafting_grist(amount: int) -> void:
    if amount <= 0:
        return
    crafting_grist += amount
    _save_data()

func spend_crafting_grist(amount: int) -> bool:
    if amount <= 0 or crafting_grist < amount:
        return false
    crafting_grist -= amount
    _save_data()
    return true

# Old method names now refer only to Build Grist.
func add_grist(amount: int) -> void:
    add_build_grist(amount)

func spend_grist(amount: int) -> bool:
    return spend_build_grist(amount)

func get_crafting_cost(weapon_id: String) -> int:
    if not weapon_data.has(weapon_id):
        return -1
    var rarity := str(weapon_data[weapon_id].get("rarity", "Common"))
    return int(CRAFTING_COSTS.get(rarity, CRAFTING_COSTS["Common"]))

func has_blueprint(weapon_id: String) -> bool:
    return blueprints.has(weapon_id)

func is_weapon_crafted(weapon_id: String) -> bool:
    return inventory.has(weapon_id)

func get_blueprints_for(character: String) -> Array[Dictionary]:
    var result: Array[Dictionary] = []
    for weapon_id in blueprints:
        if not weapon_data.has(weapon_id):
            continue
        var data: Dictionary = weapon_data[weapon_id]
        if str(data.get("character", "")) != character:
            continue
        var item := data.duplicate(true)
        item["id"] = weapon_id
        item["crafted"] = inventory.has(weapon_id)
        item["crafting_cost"] = get_crafting_cost(weapon_id)
        result.append(item)
    return result

func craft_weapon(weapon_id: String) -> Dictionary:
    if not weapon_data.has(weapon_id):
        return {"success": false, "message": "That weapon does not exist."}
    if not blueprints.has(weapon_id):
        return {"success": false, "message": "You do not own this weapon blueprint."}
    if inventory.has(weapon_id):
        return {"success": false, "message": "This weapon has already been crafted."}

    var cost := get_crafting_cost(weapon_id)
    if not spend_crafting_grist(cost):
        return {
            "success": false,
            "message": "Not enough Crafting Grist. This weapon costs %d." % cost
        }

    _add_weapon_to_inventory(weapon_id)
    _save_data()
    var result: Dictionary = weapon_data[weapon_id].duplicate(true)
    result["id"] = weapon_id
    result["success"] = true
    result["message"] = "%s crafted successfully." % str(result.get("name", "Weapon"))
    return result

func roll_tutorial_weapon(character: String) -> Dictionary:
    if character != "John" and character != "Rose":
        return {"success": false, "message": "Choose John or Rose first."}
    if not gacha_free_roll_available:
        return {"success": false, "message": "The free first summon has already been claimed."}

    var weapon_id := "john_greatsword" if character == "John" else "rose_dark_tome"
    if not weapon_data.has(weapon_id):
        return {"success": false, "message": "The tutorial weapon is missing."}

    gacha_free_roll_available = false
    _add_blueprint(weapon_id)
    _save_data()

    # The first summon unlocks a blueprint only. The player must craft it.
    var result: Dictionary = weapon_data[weapon_id].duplicate(true)
    result["id"] = weapon_id
    result["success"] = true
    result["duplicate"] = false
    result["blueprint_unlocked"] = true
    result["crafted"] = false
    return result

func roll_weapon(character: String) -> Dictionary:
    if character != "John" and character != "Rose":
        return {"success": false, "message": "Choose John or Rose first."}
    if not spend_blueprint_grist(BLUEPRINT_ROLL_COST):
        return {
            "success": false,
            "message": "Not enough Blueprint Grist. A roll costs %d." % BLUEPRINT_ROLL_COST
        }

    var rarity := _roll_rarity()
    var possible_weapons: Array[String] = []
    for weapon_key in weapon_data.keys():
        var data: Dictionary = weapon_data[weapon_key]
        if str(data.get("character", "")) == character and str(data.get("rarity", "")) == rarity:
            possible_weapons.append(str(weapon_key))

    # If the rolled rarity has no weapon for this character, use the closest available lower rarity.
    if possible_weapons.is_empty():
        var fallback_rarities := ["Epic", "Rare", "Uncommon", "Common"]
        for fallback in fallback_rarities:
            for weapon_key in weapon_data.keys():
                var data: Dictionary = weapon_data[weapon_key]
                if str(data.get("character", "")) == character and str(data.get("rarity", "")) == fallback:
                    possible_weapons.append(str(weapon_key))
            if not possible_weapons.is_empty():
                break

    if possible_weapons.is_empty():
        add_blueprint_grist(BLUEPRINT_ROLL_COST)
        return {"success": false, "message": "No weapon blueprints are configured for this character."}

    var result_id: String = possible_weapons.pick_random()
    var was_duplicate := blueprints.has(result_id)
    _add_blueprint(result_id)
    _save_data()

    var result: Dictionary = weapon_data[result_id].duplicate(true)
    result["id"] = result_id
    result["success"] = true
    result["duplicate"] = was_duplicate
    result["blueprint_unlocked"] = not was_duplicate
    result["crafted"] = inventory.has(result_id)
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
    if not weapon_data.has(weapon_id) or not inventory.has(weapon_id):
        return false
    if str(weapon_data[weapon_id].get("character", "")) != character:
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
        "weapon_visual": str(weapon.get("weapon_visual", "")),
        "impact_vfx": str(weapon.get("impact_vfx", "Impact"))
    }

func get_inventory_for(character: String) -> Array[Dictionary]:
    var result: Array[Dictionary] = []
    for weapon_id in inventory:
        if not weapon_data.has(weapon_id):
            continue
        var data: Dictionary = weapon_data[weapon_id]
        if str(data.get("character", "")) == character:
            var item: Dictionary = data.duplicate(true)
            item["id"] = weapon_id
            result.append(item)
    return result

func get_weapon_name(weapon_id: String) -> String:
    if weapon_data.has(weapon_id):
        return str(weapon_data[weapon_id].get("name", "Weapon"))
    return "No Weapon"

func get_save_data() -> Dictionary:
    return {
        "currency_system_version": CURRENCY_SYSTEM_VERSION,
        "build_grist": build_grist,
        "blueprint_grist": blueprint_grist,
        "crafting_grist": crafting_grist,
        "grist": build_grist,
        "inventory": inventory.duplicate(),
        "blueprints": blueprints.duplicate(),
        "equipped": equipped.duplicate(true),
        "gacha_free_roll_available": gacha_free_roll_available,
        "gacha_tutorial_completed": gacha_tutorial_completed
    }

func load_save_data(data: Dictionary) -> void:
    var saved_version := int(data.get("currency_system_version", 0))
    build_grist = maxi(0, int(data.get("build_grist", data.get("grist", 0))))
    blueprint_grist = maxi(0, int(data.get("blueprint_grist", 0)))
    crafting_grist = maxi(0, int(data.get("crafting_grist", 0)))
    gacha_free_roll_available = bool(data.get("gacha_free_roll_available", true))
    gacha_tutorial_completed = bool(data.get("gacha_tutorial_completed", false))

    inventory.clear()
    blueprints.clear()

    var saved_inventory: Variant = data.get("inventory", [])
    if saved_inventory is Array:
        for saved_id in saved_inventory:
            var weapon_id := str(saved_id)
            if not weapon_data.has(weapon_id):
                continue
            if saved_version < CURRENCY_SYSTEM_VERSION and weapon_id not in ["john_basic_hammer", "rose_basic_wand"]:
                # Old Gacha rolls went straight into inventory. Convert those rolls
                # into blueprints so they must be crafted under the new system.
                _add_blueprint(weapon_id)
            else:
                _add_weapon_to_inventory(weapon_id)

    var saved_blueprints: Variant = data.get("blueprints", [])
    if saved_blueprints is Array:
        for saved_id in saved_blueprints:
            _add_blueprint(str(saved_id))

    equipped = {
        "John": "john_basic_hammer",
        "Rose": "rose_basic_wand"
    }
    var saved_equipped: Variant = data.get("equipped", {})
    if saved_equipped is Dictionary:
        for character in ["John", "Rose"]:
            var weapon_id := str(saved_equipped.get(character, equipped[character]))
            if weapon_data.has(weapon_id):
                if str(weapon_data[weapon_id].get("character", "")) == character and inventory.has(weapon_id):
                    equipped[character] = weapon_id

    _add_starting_weapons()
    _add_blueprint("john_basic_hammer")
    _add_blueprint("rose_basic_wand")
    # Persist the migration once so old inventory entries are not converted again.
    if saved_version < CURRENCY_SYSTEM_VERSION:
        _save_data()

func reset_for_new_game() -> void:
    build_grist = 0
    blueprint_grist = 0
    crafting_grist = 0
    gacha_free_roll_available = true
    gacha_tutorial_completed = false
    inventory.clear()
    blueprints.clear()
    equipped = {
        "John": "john_basic_hammer",
        "Rose": "rose_basic_wand"
    }
    _add_starting_weapons()
    _add_blueprint("john_basic_hammer")
    _add_blueprint("rose_basic_wand")
    _save_data()

func add_all_weapons() -> void:
    for weapon_key in weapon_data.keys():
        var weapon_id := str(weapon_key)
        _add_blueprint(weapon_id)
        _add_weapon_to_inventory(weapon_id)
    _save_data()

func add_all_blueprints() -> void:
    for weapon_key in weapon_data.keys():
        _add_blueprint(str(weapon_key))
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
    if is_instance_valid(SaveManager):
        SaveManager.save_weapon_data(get_save_data())
