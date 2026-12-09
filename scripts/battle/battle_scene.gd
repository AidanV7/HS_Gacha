extends Node2D

signal battle_finished(result: String)

const MOVE_RANGE := 4
const NORMAL_ENEMY_XP := 25
const BOSS_ENEMY_XP := 100
const STAGE_CLEAR_XP := 50

const BattleBoardScript = preload("res://scripts/battle/battle_board.gd")
const EnemyManagerScript = preload("res://scripts/battle/battle_enemy_manager.gd")
const CombatScript = preload("res://scripts/battle/battle_combat.gd")
const SaveScript = preload("res://scripts/battle/battle_save.gd")
const StatsMenuScript = preload("res://scripts/battle/battle_stats_menu.gd")

@export var pause_menu_scene: PackedScene

const ImpScript = preload("res://scripts/enemies/imp.gd")
const ArcherScript = preload("res://scripts/enemies/archer.gd")
const SprinterScript = preload("res://scripts/enemies/sprinter.gd")
const LususBruteScript = preload("res://scripts/enemies/lusus_brute.gd")

var board: Node2D
var enemy_manager: Node
var combat: Node
var battle_save: Node

var map_columns: int = 10
var map_rows: int = 8
var enemy_count: int = 1
var obstacle_density: float = 0.0
var is_boss_stage: bool = false

var stage_name := "FIRST BLOOD"
var level_name := "THE OUTSKIRTS"
var terrain := "ruins"
var enemy_name := "Imp"
var difficulty: int = 1
var stage_index: int = 0
var stage_completed := false
var map_seed: int = 1000

var map_rng := RandomNumberGenerator.new()

var player_health: int = 180
var player_max_health: int = 180
var player_attack: int = 75
var player_tile := Vector2i(2, 2)

var selected_character := "John"

var player_dodge_chance: float = 0.0
var player_critical_chance: float = 0.0
var player_defense: int = 0
var player_move_range: int = MOVE_RANGE
var player_attack_range: int = 1
var player_weapon_ability: String = "none"
var special_used := false
var using_weapon_ability := false

var enemies: Array[Dictionary] = []
var obstacles: Array[Vector2i] = []
var obstacle_styles: Dictionary = {}
var valid_tiles: Dictionary = {}

var player_moved := false
var player_attacked := false
var is_player_turn := true
var battle_over := false
var move_mode := false
var attack_mode := false
var selected_enemy_index := -1
var active_enemy_index := -1
var selected_tile := Vector2i(-1, -1)

var camera: Camera2D
var ui_layer: CanvasLayer
var background_layer: CanvasLayer
var background_texture_rect: TextureRect

var title_label: Label
var info_label: Label
var player_hp_bar: ProgressBar
var hp_warning_label: Label
var turn_label: Label
var action_status_label: Label
var message_label: Label

var move_button: Button
var attack_button: Button
var special_button: Button
var special_panel: PanelContainer
var end_turn_button: Button
var back_button: Button
var stats_button: Button

var stats_menu: Control
var pause_menu: Control

var enemy_panel: PanelContainer
var enemy_name_label: Label
var enemy_health_label: Label
var enemy_hp_bar: ProgressBar
var player_portrait_label: Label
var player_name_label: Label
var player_health_text: Label
var player_level_label: Label

# First battle tutorial
var tutorial_panel: PanelContainer
var tutorial_title: Label
var tutorial_text: Label
var tutorial_next_button: Button
var tutorial_step: int = -1
var tutorial_active: bool = false

var background_color := Color("#191520")
var grid_color := Color("#93808d")
var tile_color := Color("#49404b")
var alternate_tile_color := Color("#5b4b56")
var obstacle_color := Color("#2c2734")

var setup_complete := false
var stage_was_selected := false
var is_first_battle_tutorial := false


func _ready() -> void:
    _create_battle_background()
    set_zone_background(1)
    _create_pause_menu()
    _create_components()
    _build_camera()
    build_interface()

    if SaveManager.load_on_next_battle:
        var saved_data: Dictionary = SaveManager.get_battle_data()
        SaveManager.load_on_next_battle = false

        if not saved_data.is_empty():
            restore_saved_battle(saved_data)
            var restored_zone := clampi(int(stage_index / 4) + 1, 1, 5)
            set_zone_background(restored_zone)
            setup_complete = true
            return

    set_terrain_style()
    generate_battlefield()
    update_interface()
    fit_camera()

    setup_complete = true
    queue_redraw()


func _create_components() -> void:
    board = BattleBoardScript.new()
    board.name = "BattleBoard"
    add_child(board)
    board.setup(self)

    enemy_manager = EnemyManagerScript.new()
    enemy_manager.name = "BattleEnemyManager"
    add_child(enemy_manager)
    enemy_manager.setup(self)

    combat = CombatScript.new()
    combat.name = "BattleCombat"
    add_child(combat)
    combat.setup(self)

    battle_save = SaveScript.new()
    battle_save.name = "BattleSave"
    add_child(battle_save)
    battle_save.setup(self)



func _create_pause_menu() -> void:
    if pause_menu_scene == null:
        push_error("Pause menu scene is not assigned in the Inspector.")
        return

    var pause_layer := CanvasLayer.new()
    pause_layer.name = "PauseMenuLayer"
    pause_layer.process_mode = Node.PROCESS_MODE_ALWAYS
    add_child(pause_layer)

    pause_menu = pause_menu_scene.instantiate() as Control
    pause_menu.name = "PauseMenu"
    pause_menu.process_mode = Node.PROCESS_MODE_ALWAYS
    pause_layer.add_child(pause_menu)
    pause_menu.hide()


# Battle backgrounds

func _create_battle_background() -> void:
    background_layer = CanvasLayer.new()
    background_layer.name = "BattleBackgroundLayer"
    background_layer.layer = -1
    add_child(background_layer)

    background_texture_rect = TextureRect.new()
    background_texture_rect.name = "ZoneBackground"
    background_texture_rect.position = Vector2.ZERO
    background_texture_rect.size = get_viewport().get_visible_rect().size
    background_texture_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    background_texture_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
    background_texture_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
    background_layer.add_child(background_texture_rect)

    get_viewport().size_changed.connect(_resize_battle_background)


func _resize_battle_background() -> void:
    if is_instance_valid(background_texture_rect):
        background_texture_rect.position = Vector2.ZERO
        background_texture_rect.size = get_viewport().get_visible_rect().size


