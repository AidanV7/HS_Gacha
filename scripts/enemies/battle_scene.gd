extends Node2D

signal battle_finished(result: String)

const MOVE_RANGE := 4
const TILE_W := 64.0
const TILE_H := 32.0

const ImpScript = preload("res://scripts/enemies/imp.gd")
const ArcherScript = preload("res://scripts/enemies/archer.gd")
const SprinterScript = preload("res://scripts/enemies/sprinter.gd")
const LususBruteScript = preload("res://scripts/enemies/lusus_brute.gd")

# Stage settings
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
var stage_completed: bool = false
var map_seed: int = 1000

var map_rng := RandomNumberGenerator.new()

# Player
var player_health: int = 180
var player_max_health: int = 180
var player_attack: int = 75
var player_tile := Vector2i(2, 2)

# Battlefield
var enemies: Array[Dictionary] = []
var obstacles: Array[Vector2i] = []
var obstacle_styles: Dictionary = {}
var valid_tiles: Dictionary = {}

# Turn state
var player_moved := false
var player_attacked := false
var battle_over := false
var move_mode := false
var selected_tile := Vector2i(-1, -1)

# Interface
var camera: Camera2D
var ui_layer: CanvasLayer
var title_label: Label
var info_label: Label
var message_label: Label
var move_button: Button
var attack_button: Button
var end_turn_button: Button
var back_button: Button

# Colors
var background_color := Color("#191520")
var grid_color := Color("#93808d")
var tile_color := Color("#49404b")
var alternate_tile_color := Color("#5b4b56")
var obstacle_color := Color("#2c2734")

var setup_complete := false

# Animation + Grist
var player_sprite: CombatSprite
var grist_drops: Array[GristPickup] = []
var grist_hud: GristHud
var grist_rng := RandomNumberGenerator.new()
var pickup_sound: AudioStreamPlayer


func _ready() -> void:
    _build_camera()
    _build_interface()

    if SaveManager.load_on_next_battle:
        var saved_data: Dictionary = SaveManager.get_battle_data()
        SaveManager.load_on_next_battle = false

        if not saved_data.is_empty():
            restore_saved_battle(saved_data)
            return

    _set_terrain_style()
    _generate_battlefield()
    _update_interface()
    _fit_camera()
    queue_redraw()


func _build_camera() -> void:
    camera = Camera2D.new()
    camera.name = "BattleCamera"
    camera.position = Vector2.ZERO
    camera.enabled = true
    add_child(camera)
    camera.make_current()


func _fit_camera() -> void:
    if not is_instance_valid(camera):
        return

    var view := get_viewport_rect().size
    var board_width := float(map_columns + map_rows) * TILE_W * 0.5
    var board_height := float(map_columns + map_rows) * TILE_H * 0.5

    var available_width := maxf(320.0, view.x - 80.0)
    var available_height := maxf(240.0, view.y - 220.0)

    var zoom_x := available_width / board_width
    var zoom_y := available_height / board_height
    var zoom_value := clampf(minf(zoom_x, zoom_y), 0.25, 1.0)

    camera.zoom = Vector2(zoom_value, zoom_value)
    camera.position = Vector2.ZERO


func setup_stage(selected_stage: Variant) -> void:
    if not selected_stage is Dictionary:
        return

    stage_index = int(selected_stage.get("stage_index", 0))
    stage_name = str(selected_stage.get("name", "BATTLE"))
    level_name = str(selected_stage.get("level_name", "UNKNOWN LEVEL"))
    terrain = str(selected_stage.get("terrain", "ruins"))
    enemy_name = str(selected_stage.get("enemy", "Imp"))
    difficulty = maxi(1, int(selected_stage.get("difficulty", 1)))
    map_seed = int(selected_stage.get("map_seed", 1000))

    map_columns = clampi(int(selected_stage.get("map_columns", 10)), 10, 30)
    map_rows = clampi(int(selected_stage.get("map_rows", 8)), 8, 24)
    enemy_count = clampi(int(selected_stage.get("enemy_count", 1)), 1, 12)
    obstacle_density = clampf(
        float(selected_stage.get("obstacle_density", 0.0)),
        0.0,
        0.25
    )
    is_boss_stage = bool(selected_stage.get("is_boss", false))

    _clear_grist()
    stage_completed = false
    player_health = player_max_health
    player_tile = Vector2i(2, 2)
    player_moved = false
    player_attacked = false
    battle_over = false
    move_mode = false
    selected_tile = Vector2i(-1, -1)

    _set_terrain_style()
    _generate_battlefield()
    setup_complete = true

    if is_instance_valid(camera):
        _fit_camera()

    if is_instance_valid(title_label):
        _update_interface()

    queue_redraw()


