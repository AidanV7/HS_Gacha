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


func attack() -> void:
	if not _valid_battle():
		return

	if turn_busy or bool(battle.get("battle_over")) or bool(battle.get("player_attacked")):
		return

	var enemy_index := int(battle.call("_get_adjacent_enemy_index"))

	if enemy_index == -1:
		_set_message("No enemy is in attack range.")
		return

	var enemies: Array = battle.get("enemies")
	var enemy_data: Dictionary = enemies[enemy_index]
	var unit := enemy_data["unit"] as EnemyBase

	if unit == null or not unit.is_alive():
		return

	turn_busy = true
	battle.set("player_attacked", true)

	var board := _get_board()
	var player_tile: Vector2i = battle.get("player_tile")
	var enemy_tile: Vector2i = enemy_data["tile"]

	if is_instance_valid(board):
		board.call("face_unit_toward_tile", "player", enemy_tile)
		board.call("face_unit_toward_tile", unit, player_tile)
		await board.play_attack_sequence("player", unit, player_tile, enemy_tile)

	if not is_instance_valid(self) or not is_instance_valid(battle):
		return

	var damage := int(battle.get("player_attack"))
	var critical_chance := float(battle.get("player_critical_chance"))
	var critical_hit := randf() * 100.0 < critical_chance

	if critical_hit:
		damage *= 2

	unit.take_damage(damage)

	if not unit.is_alive():
		_set_message("You defeated %s!" % unit.display_name)

		var xp_reward := NORMAL_ENEMY_XP

		if bool(battle.get("is_boss_stage")):
			xp_reward = BOSS_ENEMY_XP

		battle.call("_award_character_xp", xp_reward)
	else:
		_set_message("%s%d damage to %s." % [
			"CRITICAL! " if critical_hit else "You dealt ",
			damage,
			unit.display_name
		])

	battle.set("enemies", enemies)

	if is_instance_valid(board):
		await board.play_unit_animation(unit, "hurt")

	if not is_instance_valid(self) or not is_instance_valid(battle):
		return

	if int(battle.call("_count_living_enemies")) == 0:
		complete_stage()

	_update_battle()
	turn_busy = false


func enemy_turn() -> void:
	if not _valid_battle():
		return

	if turn_busy or bool(battle.get("battle_over")):
		return

	turn_busy = true

	var board := _get_board()
	var enemies: Array = battle.get("enemies")
	var messages: Array[String] = []

	var player_tile: Vector2i = battle.get("player_tile")
	var player_health := int(battle.get("player_health"))
	var player_defense := int(battle.get("player_defense"))
	var dodge_chance := float(battle.get("player_dodge_chance"))

	for i in range(enemies.size()):
		if not is_instance_valid(self) or not is_instance_valid(battle):
			return

		var enemy_data: Dictionary = enemies[i]
		var unit := enemy_data["unit"] as EnemyBase

		if unit == null or not unit.is_alive():
			continue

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

				if is_instance_valid(board):
					await board.move_unit_to_tile(unit, enemy_tile)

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
				messages.append(
					"You dodged %s's attack!" % unit.display_name
				)
			else:
				var incoming_damage := maxi(
					1,
					unit.attack_damage - player_defense
				)

				player_health = maxi(
					0,
					player_health - incoming_damage
				)

				battle.set("player_health", player_health)
				battle.call("_update_interface")

				messages.append("%s attacked for %d damage." % [
					unit.display_name,
					incoming_damage
				])

				if is_instance_valid(board):
					await board.play_unit_animation("player", "hurt")

				if not is_instance_valid(self) or not is_instance_valid(battle):
					return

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

		if messages.is_empty():
			_set_message("The enemies advance. Your turn.")
		else:
			_set_message(" ".join(messages))

	_update_battle()
	turn_busy = false


func move_enemy_toward_player(
	start: Vector2i,
	move_range: int,
	enemy_index: int
) -> Vector2i:
	var current := start

	for _step in range(move_range):
		var path: Array = battle.call(
			"_find_enemy_path",
			current,
			battle.get("player_tile"),
			enemy_index
		)

		if path.size() < 2:
			break

		current = path[1]

		if manhattan_distance(
			current,
			battle.get("player_tile")
		) <= 1:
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