func set_zone_background(zone_number: int) -> void:
    if not is_instance_valid(background_texture_rect):
        push_error("Zone background TextureRect has not been created.")
        return

    var background_extensions := {
        1: "jpg",
        2: "jpg",
        3: "png",
        4: "png",
        5: "png"
    }

    if not background_extensions.has(zone_number):
        push_error("No background is configured for Zone " + str(zone_number))
        return

    var file_name := "Zone_%d.%s" % [zone_number, background_extensions[zone_number]]
    var background_path := "res://Assests/environments/zone_%d/%s" % [zone_number, file_name]

    if not ResourceLoader.exists(background_path):
        push_error("Could not find zone background: " + background_path)
        background_texture_rect.texture = null
        return

    var loaded_texture := load(background_path) as Texture2D
    if loaded_texture == null:
        push_error("Could not load zone background texture: " + background_path)
        background_texture_rect.texture = null
        return

    background_texture_rect.texture = loaded_texture
    background_texture_rect.show()
    print("Loaded battle background: ", background_path)


# Camera

func _build_camera() -> void:
    camera = Camera2D.new()
    camera.name = "BattleCamera"
    camera.position = Vector2.ZERO
    camera.enabled = true

    add_child(camera)
    camera.make_current()


func fit_camera() -> void:
    if not is_instance_valid(camera):
        return

    var view := get_viewport_rect().size

    var board_width := float(map_columns + map_rows) * 32.0
    var board_height := float(map_columns + map_rows) * 16.0

    var available_width := maxf(320.0, view.x - 80.0)
    var available_height := maxf(240.0, view.y - 165.0)

    var zoom_x := available_width / board_width
    var zoom_y := available_height / board_height

    var zoom_value := clampf(
        minf(zoom_x, zoom_y),
        0.25,
        1.0
    )

    camera.zoom = Vector2(zoom_value, zoom_value)
    camera.position = Vector2.ZERO


func zoom_camera(factor: float) -> void:
    if not is_instance_valid(camera):
        return

    var zoom_value := clampf(
        camera.zoom.x * factor,
        0.25,
        1.8
    )

    camera.zoom = Vector2(zoom_value, zoom_value)


# Stage setup

func setup_stage(selected_stage: Variant) -> void:
    if not selected_stage is Dictionary:
        push_warning("Invalid stage data.")
        return

    stage_was_selected = true

    stage_index = int(selected_stage.get("stage_index", 0))
    is_first_battle_tutorial = stage_index == 0 and not StageData.has_completed_battle_tutorial()
    stage_name = str(selected_stage.get("name", "BATTLE"))
    level_name = str(selected_stage.get("level_name", "UNKNOWN LEVEL"))
    terrain = str(selected_stage.get("terrain", "ruins"))
    enemy_name = str(selected_stage.get("enemy", "Imp"))

    difficulty = maxi(
        1,
        int(selected_stage.get("difficulty", 1))
    )

    map_seed = StageData.get_stage_seed(stage_index)

    map_columns = clampi(
        int(selected_stage.get("map_columns", 10)),
        10,
        30
    )

    map_rows = clampi(
        int(selected_stage.get("map_rows", 8)),
        8,
        24
    )

    enemy_count = clampi(
        int(selected_stage.get("enemy_count", 1)),
        1,
        12
    )

    obstacle_density = clampf(
        float(selected_stage.get("obstacle_density", 0.0)),
        0.0,
        0.25
    )

    is_boss_stage = bool(selected_stage.get("is_boss", false))

    if is_first_battle_tutorial:
        enemy_name = "Imp"
        difficulty = 1
        enemy_count = 2
        obstacle_density = 0.0
        is_boss_stage = false

    
    # Every stage uses its zone's soundtrack, including the fourth stage.
    # Zone 1 = stages 1-4, Zone 2 = stages 5-8, and so on.
    var zone_number := clampi(int(stage_index / 4) + 1, 1, 5)
    set_zone_background(zone_number)
    if stage_index == 19:
        MusicManager.play_vriska_theme()
    else:
        MusicManager.play_zone_music(zone_number)

    stage_completed = false
    player_tile = Vector2i(2, 2)

    player_moved = false
    player_attacked = false
    special_used = false
    using_weapon_ability = false
    is_player_turn = true
    battle_over = false
    move_mode = false
    attack_mode = false
    selected_enemy_index = -1
    selected_tile = Vector2i(-1, -1)

    apply_character_stats(true)

    if is_instance_valid(board):
        set_terrain_style()
        generate_battlefield()
        if is_first_battle_tutorial:
            _apply_first_battle_tutorial_enemy_stats()
        update_interface()
        fit_camera()
        queue_redraw()
        call_deferred("_start_battle_tutorial_if_needed")

func play_intro_dialogue() -> void:
    var turns: Array = StageData.get_stage_dialogue(stage_index)
    if turns.is_empty():
        return
    await Dialogue.play(turns)

func setup_character(character_name: String) -> void:
    if character_name != "John" and character_name != "Rose":
        push_warning("Unknown character: " + character_name)
        return

    selected_character = character_name

    apply_character_stats(true)

    if is_instance_valid(stats_menu):
        stats_menu.configure(
            selected_character,
            get_stats_menu_data()
        )

    update_interface()


# Character stats and experience

func apply_character_stats(heal_to_full: bool = false) -> void:
    var data: Dictionary = CharacterProgression.get_character_data(
        selected_character
    )

    if data.is_empty():
        return

    player_max_health = int(data.get("max_hp", 180))
    player_attack = int(data.get("attack", 75))

    player_dodge_chance = float(
        data.get("dodge_chance", 0.0)
    )

    player_critical_chance = float(
        data.get("critical_chance", 0.0)
    )

    player_defense = int(
        data.get("defense_value", 0)
    )

    player_move_range = int(
        data.get("move_range", MOVE_RANGE)
    )

    player_attack_range = int(
        data.get("attack_range", 1)
    )

    if selected_character == "Rose":
        player_attack_range = maxi(player_attack_range, 3)

    # Apply bonuses from the currently equipped weapon.
    var weapon_bonuses: Dictionary = WeaponManager.get_weapon_bonuses(
        selected_character
    )

    player_attack += int(weapon_bonuses.get("attack", 0))
    player_critical_chance += float(weapon_bonuses.get("critical", 0.0))
    player_defense += int(weapon_bonuses.get("defense", 0))
    player_dodge_chance += float(weapon_bonuses.get("dodge", 0.0))
    player_move_range = maxi(
        1,
        player_move_range + int(weapon_bonuses.get("movement", 0))
    )
    player_attack_range = maxi(
        1,
        player_attack_range + int(weapon_bonuses.get("range", 0))
    )
    player_weapon_ability = str(
        weapon_bonuses.get("ability", "none")
    )

    player_dodge_chance = clampf(player_dodge_chance, 0.0, 75.0)
    player_critical_chance = clampf(player_critical_chance, 0.0, 75.0)

    if heal_to_full:
        player_health = player_max_health
    else:
        player_health = clampi(
            player_health,
            0,
            player_max_health
        )


