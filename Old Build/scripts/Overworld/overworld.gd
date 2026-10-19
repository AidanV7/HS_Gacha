extends Node2D

const TILE_SIZE: int = 32
const WORLD_MAP_SCRIPT = preload("res://Old Build/scripts/Overworld/world_map.gd")
const PLAYER_SCRIPT = preload("res://Old Build/scripts/Overworld/overworld_player.gd")
const ENEMY_SCRIPT = preload("res://Old Build/scripts/Overworld/overworld_enemy.gd")
const BATTLE_SCENE: PackedScene = preload("res://Old Build/battle.tscn")

var world_map: Node2D
var player: CharacterBody2D
var enemies: Array[Node] = []
var active_enemy: Node = null
var battle_instance: Node2D = null
var player_camera: Camera2D


func _ready() -> void:
	world_map = WORLD_MAP_SCRIPT.new()
	world_map.name = "WorldMap"
	add_child(world_map)

	player = PLAYER_SCRIPT.new()
	player.name = "Player"
	add_child(player)
	player.position = Vector2(
		50 * TILE_SIZE + 16,
		50 * TILE_SIZE + 16
	)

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
	boss: bool
) -> void:
	var enemy: Area2D = ENEMY_SCRIPT.new()
	enemy.name = enemy_name.replace(" ", "")
	enemy.enemy_name = enemy_name
	enemy.is_boss = boss

	enemy.max_health = 150 if boss else 50
	enemy.health = enemy.max_health
	enemy.attack = 22 if boss else 10
	enemy.defense = 8 if boss else 3

	enemy.position = Vector2(
		tile_position.x * TILE_SIZE + 16,
		tile_position.y * TILE_SIZE + 16
	)

	add_child(enemy)
	enemy.encounter_started.connect(_on_encounter_started)
	enemies.append(enemy)


func _on_encounter_started(enemy: Node) -> void:
	if active_enemy != null or not is_instance_valid(enemy):
		return

	active_enemy = enemy
	player.can_move = false
	player.velocity = Vector2.ZERO
	player_camera.enabled = false
	world_map.visible = false

	for existing: Node in enemies:
		if is_instance_valid(existing):
			existing.visible = false
			existing.set_deferred("monitoring", false)

	battle_instance = BATTLE_SCENE.instantiate() as Node2D
	add_child(battle_instance)
	battle_instance.setup(player, active_enemy)
	battle_instance.battle_finished.connect(_on_battle_finished)


func _on_battle_finished(enemy: Node, result: String) -> void:
	if is_instance_valid(battle_instance):
		battle_instance.queue_free()

	battle_instance = null

	if result == "victory" and is_instance_valid(enemy):
		enemies.erase(enemy)
		enemy.queue_free()
	elif result == "defeat":
		player.health = player.max_health
	elif result == "escaped":
		player.position += Vector2(-48, 0)

	active_enemy = null
	world_map.visible = true

	for existing: Node in enemies:
		if is_instance_valid(existing):
			existing.visible = true
			existing.set_deferred("monitoring", true)

	player.can_move = true
	player_camera.enabled = true
	player_camera.make_current()
