extends Node

const NORMAL_ENEMY_XP := 25
const BOSS_ENEMY_XP := 100
const STAGE_CLEAR_XP := 50
const GRIST_PER_ENEMY := 10

var battle: Node


func setup(battle_scene: Node) -> void:
	battle = battle_scene


func attack(target_index: int = -1) -> void:
	if not _valid_battle():
		return
	if bool(battle.get("battle_over")) or bool(battle.get("player_attacked")):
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

	var enemy_data: Dictionary = enemies[enemy_index]
	var unit := enemy_data["unit"] as EnemyBase
	if unit == null or not unit.is_alive():
		return

	var ability := str(battle.get("player_weapon_ability"))
	var damage := int(battle.get("player_attack"))
	var critical_chance := float(battle.get("player_critical_chance"))

	if ability == "heavy_strike":
		damage = int(round(damage * 1.5))

	var critical_hit := randf() * 100.0 < critical_chance
	if critical_hit:
		damage *= 2

	unit.take_damage(damage)
	var total_damage := damage

	if ability == "double_strike" and unit.is_alive():
		var second_damage := maxi(1, int(round(damage * 0.5)))
		unit.take_damage(second_damage)
		total_damage += second_damage

	if ability == "life_steal":
		var heal_amount := maxi(1, int(round(float(total_damage) * 0.2)))
		battle.set("player_health", mini(
			int(battle.get("player_max_health")),
			int(battle.get("player_health")) + heal_amount
		))

	battle.set("player_attacked", true)

	if not unit.is_alive():
		_set_message("You defeated %s! +%d Grist." % [
			unit.display_name,
			GRIST_PER_ENEMY
		])
		WeaponManager.add_grist(GRIST_PER_ENEMY)

		var xp_reward := BOSS_ENEMY_XP if bool(battle.get("is_boss_stage")) else NORMAL_ENEMY_XP
		battle.call("_award_character_xp", xp_reward)
	else:
		_set_message("%s%d damage to %s." % [
			"CRITICAL! " if critical_hit else "You dealt ",
			total_damage,
			unit.display_name
		])

	battle.set("enemies", enemies)
	if int(battle.call("_count_living_enemies")) == 0:
		complete_stage()
	_update_battle()


func enemy_turn() -> void:
	if not _valid_battle():
		return
	if bool(battle.get("battle_over")):
		return

	var enemies: Array = battle.get("enemies")
	var messages: Array[String] = []
	var player_tile: Vector2i = battle.get("player_tile")
	var player_health := int(battle.get("player_health"))
	var player_defense := int(battle.get("player_defense"))
	var dodge_chance := float(battle.get("player_dodge_chance"))

	for i in range(enemies.size()):
		var enemy_data: Dictionary = enemies[i]
		var unit := enemy_data["unit"] as EnemyBase
		if unit == null or not unit.is_alive():
			continue

		var enemy_tile: Vector2i = enemy_data["tile"]
		var distance := manhattan_distance(player_tile, enemy_tile)
		if distance > unit.attack_range:
			enemy_tile = move_enemy_toward_player(enemy_tile, unit.move_range, i)
			enemy_data["tile"] = enemy_tile
			enemies[i] = enemy_data
			distance = manhattan_distance(player_tile, enemy_tile)

		if distance <= unit.attack_range:
			if randf() * 100.0 < dodge_chance:
				messages.append("You dodged %s's attack!" % unit.display_name)
			else:
				var incoming_damage := maxi(1, unit.attack_damage - player_defense)
				player_health = maxi(0, player_health - incoming_damage)
				messages.append("%s attacked for %d damage." % [unit.display_name, incoming_damage])
		if player_health <= 0:
			break

	battle.set("enemies", enemies)
	battle.set("player_health", player_health)

	if player_health <= 0:
		battle.set("battle_over", true)
		_set_message("Defeat! You were overwhelmed.")
	elif int(battle.call("_count_living_enemies")) == 0:
		complete_stage()
	else:
		battle.set("player_moved", false)
		battle.set("player_attacked", false)
		battle.set("move_mode", false)
		battle.set("attack_mode", false)
		battle.set("selected_enemy_index", -1)
		_set_message("The enemies advance. Your turn." if messages.is_empty() else " ".join(messages))
	_update_battle()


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
	_set_message("Victory! You defeated every enemy.")
	StageData.unlock_next_stage(int(battle.get("stage_index")))
	battle.call("_award_character_xp", STAGE_CLEAR_XP)
	var message: Label = battle.get("message_label")
	if is_instance_valid(message):
		message.text += " +%d stage-clear XP." % STAGE_CLEAR_XP


func manhattan_distance(a: Vector2i, b: Vector2i) -> int:
	return absi(a.x - b.x) + absi(a.y - b.y)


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