func get_stats_menu_data() -> Dictionary:
    return {
        "health": player_health,
        "max_hp": player_max_health,
        "attack": player_attack,
        "dodge": player_dodge_chance,
        "critical": player_critical_chance,
        "movement": player_move_range,
        "defense": player_defense
    }


func award_character_xp(amount: int) -> void:
    if amount <= 0:
        return

    var old_level := CharacterProgression.get_level(
        selected_character
    )

    var leveled_up: bool = CharacterProgression.award_xp(
        selected_character,
        amount
    )

    apply_character_stats(false)

    var new_level := CharacterProgression.get_level(
        selected_character
    )

    if leveled_up or new_level > old_level:
        message_label.text += " %s reached LEVEL %d! +%d upgrade points." % [
            selected_character,
            new_level,
            (new_level - old_level) * CharacterProgression.POINTS_PER_LEVEL
        ]

    if is_instance_valid(stats_menu):
        stats_menu.update_battle_stats(
            get_stats_menu_data()
        )


func on_stats_changed() -> void:
    apply_character_stats(false)
    update_interface()
    save_current_battle()

    if is_instance_valid(stats_menu):
        stats_menu.update_battle_stats(
            get_stats_menu_data()
        )


# Battlefield

func set_terrain_style() -> void:
    if is_instance_valid(board):
        board.set_terrain_style()


func generate_battlefield() -> void:
    if is_instance_valid(board):
        board.generate_battlefield()


func is_inside_board(tile: Vector2i) -> bool:
    return valid_tiles.has(tile)


func is_enemy_at(tile: Vector2i) -> bool:
    for enemy in enemies:
        var unit := enemy["unit"] as EnemyBase

        if (
            unit != null
            and unit.is_alive()
            and enemy["tile"] == tile
        ):
            return true

    return false


func get_enemy_color(unit: EnemyBase) -> Color:
    if unit is ArcherScript:
        return Color("#e6c15a")

    if unit is SprinterScript:
        return Color("#9be36a")

    if unit is LususBruteScript:
        return Color("#b27bea")

    return Color("#e86a78")


# Movement and pathfinding

func get_directions() -> Array[Vector2i]:
    return [
        Vector2i(1, 0),
        Vector2i(-1, 0),
        Vector2i(0, 1),
        Vector2i(0, -1)
    ]


func manhattan_distance(a: Vector2i, b: Vector2i) -> int:
    return absi(a.x - b.x) + absi(a.y - b.y)


func find_path(
    start: Vector2i,
    goal: Vector2i
) -> Array[Vector2i]:
    var frontier: Array[Vector2i] = [start]
    var came_from: Dictionary = {}
    var visited: Dictionary = {start: true}

    while not frontier.is_empty():
        var current: Vector2i = frontier.pop_front()

        if current == goal:
            var path: Array[Vector2i] = [goal]

            while path.back() != start:
                path.append(came_from[path.back()])

            path.reverse()
            return path

        for direction in get_directions():
            var next: Vector2i = current + direction

            if not is_inside_board(next):
                continue

            if obstacles.has(next) or visited.has(next):
                continue

            visited[next] = true
            came_from[next] = current
            frontier.append(next)

    return []


func find_enemy_path(
    start: Vector2i,
    goal: Vector2i,
    enemy_index: int
) -> Array[Vector2i]:
    var frontier: Array[Vector2i] = [start]
    var came_from: Dictionary = {}
    var visited: Dictionary = {start: true}

    while not frontier.is_empty():
        var current: Vector2i = frontier.pop_front()

        if current == goal:
            var path: Array[Vector2i] = [goal]

            while path.back() != start:
                path.append(came_from[path.back()])

            path.reverse()
            return path

        for direction in get_directions():
            var next: Vector2i = current + direction

            if not is_inside_board(next):
                continue

            if obstacles.has(next) or visited.has(next):
                continue

            var blocked := false

            for j in range(enemies.size()):
                if j == enemy_index:
                    continue

                var other := enemies[j]["unit"] as EnemyBase

                if (
                    other != null
                    and other.is_alive()
                    and enemies[j]["tile"] == next
                ):
                    blocked = true
                    break

            if blocked and next != goal:
                continue

            visited[next] = true
            came_from[next] = current
            frontier.append(next)

    return []


func get_reachable_move_tiles() -> Array[Vector2i]:
    var reachable: Array[Vector2i] = []

    if battle_over or not is_player_turn or player_moved:
        return reachable

    for tile in valid_tiles.keys():
        var destination: Vector2i = tile

        if destination == player_tile:
            continue
        if obstacles.has(destination) or is_enemy_at(destination):
            continue
        if manhattan_distance(player_tile, destination) > player_move_range:
            continue

        var path := find_path(player_tile, destination)
        if not path.is_empty() and path.size() - 1 <= player_move_range:
            reachable.append(destination)

    return reachable


func get_attackable_enemy_indices() -> Array[int]:
    var targets: Array[int] = []

    if battle_over or not is_player_turn or player_attacked:
        return targets

    for i in range(enemies.size()):
        var unit := enemies[i]["unit"] as EnemyBase
        if unit == null or not unit.is_alive():
            continue

        if manhattan_distance(player_tile, enemies[i]["tile"]) <= player_attack_range:
            targets.append(i)

    return targets


func on_move_pressed() -> void:
    if battle_over or not is_player_turn:
        return

    if player_moved:
        message_label.text = "You have already moved this turn."
        return

    move_mode = true
    attack_mode = false
    selected_enemy_index = -1
    queue_redraw()

    message_label.text = (
        "Click a tile within %d spaces to move."
        % player_move_range
    )