func _create_enemy(requested_name: String) -> EnemyBase:
    var n := requested_name.to_lower()
    var script: Script = ImpScript

    if n.contains("archer") or n.contains("ranged"):
        script = ArcherScript
    elif n.contains("crawler") or n.contains("sprinter") or n.contains("quick"):
        script = SprinterScript
    elif n.contains("lusus") or n.contains("brute") or n.contains("tank"):
        script = LususBruteScript

    var unit := script.new() as EnemyBase

    if unit != null:
        if difficulty > 1:
            unit.max_health += (difficulty - 1) * 12
            unit.health = unit.max_health
            unit.attack_damage += (difficulty - 1) * 3

        if is_boss_stage:
            unit.max_health = int(float(unit.max_health) * 1.5)
            unit.health = unit.max_health
            unit.attack_damage = int(float(unit.attack_damage) * 1.25)

    return unit


func _get_enemy_pool() -> Array[String]:
    var pool: Array[String] = ["Imp"]

    if difficulty >= 2:
        pool.append("Archer")
        pool.append("Crawler")

    if difficulty >= 3:
        pool.append("Lusus Brute")

    if difficulty >= 4:
        pool.append("Lusus Brute")
        pool.append("Archer")

    return pool


func _get_enemy_for_spawn(spawn_index: int) -> String:
    var pool := _get_enemy_pool()

    if spawn_index == 0:
        return enemy_name

    if spawn_index < pool.size():
        return pool[spawn_index]

    return pool[map_rng.randi_range(0, pool.size() - 1)]


func _generate_battlefield() -> void:
    obstacles.clear()
    obstacle_styles.clear()
    enemies.clear()
    valid_tiles.clear()

    map_rng.seed = map_seed
    _generate_irregular_shape()

    for y in range(map_rows):
        for x in range(map_columns):
            var tile := Vector2i(x, y)

            if not valid_tiles.has(tile):
                continue

            if tile.distance_to(player_tile) < 3.5:
                continue

            if obstacle_density <= 0.0:
                continue

            if map_rng.randf() < obstacle_density:
                obstacles.append(tile)
                obstacle_styles[tile] = map_rng.randi_range(0, 2)

    for x in range(0, mini(7, map_columns)):
        for y in range(0, mini(6, map_rows)):
            var safe_tile := Vector2i(x, y)
            obstacles.erase(safe_tile)
            obstacle_styles.erase(safe_tile)

    _spawn_enemies()


func _generate_irregular_shape() -> void:
    for y in range(map_rows):
        for x in range(map_columns):
            var center_x := float(map_columns - 1) * 0.5
            var center_y := float(map_rows - 1) * 0.5
            var radius_x := maxf(1.0, float(map_columns) * 0.5)
            var radius_y := maxf(1.0, float(map_rows) * 0.5)

            var nx := (float(x) - center_x) / radius_x
            var ny := (float(y) - center_y) / radius_y

            var noise := (
                sin(float(x) * 1.17 + float(y) * 0.63) * 0.075
                + cos(float(y) * 1.41 - float(x) * 0.37) * 0.055
            )

            var inside := nx * nx + ny * ny < 0.86 + noise

            match terrain.to_lower():
                "deep", "water", "ocean":
                    inside = inside and not (
                        (x < map_columns * 0.2 and y < map_rows * 0.2)
                        or (x > map_columns * 0.8 and y > map_rows * 0.8)
                    )
                "forest":
                    inside = inside and not (
                        (x < map_columns * 0.2 and y > map_rows * 0.8)
                        or (x > map_columns * 0.8 and y < map_rows * 0.2)
                    )
                _:
                    inside = inside and not (
                        (x < map_columns * 0.2 and y > map_rows * 0.8)
                        or (x > map_columns * 0.85 and y < map_rows * 0.2)
                    )

            if inside:
                valid_tiles[Vector2i(x, y)] = true

    for x in range(0, mini(7, map_columns)):
        for y in range(0, mini(6, map_rows)):
            valid_tiles[Vector2i(x, y)] = true


