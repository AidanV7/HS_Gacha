
extends CanvasLayer

@onready var stats_label = $StatsPanel/StatsLabel
@onready var end_turn_button = $EndTurnButton


func _ready() -> void:
	end_turn_button.pressed.connect(_on_end_turn_pressed)
	update_stats()


func _process(_delta: float) -> void:
	update_stats()


func update_stats() -> void:
	var battle = get_parent()

	var player = battle.get_node_or_null("Player")
	var enemy = battle.get_node_or_null("Enemy")
	var grid_manager = battle.get_node_or_null("GridManager")

	if player == null or grid_manager == null:
		stats_label.text = "Battle not ready."
		return

	if player.character_data == null:
		stats_label.text = "No character selected."
		return

	var text := ""

	if grid_manager.player_turn:
		text += "PLAYER TURN\n\n"
	else:
		text += "ENEMY TURN\n\n"

	text += player.character_data.character_name + "\n"
	text += "HP: " + str(player.health) + " / " + str(player.character_data.max_health) + "\n"
	text += "Attack: " + str(player.character_data.attack) + "\n"
	text += "Defense: " + str(player.character_data.defense) + "\n"
	text += "Movement Range: " + str(player.character_data.movement_range) + "\n\n"

	text += "Actions Remaining\n"

	if grid_manager.has_moved:
		text += "Movement: Used\n"
	else:
		text += "Movement: Available\n"

	if grid_manager.has_attacked:
		text += "Attack: Used\n"
	else:
		text += "Attack: Available\n"

	if enemy != null:
		text += "\nEnemy\n"
		text += "HP: " + str(enemy.health) + " / " + str(enemy.max_health) + "\n"
		text += "Attack: " + str(enemy.attack) + "\n"
		text += "Defense: " + str(enemy.defense)

	stats_label.text = text

	end_turn_button.disabled = not grid_manager.player_turn
	end_turn_button.text = "End Turn" if grid_manager.player_turn else "Enemy Turn"


func _on_end_turn_pressed() -> void:
	var battle = get_parent()
	var grid_manager = battle.get_node_or_null("GridManager")

	if grid_manager != null and grid_manager.player_turn:
		grid_manager.end_player_turn()