func try_move_player(destination: Vector2i) -> void:
    if battle_over or not is_player_turn or destination == player_tile:
        return

    if not is_inside_board(destination):
        message_label.text = "That tile is outside the battlefield."
        return

    if obstacles.has(destination):
        message_label.text = "An obstacle blocks that tile."
        return

    if is_enemy_at(destination):
        message_label.text = "You cannot move onto an enemy."
        return

    if manhattan_distance(player_tile, destination) > player_move_range:
        message_label.text = (
            "You can move up to %d tiles."
            % player_move_range
        )
        return

    var path := find_path(player_tile, destination)

    if path.is_empty() or path.size() - 1 > player_move_range:
        message_label.text = "No clear route reaches that tile."
        return

    player_tile = destination
    player_moved = true
    move_mode = false
    attack_mode = false
    using_weapon_ability = false
    selected_enemy_index = -1
    selected_tile = destination

    message_label.text = "Moved. Attack or end your turn."
    _tutorial_action_completed("move")

    update_interface()
    save_current_battle()
    queue_redraw()


# Combat

func get_adjacent_enemy_index() -> int:
    var best := -1
    var best_distance := 999

    for i in range(enemies.size()):
        var unit := enemies[i]["unit"] as EnemyBase

        if unit == null or not unit.is_alive():
            continue

        var distance := manhattan_distance(
            player_tile,
            enemies[i]["tile"]
        )

        if (
            distance <= player_attack_range
            and distance < best_distance
        ):
            best = i
            best_distance = distance

    return best


func get_enemy_index_at_tile(tile: Vector2i) -> int:
    for i in range(enemies.size()):
        var enemy_data: Dictionary = enemies[i]
        var unit := enemy_data["unit"] as EnemyBase

        if unit != null and unit.is_alive() and enemy_data["tile"] == tile:
            return i

    return -1


func attack() -> void:
    if battle_over or player_attacked:
        return

    if get_adjacent_enemy_index() == -1:
        message_label.text = "No enemies are within attack range."
        return

    move_mode = false
    attack_mode = true
    selected_enemy_index = -1
    message_label.text = "Click an enemy highlighted in red to attack."
    queue_redraw()


func start_weapon_ability() -> void:
    if battle_over or not is_player_turn:
        return

    if player_attacked:
        message_label.text = "You have already attacked this turn."
        return

    if special_used:
        message_label.text = "Your weapon ability has already been used this battle."
        return

    if player_weapon_ability == "none" or player_weapon_ability.is_empty():
        message_label.text = "Your equipped weapon has no special ability."
        return

    if get_adjacent_enemy_index() == -1:
        message_label.text = "No enemies are within attack range."
        return

    move_mode = false
    attack_mode = true
    using_weapon_ability = true
    selected_enemy_index = -1
    message_label.text = "Choose an enemy for %s." % get_weapon_ability_name()
    queue_redraw()


func get_weapon_ability_name() -> String:
    match player_weapon_ability:
        "heavy_strike":
            return "Heavy Strike"
        "double_strike":
            return "Double Strike"
        "life_steal":
            return "Life Steal"
        _:
            return "Weapon Ability"


func enemy_turn() -> void:
    combat.enemy_turn()


func count_living_enemies() -> int:
    var count := 0

    for enemy in enemies:
        var unit := enemy["unit"] as EnemyBase

        if unit != null and unit.is_alive():
            count += 1

    return count


func complete_stage() -> void:
    combat.complete_stage()


func move_enemy_toward_player(
    start: Vector2i,
    move_range: int,
    enemy_index: int
) -> Vector2i:
    return combat.move_enemy_toward_player(
        start,
        move_range,
        enemy_index
    )


# User interface