func _spawn_enemies() -> void:
    var spawned := 0

    for i in range(enemy_count):
        var chosen := _get_enemy_for_spawn(i)
        var candidates: Array[Vector2i] = []

        for value in valid_tiles.keys():
            var tile: Vector2i = value

            if obstacles.has(tile):
                continue
            if tile == player_tile:
                continue
            if _is_enemy_at(tile):
                continue

            var minimum_distance := 4
            if map_columns >= 18:
                minimum_distance = 6

            if _manhattan_distance(player_tile, tile) < minimum_distance:
                continue

            candidates.append(tile)

        if candidates.is_empty():
            push_warning("No available spawn tile for enemy %d." % i)
            continue

        var unit := _create_enemy(chosen)
        if unit != null:
            var chosen_tile: Vector2i = candidates[
                map_rng.randi_range(0, candidates.size() - 1)
            ]
            enemies.append({"unit": unit, "tile": chosen_tile})
            spawned += 1

    if spawned == 0:
        push_warning("No enemies spawned in stage: " + stage_name)


func _set_terrain_style() -> void:
    match terrain.to_lower():
        "forest":
            tile_color = Color("#294638")
            alternate_tile_color = Color("#355440")
            grid_color = Color("#66836b")
            obstacle_color = Color("#172e28")
            background_color = Color("#101e1a")
        "deep", "water", "ocean":
            tile_color = Color("#24445e")
            alternate_tile_color = Color("#2e536e")
            grid_color = Color("#6289a1")
            obstacle_color = Color("#172d43")
            background_color = Color("#111d2b")
        _:
            tile_color = Color("#49404b")
            alternate_tile_color = Color("#5b4b56")
            grid_color = Color("#93808d")
            obstacle_color = Color("#2c2734")
            background_color = Color("#191520")


func _build_interface() -> void:
    ui_layer = CanvasLayer.new()
    ui_layer.name = "BattleUI"
    add_child(ui_layer)

    var root := Control.new()
    root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    root.mouse_filter = Control.MOUSE_FILTER_IGNORE
    ui_layer.add_child(root)

    var top := VBoxContainer.new()
    top.set_anchors_preset(Control.PRESET_TOP_WIDE)
    top.offset_left = 16
    top.offset_right = -16
    top.offset_top = 10
    top.offset_bottom = 90
    top.add_theme_constant_override("separation", 2)
    root.add_child(top)

    title_label = Label.new()
    title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    title_label.add_theme_font_size_override("font_size", 24)
    top.add_child(title_label)

    info_label = Label.new()
    info_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    top.add_child(info_label)

    var bottom := VBoxContainer.new()
    bottom.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
    bottom.offset_left = 12
    bottom.offset_right = -12
    bottom.offset_top = -108
    bottom.offset_bottom = -10
    bottom.add_theme_constant_override("separation", 5)
    root.add_child(bottom)

    message_label = Label.new()
    message_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    message_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    bottom.add_child(message_label)

    var buttons := HBoxContainer.new()
    buttons.alignment = BoxContainer.ALIGNMENT_CENTER
    buttons.add_theme_constant_override("separation", 10)
    bottom.add_child(buttons)

    grist_hud = GristHud.new()
    grist_hud.position = Vector2(16, 8)
    root.add_child(grist_hud)

    pickup_sound = AudioStreamPlayer.new()
    pickup_sound.stream = _make_pickup_sound()
    pickup_sound.volume_db = -8.0
    add_child(pickup_sound)

    move_button = _make_button("MOVE", buttons, _on_move_pressed)
    attack_button = _make_button("ATTACK", buttons, _attack)
    end_turn_button = _make_button("END TURN", buttons, _enemy_turn)
    back_button = _make_button("BACK TO STAGES", buttons, _return_to_stages)


func _make_button(label_text: String, parent: Node, callback: Callable) -> Button:
    var button := Button.new()
    button.text = label_text
    button.custom_minimum_size = Vector2(125, 42)
    button.pressed.connect(callback)
    parent.add_child(button)
    return button


func _input(event: InputEvent) -> void:
    if event is InputEventMouseButton:
        if event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_UP:
            _zoom_camera(1.12)
        elif event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
            _zoom_camera(0.89)

    elif event is InputEventMouseMotion and Input.is_mouse_button_pressed(MOUSE_BUTTON_MIDDLE):
        if is_instance_valid(camera):
            camera.position -= event.relative / camera.zoom.x
            get_viewport().set_input_as_handled()

    elif event is InputEventKey and event.pressed and not event.echo:
        if event.keycode == KEY_R:
            _fit_camera()
        elif event.keycode == KEY_ESCAPE:
            _return_to_stages()
        elif (
            event.keycode == KEY_LEFT
            or event.keycode == KEY_RIGHT
            or event.keycode == KEY_UP
            or event.keycode == KEY_DOWN
        ):
            camera.position += Vector2(
                float(int(event.keycode == KEY_RIGHT) - int(event.keycode == KEY_LEFT)) * 40.0,
                float(int(event.keycode == KEY_DOWN) - int(event.keycode == KEY_UP)) * 40.0
            )


