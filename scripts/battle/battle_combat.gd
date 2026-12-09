extends Node

const NORMAL_ENEMY_XP := 25
const BOSS_ENEMY_XP := 100
const STAGE_CLEAR_XP := 50

var battle: Node
var turn_busy := false

func setup(battle_scene: Node) -> void:
    battle = battle_scene
    turn_busy = false

func _get_board() -> Node:
    if not is_inside_tree():
        return null
    return get_tree().get_first_node_in_group("battle_board")

func attack(target_index: int = -1, use_special: bool = false) -> void:
    if not _valid_battle():
        return

    if turn_busy or bool(battle.get("battle_over")) or bool(battle.get("player_attacked")):
        return

    var enemy_index := target_index
    if enemy_index < 0:
        enemy_index = int(battle.call("_get_adjacent_enemy_index"))

    var enemies: Array = battle.get("enemies")
    if enemy_index < 0 or enemy_index >= enemies.size():
        _set_message("Choose an enemy to attack.")
        return

    var selected_enemy: Dictionary = enemies[enemy_index]
    var selected_unit := selected_enemy["unit"] as EnemyBase
    if selected_unit == null or not selected_unit.is_alive():
        _set_message("That enemy cannot be targeted.")
        return

    var distance := manhattan_distance(
        battle.get("player_tile"),
        selected_enemy["tile"]
    )
    if distance > int(battle.get("player_attack_range")):
        _set_message("That enemy is outside attack range.")
        return

    turn_busy = true
    battle.set("player_attacked", true)
    _update_battle()

    var board := _get_board()
    var player_tile: Vector2i = battle.get("player_tile")
    var enemy_tile: Vector2i = selected_enemy["tile"]

    if is_instance_valid(board):
        board.call("face_unit_toward_tile", "player", enemy_tile)
        board.call("face_unit_toward_tile", selected_unit, player_tile)
        await board.play_attack_sequence("player", selected_unit, player_tile, enemy_tile, true, use_special)

    if not is_instance_valid(self) or not is_instance_valid(battle):
        return

    var ability := str(battle.get("player_weapon_ability"))
    var damage := int(battle.get("player_attack"))
    var critical_chance := float(battle.get("player_critical_chance"))

    if use_special and ability == "heavy_strike":
        damage = int(round(damage * 1.75))

    var critical_hit := randf() * 100.0 < critical_chance
    if critical_hit:
        damage *= 2

    selected_unit.take_damage(damage)
    _show_hit_feedback(selected_enemy["tile"], damage, critical_hit, false)

    if use_special and ability == "heavy_strike":
        _show_weapon_effect("show_heavy_strike_effect", selected_enemy["tile"])

    if use_special and ability == "double_strike":
        _show_weapon_effect("show_double_strike_effect", selected_enemy["tile"])

    var total_damage := damage

    if use_special and ability == "double_strike" and selected_unit.is_alive():
        var second_damage := maxi(1, int(round(damage * 0.7)))
        selected_unit.take_damage(second_damage)
        _show_hit_feedback(selected_enemy["tile"], second_damage, false, false)
        total_damage += second_damage

    if use_special and ability == "life_steal":
        var old_health := int(battle.get("player_health"))
        var heal_amount := maxi(1, int(round(float(total_damage) * 0.35)))
        var new_health := mini(
            int(battle.get("player_max_health")),
            old_health + heal_amount
        )
        var actual_heal := new_health - old_health
        battle.set("player_health", new_health)
        _show_life_steal_feedback(selected_enemy["tile"], battle.get("player_tile"), actual_heal)

    if use_special:
        battle.set("special_used", true)
        battle.call("_tutorial_action_completed", "special")
    else:
        battle.call("_tutorial_action_completed", "attack")

    if not selected_unit.is_alive():
        var build_reward := WeaponManager.BUILD_GRIST_PER_ENEMY
        var blueprint_reward := WeaponManager.BLUEPRINT_GRIST_PER_ENEMY
        var crafting_reward := WeaponManager.CRAFTING_GRIST_PER_ENEMY

        if bool(battle.get("is_boss_stage")):
            build_reward = WeaponManager.BOSS_BUILD_GRIST_PER_ENEMY
            blueprint_reward = WeaponManager.BOSS_BLUEPRINT_GRIST_PER_ENEMY
            crafting_reward = WeaponManager.BOSS_CRAFTING_GRIST_PER_ENEMY

        _set_message("You defeated %s! +%d Build, +%d Blueprint, +%d Crafting Grist." % [
            selected_unit.display_name,
            build_reward,
            blueprint_reward,
            crafting_reward
        ])
        WeaponManager.add_build_grist(build_reward)
        WeaponManager.add_blueprint_grist(blueprint_reward)
        WeaponManager.add_crafting_grist(crafting_reward)

        var xp_reward := BOSS_ENEMY_XP if bool(battle.get("is_boss_stage")) else NORMAL_ENEMY_XP
        battle.call("_award_character_xp", xp_reward)
    else:
        var prefix := "CRITICAL! " if critical_hit else "You dealt "
        if use_special:
            prefix = "%s! " % str(battle.call("get_weapon_ability_name")).to_upper()
        _set_message("%s%d damage to %s." % [
            prefix,
            total_damage,
            selected_unit.display_name
        ])

    battle.set("enemies", enemies)

    if is_instance_valid(board):
        await board.play_unit_animation(selected_unit, "hurt")

    if not is_instance_valid(self) or not is_instance_valid(battle):
        return

    if int(battle.call("_count_living_enemies")) == 0:
        complete_stage()

    # Release the action lock before refreshing controls.
    turn_busy = false
    _update_battle()