func build_interface() -> void:
    ui_layer = CanvasLayer.new()
    ui_layer.name = "BattleUI"
    add_child(ui_layer)

    var root := Control.new()
    root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    root.mouse_filter = Control.MOUSE_FILTER_IGNORE
    ui_layer.add_child(root)

    # Compact stage header.
    var top_panel := PanelContainer.new()
    top_panel.set_anchors_preset(Control.PRESET_TOP_WIDE)
    top_panel.offset_left = 18
    top_panel.offset_right = -18
    top_panel.offset_top = 10
    top_panel.offset_bottom = 62
    var top_style := StyleBoxFlat.new()
    top_style.bg_color = Color("#17191d")
    top_style.border_color = Color("#9b7948")
    top_style.set_border_width_all(1)
    top_style.set_corner_radius_all(4)
    top_style.content_margin_left = 14
    top_style.content_margin_right = 14
    top_style.content_margin_top = 4
    top_style.content_margin_bottom = 4
    top_panel.add_theme_stylebox_override("panel", top_style)
    top_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
    root.add_child(top_panel)

    var top_row := HBoxContainer.new()
    top_row.alignment = BoxContainer.ALIGNMENT_CENTER
    top_row.add_theme_constant_override("separation", 22)
    top_panel.add_child(top_row)

    title_label = Label.new()
    title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    title_label.add_theme_font_size_override("font_size", 17)
    title_label.add_theme_color_override("font_color", Color("#e5c58b"))
    top_row.add_child(title_label)

    turn_label = Label.new()
    turn_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    turn_label.add_theme_font_size_override("font_size", 14)
    top_row.add_child(turn_label)

    # Character panel on the left.
    var player_panel := PanelContainer.new()
    player_panel.set_anchors_preset(Control.PRESET_CENTER_LEFT)
    player_panel.offset_left = 18
    player_panel.offset_right = 224
    player_panel.offset_top = -104
    player_panel.offset_bottom = 104
    var player_style := StyleBoxFlat.new()
    player_style.bg_color = Color("#1b1c20")
    player_style.border_color = Color("#9b7948")
    player_style.set_border_width_all(1)
    player_style.set_corner_radius_all(4)
    player_style.content_margin_left = 10
    player_style.content_margin_right = 10
    player_style.content_margin_top = 10
    player_style.content_margin_bottom = 10
    player_panel.add_theme_stylebox_override("panel", player_style)
    player_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
    root.add_child(player_panel)

    var player_layout := VBoxContainer.new()
    player_layout.add_theme_constant_override("separation", 7)
    player_panel.add_child(player_layout)

    player_name_label = Label.new()
    player_name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    player_name_label.add_theme_font_size_override("font_size", 15)
    player_name_label.add_theme_color_override("font_color", Color("#e5c58b"))
    player_layout.add_child(player_name_label)

    player_level_label = Label.new()
    player_level_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    player_level_label.add_theme_font_size_override("font_size", 11)
    player_level_label.add_theme_color_override("font_color", Color("#b8b1a4"))
    player_layout.add_child(player_level_label)

    player_hp_bar = ProgressBar.new()
    player_hp_bar.custom_minimum_size = Vector2(0, 14)
    player_hp_bar.show_percentage = false
    var hp_bg := StyleBoxFlat.new()
    hp_bg.bg_color = Color("#302329")
    player_hp_bar.add_theme_stylebox_override("background", hp_bg)
    var hp_fill := StyleBoxFlat.new()
    hp_fill.bg_color = Color("#6d9b65")
    player_hp_bar.add_theme_stylebox_override("fill", hp_fill)
    player_layout.add_child(player_hp_bar)

    player_health_text = Label.new()
    player_health_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    player_health_text.add_theme_font_size_override("font_size", 11)
    player_health_text.add_theme_color_override("font_color", Color("#e6e0d5"))
    player_layout.add_child(player_health_text)

    hp_warning_label = Label.new()
    hp_warning_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    hp_warning_label.add_theme_font_size_override("font_size", 10)
    hp_warning_label.add_theme_color_override("font_color", Color("#e56b62"))
    hp_warning_label.visible = false
    player_layout.add_child(hp_warning_label)

    info_label = Label.new()
    info_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    info_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    info_label.add_theme_font_size_override("font_size", 11)
    info_label.add_theme_color_override("font_color", Color("#b8b1a4"))
    player_layout.add_child(info_label)

    # Selected enemy panel on the right.
    enemy_panel = PanelContainer.new()
    enemy_panel.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
    enemy_panel.offset_left = -224
    enemy_panel.offset_right = -18
    enemy_panel.offset_top = -82
    enemy_panel.offset_bottom = 82
    var enemy_style := StyleBoxFlat.new()
    enemy_style.bg_color = Color("#1b1c20")
    enemy_style.border_color = Color("#8b514b")
    enemy_style.set_border_width_all(1)
    enemy_style.set_corner_radius_all(4)
    enemy_style.content_margin_left = 10
    enemy_style.content_margin_right = 10
    enemy_style.content_margin_top = 10
    enemy_style.content_margin_bottom = 10
    enemy_panel.add_theme_stylebox_override("panel", enemy_style)
    enemy_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
    root.add_child(enemy_panel)

    var enemy_layout := VBoxContainer.new()
    enemy_layout.add_theme_constant_override("separation", 8)
    enemy_panel.add_child(enemy_layout)

    var enemy_heading := Label.new()
    enemy_heading.text = "TARGET"
    enemy_heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    enemy_heading.add_theme_font_size_override("font_size", 10)
    enemy_heading.add_theme_color_override("font_color", Color("#c58a75"))
    enemy_layout.add_child(enemy_heading)

    enemy_name_label = Label.new()
    enemy_name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    enemy_name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    enemy_name_label.add_theme_font_size_override("font_size", 15)
    enemy_name_label.add_theme_color_override("font_color", Color("#e5d7c6"))
    enemy_layout.add_child(enemy_name_label)

    enemy_hp_bar = ProgressBar.new()
    enemy_hp_bar.custom_minimum_size = Vector2(0, 12)
    enemy_hp_bar.show_percentage = false
    var enemy_hp_bg := StyleBoxFlat.new()
    enemy_hp_bg.bg_color = Color("#302329")
    enemy_hp_bar.add_theme_stylebox_override("background", enemy_hp_bg)
    var enemy_hp_fill := StyleBoxFlat.new()
    enemy_hp_fill.bg_color = Color("#a94f4b")
    enemy_hp_bar.add_theme_stylebox_override("fill", enemy_hp_fill)
    enemy_layout.add_child(enemy_hp_bar)

    enemy_health_label = Label.new()
    enemy_health_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    enemy_health_label.add_theme_font_size_override("font_size", 11)
    enemy_health_label.add_theme_color_override("font_color", Color("#e6e0d5"))
    enemy_layout.add_child(enemy_health_label)

    # Bottom combat bar.
    var bottom_panel := PanelContainer.new()
    bottom_panel.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
    bottom_panel.offset_left = 18
    bottom_panel.offset_right = -18
    bottom_panel.offset_top = -112
    bottom_panel.offset_bottom = -10
    var bottom_style := StyleBoxFlat.new()
    bottom_style.bg_color = Color("#17191d")
    bottom_style.border_color = Color("#9b7948")
    bottom_style.set_border_width_all(1)
    bottom_style.set_corner_radius_all(4)
    bottom_style.content_margin_left = 12
    bottom_style.content_margin_right = 12
    bottom_style.content_margin_top = 6
    bottom_style.content_margin_bottom = 6
    bottom_panel.add_theme_stylebox_override("panel", bottom_style)
    root.add_child(bottom_panel)

    var bottom_layout := VBoxContainer.new()
    bottom_layout.add_theme_constant_override("separation", 4)
    bottom_panel.add_child(bottom_layout)

    message_label = Label.new()
    message_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    message_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    message_label.add_theme_font_size_override("font_size", 11)
    message_label.add_theme_color_override("font_color", Color("#c9c0b2"))
    bottom_layout.add_child(message_label)

    action_status_label = Label.new()
    action_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    action_status_label.add_theme_font_size_override("font_size", 10)
    action_status_label.add_theme_color_override("font_color", Color("#a8a092"))
    bottom_layout.add_child(action_status_label)

    var buttons := HBoxContainer.new()
    buttons.alignment = BoxContainer.ALIGNMENT_CENTER
    buttons.add_theme_constant_override("separation", 8)
    bottom_layout.add_child(buttons)

    move_button = make_button("MOVE", buttons, on_move_pressed)
    attack_button = make_button("ATTACK", buttons, attack)
    end_turn_button = make_button("END TURN", buttons, enemy_turn)
    back_button = make_button("STAGES", buttons, return_to_stages)
    stats_button = make_button("CHARACTER", buttons, toggle_stats_panel)

    special_button = make_button("WEAPON ABILITY", buttons, start_weapon_ability)
    special_button.custom_minimum_size = Vector2(170, 46)
    style_special_button(special_button)

    special_panel = PanelContainer.new()
    special_panel.visible = false
    root.add_child(special_panel)

    _build_battle_tutorial_ui()

    stats_menu = StatsMenuScript.new()
    stats_menu.name = "BattleStatsMenu"
    root.add_child(stats_menu)
    stats_menu.configure(selected_character, get_stats_menu_data())
    stats_menu.stats_changed.connect(on_stats_changed)