func _zoom_camera(factor: float) -> void:
    if not is_instance_valid(camera):
        return

    var z := clampf(camera.zoom.x * factor, 0.25, 1.8)
    camera.zoom = Vector2(z, z)


func _draw() -> void:
    draw_rect(
        Rect2(Vector2(-5000, -5000), Vector2(10000, 10000)),
        background_color
    )

    for y in range(map_rows):
        for x in range(map_columns):
            var tile := Vector2i(x, y)

            if not valid_tiles.has(tile):
                continue

            var points := _tile_polygon(tile)
            var color: Color = tile_color if (x + y) % 2 == 0 else alternate_tile_color

            if tile == selected_tile:
                color = Color("#88783f")

            draw_colored_polygon(points, color)
            draw_polyline(
                PackedVector2Array([
                    points[0], points[1], points[2], points[3], points[0]
                ]),
                grid_color,
                1.0
            )

    _draw_obstacles()
    _draw_character(player_tile, Color("#62d6d0"), "YOU", player_sprite == null)

    for enemy in enemies:
        var unit := enemy["unit"] as EnemyBase
        if unit != null and unit.is_alive():
            _draw_character(
                enemy["tile"],
                _get_enemy_color(unit),
                unit.display_name,
                not enemy.has("sprite")
            )


func _tile_center(tile: Vector2i) -> Vector2:
    var origin := Vector2(
        -float(map_columns - map_rows) * TILE_W * 0.25,
        -float(map_columns + map_rows) * TILE_H * 0.25
    )

    return origin + Vector2(
        float(tile.x - tile.y) * TILE_W * 0.5,
        float(tile.x + tile.y) * TILE_H * 0.5
    )


func _tile_polygon(tile: Vector2i) -> PackedVector2Array:
    var c := _tile_center(tile)
    return PackedVector2Array([
        c + Vector2(0, -TILE_H * 0.5),
        c + Vector2(TILE_W * 0.5, 0),
        c + Vector2(0, TILE_H * 0.5),
        c + Vector2(-TILE_W * 0.5, 0)
    ])


func _draw_obstacles() -> void:
    for tile in obstacles:
        var c := _tile_center(tile)
        draw_colored_polygon(_tile_polygon(tile), obstacle_color)
        var style := int(obstacle_styles.get(tile, 0))

        if terrain.to_lower() == "forest":
            draw_colored_polygon(
                PackedVector2Array([
                    c + Vector2(-16, 0),
                    c + Vector2(0, -45 - style * 4),
                    c + Vector2(16, 0)
                ]),
                Color("#183327")
            )
            draw_rect(Rect2(c + Vector2(-4, 0), Vector2(8, 10)), Color("#59402c"))

        elif terrain.to_lower() in ["deep", "water", "ocean"]:
            draw_circle(c + Vector2(0, -7), 13.0 + float(style) * 2.0, Color("#152a40"))
            draw_arc(c + Vector2(0, -7), 14.0, 0.0, TAU, 16, Color("#638ca4"), 2.0)

        else:
            draw_rect(Rect2(c + Vector2(-10, -25), Vector2(20, 25)), Color("#292430"))
            draw_line(c + Vector2(-10, -25), c + Vector2(0, -32), grid_color, 2.0)


func _draw_character(
    tile: Vector2i,
    character_color: Color,
    label_text: String,
    draw_body: bool = true
) -> void:
    var c := _tile_center(tile)

    draw_colored_polygon(
        PackedVector2Array([
            c + Vector2(-19, 0),
            c + Vector2(0, 9),
            c + Vector2(19, 0),
            c + Vector2(0, -9)
        ]),
        Color("#111019")
    )

    var label_y := -40.0
    if draw_body:
        draw_circle(c + Vector2(0, -19), 13, character_color)
        draw_circle(c + Vector2(-4, -21), 2.5, Color.WHITE)
        draw_circle(c + Vector2(4, -21), 2.5, Color.WHITE)
    else:
        label_y = -78.0

    draw_string(
        ThemeDB.fallback_font,
        c + Vector2(-45, label_y),
        label_text,
        HORIZONTAL_ALIGNMENT_CENTER,
        90,
        12,
        Color.WHITE
    )