func enemy_turn() -> void:
    if not _valid_battle():
        return

    if turn_busy or bool(battle.get("battle_over")) or not bool(battle.get("is_player_turn")):
        return

    turn_busy = true
    battle.set("is_player_turn", false)
    battle.set("active_enemy_index", -1)
    battle.call("_update_interface")
    battle.queue_redraw()

    var board := _get_board()
    var enemies: Array = battle.get("enemies")
    var messages: Array[String] = []

    for i in range(enemies.size()):
        if not is_instance_valid(self) or not is_instance_valid(battle):
            return

        if bool(battle.get("battle_over")):
            break

        var enemy_data: Dictionary = enemies[i]
        var unit := enemy_data["unit"] as EnemyBase
        if unit == null or not unit.is_alive():
            continue

        # Highlight the enemy taking its turn.
        battle.set("active_enemy_index", i)
        _set_message("%s's turn." % unit.display_name)
        battle.call("_update_interface")
        battle.queue_redraw()
        await battle.get_tree().create_timer(0.65).timeout

        # Check the enemy again after the wait.
        enemies = battle.get("enemies")
        if i >= enemies.size():
            continue
        enemy_data = enemies[i]
        unit = enemy_data["unit"] as EnemyBase
        if unit == null or not unit.is_alive():
            continue

        var player_tile: Vector2i = battle.get("player_tile")
        var player_health := int(battle.get("player_health"))
        var player_defense := int(battle.get("player_defense"))
        var dodge_chance := float(battle.get("player_dodge_chance"))
        var enemy_tile: Vector2i = enemy_data["tile"]
        var distance := manhattan_distance(player_tile, enemy_tile)

        if distance > unit.attack_range:
            var next_tile := move_enemy_toward_player(
                enemy_tile,
                unit.move_range,
                i
            )

            if next_tile != enemy_tile:
                enemy_tile = next_tile
                enemy_data["tile"] = enemy_tile
                enemies[i] = enemy_data
                battle.set("enemies", enemies)
                battle.queue_redraw()

                if is_instance_valid(board):
                    await board.move_unit_to_tile(unit, enemy_tile)
                else:
                    await battle.get_tree().create_timer(0.35).timeout

                if not is_instance_valid(self) or not is_instance_valid(battle):
                    return

            distance = manhattan_distance(player_tile, enemy_tile)

        if distance <= unit.attack_range:
            if is_instance_valid(board):
                board.call("face_unit_toward_tile", unit, player_tile)
                board.call("face_unit_toward_tile", "player", enemy_tile)
                await board.play_attack_sequence(unit, "player", enemy_tile, player_tile)

            if not is_instance_valid(self) or not is_instance_valid(battle):
                return

            if randf() * 100.0 < dodge_chance:
                _show_dodge_feedback(player_tile)
                messages.append("You dodged %s's attack!" % unit.display_name)
            else:
                var incoming_damage := maxi(1, unit.attack_damage - player_defense)
                player_health = maxi(0, player_health - incoming_damage)
                battle.set("player_health", player_health)
                _show_hit_feedback(player_tile, incoming_damage, false, true)
                messages.append("%s attacked for %d damage." % [unit.display_name, incoming_damage])
                battle.queue_redraw()

                if is_instance_valid(board):
                    await board.play_unit_animation("player", "hurt")

                if not is_instance_valid(self) or not is_instance_valid(battle):
                    return

            _set_message(messages[-1])
            battle.call("_update_interface")
            await battle.get_tree().create_timer(0.45).timeout

        if player_health <= 0:
            battle.set("battle_over", true)
            break

    # Return control to the player.
    battle.set("active_enemy_index", -1)
    var updated_enemies: Array = battle.get("enemies")
    battle.set("enemies", updated_enemies)

    if int(battle.get("player_health")) <= 0:
        battle.set("battle_over", true)
        _set_message("Defeat! You were overwhelmed.")

        # Generate a new map next time.
        StageData.regenerate_stage_map(int(battle.get("stage_index")))
    elif int(battle.call("_count_living_enemies")) == 0:
        complete_stage()
    else:
        battle.set("is_player_turn", true)
        battle.set("player_moved", false)
        battle.set("player_attacked", false)
        battle.set("move_mode", false)
        battle.set("attack_mode", false)
        battle.set("using_weapon_ability", false)
        battle.set("selected_enemy_index", -1)
        _set_message("The enemies advance. Your turn." if messages.is_empty() else " ".join(messages))
        battle.call("_tutorial_action_completed", "end_turn")

    turn_busy = false
    _update_battle()

    # Clear the saved battle after a defeat.
    if int(battle.get("player_health")) <= 0:
        var save_component: Node = battle.get("battle_save")
        if is_instance_valid(save_component):
            save_component.call("delete_saved_battle")