func make_button(
    label_text: String,
    parent: Node,
    callback: Callable
) -> Button:
    var button := Button.new()
    button.text = label_text
    button.custom_minimum_size = Vector2(125, 46)
    button.add_theme_font_size_override("font_size", 14)

    var normal := StyleBoxFlat.new()
    normal.bg_color = Color("#342b42")
    normal.border_color = Color("#665477")
    normal.set_border_width_all(1)
    normal.set_corner_radius_all(8)
    normal.content_margin_left = 10
    normal.content_margin_right = 10
    normal.content_margin_top = 7
    normal.content_margin_bottom = 7

    var hover := normal.duplicate() as StyleBoxFlat
    hover.bg_color = Color("#49395d")
    hover.border_color = Color("#b89add")

    var pressed := normal.duplicate() as StyleBoxFlat
    pressed.bg_color = Color("#211a2c")
    pressed.border_color = Color("#9b79d4")

    var disabled := normal.duplicate() as StyleBoxFlat
    disabled.bg_color = Color("#292431")
    disabled.border_color = Color("#403849")

    button.add_theme_stylebox_override("normal", normal)
    button.add_theme_stylebox_override("hover", hover)
    button.add_theme_stylebox_override("pressed", pressed)
    button.add_theme_stylebox_override("disabled", disabled)
    button.add_theme_color_override("font_color", Color("#f2eafa"))
    button.add_theme_color_override("font_hover_color", Color("#ffffff"))
    button.add_theme_color_override("font_pressed_color", Color("#d9c4f5"))
    button.add_theme_color_override("font_disabled_color", Color("#77717e"))

    button.pressed.connect(callback)
    parent.add_child(button)

    return button


func style_special_button(button: Button) -> void:
    var normal := StyleBoxFlat.new()
    normal.bg_color = Color("#7652a8")
    normal.border_color = Color("#c5a4f0")
    normal.set_border_width_all(2)
    normal.set_corner_radius_all(8)

    var hover := normal.duplicate() as StyleBoxFlat
    hover.bg_color = Color("#8b65bd")
    hover.border_color = Color("#eadbff")

    var pressed := normal.duplicate() as StyleBoxFlat
    pressed.bg_color = Color("#54377d")
    pressed.border_color = Color("#b895e5")

    var disabled := normal.duplicate() as StyleBoxFlat
    disabled.bg_color = Color("#342b40")
    disabled.border_color = Color("#574767")

    button.add_theme_stylebox_override("normal", normal)
    button.add_theme_stylebox_override("hover", hover)
    button.add_theme_stylebox_override("pressed", pressed)
    button.add_theme_stylebox_override("disabled", disabled)
    button.add_theme_color_override("font_color", Color("#ffffff"))
    button.add_theme_color_override("font_hover_color", Color("#ffffff"))
    button.add_theme_color_override("font_pressed_color", Color("#e6d5ff"))
    button.add_theme_color_override("font_disabled_color", Color("#8b8198"))


func toggle_stats_panel() -> void:
    if not is_instance_valid(stats_menu):
        return

    if stats_menu.is_open():
        stats_menu.close_menu()
    else:
        stats_menu.open_menu()


func update_interface() -> void:
    if not is_instance_valid(title_label):
        return

    title_label.text = "%s   /   %s" % [level_name.to_upper(), stage_name.to_upper()]
    player_name_label.text = selected_character.to_upper()
    player_level_label.text = "LEVEL %d   |   ATK %d" % [
        CharacterProgression.get_level(selected_character),
        player_attack
    ]
    player_health_text.text = "HP %d / %d" % [player_health, player_max_health]
    info_label.text = "ENEMIES %d / %d   |   DIFFICULTY %d" % [
        count_living_enemies(), enemies.size(), difficulty
    ]

    var health_ratio := 0.0
    if player_max_health > 0:
        health_ratio = clampf(float(player_health) / float(player_max_health), 0.0, 1.0)
    player_hp_bar.max_value = maxi(1, player_max_health)
    player_hp_bar.value = player_health

    var hp_color := Color("#6d9b65")
    if health_ratio <= 0.25:
        hp_color = Color("#b94f4b")
    elif health_ratio <= 0.5:
        hp_color = Color("#c49a51")
    var hp_fill := StyleBoxFlat.new()
    hp_fill.bg_color = hp_color
    player_hp_bar.add_theme_stylebox_override("fill", hp_fill)
    hp_warning_label.visible = health_ratio <= 0.25 and player_health > 0
    hp_warning_label.text = "CRITICAL HEALTH"

    if is_player_turn:
        turn_label.text = "YOUR TURN"
    else:
        var active_name := "ENEMY TURN"
        if active_enemy_index >= 0 and active_enemy_index < enemies.size():
            var active_unit := enemies[active_enemy_index]["unit"] as EnemyBase
            if active_unit != null:
                active_name = "%s'S TURN" % active_unit.display_name.to_upper()
        turn_label.text = active_name
    turn_label.add_theme_color_override("font_color", Color("#a8bd8a") if is_player_turn else Color("#c56d62"))

    var target_index := selected_enemy_index
    if target_index < 0 or target_index >= enemies.size():
        target_index = active_enemy_index
    var has_target := target_index >= 0 and target_index < enemies.size()
    enemy_panel.visible = has_target
    if has_target:
        var target_data: Dictionary = enemies[target_index]
        var target_unit := target_data["unit"] as EnemyBase
        if target_unit != null and target_unit.is_alive():
            enemy_name_label.text = target_unit.display_name
            enemy_hp_bar.max_value = maxi(1, target_unit.max_health)
            enemy_hp_bar.value = target_unit.health
            enemy_health_label.text = "HP %d / %d" % [target_unit.health, target_unit.max_health]
        else:
            enemy_panel.visible = false
    else:
        enemy_name_label.text = "No target selected"
        enemy_health_label.text = "Select an enemy"

    var move_text := "MOVE USED" if player_moved else "MOVE READY"
    var attack_text := "ATTACK USED" if player_attacked else "ATTACK READY"
    action_status_label.text = "%s   |   %s" % [move_text, attack_text]
    move_button.disabled = battle_over or not is_player_turn or player_moved
    attack_button.disabled = battle_over or not is_player_turn or player_attacked or get_adjacent_enemy_index() == -1

    var has_special := player_weapon_ability != "none" and not player_weapon_ability.is_empty()
    special_button.visible = has_special
    if has_special:
        special_button.text = get_weapon_ability_name().to_upper()
        special_button.disabled = battle_over or not is_player_turn or player_attacked or special_used or get_adjacent_enemy_index() == -1
    var combat_busy := is_instance_valid(combat) and bool(combat.get("turn_busy"))
    end_turn_button.disabled = battle_over or not is_player_turn or combat_busy
    stats_button.disabled = false
    queue_redraw()


