extends Node

const ImpScript = preload("res://scripts/enemies/imp.gd")
const ArcherScript = preload("res://scripts/enemies/archer.gd")
const SprinterScript = preload("res://scripts/enemies/sprinter.gd")
const LususBruteScript = preload("res://scripts/enemies/lusus_brute.gd")
const VriskaScript = preload("res://scripts/enemies/vriska.gd")

var battle: Node

func setup(battle_scene: Node) -> void:
    battle = battle_scene

func spawn_enemies() -> void:
    if not is_instance_valid(battle):
        push_error("EnemyManager has not been connected to the battle scene.")
        return

    var spawned := 0
    var enemy_count := int(battle.get("enemy_count"))
    var valid_tiles: Dictionary = battle.get("valid_tiles")
    var obstacles: Array = battle.get("obstacles")
    var enemies: Array = battle.get("enemies")
    var player_tile: Vector2i = battle.get("player_tile")
    var map_columns := int(battle.get("map_columns"))
    var map_rng: RandomNumberGenerator = battle.get("map_rng")

    for i in range(enemy_count):
        var enemy_type := get_enemy_for_spawn(i)
        var candidates: Array[Vector2i] = []

        for value in valid_tiles.keys():
            var tile: Vector2i = value

            if obstacles.has(tile):
                continue

            if tile == player_tile:
                continue

            if is_enemy_at(tile):
                continue

            var minimum_distance := 4

            if map_columns >= 18:
                minimum_distance = 6

            if manhattan_distance(player_tile, tile) < minimum_distance:
                continue

            candidates.append(tile)

        if candidates.is_empty():
            push_warning(
                "No available spawn tile for enemy %d." % i
            )
            continue

        var unit := create_enemy(enemy_type)

        if unit == null:
            continue

        var chosen_tile: Vector2i = candidates[
            map_rng.randi_range(0, candidates.size() - 1)
        ]

        enemies.append({
            "unit": unit,
            "tile": chosen_tile
        })

        spawned += 1

    battle.set("enemies", enemies)

    if spawned == 0:
        push_warning(
            "No enemies spawned in stage: " + str(battle.get("stage_name"))
        )

func create_enemy(requested_name: String) -> EnemyBase:
    var enemy_name_lower := requested_name.to_lower()
    var enemy_script: Script = ImpScript
    
    if enemy_name_lower.contains("vriska"):
        enemy_script = VriskaScript
    elif enemy_name_lower.contains("archer") or enemy_name_lower.contains("ranged"):
        enemy_script = ArcherScript

    if enemy_name_lower.contains("archer") or enemy_name_lower.contains("ranged"):
        enemy_script = ArcherScript
    elif enemy_name_lower.contains("sprinter") or enemy_name_lower.contains("quick"):
        enemy_script = SprinterScript
    elif (
        enemy_name_lower.contains("lusus")
        or enemy_name_lower.contains("brute")
        or enemy_name_lower.contains("tank")
    ):
        enemy_script = LususBruteScript

    var unit := enemy_script.new() as EnemyBase

    if unit == null:
        push_error("Could not create enemy: " + requested_name)
        return null

    var difficulty := int(battle.get("difficulty"))
    var is_boss_stage := bool(battle.get("is_boss_stage"))

    if difficulty > 1:
        unit.max_health += (difficulty - 1) * 12
        unit.health = unit.max_health
        unit.attack_damage += (difficulty - 1) * 3

    if is_boss_stage:
        unit.max_health = int(float(unit.max_health) * 1.5)
        unit.health = unit.max_health
        unit.attack_damage = int(float(unit.attack_damage) * 1.25)

    return unit

func get_enemy_pool() -> Array[String]:
    var difficulty := int(battle.get("difficulty"))
    var pool: Array[String] = ["Imp"]

    if difficulty >= 2:
        pool.append("Archer")

    if difficulty >= 3:
        pool.append("Lusus Brute")

    if difficulty >= 4:
        pool.append("Lusus Brute")
        pool.append("Archer")

    return pool

func get_enemy_for_spawn(spawn_index: int) -> String:
    var pool := get_enemy_pool()

    if spawn_index == 0:
        return str(battle.get("enemy_name"))

    if spawn_index < pool.size():
        return pool[spawn_index]

    var map_rng: RandomNumberGenerator = battle.get("map_rng")

    return pool[
        map_rng.randi_range(0, pool.size() - 1)
    ]

func is_enemy_at(tile: Vector2i) -> bool:
    var enemies: Array = battle.get("enemies")

    for enemy in enemies:
        var enemy_tile: Vector2i = enemy["tile"]
        var unit: EnemyBase = enemy["unit"]

        if enemy_tile == tile and unit != null and unit.is_alive():
            return true

    return false

func manhattan_distance(a: Vector2i, b: Vector2i) -> int:
    return absi(a.x - b.x) + absi(a.y - b.y)
