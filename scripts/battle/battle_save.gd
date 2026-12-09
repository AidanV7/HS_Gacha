
extends Node

# The active battle scene.
var battle: Node

# Connect the battle scene.
func setup(battle_scene: Node) -> void:
    battle = battle_scene

# Save the current battle.
func save_current_battle() -> bool:
    if not is_instance_valid(battle):
        push_error("BattleSave is not connected to battle_scene.")
        return false

    var saved_data: Dictionary = {
        "stage_name": battle.get("stage_name"),
        "level_name": battle.get("level_name"),
        "terrain": battle.get("terrain"),
        "enemy_name": battle.get("enemy_name"),
        "difficulty": battle.get("difficulty"),
        "stage_index": battle.get("stage_index"),
        "stage_completed": battle.get("stage_completed"),
        "map_seed": battle.get("map_seed"),
        "map_columns": battle.get("map_columns"),
        "map_rows": battle.get("map_rows"),
        "enemy_count": battle.get("enemy_count"),
        "obstacle_density": battle.get("obstacle_density"),
        "is_boss_stage": battle.get("is_boss_stage"),
        "player_health": battle.get("player_health"),
        "player_max_health": battle.get("player_max_health"),
        "player_attack": battle.get("player_attack"),
        "player_tile": battle.get("player_tile"),
        "selected_character": battle.get("selected_character"),
        "player_dodge_chance": battle.get("player_dodge_chance"),
        "player_critical_chance": battle.get("player_critical_chance"),
        "player_defense": battle.get("player_defense"),
        "player_move_range": battle.get("player_move_range"),
        "player_attack_range": battle.get("player_attack_range"),
        "player_moved": battle.get("player_moved"),
        "player_attacked": battle.get("player_attacked"),
        "special_used": battle.get("special_used"),
        "is_player_turn": battle.get("is_player_turn"),
        "active_enemy_index": battle.get("active_enemy_index"),
        "battle_over": battle.get("battle_over"),
        "obstacles": battle.get("obstacles"),
        "enemies": _get_enemy_data()
    }

    # Send the data to SaveManager.
    var success: bool = SaveManager.save_battle(saved_data)

    if success:
        print("Battle saved successfully.")

    return success

# Get the enemy data.
func _get_enemy_data() -> Array[Dictionary]:
    var enemy_data: Array[Dictionary] = []
    var battle_enemies = battle.get("enemies")

    if not battle_enemies is Array:
        return enemy_data

    for enemy in battle_enemies:
        if not enemy.has("unit"):
            continue

        var unit = enemy["unit"]

        if not is_instance_valid(unit):
            continue

        var script_path := ""

        if unit.get_script() != null:
            script_path = unit.get_script().resource_path

        enemy_data.append({
            "script_path": script_path,
            "health": unit.get("health"),
            "max_health": unit.get("max_health"),
            "attack_damage": unit.get("attack_damage"),
            "tile": enemy.get("tile", Vector2i.ZERO)
        })

    return enemy_data

# Load the saved battle.
func load_saved_battle() -> Dictionary:
    return SaveManager.get_battle_data()

# Restore the battle.
func restore_saved_battle(data: Dictionary) -> void:
    if not is_instance_valid(battle):
        push_error("BattleSave is not connected to battle_scene.")
        return

    if data.is_empty():
        data = load_saved_battle()

    if data.is_empty():
        push_warning("No saved battle found.")
        return

    # Restore the saved values.
    for key in data:
        if key == "enemies" or key == "obstacles":
            continue
        if battle.get(key) != null:
            battle.set(key, data[key])

    # Restore obstacles.
    var saved_obstacles: Variant = data.get("obstacles", [])
    if saved_obstacles is Array:
        battle.set("obstacles", saved_obstacles.duplicate(true))

    # Restore enemy positions and health.
    var saved_enemies: Variant = data.get("enemies", [])
    var live_enemies: Array = battle.get("enemies")
    if saved_enemies is Array and live_enemies is Array:
        for i in range(mini(saved_enemies.size(), live_enemies.size())):
            var saved_enemy: Dictionary = saved_enemies[i]
            var live_enemy: Dictionary = live_enemies[i]
            var unit = live_enemy.get("unit")
            if not is_instance_valid(unit):
                continue
            unit.set("health", int(saved_enemy.get("health", unit.get("health"))))
            unit.set("max_health", int(saved_enemy.get("max_health", unit.get("max_health"))))
            unit.set("attack_damage", int(saved_enemy.get("attack_damage", unit.get("attack_damage"))))
            live_enemy["tile"] = saved_enemy.get("tile", live_enemy.get("tile"))
            live_enemies[i] = live_enemy

    battle.set("enemies", live_enemies)
    if battle.has_method("update_interface"):
        battle.update_interface()
    if battle.has_method("queue_redraw"):
        battle.queue_redraw()

    print("Battle data restored.")

# Delete the saved battle.
func delete_saved_battle() -> void:
    SaveManager.clear_battle_save()