# First battle tutorial

func _battle_tutorial_is_complete() -> bool:
    return StageData.has_completed_battle_tutorial()


func _save_battle_tutorial_complete() -> void:
    StageData.complete_battle_tutorial()


func _start_battle_tutorial_if_needed() -> void:
    while Dialogue.active:
        await Dialogue.finished
    
    if not stage_was_selected or battle_over:
        return

    if stage_index != 0 or StageData.has_completed_battle_tutorial():
        return

    tutorial_active = true
    tutorial_step = 0
    _update_battle_tutorial()


func _apply_first_battle_tutorial_enemy_stats() -> void:
    for enemy_data in enemies:
        var unit := enemy_data.get("unit") as EnemyBase
        if unit == null:
            continue

        unit.max_health = 40
        unit.health = 40
        unit.attack_damage = 5


func _build_battle_tutorial_ui() -> void:
    var root := ui_layer.get_child(0) as Control
    if not is_instance_valid(root):
        return

    tutorial_panel = PanelContainer.new()
    tutorial_panel.name = "BattleTutorialPanel"
    # Keep the tutorial card to the left of the battlefield so it never
    # covers the tiles the player needs to click.
    tutorial_panel.set_anchors_preset(Control.PRESET_TOP_LEFT)
    tutorial_panel.offset_left = 18
    tutorial_panel.offset_right = 318
    tutorial_panel.offset_top = 150
    tutorial_panel.offset_bottom = 292
    tutorial_panel.visible = false
    tutorial_panel.mouse_filter = Control.MOUSE_FILTER_STOP

    var panel_style := StyleBoxFlat.new()
    panel_style.bg_color = Color("#211d24")
    panel_style.border_color = Color("#c18a4a")
    panel_style.set_border_width_all(2)
    panel_style.set_corner_radius_all(4)
    panel_style.content_margin_left = 10
    panel_style.content_margin_right = 10
    panel_style.content_margin_top = 8
    panel_style.content_margin_bottom = 8
    tutorial_panel.add_theme_stylebox_override("panel", panel_style)
    root.add_child(tutorial_panel)

    var layout := VBoxContainer.new()
    layout.add_theme_constant_override("separation", 8)
    tutorial_panel.add_child(layout)

    tutorial_title = Label.new()
    tutorial_title.add_theme_font_size_override("font_size", 16)
    tutorial_title.add_theme_color_override("font_color", Color("#e4b45d"))
    tutorial_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    layout.add_child(tutorial_title)

    tutorial_text = Label.new()
    tutorial_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    tutorial_text.custom_minimum_size = Vector2(0, 54)
    tutorial_text.add_theme_font_size_override("font_size", 12)
    tutorial_text.add_theme_color_override("font_color", Color("#eee7d8"))
    layout.add_child(tutorial_text)

    tutorial_next_button = make_button("CONTINUE", layout, _on_battle_tutorial_button_pressed)
    tutorial_next_button.custom_minimum_size = Vector2(130, 32)
    tutorial_next_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER


func _update_battle_tutorial() -> void:
    if not tutorial_active or not is_instance_valid(tutorial_panel):
        return

    tutorial_panel.visible = true
    tutorial_next_button.visible = false

    match tutorial_step:
        0:
            tutorial_title.text = "BATTLE BASICS"
            tutorial_text.text = "This is the battlefield. You can move once and make one attack on your turn. We'll go through each action now."
            tutorial_next_button.text = "START"
            tutorial_next_button.visible = true
        1:
            tutorial_title.text = "1 / MOVE"
            tutorial_text.text = "Press MOVE, then click one of the blue highlighted tiles. Blue tiles show where your character can reach."
        2:
            tutorial_title.text = "2 / ATTACK"
            tutorial_text.text = "Press ATTACK, then click an enemy highlighted in red. You must be within your weapon's attack range."
        3:
            tutorial_title.text = "3 / END YOUR TURN"
            tutorial_text.text = "You've made your attack. Press END TURN to let each enemy take its turn. Your movement and attack become available again afterward."
        4:
            if player_weapon_ability == "none" or player_weapon_ability.is_empty():
                tutorial_step = 5
                _update_battle_tutorial()
                return
            tutorial_title.text = "4 / WEAPON SPECIAL"
            tutorial_text.text = "Your weapon has %s. Press its purple ability button, then select an enemy in range. You can use this special once per battle." % get_weapon_ability_name()
        5:
            tutorial_title.text = "BATTLE TUTORIAL COMPLETE"
            tutorial_text.text = "That's the combat loop. Each Imp drops 10 Grist. Return to your home base and use the Strife Deck to get your first weapon."
            tutorial_next_button.text = "FINISH"
            tutorial_next_button.visible = true


func _on_battle_tutorial_button_pressed() -> void:
    if not tutorial_active:
        return

    if tutorial_step == 0:
        tutorial_step = 1
        _update_battle_tutorial()
    elif tutorial_step == 5:
        _finish_battle_tutorial()


func _tutorial_action_completed(action: String) -> void:
    if not tutorial_active:
        return

    match action:
        "move":
            if tutorial_step == 1:
                tutorial_step = 2
                _update_battle_tutorial()
        "attack":
            if tutorial_step == 2:
                tutorial_step = 3
                _update_battle_tutorial()
        "end_turn":
            if tutorial_step == 3:
                tutorial_step = 4
                _update_battle_tutorial()
        "special":
            if tutorial_step == 4:
                tutorial_step = 5
                _update_battle_tutorial()
        "battle_won":
            if tutorial_step >= 1 and tutorial_step < 5:
                tutorial_step = 5
                _update_battle_tutorial()


func _finish_battle_tutorial() -> void:
    tutorial_active = false
    tutorial_panel.visible = false
    _save_battle_tutorial_complete()


# Input