func _get_enemy_color(unit: EnemyBase) -> Color:
    if unit is ArcherScript:
        return Color("#e6c15a")
    if unit is SprinterScript:
        return Color("#9be36a")
    if unit is LususBruteScript:
        return Color("#b27bea")
    return Color("#e86a78")


func _unhandled_input(event: InputEvent) -> void:
    if (
        event is InputEventMouseButton
        and event.button_index == MOUSE_BUTTON_LEFT
        and event.pressed
    ):
        if _try_collect_grist(get_global_mouse_position()):
            get_viewport().set_input_as_handled()
            return

        var screen_pos := get_viewport().get_mouse_position()
        var screen_height := get_viewport_rect().size.y

        if screen_pos.y <= 90.0 or screen_pos.y >= screen_height - 115.0:
            return

        var tile := _screen_to_tile(get_global_mouse_position())

        if _is_inside_board(tile):
            selected_tile = tile

            if move_mode or not player_moved:
                _try_move_player(tile)

            queue_redraw()


func _screen_to_tile(position: Vector2) -> Vector2i:
    var origin := Vector2(
        -float(map_columns - map_rows) * TILE_W * 0.25,
        -float(map_columns + map_rows) * TILE_H * 0.25
    )

    var local := position - origin
    var gx := local.x / TILE_W + local.y / TILE_H
    var gy := local.y / TILE_H - local.x / TILE_W
    return Vector2i(roundi(gx), roundi(gy))


func _is_inside_board(tile: Vector2i) -> bool:
    return valid_tiles.has(tile)


func _get_directions() -> Array[Vector2i]:
    return [
        Vector2i(1, 0),
        Vector2i(-1, 0),
        Vector2i(0, 1),
        Vector2i(0, -1)
    ]


func _manhattan_distance(a: Vector2i, b: Vector2i) -> int:
    return absi(a.x - b.x) + absi(a.y - b.y)


func _find_path(start: Vector2i, goal: Vector2i) -> Array[Vector2i]:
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

        for direction in _get_directions():
            var next: Vector2i = current + direction

            if not _is_inside_board(next):
                continue
            if obstacles.has(next) or visited.has(next):
                continue

            visited[next] = true
            came_from[next] = current
            frontier.append(next)

    return []


func _on_move_pressed() -> void:
    if battle_over:
        return

    if player_moved:
        message_label.text = "You have already moved this turn."
    else:
        move_mode = true
        message_label.text = "Click a tile within 4 spaces to move."


func _try_move_player(destination: Vector2i) -> void:
    if battle_over:
        return
    if destination == player_tile:
        return
    if not _is_inside_board(destination):
        message_label.text = "That tile is outside the battlefield."
        return
    if obstacles.has(destination):
        message_label.text = "An obstacle blocks that tile."
        return
    if _is_enemy_at(destination):
        message_label.text = "You cannot move onto an enemy."
        return
    if _manhattan_distance(player_tile, destination) > MOVE_RANGE:
        message_label.text = "You can move up to %d tiles." % MOVE_RANGE
        return

    var path := _find_path(player_tile, destination)
    if path.is_empty() or path.size() - 1 > MOVE_RANGE:
        message_label.text = "No clear route reaches that tile."
        return

    player_tile = destination
    player_moved = true
    move_mode = false
    selected_tile = destination
    message_label.text = "Moved. Attack or end your turn."
    _move_sprite(player_sprite, destination, 0.35)

    _update_interface()
    save_current_battle()
    queue_redraw()


func _is_enemy_at(tile: Vector2i) -> bool:
    for enemy in enemies:
        var unit := enemy["unit"] as EnemyBase
        if unit != null and unit.is_alive() and enemy["tile"] == tile:
            return true
    return false


func _get_adjacent_enemy_index() -> int:
    var best := -1
    var best_distance := 999

    for i in range(enemies.size()):
        var unit := enemies[i]["unit"] as EnemyBase
        if unit == null or not unit.is_alive():
            continue

        var distance := _manhattan_distance(player_tile, enemies[i]["tile"])
        if distance <= 1 and distance < best_distance:
            best = i
            best_distance = distance

    return best


func _attack() -> void:
    if battle_over or player_attacked:
        return

    var index := _get_adjacent_enemy_index()
    if index == -1:
        message_label.text = "Move next to an enemy to attack."
        return

    var unit := enemies[index]["unit"] as EnemyBase
    unit.take_damage(player_attack)
    player_attacked = true

    if player_sprite != null:
        player_sprite.play_action("attack")
    var target_sprite := enemies[index].get("sprite") as CombatSprite
    if target_sprite != null:
        target_sprite.play_action("hit" if unit.is_alive() else "death")
    if not unit.is_alive():
        _drop_grist(unit, enemies[index]["tile"])

    if not unit.is_alive():
        message_label.text = "You defeated %s!" % unit.display_name
    else:
        message_label.text = "You dealt %d damage to %s." % [
            player_attack,
            unit.display_name
        ]

    if _count_living_enemies() == 0:
        _complete_stage()

    _update_interface()
    save_current_battle()
    queue_redraw()