func move_enemy_toward_player(start: Vector2i, move_range: int, enemy_index: int) -> Vector2i:
    var current := start
    for _step in range(move_range):
        var path: Array = battle.call("_find_enemy_path", current, battle.get("player_tile"), enemy_index)
        if path.size() < 2:
            break
        current = path[1]
        if manhattan_distance(current, battle.get("player_tile")) <= 1:
            break
    return current

func complete_stage() -> void:
    if bool(battle.get("stage_completed")):
        return
    battle.set("stage_completed", true)
    battle.set("battle_over", true)
    battle.call("_tutorial_action_completed", "battle_won")
    _set_message("Victory! You defeated every enemy.")
    StageData.unlock_next_stage(int(battle.get("stage_index")))
    battle.call("_award_character_xp", STAGE_CLEAR_XP)
    var message: Label = battle.get("message_label")
    if is_instance_valid(message):
        message.text += " +%d stage-clear XP." % STAGE_CLEAR_XP

func manhattan_distance(a: Vector2i, b: Vector2i) -> int:
    return absi(a.x - b.x) + absi(a.y - b.y)

func _show_hit_feedback(tile: Vector2i, damage: int, critical: bool, target_is_player: bool) -> void:
    if not is_instance_valid(battle):
        return

    var board: Node = battle.get("board")
    if not is_instance_valid(board):
        return

    board.call("show_damage_number", tile, damage, critical, target_is_player)

    # Rose already spawns a full weapon VFX on hit, so skip the yellow circle flash for her attacks.
    var is_rose_attack := not target_is_player and str(battle.get("selected_character")).strip_edges().to_lower() == "rose"
    if not is_rose_attack:
        board.call(
            "show_hit_flash",
            tile,
            Color("#ff6878") if target_is_player else Color("#fff0a6")
        )

func _show_weapon_effect(effect_name: String, tile: Vector2i) -> void:
    if not is_instance_valid(battle):
        return

    var board: Node = battle.get("board")
    if is_instance_valid(board) and board.has_method(effect_name):
        board.call(effect_name, tile)

func _show_life_steal_feedback(from_tile: Vector2i, to_tile: Vector2i, heal_amount: int) -> void:
    if not is_instance_valid(battle):
        return

    var board: Node = battle.get("board")
    if is_instance_valid(board) and board.has_method("show_life_steal_effect"):
        board.call("show_life_steal_effect", from_tile, to_tile, heal_amount)

func _show_dodge_feedback(tile: Vector2i) -> void:
    if not is_instance_valid(battle):
        return

    var board: Node = battle.get("board")
    if is_instance_valid(board):
        board.call("show_dodge_text", tile)

func _update_battle() -> void:
    battle.call("_update_interface")
    battle.call("save_current_battle")
    battle.queue_redraw()

func _set_message(message: String) -> void:
    var label: Label = battle.get("message_label")
    if is_instance_valid(label):
        label.text = message

func _valid_battle() -> bool:
    if not is_instance_valid(battle):
        push_error("BattleCombat has not been connected to the battle scene.")
        return false
    return true