func _input(event: InputEvent) -> void:
    if Dialogue.active:
        return
    
    if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F1:
        # DevMenu handles F1 itself; do not let battle controls consume it.
        return

    if event is InputEventMouseButton:
        if event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_UP:
            zoom_camera(1.12)

        elif event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
            zoom_camera(0.89)

    elif (
        event is InputEventMouseMotion
        and Input.is_mouse_button_pressed(MOUSE_BUTTON_MIDDLE)
    ):
        if is_instance_valid(camera):
            camera.position -= event.relative / camera.zoom.x
            get_viewport().set_input_as_handled()

    elif event is InputEventKey and event.pressed and not event.echo:
        if event.keycode == KEY_ESCAPE:
            if is_instance_valid(pause_menu):
                if not pause_menu.visible:
                    pause_menu.open_menu()
                    get_viewport().set_input_as_handled()

        elif event.keycode == KEY_R:
            fit_camera()


        elif event.keycode in [
            KEY_LEFT,
            KEY_RIGHT,
            KEY_UP,
            KEY_DOWN
        ]:
            camera.position += Vector2(
                float(
                    int(event.keycode == KEY_RIGHT)
                    - int(event.keycode == KEY_LEFT)
                ) * 40.0,
                float(
                    int(event.keycode == KEY_DOWN)
                    - int(event.keycode == KEY_UP)
                ) * 40.0
            )


func _unhandled_input(event: InputEvent) -> void:
    if Dialogue.active:
        return
        
    if not (
        event is InputEventMouseButton
        and event.button_index == MOUSE_BUTTON_LEFT
        and event.pressed
    ):
        return

    if is_instance_valid(stats_menu) and stats_menu.is_open():
        return

    var screen_pos := get_viewport().get_mouse_position()
    var screen_height := get_viewport_rect().size.y

    if screen_pos.y <= 90.0 or screen_pos.y >= screen_height - 115.0:
        return

    var tile: Vector2i = board.screen_to_tile(
    get_global_mouse_position()
)

    if is_inside_board(tile):
        selected_tile = tile
        var clicked_enemy_index := get_enemy_index_at_tile(tile)

        if attack_mode:
            if clicked_enemy_index == -1:
                message_label.text = "Click an enemy highlighted in red."
                queue_redraw()
                return

            var target_data: Dictionary = enemies[clicked_enemy_index]
            var target_unit := target_data["unit"] as EnemyBase

            if target_unit == null or not target_unit.is_alive():
                message_label.text = "That enemy cannot be targeted."
                return

            var distance := manhattan_distance(player_tile, target_data["tile"])
            if distance > player_attack_range:
                message_label.text = "That enemy is outside attack range."
                queue_redraw()
                return

            attack_mode = false
            selected_enemy_index = clicked_enemy_index

            combat.attack(clicked_enemy_index, using_weapon_ability)
            using_weapon_ability = false
            update_interface()
            queue_redraw()
            return

        if clicked_enemy_index != -1:
            selected_enemy_index = clicked_enemy_index
            var selected_unit := enemies[clicked_enemy_index]["unit"] as EnemyBase
            var enemy_distance := manhattan_distance(player_tile, enemies[clicked_enemy_index]["tile"])
            if enemy_distance <= player_attack_range:
                message_label.text = "%s selected. In attack range." % selected_unit.display_name
            else:
                message_label.text = "%s selected. Move closer to attack." % selected_unit.display_name
            queue_redraw()
            return

        selected_enemy_index = -1
        if move_mode or not player_moved:
            try_move_player(tile)

        queue_redraw()


# Saving and loading

func save_current_battle() -> void:
    if is_instance_valid(battle_save):
        battle_save.save_current_battle()


func restore_saved_battle(data: Dictionary) -> void:
    if is_instance_valid(battle_save):
        battle_save.restore_saved_battle(data)


func return_to_stages() -> void:
    save_current_battle()

    get_tree().change_scene_to_file(
        "res://scenes/stage_select.tscn"
    )


# Compatibility functions

func _apply_character_stats(heal_to_full: bool = false) -> void:
    apply_character_stats(heal_to_full)


func _get_stats_menu_data() -> Dictionary:
    return get_stats_menu_data()


func _update_interface() -> void:
    update_interface()


func _fit_camera() -> void:
    fit_camera()


func _set_terrain_style() -> void:
    set_terrain_style()


func _generate_battlefield() -> void:
    generate_battlefield()


func _is_inside_board(tile: Vector2i) -> bool:
    return is_inside_board(tile)


func _is_enemy_at(tile: Vector2i) -> bool:
    return is_enemy_at(tile)


func _get_adjacent_enemy_index() -> int:
    return get_adjacent_enemy_index()


func _find_enemy_path(
    start: Vector2i,
    goal: Vector2i,
    enemy_index: int
) -> Array[Vector2i]:
    return find_enemy_path(start, goal, enemy_index)


func _count_living_enemies() -> int:
    return count_living_enemies()


func _award_character_xp(amount: int) -> void:
    award_character_xp(amount)


func _create_enemy(requested_name: String) -> EnemyBase:
    return enemy_manager.call("_create_enemy", requested_name)


func _get_enemy_color(unit: EnemyBase) -> Color:
    return get_enemy_color(unit)


func _move_enemy_toward_player(
    start: Vector2i,
    move_range: int,
    enemy_index: int
) -> Vector2i:
    return move_enemy_toward_player(start, move_range, enemy_index)


func _complete_stage() -> void:
    complete_stage()


func _attack() -> void:
    attack()


func _enemy_turn() -> void:
    enemy_turn()


func _on_move_pressed() -> void:
    on_move_pressed()


func _try_move_player(destination: Vector2i) -> void:
    try_move_player(destination)


func _return_to_stages() -> void:
    return_to_stages()


func _toggle_stats_panel() -> void:
    toggle_stats_panel()


func _on_stats_changed() -> void:
    on_stats_changed()


func _manhattan_distance(a: Vector2i, b: Vector2i) -> int:
    return manhattan_distance(a, b)


func _get_directions() -> Array[Vector2i]:
    return get_directions()


func _find_path(
    start: Vector2i,
    goal: Vector2i
) -> Array[Vector2i]:
    return find_path(start, goal)


func _screen_to_tile(position: Vector2) -> Vector2i:
    return board.screen_to_tile(position)


func _zoom_camera(factor: float) -> void:
    zoom_camera(factor)


func _draw() -> void:
    pass