func _enemy_turn() -> void:
    if battle_over:
        return

    var messages: Array[String] = []

    for i in range(enemies.size()):
        var unit := enemies[i]["unit"] as EnemyBase
        if unit == null or not unit.is_alive():
            continue

        var pos: Vector2i = enemies[i]["tile"]
        var distance := _manhattan_distance(player_tile, pos)

        var moved_visually := false
        if distance > unit.attack_range:
            pos = _move_enemy_toward_player(pos, unit.move_range, i)
            moved_visually = pos != enemies[i]["tile"]
            enemies[i]["tile"] = pos
            distance = _manhattan_distance(player_tile, pos)

        var enemy_sprite := enemies[i].get("sprite") as CombatSprite
        if moved_visually:
            _move_sprite(
                enemy_sprite,
                pos,
                0.15 + 0.1 * float(unit.move_range),
                "attack" if distance <= unit.attack_range else ""
            )
        elif distance <= unit.attack_range and enemy_sprite != null:
            enemy_sprite.play_action("attack")

        if distance <= unit.attack_range:
            player_health = maxi(0, player_health - unit.attack_damage)
            if player_sprite != null:
                var delay := (0.15 + 0.1 * float(unit.move_range) if moved_visually else 0.0) + 0.25
                var dead_now := player_health <= 0
                get_tree().create_timer(delay).timeout.connect(
                    func():
                        if is_instance_valid(player_sprite):
                            player_sprite.play_action("death" if dead_now else "hit")
                )
            messages.append("%s attacked for %d damage." % [
                unit.display_name,
                unit.attack_damage
            ])

        if player_health <= 0:
            break

    if player_health <= 0:
        battle_over = true
        message_label.text = "Defeat! You were overwhelmed."
    elif _count_living_enemies() == 0:
        _complete_stage()
    else:
        player_moved = false
        player_attacked = false
        move_mode = false
        message_label.text = (
            " ".join(messages)
            if not messages.is_empty()
            else "The enemies advance. Your turn."
        )

    _update_interface()
    save_current_battle()
    queue_redraw()


func _complete_stage() -> void:
    if stage_completed:
        return

    stage_completed = true
    battle_over = true
    message_label.text = "Victory! You defeated every enemy."

    StageData.unlock_next_stage(stage_index)
    save_current_battle()
    _update_interface()


func _move_enemy_toward_player(
    start: Vector2i,
    move_range: int,
    enemy_index: int
) -> Vector2i:
    var current := start

    for _step in range(move_range):
        var path := _find_enemy_path(current, player_tile, enemy_index)
        if path.size() < 2:
            break

        current = path[1]
        if _manhattan_distance(current, player_tile) <= 1:
            break

    return current


