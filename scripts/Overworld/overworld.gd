
extends Node2D

const WorldMapScript = preload("res://scripts/Overworld/world_map.gd")
const PlayerScript = preload("res://scripts/Overworld/overworld_player.gd")
const EnemyScript = preload("res://scripts/Overworld/overworld_enemy.gd")
const BattleSceneResource: PackedScene = preload("res://scenes/battle_scene.tscn")

const TILE_SIZE: int = 32

var player: CharacterBody2D
var world_map: Node2D
var enemies: Array[Node] = []
var active_enemy: Node = null
var battle_instance: Control = null
var player_camera: Camera2D


func _ready() -> void:
	world_map = WorldMapScript.new()
	world_map.name = "WorldMap"
	add_child(world_map)

	player = PlayerScript.new()
	player.name = "Player"
	add_child(player)
	player.position = Vector2(50 * TILE_SIZE + 16, 50 * TILE_SIZE + 16)

	player_camera = player.get_node("OverworldCamera") as Camera2D

	create_enemy("Forest Creature", Vector2i(57, 50), false)
	create_enemy("Ruins Guard", Vector2i(70, 43), false)
	create_enemy("Cave Beast", Vector2i(91, 66), false)
	create_enemy("Ancient Guardian", Vector2i(112, 31), true)
	create_enemy("Wild Creature", Vector2i(39, 73), false)
	create_enemy("Stone Warrior", Vector2i(125, 92), false)
	create_enemy("Forest Stalker", Vector2i(27, 37), false)


func create_enemy(
	enemy_name: String,
	tile_position: Vector2i,
	is_boss: bool
) -> void:
	var new_enemy = EnemyScript.new()
	new_enemy.name = enemy_name.replace(" ", "")
	new_enemy.enemy_name = enemy_name
	new_enemy.is_boss = is_boss

	if is_boss:
		new_enemy.max_health = 150
		new_enemy.attack = 22
		new_enemy.defense = 8
	else:
		new_enemy.max_health = 50
		new_enemy.attack = 10
		new_enemy.defense = 3

	new_enemy.health = new_enemy.max_health
	new_enemy.position = Vector2(
		tile_position.x * TILE_SIZE + 16,
		tile_position.y * TILE_SIZE + 16
	)

	add_child(new_enemy)
	new_enemy.encounter_started.connect(_on_encounter_started)
	enemies.append(new_enemy)


func _on_encounter_started(enemy: Node) -> void:
	if active_enemy != null or not is_instance_valid(enemy):
		return

	active_enemy = enemy
	player.can_move = false
	player.velocity = Vector2.ZERO

	if is_instance_valid(player_camera):
		player_camera.enabled = false

	world_map.visible = false

	for existing_enemy in enemies:
		if is_instance_valid(existing_enemy):
			existing_enemy.visible = false
			existing_enemy.set_deferred("monitoring", false)

	var instance: Node = BattleSceneResource.instantiate()
	var new_battle := instance as Control

	if new_battle == null:
		push_error("Battle scene root must be Control.")
		instance.free()
		active_enemy = null
		player.can_move = true
		world_map.visible = true
		restore_overworld()
		return

	battle_instance = new_battle
	add_child(battle_instance)
	battle_instance.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	battle_instance.position = Vector2.ZERO
	battle_instance.size = get_viewport_rect().size
	battle_instance.setup(player, active_enemy)
	battle_instance.battle_finished.connect(_on_battle_finished)


func _on_battle_finished(enemy: Node, result: String) -> void:
	if is_instance_valid(battle_instance):
		battle_instance.queue_free()

	battle_instance = null

	if result == "victory" and is_instance_valid(enemy):
		enemies.erase(enemy)
		enemy.queue_free()

	if result == "defeat":
		player.health = player.max_health

	if result == "escaped":
		player.position += Vector2(-48, 0)

	active_enemy = null
	restore_overworld()


func restore_overworld() -> void:
	world_map.visible = true

	for existing_enemy in enemies:
		if is_instance_valid(existing_enemy):
			existing_enemy.visible = true
			existing_enemy.set_deferred("monitoring", true)

	player.can_move = true

	if is_instance_valid(player_camera):
		player_camera.enabled = true
		player_camera.make_current()