func _find_enemy_path(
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

        for direction in _get_directions():
            var next: Vector2i = current + direction

            if not _is_inside_board(next):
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


func _count_living_enemies() -> int:
    var count := 0
    for enemy in enemies:
        var unit := enemy["unit"] as EnemyBase
        if unit != null and unit.is_alive():
            count += 1
    return count


func _update_interface() -> void:
    if not is_instance_valid(title_label):
        return

    _ensure_sprites()

    title_label.text = "LEVEL: %s  |  %s" % [level_name, stage_name]
    title_label.add_theme_color_override("font_color", Color("#f0e5f0"))

    info_label.text = (
		"YOU: %d/%d HP   |   ENEMIES: %d/%d   |   "
        + "DIFFICULTY: %d   |   MAP: %dx%d"
    ) % [
        player_health,
        player_max_health,
        _count_living_enemies(),
        enemies.size(),
        difficulty,
        map_columns,
        map_rows
    ]

    move_button.disabled = battle_over or player_moved
    attack_button.disabled = (
        battle_over
        or player_attacked
        or _get_adjacent_enemy_index() == -1
    )
    end_turn_button.disabled = battle_over

    queue_redraw()


# ------------------------------------------------------------
# SAVE AND LOAD
# ------------------------------------------------------------

func save_current_battle() -> void:
    var enemy_saves: Array[Dictionary] = []

    for enemy in enemies:
        var unit := enemy["unit"] as EnemyBase
        if unit == null:
            continue

        var tile: Vector2i = enemy["tile"]
        enemy_saves.append({
            "name": unit.display_name,
            "health": unit.health,
            "max_health": unit.max_health,
            "attack_damage": unit.attack_damage,
            "move_range": unit.move_range,
            "attack_range": unit.attack_range,
            "x": tile.x,
            "y": tile.y
        })

    var obstacle_saves: Array[Dictionary] = []
    for tile in obstacles:
        obstacle_saves.append({
            "x": tile.x,
            "y": tile.y,
            "style": int(obstacle_styles.get(tile, 0))
        })

    var data: Dictionary = {
        "stage_index": stage_index,
        "stage_name": stage_name,
        "level_name": level_name,
        "terrain": terrain,
        "enemy_name": enemy_name,
        "difficulty": difficulty,
        "map_seed": map_seed,
        "map_columns": map_columns,
        "map_rows": map_rows,
        "enemy_count": enemy_count,
        "obstacle_density": obstacle_density,
        "is_boss_stage": is_boss_stage,
        "player_health": player_health,
        "player_max_health": player_max_health,
        "player_attack": player_attack,
        "player_x": player_tile.x,
        "player_y": player_tile.y,
        "player_moved": player_moved,
        "player_attacked": player_attacked,
        "battle_over": battle_over,
        "stage_completed": stage_completed,
        "enemies": enemy_saves,
        "obstacles": obstacle_saves,
        "grist_drops": _grist_save_data()
    }

    SaveManager.save_battle(data)


func restore_saved_battle(data: Dictionary) -> void:
    stage_index = int(data.get("stage_index", 0))
    stage_name = str(data.get("stage_name", "BATTLE"))
    level_name = str(data.get("level_name", "UNKNOWN LEVEL"))
    terrain = str(data.get("terrain", "ruins"))
    enemy_name = str(data.get("enemy_name", "Imp"))
    difficulty = int(data.get("difficulty", 1))
    map_seed = int(data.get("map_seed", 1000))
    map_columns = clampi(int(data.get("map_columns", 10)), 10, 30)
    map_rows = clampi(int(data.get("map_rows", 8)), 8, 24)
    enemy_count = int(data.get("enemy_count", 1))
    obstacle_density = float(data.get("obstacle_density", 0.0))
    is_boss_stage = bool(data.get("is_boss_stage", false))

    player_max_health = int(data.get("player_max_health", 180))
    player_health = clampi(
        int(data.get("player_health", player_max_health)),
        0,
        player_max_health
    )
    player_attack = int(data.get("player_attack", 75))
    player_tile = Vector2i(
        int(data.get("player_x", 2)),
        int(data.get("player_y", 2))
    )

    player_moved = bool(data.get("player_moved", false))
    player_attacked = bool(data.get("player_attacked", false))
    battle_over = bool(data.get("battle_over", false))
    stage_completed = bool(data.get("stage_completed", false))
    move_mode = false
    selected_tile = Vector2i(-1, -1)

    _set_terrain_style()
    _generate_battlefield()

    # Restore the exact obstacle positions.
    obstacles.clear()
    obstacle_styles.clear()

    var obstacle_data_list: Array = data.get("obstacles", [])
    for obstacle_data in obstacle_data_list:
        var tile := Vector2i(
            int(obstacle_data.get("x", 0)),
            int(obstacle_data.get("y", 0))
        )
        obstacles.append(tile)
        obstacle_styles[tile] = int(obstacle_data.get("style", 0))

    # Restore enemy health and positions.
    enemies.clear()
    var enemy_data_list: Array = data.get("enemies", [])

    for enemy_data in enemy_data_list:
        var unit := _create_enemy(str(enemy_data.get("name", "Imp")))
        if unit == null:
            continue

        unit.max_health = int(enemy_data.get("max_health", 100))
        unit.health = clampi(
            int(enemy_data.get("health", unit.max_health)),
            0,
            unit.max_health
        )
        unit.attack_damage = int(enemy_data.get("attack_damage", 15))
        unit.move_range = int(enemy_data.get("move_range", 1))
        unit.attack_range = int(enemy_data.get("attack_range", 1))

        var tile := Vector2i(
            int(enemy_data.get("x", 0)),
            int(enemy_data.get("y", 0))
        )

        enemies.append({"unit": unit, "tile": tile})

    _clear_grist()
    for drop in data.get("grist_drops", []):
        _spawn_pickup(
            str(drop.get("type", "build")),
            Vector2(float(drop.get("x", 0)), float(drop.get("y", 0))),
            false
        )

    setup_complete = true
    _update_interface()
    _fit_camera()
    queue_redraw()


func _return_to_stages() -> void:
    save_current_battle()
    get_tree().change_scene_to_file("res://scenes/stage_select.tscn")


# ------------------------------------------------------------
# ANIMATION SPRITES (spritesheets from assets/enemies/)
# ------------------------------------------------------------

func _ensure_sprites() -> void:
    # Player
    if player_sprite == null:
        var pdata := SpriteLoader.load_frames("player")
        if not pdata.is_empty():
            player_sprite = CombatSprite.new()
            add_child(player_sprite)
            player_sprite.setup(pdata)
            player_sprite.position = _tile_center(player_tile)
            player_sprite.z_index = player_tile.x + player_tile.y + 1

    # Enemies: create missing sprites, free orphaned ones.
    var live_sprites: Array = []
    for enemy in enemies:
        var unit := enemy["unit"] as EnemyBase
        if unit == null:
            continue
        if enemy.has("sprite"):
            live_sprites.append(enemy["sprite"])
            continue
        if not unit.is_alive():
            continue
        var data := SpriteLoader.load_frames(unit.display_name)
        if data.is_empty():
            continue
        var cs := CombatSprite.new()
        add_child(cs)
        cs.setup(data)
        cs.position = _tile_center(enemy["tile"])
        cs.z_index = enemy["tile"].x + enemy["tile"].y + 1
        enemy["sprite"] = cs
        live_sprites.append(cs)

    for child in get_children():
        if child is CombatSprite and child != player_sprite and not live_sprites.has(child):
            child.queue_free()


func _move_sprite(cs: CombatSprite, tile: Vector2i, duration: float, then_action: String = "") -> void:
    if cs == null:
        return
    cs.z_index = tile.x + tile.y + 1
    cs.move_to(_tile_center(tile), duration, then_action)


# ------------------------------------------------------------
# GRIST
# ------------------------------------------------------------

func _drop_grist(unit: EnemyBase, tile: Vector2i) -> void:
    var center := _tile_center(tile)
    for type in Grist.roll_drops(unit.display_name, grist_rng):
        var angle := grist_rng.randf() * TAU
        var dist := grist_rng.randf_range(12.0, 26.0)
        var rest := center + Vector2(cos(angle), sin(angle) * 0.5) * dist
        _spawn_pickup(type, rest, true, center + Vector2(0, -10))


func _spawn_pickup(type: String, rest: Vector2, animate: bool, from: Vector2 = Vector2.ZERO) -> void:
    if not Grist.TYPES.has(type):
        return
    var pickup := GristPickup.new()
    add_child(pickup)
    pickup.setup(type, from if animate else rest, rest, animate)
    grist_drops.append(pickup)


func _try_collect_grist(point: Vector2) -> bool:
    for i in range(grist_drops.size() - 1, -1, -1):
        var pickup := grist_drops[i]
        if not is_instance_valid(pickup):
            grist_drops.remove_at(i)
            continue
        if pickup.hit_test(point):
            if pickup.collect():
                grist_drops.remove_at(i)
                if is_instance_valid(pickup_sound):
                    pickup_sound.pitch_scale = randf_range(0.95, 1.2)
                    pickup_sound.play()
                save_current_battle()
            return true
    return false


func _clear_grist() -> void:
    for pickup in grist_drops:
        if is_instance_valid(pickup):
            pickup.queue_free()
    grist_drops.clear()


func _grist_save_data() -> Array[Dictionary]:
    var result: Array[Dictionary] = []
    for pickup in grist_drops:
        if is_instance_valid(pickup) and not pickup.collected:
            result.append({
                "type": pickup.grist_type,
                "x": pickup.position.x,
                "y": pickup.position.y
            })
    return result


func _make_pickup_sound() -> AudioStreamWAV:
    var rate := 22050
    var count := int(rate * 0.12)
    var bytes := PackedByteArray()
    bytes.resize(count * 2)
    for i in range(count):
        var t := float(i) / float(rate)
        var env := 1.0 - float(i) / float(count)
        var freq := 700.0 + 900.0 * (float(i) / float(count))
        var v := int(sin(TAU * freq * t) * env * 9000.0)
        bytes.encode_s16(i * 2, v)
    var wav := AudioStreamWAV.new()
    wav.format = AudioStreamWAV.FORMAT_16_BITS
    wav.mix_rate = rate
    wav.data = bytes
    return wav
