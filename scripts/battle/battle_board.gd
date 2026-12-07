extends Node2D

const TILE_W := 64.0
const TILE_H := 32.0
const MOVE_SPEED := 140.0

const CHARACTER_SPRITES := {
    "john": "res://combat assets/sprites/frames/john.tres",
    "rose": "res://combat assets/sprites/frames/rose.tres",
    "imp": "res://combat assets/sprites/frames/imp.tres",
    "archer-kind": "res://combat assets/sprites/frames/bask.tres",
    "basilisk": "res://combat assets/sprites/frames/bask.tres",
    "lusus brute": "res://combat assets/sprites/frames/ogre.tres",
    "ogre": "res://combat assets/sprites/frames/ogre.tres",
}

# Set this to true if the sprite sheet faces left.
const LEFT_FACING_SPRITES := {
    "imp": true,
    "archer-kind": true,
    "basilisk": true,
    "lusus brute": true,
    "ogre": true,
}

# Adjust this value to match the sprite size.
const CHARACTER_SCALES := {
    "john": Vector2(0.5, 0.5),
    "rose": Vector2(0.5, 0.5),
    "imp": Vector2(0.5, 0.5),
    "archer-kind": Vector2(0.5, 0.5),
    "basilisk": Vector2(0.5, 0.5),
    "lusus brute": Vector2(0.5, 0.5),
    "ogre": Vector2(0.5, 0.5),
}

# Set the paths to your effect scenes here.
const VFX_SPRITES := {
    "rose_explosion": "res://combat assets/sprites/frames/explosion.tres",
    "fireball": "res://combat assets/sprites/frames/fireball.tres",
}

# Copy the supplied MP3 files into res://audio/sfx/combat/ using these names.
const ATTACK_AUDIO := {
	"spell_cast": "res://audio/sfx/combat/spell_cast.mp3",
	"energy": "res://audio/sfx/combat/energy_attack.mp3",
	"earth": "res://audio/sfx/combat/earth_attack.mp3",
	"fire": "res://audio/sfx/combat/fire_attack.mp3",
	"fast": "res://audio/sfx/combat/fast_attack.mp3",
	"monster": "res://audio/sfx/combat/monster_attack.mp3",
	"large_monster": "res://audio/sfx/combat/large_moster_attack.mp3",
}

const BASILISK_PROJECTILE_CONFIG := {
    "type": "projectile",
    "projectile_vfx": "fireball",
    "spawn_offset": Vector2(18.0, -22.0), # +X = in front of sprite, -Y = higher up
    "projectile_faces_left": true,        # Change to false if your fireball art points RIGHT
    "projectile_speed": 360.0,
    "impact_vfx": "",                     # Optional separate impact .tres key
    "scale": Vector2(0.5, 0.5),
}

# Only add ranged units here.
const ATTACK_EFFECTS := {
    "rose": {
        "type": "attack_impact",
        "impact_vfx": "rose_explosion",
        "fallback_attacker_anim": "explosion", # Also checks inside rose.tres if no separate file exists
        "impact_offset": Vector2(0.0, 0.0),
        "scale": Vector2(1.0, 1.0),
    },
    "archer-kind": BASILISK_PROJECTILE_CONFIG,
    "basilisk": BASILISK_PROJECTILE_CONFIG,
}

const DEFAULT_SPRITE_SCALE := Vector2(1.0, 1.0)
const LABEL_Y_OFFSET := -126.0

var battle: Node2D

var previous_player_tile := Vector2i(-999, -999)
var previous_player_health := -1
var previous_enemy_state := ""
var previous_character := ""
var previous_turn_state := ""
var previous_highlight_state := ""

var sprite_container: Node2D
var vfx_container: Node2D
var player_sprite: AnimatedSprite2D
var enemy_sprites: Dictionary = {}
var loaded_frames: Dictionary = {}
var loaded_vfx: Dictionary = {}

var unit_tiles: Dictionary = {}
var move_tweens: Dictionary = {}
var animating_units: Dictionary = {}

func _ready() -> void:
    add_to_group("battle_board")

func setup(battle_scene: Node2D) -> void:
    battle = battle_scene
    position = Vector2.ZERO
    add_to_group("battle_board")

    if not is_instance_valid(sprite_container):
        sprite_container = Node2D.new()
        sprite_container.name = "CharacterSprites"
        sprite_container.y_sort_enabled = true
        add_child(sprite_container)

    if not is_instance_valid(vfx_container):
        vfx_container = Node2D.new()
        vfx_container.name = "VFXContainer"
        vfx_container.z_index = 10
        add_child(vfx_container)

    if is_instance_valid(battle):
        previous_player_tile = battle.get("player_tile")
        previous_player_health = int(battle.get("player_health"))
        previous_enemy_state = get_enemy_state()
        previous_character = str(battle.get("selected_character"))
        previous_turn_state = "%s:%d" % [str(battle.get("is_player_turn")), int(battle.get("active_enemy_index"))]
        previous_highlight_state = get_highlight_state()
        _sync_character_sprites()

func _process(_delta: float) -> void:
    if not is_instance_valid(battle):
        return

    var current_player_tile: Vector2i = battle.get("player_tile")
    var current_player_health := int(battle.get("player_health"))
    var current_enemy_state := get_enemy_state()
    var current_character := str(battle.get("selected_character"))
    var current_turn_state := "%s:%d" % [str(battle.get("is_player_turn")), int(battle.get("active_enemy_index"))]
    var current_highlight_state := get_highlight_state()

    var needs_redraw := false

    if current_player_tile != previous_player_tile:
        previous_player_tile = current_player_tile
        needs_redraw = true

    if current_player_health != previous_player_health:
        previous_player_health = current_player_health
        needs_redraw = true

    if current_enemy_state != previous_enemy_state:
        previous_enemy_state = current_enemy_state
        needs_redraw = true

    if current_character != previous_character:
        previous_character = current_character
        needs_redraw = true

    if current_turn_state != previous_turn_state:
        previous_turn_state = current_turn_state
        needs_redraw = true

    if current_highlight_state != previous_highlight_state:
        previous_highlight_state = current_highlight_state
        needs_redraw = true

    if needs_redraw:
        _sync_character_sprites()

    if needs_redraw or not move_tweens.is_empty():
        queue_redraw()

func get_highlight_state() -> String:
    if not is_instance_valid(battle):
        return ""

    return "%s:%s:%s:%s:%s" % [
        str(battle.get("move_mode")),
        str(battle.get("attack_mode")),
        str(battle.get("selected_tile")),
        str(battle.get("selected_enemy_index")),
        str(battle.get("player_moved"))
    ]

func get_enemy_state() -> String:
    if not is_instance_valid(battle):
        return ""

    var enemy_list: Array = battle.get("enemies")
    var state := ""

    for enemy in enemy_list:
        if not enemy.has("unit"):
            continue

        var unit = enemy["unit"]

        if not is_instance_valid(unit):
            continue

        var tile: Vector2i = enemy.get("tile", Vector2i.ZERO)
        var health := int(unit.get("health"))
        var max_health := int(unit.get("max_health"))

        state += "%s:%d:%d:%s|" % [
            str(tile),
            health,
            max_health,
            str(unit.is_alive())
        ]

    return state

func show_damage_number(tile: Vector2i, amount: int, is_critical: bool = false, target_is_player: bool = false) -> void:
    var popup := Label.new()
    popup.text = "-" + str(amount)
    if is_critical:
        popup.text = "CRITICAL! -" + str(amount)

    popup.position = tile_center(tile) + Vector2(-55, LABEL_Y_OFFSET - 22.0)
    popup.size = Vector2(110, 30)
    popup.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    popup.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    popup.z_index = 100
    popup.add_theme_font_size_override("font_size", 22 if is_critical else 18)
    popup.add_theme_color_override(
        "font_color",
        Color("#ff626f") if target_is_player else (Color("#ffd166") if is_critical else Color("#ffffff"))
    )
    popup.add_theme_color_override("font_outline_color", Color("#17121e"))
    popup.add_theme_constant_override("outline_size", 5)
    add_child(popup)

    var tween := create_tween()
    tween.set_parallel(true)
    tween.tween_property(popup, "position:y", popup.position.y - 42.0, 0.75).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
    tween.tween_property(popup, "modulate:a", 0.0, 0.75).set_delay(0.12)
    tween.chain().tween_callback(popup.queue_free)

func show_hit_flash(tile: Vector2i, flash_color: Color = Color.WHITE) -> void:
    var flash := Polygon2D.new()
    var points := PackedVector2Array()
    for i in range(20):
        var angle := TAU * float(i) / 20.0
        points.append(Vector2(cos(angle), sin(angle)) * 17.0)

    flash.polygon = points
    flash.position = tile_center(tile) + Vector2(0, -19)
    flash.color = Color(flash_color.r, flash_color.g, flash_color.b, 0.75)
    flash.z_index = 20
    add_child(flash)

    var tween := create_tween()
    tween.set_parallel(true)
    tween.tween_property(flash, "scale", Vector2(1.7, 1.7), 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
    tween.tween_property(flash, "color:a", 0.0, 0.22)
    tween.chain().tween_callback(flash.queue_free)

func show_heavy_strike_effect(tile: Vector2i) -> void:
    var center := tile_center(tile) + Vector2(0, -20)

	# Draw the impact ring.
	var ring := Polygon2D.new()
	var points := PackedVector2Array()
	for i in range(16):
		var angle := TAU * float(i) / 16.0
		points.append(Vector2(cos(angle), sin(angle)) * 22.0)

    ring.polygon = points
    ring.position = center
    ring.color = Color("#ffd166")
    ring.z_index = 35
    add_child(ring)

    var tween := create_tween()
    tween.set_parallel(true)
    tween.tween_property(ring, "scale", Vector2(2.2, 2.2), 0.32).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
    tween.tween_property(ring, "color:a", 0.0, 0.32)
    tween.chain().tween_callback(ring.queue_free)

	# Draw the impact rays.
	for i in range(8):
		var angle := TAU * float(i) / 8.0
		var ray := Line2D.new()
		ray.width = 4.0
		ray.default_color = Color("#fff0a6")
		ray.z_index = 36
		ray.add_point(center + Vector2(cos(angle), sin(angle)) * 12.0)
		ray.add_point(center + Vector2(cos(angle), sin(angle)) * 30.0)
		add_child(ray)

        var ray_tween := create_tween()
        ray_tween.tween_property(ray, "modulate:a", 0.0, 0.24)
        ray_tween.tween_callback(ray.queue_free)

func show_double_strike_effect(tile: Vector2i) -> void:
    var center := tile_center(tile) + Vector2(0, -20)

    for slash_index in range(2):
        var slash := Line2D.new()
        slash.width = 5.0
        slash.default_color = Color("#b9e7ff")
        slash.z_index = 38
        var offset := -8.0 if slash_index == 0 else 8.0
        slash.add_point(center + Vector2(-24, 12 + offset))
        slash.add_point(center + Vector2(0, -12 + offset))
        slash.add_point(center + Vector2(24, 12 + offset))
        add_child(slash)

        var tween := create_tween()
        tween.tween_interval(float(slash_index) * 0.12)
        tween.tween_property(slash, "modulate:a", 0.0, 0.22)
        tween.tween_callback(slash.queue_free)

func show_life_steal_effect(from_tile: Vector2i, to_tile: Vector2i, heal_amount: int) -> void:
    var start := tile_center(from_tile) + Vector2(0, -22)
    var finish := tile_center(to_tile) + Vector2(0, -22)

    var orb := Polygon2D.new()
    var points := PackedVector2Array()
    for i in range(8):
        var angle := TAU * float(i) / 8.0
        points.append(Vector2(cos(angle), sin(angle)) * 7.0)

    orb.polygon = points
    orb.position = start
    orb.color = Color("#ff526d")
    orb.z_index = 45
    add_child(orb)

    var trail := Line2D.new()
    trail.width = 4.0
    trail.default_color = Color("#ff7890")
    trail.z_index = 44
    trail.add_point(start)
    trail.add_point(start)
    add_child(trail)

    var tween := create_tween()
    tween.tween_method(
        func(progress: float) -> void:
            var current := start.lerp(finish, progress)
            current.y -= sin(progress * PI) * 34.0
            orb.position = current
            trail.set_point_position(1, current),
        0.0,
        1.0,
        0.42
    ).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
    tween.tween_callback(func() -> void:
        orb.queue_free()
        trail.queue_free()
        show_heal_number(to_tile, heal_amount)
    )

func show_heal_number(tile: Vector2i, amount: int) -> void:
    var popup := Label.new()
    popup.text = "+%d HP" % amount
    popup.position = tile_center(tile) + Vector2(-55, LABEL_Y_OFFSET - 26.0)
    popup.size = Vector2(110, 30)
    popup.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    popup.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    popup.z_index = 100
    popup.add_theme_font_size_override("font_size", 19)
    popup.add_theme_color_override("font_color", Color("#79f0a0"))
    popup.add_theme_color_override("font_outline_color", Color("#17121e"))
    popup.add_theme_constant_override("outline_size", 5)
    add_child(popup)

    var tween := create_tween()
    tween.set_parallel(true)
    tween.tween_property(popup, "position:y", popup.position.y - 38.0, 0.7).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
    tween.tween_property(popup, "modulate:a", 0.0, 0.7).set_delay(0.12)
    tween.chain().tween_callback(popup.queue_free)

func show_dodge_text(tile: Vector2i) -> void:
    var popup := Label.new()
    popup.text = "DODGE!"
    popup.position = tile_center(tile) + Vector2(-55, LABEL_Y_OFFSET - 22.0)
    popup.size = Vector2(110, 28)
    popup.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    popup.z_index = 100
    popup.add_theme_font_size_override("font_size", 17)
    popup.add_theme_color_override("font_color", Color("#70e6ff"))
    popup.add_theme_color_override("font_outline_color", Color("#17121e"))
    popup.add_theme_constant_override("outline_size", 5)
    add_child(popup)

    var tween := create_tween()
    tween.set_parallel(true)
    tween.tween_property(popup, "position:y", popup.position.y - 32.0, 0.65)
    tween.tween_property(popup, "modulate:a", 0.0, 0.65).set_delay(0.08)
    tween.chain().tween_callback(popup.queue_free)

func generate_battlefield() -> void:
    if not is_instance_valid(battle):
        return

    battle.set("obstacles", [])
    battle.set("obstacle_styles", {})
    battle.set("enemies", [])
    battle.set("valid_tiles", {})

    var map_rng: RandomNumberGenerator = battle.get("map_rng")
    map_rng.seed = int(battle.get("map_seed"))

    generate_irregular_shape()

    var obstacles: Array[Vector2i] = []
    var obstacle_styles: Dictionary = {}
    var valid_tiles: Dictionary = battle.get("valid_tiles")
    var player_tile: Vector2i = battle.get("player_tile")
    var map_columns := int(battle.get("map_columns"))
    var map_rows := int(battle.get("map_rows"))
    var obstacle_density := float(battle.get("obstacle_density"))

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

    for x in range(mini(7, map_columns)):
        for y in range(mini(6, map_rows)):
            var safe_tile := Vector2i(x, y)
            obstacles.erase(safe_tile)
            obstacle_styles.erase(safe_tile)

    battle.set("obstacles", obstacles)
    battle.set("obstacle_styles", obstacle_styles)
    battle.set("map_rng", map_rng)

    var enemy_manager: Node = battle.get("enemy_manager")

    if is_instance_valid(enemy_manager):
        enemy_manager.call("spawn_enemies")

    for t in move_tweens.values():
        if t != null and t.is_valid():
            t.kill()
    move_tweens.clear()
    unit_tiles.clear()
    animating_units.clear()

    previous_player_tile = battle.get("player_tile")
    previous_player_health = int(battle.get("player_health"))
    previous_enemy_state = get_enemy_state()
    previous_character = str(battle.get("selected_character"))
    previous_turn_state = "%s:%d" % [str(battle.get("is_player_turn")), int(battle.get("active_enemy_index"))]
    previous_highlight_state = get_highlight_state()

    _sync_character_sprites()
    queue_redraw()

func generate_irregular_shape() -> void:
    var valid_tiles: Dictionary = {}

    var map_columns := int(battle.get("map_columns"))
    var map_rows := int(battle.get("map_rows"))
    var terrain := str(battle.get("terrain")).to_lower()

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

            match terrain:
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

    for x in range(mini(7, map_columns)):
        for y in range(mini(6, map_rows)):
            valid_tiles[Vector2i(x, y)] = true

    battle.set("valid_tiles", valid_tiles)

func set_terrain_style() -> void:
    var terrain := str(battle.get("terrain")).to_lower()

    var tile_color := Color("#49404b")
    var alternate_color := Color("#5b4b56")
    var grid_color := Color("#93808d")
    var obstacle_color := Color("#2c2734")
    var background_color := Color("#191520")

    match terrain:
        "forest":
            tile_color = Color("#294638")
            alternate_color = Color("#355440")
            grid_color = Color("#66836b")
            obstacle_color = Color("#172e28")
            background_color = Color("#101e1a")

        "deep", "water", "ocean":
            tile_color = Color("#24445e")
            alternate_color = Color("#2e536e")
            grid_color = Color("#6289a1")
            obstacle_color = Color("#172d43")
            background_color = Color("#111d2b")

    battle.set("tile_color", tile_color)
    battle.set("alternate_tile_color", alternate_color)
    battle.set("grid_color", grid_color)
    battle.set("obstacle_color", obstacle_color)
    battle.set("background_color", background_color)

    queue_redraw()

func tile_center(tile: Vector2i) -> Vector2:
    var map_columns := int(battle.get("map_columns"))
    var map_rows := int(battle.get("map_rows"))

    var origin := Vector2(
        -float(map_columns - map_rows) * TILE_W * 0.25,
        -float(map_columns + map_rows) * TILE_H * 0.25
    )

    return origin + Vector2(
        float(tile.x - tile.y) * TILE_W * 0.5,
        float(tile.x + tile.y) * TILE_H * 0.5
    )

func tile_polygon(tile: Vector2i) -> PackedVector2Array:
    var center := tile_center(tile)

    return PackedVector2Array([
        center + Vector2(0, -TILE_H * 0.5),
        center + Vector2(TILE_W * 0.5, 0),
        center + Vector2(0, TILE_H * 0.5),
        center + Vector2(-TILE_W * 0.5, 0)
    ])

func screen_to_tile(position_in_world: Vector2) -> Vector2i:
    var map_columns := int(battle.get("map_columns"))
    var map_rows := int(battle.get("map_rows"))

    var origin := Vector2(
        -float(map_columns - map_rows) * TILE_W * 0.25,
        -float(map_columns + map_rows) * TILE_H * 0.25
    )

    var local_position := position_in_world - origin

    var gx := local_position.x / TILE_W + local_position.y / TILE_H
    var gy := local_position.y / TILE_H - local_position.x / TILE_W

    return Vector2i(roundi(gx), roundi(gy))

func _draw() -> void:
    if not is_instance_valid(battle):
        return

    var background: Color = battle.get("background_color")

    draw_rect(
        Rect2(Vector2(-5000, -5000), Vector2(10000, 10000)),
        background
    )

    draw_board_tiles()
    draw_action_highlights()
    draw_obstacles()
    draw_characters()

func draw_board_tiles() -> void:
    var map_columns := int(battle.get("map_columns"))
    var map_rows := int(battle.get("map_rows"))
    var valid_tiles: Dictionary = battle.get("valid_tiles")
    var selected_tile: Vector2i = battle.get("selected_tile")

    var tile_color: Color = battle.get("tile_color")
    var alternate_color: Color = battle.get("alternate_tile_color")
    var grid_color: Color = battle.get("grid_color")

    for y in range(map_rows):
        for x in range(map_columns):
            var tile := Vector2i(x, y)

            if not valid_tiles.has(tile):
                continue

            var points := tile_polygon(tile)
            var color := tile_color if (x + y) % 2 == 0 else alternate_color

            if tile == selected_tile:
                color = Color("#88783f")

            draw_colored_polygon(points, color)

            draw_polyline(
                PackedVector2Array([
                    points[0],
                    points[1],
                    points[2],
                    points[3],
                    points[0]
                ]),
                grid_color,
                1.0
            )

func draw_action_highlights() -> void:
    if not is_instance_valid(battle):
        return

    var is_player_turn := bool(battle.get("is_player_turn"))
    if not is_player_turn:
        return

    var move_mode_active := bool(battle.get("move_mode"))
    var player_moved := bool(battle.get("player_moved"))
    var attack_mode_active := bool(battle.get("attack_mode"))

	# Show reachable tiles.
	if not player_moved and (move_mode_active or not attack_mode_active):
		var reachable: Array = battle.call("get_reachable_move_tiles")
		for tile in reachable:
			draw_colored_polygon(tile_polygon(tile), Color(0.20, 0.62, 1.0, 0.30))
			draw_polyline(PackedVector2Array([tile_polygon(tile)[0], tile_polygon(tile)[1], tile_polygon(tile)[2], tile_polygon(tile)[3], tile_polygon(tile)[0]]), Color("#70c5ff"), 2.0)

	# Show enemies in attack range.
	if attack_mode_active:
		var target_indices: Array = battle.call("get_attackable_enemy_indices")
		var enemies: Array = battle.get("enemies")
		for target_index in target_indices:
			if target_index < 0 or target_index >= enemies.size():
				continue
			var target_tile: Vector2i = enemies[target_index]["tile"]
			draw_colored_polygon(tile_polygon(target_tile), Color(1.0, 0.20, 0.28, 0.28))
			draw_polyline(PackedVector2Array([tile_polygon(target_tile)[0], tile_polygon(target_tile)[1], tile_polygon(target_tile)[2], tile_polygon(target_tile)[3], tile_polygon(target_tile)[0]]), Color("#ff6574"), 3.0)

	# Highlight the selected enemy.
	var selected_index := int(battle.get("selected_enemy_index"))
	if selected_index >= 0 and selected_index < battle.get("enemies").size():
		var selected_data: Dictionary = battle.get("enemies")[selected_index]
		var selected_unit := selected_data["unit"] as EnemyBase
		if selected_unit != null and selected_unit.is_alive():
			var selected_points := tile_polygon(selected_data["tile"])
			draw_polyline(PackedVector2Array([selected_points[0], selected_points[1], selected_points[2], selected_points[3], selected_points[0]]), Color("#ffe17a"), 3.0)

func draw_obstacles() -> void:
    var obstacles: Array = battle.get("obstacles")
    var obstacle_styles: Dictionary = battle.get("obstacle_styles")
    var obstacle_color: Color = battle.get("obstacle_color")
    var terrain := str(battle.get("terrain")).to_lower()
    var grid_color: Color = battle.get("grid_color")

    for tile in obstacles:
        var center := tile_center(tile)
        var points := tile_polygon(tile)

        draw_colored_polygon(points, obstacle_color)

        var style := int(obstacle_styles.get(tile, 0))

        if terrain == "forest":
            draw_colored_polygon(
                PackedVector2Array([
                    center + Vector2(-16, 0),
                    center + Vector2(0, -45 - style * 4),
                    center + Vector2(16, 0)
                ]),
                Color("#183327")
            )

            draw_rect(
                Rect2(center + Vector2(-4, 0), Vector2(8, 10)),
                Color("#59402c")
            )

        elif terrain in ["deep", "water", "ocean"]:
            draw_circle(
                center + Vector2(0, -7),
                13.0 + float(style) * 2.0,
                Color("#152a40")
            )

            draw_arc(
                center + Vector2(0, -7),
                14.0,
                0.0,
                TAU,
                16,
                Color("#638ca4"),
                2.0
            )

        else:
            draw_rect(
                Rect2(center + Vector2(-10, -25), Vector2(20, 25)),
                Color("#292430")
            )

            draw_line(
                center + Vector2(-10, -25),
                center + Vector2(0, -32),
                grid_color,
                2.0
            )

func draw_characters() -> void:
    var player_tile: Vector2i = battle.get("player_tile")
    var selected_character := str(battle.get("selected_character"))
    var has_player_sprite := _get_sprite_frames(selected_character) != null
    var player_center: Vector2 = (
        player_sprite.position
        if has_player_sprite and is_instance_valid(player_sprite)
        else tile_center(player_tile)
    )
    var player_is_active := bool(battle.get("is_player_turn"))

    draw_character_at(
        player_center,
        Color("#62d6d0"),
        selected_character.to_upper(),
        int(battle.get("player_health")),
        int(battle.get("player_max_health")),
        Color("#62d68b"),
        player_is_active,
        not has_player_sprite
    )

    var enemies: Array = battle.get("enemies")
    var active_enemy_index := int(battle.get("active_enemy_index"))

    for enemy_index in range(enemies.size()):
        var enemy: Dictionary = enemies[enemy_index]
        var unit := enemy["unit"] as EnemyBase

        if unit != null and unit.is_alive():
            var has_enemy_sprite := _get_sprite_frames(unit.display_name) != null
            var enemy_center: Vector2 = tile_center(enemy["tile"])
            if has_enemy_sprite and enemy_sprites.has(unit) and is_instance_valid(enemy_sprites[unit]):
                var enemy_sprite: AnimatedSprite2D = enemy_sprites[unit]
                enemy_center = enemy_sprite.position

            draw_character_at(
                enemy_center,
                battle.call("_get_enemy_color", unit),
                unit.display_name,
                unit.health,
                unit.max_health,
                Color("#ed6474"),
                not player_is_active and enemy_index == active_enemy_index,
                not has_enemy_sprite
            )

func draw_character(
    tile: Vector2i,
    character_color: Color,
    label_text: String,
    current_hp: int,
    maximum_hp: int,
    health_color: Color,
    is_active: bool,
    draw_placeholder: bool = true
) -> void:
    draw_character_at(
        tile_center(tile),
        character_color,
        label_text,
        current_hp,
        maximum_hp,
        health_color,
        is_active,
        draw_placeholder
    )

func draw_character_at(
    center: Vector2,
    character_color: Color,
    label_text: String,
    current_hp: int,
    maximum_hp: int,
    health_color: Color,
    is_active: bool,
    draw_placeholder: bool = true
) -> void:
    draw_colored_polygon(
        PackedVector2Array([
            center + Vector2(-19, 0),
            center + Vector2(0, 9),
            center + Vector2(19, 0),
            center + Vector2(0, -9)
        ]),
        Color("#111019")
    )

	# Highlight the active unit.
	if is_active:
		draw_arc(center + Vector2(0, -19), 18.0, 0.0, TAU, 32, Color("#f5d76e"), 2.5)

    if draw_placeholder:
        draw_circle(center + Vector2(0, -19), 13, character_color)
        draw_circle(center + Vector2(-4, -21), 2.5, Color.WHITE)
        draw_circle(center + Vector2(4, -21), 2.5, Color.WHITE)

	var top_y := -82.0 if draw_placeholder else LABEL_Y_OFFSET - 12.0

	# Dark label background keeps names readable over the battlefield.
	var label_width := 96.0
	var label_box := Rect2(center + Vector2(-label_width * 0.5, top_y - 12.0), Vector2(label_width, 34.0))
	draw_rect(label_box, Color("#17131f", 0.94))
	draw_rect(label_box, Color("#8a7895"), false, 1.0)

	# Draw the character name.
	draw_string(ThemeDB.fallback_font, center + Vector2(-40, top_y), label_text, HORIZONTAL_ALIGNMENT_CENTER, 82, 10, Color.WHITE)

	# Draw the health bar background.
	var bar_width := 72.0
	var bar_height := 6.0
	var bar_position := center + Vector2(-bar_width * 0.5, top_y + 14.0)

    draw_rect(
        Rect2(bar_position, Vector2(bar_width, bar_height)),
        Color("#17151f")
    )

	# Draw current health.
	var health_ratio := 0.0
	if maximum_hp > 0:
		health_ratio = clampf(float(current_hp) / float(maximum_hp), 0.0, 1.0)

    draw_rect(
        Rect2(
            bar_position + Vector2(1.0, 1.0),
            Vector2((bar_width - 2.0) * health_ratio, bar_height - 2.0)
        ),
        health_color
    )

	# Draw the health bar outline.
	draw_rect(Rect2(bar_position, Vector2(bar_width, bar_height)), Color("#090910"), false, 1.0)

	# Draw the health value.
	draw_string(ThemeDB.fallback_font, center + Vector2(-42, top_y + 11.0), "%d/%d" % [current_hp, maximum_hp], HORIZONTAL_ALIGNMENT_CENTER, 70, 8, Color.WHITE)

func _pick_idle_animation(frames: SpriteFrames) -> String:
    if frames.has_animation("idle") and frames.get_frame_count("idle") > 0:
        return "idle"
    for anim_name in frames.get_animation_names():
        if frames.get_frame_count(anim_name) > 0:
            return anim_name
    return ""

func _get_unit_name(target: Variant) -> String:
    if target is String and target == "player":
        return str(battle.get("selected_character")) if is_instance_valid(battle) else ""
    if target is EnemyBase:
        return target.display_name
    return ""

func _get_unit_sprite(target: Variant) -> AnimatedSprite2D:
    if target is String and target == "player":
        return player_sprite
    if enemy_sprites.has(target):
        var sprite: AnimatedSprite2D = enemy_sprites[target]
        return sprite
    return null

func _get_sprite_frames(unit_name: String) -> SpriteFrames:
    var key := unit_name.strip_edges().to_lower()
    if not CHARACTER_SPRITES.has(key):
        return null

    var path: String = CHARACTER_SPRITES[key]
    if path == "":
        return null

    if not loaded_frames.has(path):
        if not ResourceLoader.exists(path):
            push_warning("Sprite file not found: " + path)
            loaded_frames[path] = null
        else:
            var res := load(path) as SpriteFrames
            if res == null:
                push_warning("File is not a SpriteFrames resource: " + path)
                loaded_frames[path] = null
            elif _pick_idle_animation(res) == "":
                push_warning("SpriteFrames has 0 frames (save via Inspector): " + path)
                loaded_frames[path] = null
            else:
                loaded_frames[path] = res

    var cached: SpriteFrames = loaded_frames[path]
    return cached

func _create_unit_sprite(frames: SpriteFrames, unit_name: String) -> AnimatedSprite2D:
    var sprite := AnimatedSprite2D.new()
    sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
    sprite.centered = true
    _apply_sprite_frames(sprite, frames, unit_name)
    sprite_container.add_child(sprite)
    return sprite

func _apply_sprite_frames(sprite: AnimatedSprite2D, frames: SpriteFrames, unit_name: String) -> void:
    sprite.sprite_frames = frames
    var key := unit_name.strip_edges().to_lower()
    var unit_scale: Vector2 = CHARACTER_SCALES.get(key, DEFAULT_SPRITE_SCALE)
    sprite.scale = unit_scale

    if frames.has_animation("idle"):
        frames.set_animation_loop("idle", true)
    if frames.has_animation("move"):
        frames.set_animation_loop("move", true)
    if frames.has_animation("attack"):
        frames.set_animation_loop("attack", false)
    if frames.has_animation("hurt"):
        frames.set_animation_loop("hurt", false)

    var anim_name := _pick_idle_animation(frames)
    if anim_name == "":
        return

    var tex := frames.get_frame_texture(anim_name, 0)
    if tex != null:
        sprite.offset = Vector2(0, -tex.get_height() * 0.5)

    sprite.play(anim_name)

func _face_position(sprite: AnimatedSprite2D, unit_name: String, target_pos: Vector2) -> void:
    if not is_instance_valid(sprite):
        return
    if is_equal_approx(target_pos.x, sprite.position.x):
        return

    var looking_left := target_pos.x < sprite.position.x
    var faces_left_by_default := bool(
        LEFT_FACING_SPRITES.get(unit_name.strip_edges().to_lower(), false)
    )
    sprite.flip_h = (looking_left != faces_left_by_default)

func face_unit_toward_tile(target: Variant, look_at_tile: Vector2i) -> void:
    var sprite := _get_unit_sprite(target)
    if not is_instance_valid(sprite):
        return
    _face_position(sprite, _get_unit_name(target), tile_center(look_at_tile))

func _start_move_tween(
    sprite: AnimatedSprite2D,
    target_key: Variant,
    new_tile: Vector2i
) -> Tween:
    var target_pos := tile_center(new_tile)

    if not unit_tiles.has(target_key):
        unit_tiles[target_key] = new_tile
        sprite.position = target_pos
        if target_key is EnemyBase and is_instance_valid(battle):
            _face_position(sprite, _get_unit_name(target_key), tile_center(battle.get("player_tile")))
        return null

    if unit_tiles[target_key] == new_tile:
        return null

    unit_tiles[target_key] = new_tile

    if move_tweens.has(target_key):
        var old_tween: Tween = move_tweens[target_key]
        if old_tween != null and old_tween.is_valid():
            old_tween.kill()

    _face_position(sprite, _get_unit_name(target_key), target_pos)

    if (
        sprite.sprite_frames != null
        and sprite.sprite_frames.has_animation("move")
        and sprite.sprite_frames.get_frame_count("move") > 0
    ):
        sprite.sprite_frames.set_animation_loop("move", true)
        sprite.play("move")

    var distance := sprite.position.distance_to(target_pos)
    var duration := clampf(distance / MOVE_SPEED, 0.2, 0.65)

    var tween := create_tween()
    move_tweens[target_key] = tween
    tween.tween_property(sprite, "position", target_pos, duration)
    tween.finished.connect(func() -> void:
        if move_tweens.get(target_key) == tween:
            move_tweens.erase(target_key)
        if (
            is_instance_valid(sprite)
            and sprite.sprite_frames != null
            and not animating_units.has(target_key)
        ):
            var idle_anim := _pick_idle_animation(sprite.sprite_frames)
            if idle_anim != "":
                sprite.play(idle_anim)
        queue_redraw()
    )

    return tween

func move_unit_to_tile(target: Variant, new_tile: Vector2i) -> void:
    var sprite := _get_unit_sprite(target)
    if not is_instance_valid(sprite):
        return

    var tween := _start_move_tween(sprite, target, new_tile)
    if tween != null and tween.is_valid():
        await tween.finished

func play_unit_animation(target: Variant, anim_name: String) -> void:
    var sprite := _get_unit_sprite(target)
    if not is_instance_valid(sprite) or sprite.sprite_frames == null:
        return
    if (
        not sprite.sprite_frames.has_animation(anim_name)
        or sprite.sprite_frames.get_frame_count(anim_name) == 0
    ):
        return

    animating_units[target] = true
    sprite.sprite_frames.set_animation_loop(anim_name, false)
    sprite.play(anim_name)
    await sprite.animation_finished
    animating_units.erase(target)

    if is_instance_valid(sprite) and sprite.sprite_frames != null:
        var idle_anim := _pick_idle_animation(sprite.sprite_frames)
        if idle_anim != "":
            sprite.play(idle_anim)

    _sync_character_sprites()
    queue_redraw()

func _get_vfx_frames(vfx_key: String) -> SpriteFrames:
    if vfx_key == "" or not VFX_SPRITES.has(vfx_key):
        return null

    var path: String = VFX_SPRITES[vfx_key]
    if path == "":
        push_warning("VFX path is blank in VFX_SPRITES for: " + vfx_key)
        return null

    if not loaded_vfx.has(path):
        if ResourceLoader.exists(path):
            var res := load(path) as SpriteFrames
            if res == null:
                push_warning("VFX file is not a SpriteFrames resource: " + path)
                loaded_vfx[path] = null
            else:
                loaded_vfx[path] = res
        else:
            push_warning("VFX file not found: " + path)
            loaded_vfx[path] = null

    var cached: SpriteFrames = loaded_vfx[path]
    return cached

func _pick_vfx_animation(frames: SpriteFrames, preferred: String = "play") -> String:
    if frames.has_animation(preferred) and frames.get_frame_count(preferred) > 0:
        return preferred
    for anim_name in frames.get_animation_names():
        if frames.get_frame_count(anim_name) > 0:
            return anim_name
    return ""

func _get_unit_visual_center(target: Variant, fallback_tile: Vector2i) -> Vector2:
    var sprite := _get_unit_sprite(target)
    if is_instance_valid(sprite):
        return sprite.position + sprite.offset * sprite.scale
    return tile_center(fallback_tile) + Vector2(0.0, -20.0)

func _is_unit_facing_left(target: Variant) -> bool:
    var sprite := _get_unit_sprite(target)
    if not is_instance_valid(sprite):
        return false
    var unit_name := _get_unit_name(target).strip_edges().to_lower()
    var faces_left_default := bool(LEFT_FACING_SPRITES.get(unit_name, false))
    return sprite.flip_h != faces_left_default

func _get_facing_offset(target: Variant, base_offset: Vector2) -> Vector2:
    var x_sign := -1.0 if _is_unit_facing_left(target) else 1.0
    return Vector2(base_offset.x * x_sign, base_offset.y)

func _spawn_vfx_sprite(frames: SpriteFrames, world_pos: Vector2, vfx_scale: Vector2) -> AnimatedSprite2D:
    var fx := AnimatedSprite2D.new()
    fx.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
    fx.centered = true
    fx.scale = vfx_scale
    fx.position = world_pos
    fx.sprite_frames = frames
    vfx_container.add_child(fx)
    return fx

func spawn_oneshot_frames(
    frames: SpriteFrames,
    world_pos: Vector2,
    vfx_scale: Vector2 = Vector2.ONE,
    flip_h: bool = false,
    anim_name: String = "play"
) -> void:
    if not is_instance_valid(vfx_container) or frames == null:
        return

    var chosen_anim := _pick_vfx_animation(frames, anim_name)
    if chosen_anim == "":
        push_warning("VFX SpriteFrames has 0 frames (save via Inspector).")
        return

    frames.set_animation_loop(chosen_anim, false)
    var fx := _spawn_vfx_sprite(frames, world_pos, vfx_scale)
    fx.flip_h = flip_h
    fx.animation_finished.connect(fx.queue_free, CONNECT_ONE_SHOT)
    fx.play(chosen_anim)

func play_oneshot_frames(
    frames: SpriteFrames,
    world_pos: Vector2,
    vfx_scale: Vector2 = Vector2.ONE,
    flip_h: bool = false,
    anim_name: String = "play"
) -> void:
    if not is_instance_valid(vfx_container) or frames == null:
        return

    var chosen_anim := _pick_vfx_animation(frames, anim_name)
    if chosen_anim == "":
        push_warning("VFX SpriteFrames has 0 frames (save via Inspector).")
        return

    frames.set_animation_loop(chosen_anim, false)
    var fx := _spawn_vfx_sprite(frames, world_pos, vfx_scale)
    fx.flip_h = flip_h
    fx.play(chosen_anim)
    await fx.animation_finished
    if is_instance_valid(fx):
        fx.queue_free()

func play_oneshot_vfx(
    vfx_key: String,
    world_pos: Vector2,
    vfx_scale: Vector2 = Vector2.ONE,
    flip_h: bool = false,
    anim_name: String = "play"
) -> void:
    var frames := _get_vfx_frames(vfx_key)
    if frames == null:
        return
    await play_oneshot_frames(frames, world_pos, vfx_scale, flip_h, anim_name)

func play_projectile_vfx(
    vfx_key: String,
    start_pos: Vector2,
    end_pos: Vector2,
    speed: float = 360.0,
    vfx_scale: Vector2 = Vector2.ONE,
    faces_left: bool = false
) -> void:
    if not is_instance_valid(vfx_container):
        return
    var frames := _get_vfx_frames(vfx_key)
    if frames == null:
        return

    var travel_anim := _pick_vfx_animation(frames, "play")
    if travel_anim == "":
        push_warning("Projectile SpriteFrames has 0 frames (save via Inspector).")
        return

    frames.set_animation_loop(travel_anim, true)
    var proj := _spawn_vfx_sprite(frames, start_pos, vfx_scale)

    var dir := end_pos - start_pos
    if dir.length() > 0.001:
        proj.rotation = dir.angle() + (PI if faces_left else 0.0)

    proj.play(travel_anim)

    var duration := clampf(dir.length() / maxf(speed, 1.0), 0.15, 0.9)
    var tween := create_tween()
    tween.tween_property(proj, "position", end_pos, duration)
    await tween.finished

    if not is_instance_valid(proj):
        return

	# Play the impact effect without waiting for it to finish.
	if frames.has_animation("impact") and frames.get_frame_count("impact") > 0:
		proj.rotation = 0.0
		frames.set_animation_loop("impact", false)
		proj.animation_finished.connect(proj.queue_free, CONNECT_ONE_SHOT)
		proj.play("impact")
	else:
		proj.queue_free()

func play_attack_sequence(
	attacker: Variant,
	defender: Variant,
	from_tile: Vector2i,
	to_tile: Vector2i,
	play_player_sound: bool = false,
	powerful_sound: bool = false
) -> void:
	var attacker_key := _get_unit_name(attacker).strip_edges().to_lower()
	var is_rose := attacker_key == "rose"
	var rose_element := _get_rose_weapon_element() if is_rose else ""

	if attacker_key in ["imp", "archer-kind"]:
		_play_attack_audio("monster")
	elif attacker_key in ["lusus brute", "ogre", "basilisk"]:
		_play_attack_audio("large_monster")

	if not ATTACK_EFFECTS.has(attacker_key):
		await _play_attack_animation_with_sound(attacker, play_player_sound, powerful_sound)
		if is_rose:
			_play_rose_element_impact(rose_element, powerful_sound)
		return

    var cfg: Dictionary = ATTACK_EFFECTS[attacker_key]
    var effect_type := str(cfg.get("type", ""))
    var vfx_scale: Vector2 = cfg.get("scale", Vector2.ONE)
    var attacker_center := _get_unit_visual_center(attacker, from_tile)
    var defender_center := _get_unit_visual_center(defender, to_tile)

    match effect_type:
        "attack_impact":
            await play_unit_animation(attacker, "attack")

            var impact_vfx := str(cfg.get("impact_vfx", ""))
            var i_offset: Vector2 = cfg.get("impact_offset", Vector2.ZERO)
            var impact_frames := _get_vfx_frames(impact_vfx)

			if impact_frames != null:
				spawn_oneshot_frames(impact_frames, defender_center + i_offset, vfx_scale)
				await get_tree().create_timer(0.1).timeout
			else:
				var fallback_anim := str(cfg.get("fallback_attacker_anim", ""))
				var attacker_sprite := _get_unit_sprite(attacker)
				if (fallback_anim != "" and is_instance_valid(attacker_sprite) and attacker_sprite.sprite_frames != null and attacker_sprite.sprite_frames.has_animation(fallback_anim) and attacker_sprite.sprite_frames.get_frame_count(fallback_anim) > 0):
					spawn_oneshot_frames(attacker_sprite.sprite_frames, defender_center + i_offset, vfx_scale, false, fallback_anim)

			# Sound is tied to the completed attack animation, not the VFX resource.
			if is_rose:
				_play_rose_element_impact(rose_element, powerful_sound)
			else:
				_play_player_attack_sound(play_player_sound, powerful_sound)

		"projectile":
			await play_unit_animation(attacker, "attack")

            var proj_vfx := str(cfg.get("projectile_vfx", ""))
            var s_offset := _get_facing_offset(
                attacker,
                cfg.get("spawn_offset", Vector2.ZERO)
            )
            var speed := float(cfg.get("projectile_speed", 360.0))
            var p_faces_left := bool(cfg.get("projectile_faces_left", false))

			await play_projectile_vfx(proj_vfx, attacker_center + s_offset, defender_center, speed, vfx_scale, p_faces_left)
			_play_player_attack_sound(play_player_sound, powerful_sound)

            var extra_impact := str(cfg.get("impact_vfx", ""))
            if extra_impact != "":
                var extra_frames := _get_vfx_frames(extra_impact)
                if extra_frames != null:
                    spawn_oneshot_frames(extra_frames, defender_center, vfx_scale)

		_:
			await _play_attack_animation_with_sound(attacker, play_player_sound, powerful_sound)


func _get_rose_weapon_element() -> String:
	if not is_instance_valid(battle):
		return "energy"
	var weapon: Dictionary = WeaponManager.get_equipped_weapon("Rose")
	var element := str(weapon.get("element", "energy")).to_lower()
	if element not in ["energy", "earth", "fire"]:
		element = "energy"
	return element


func _get_rose_weapon_ability() -> String:
	var weapon: Dictionary = WeaponManager.get_equipped_weapon("Rose")
	return str(weapon.get("ability", "energy_bolt"))


func _play_rose_element_impact(element: String, is_special: bool) -> void:
	if not is_special:
		AudioManager.play_spell_cast()
		return
	if _get_rose_weapon_ability() == "quick_cast":
		_play_attack_audio("fast")
		return
	var sound_key := element if element in ["energy", "earth", "fire"] else "energy"
	_play_attack_audio(sound_key)


func _play_attack_audio(sound_key: String) -> void:
	if not ATTACK_AUDIO.has(sound_key):
		return
	var audio_path := str(ATTACK_AUDIO[sound_key])
	if not ResourceLoader.exists(audio_path):
		push_warning("Attack sound not found: " + audio_path)
		return
	var stream := load(audio_path) as AudioStream
	if stream == null:
		push_warning("Attack sound could not be loaded: " + audio_path)
		return
	var player := AudioStreamPlayer.new()
	player.stream = stream
	player.volume_db = -2.0
	add_child(player)
	player.finished.connect(player.queue_free, CONNECT_ONE_SHOT)
	player.play()


func _play_player_attack_sound(should_play: bool, powerful: bool) -> void:
	if not should_play:
		return
	if powerful:
		AudioManager.play_powerful_attack()
	else:
		AudioManager.play_normal_attack()


func _play_attack_animation_with_sound(attacker: Variant, should_play_sound: bool, powerful_sound: bool) -> void:
	var sprite := _get_unit_sprite(attacker)
	if not is_instance_valid(sprite) or sprite.sprite_frames == null:
		return
	if not sprite.sprite_frames.has_animation("attack") or sprite.sprite_frames.get_frame_count("attack") == 0:
		return
	animating_units[attacker] = true
	sprite.sprite_frames.set_animation_loop("attack", false)
	sprite.play("attack")
	var impact_frame := maxi(0, sprite.sprite_frames.get_frame_count("attack") - 1)
	while is_instance_valid(sprite) and sprite.animation == "attack" and sprite.frame < impact_frame:
		await sprite.frame_changed
	if is_instance_valid(sprite):
		_play_player_attack_sound(should_play_sound, powerful_sound)
		if sprite.is_playing():
			await sprite.animation_finished
	animating_units.erase(attacker)
	if is_instance_valid(sprite) and sprite.sprite_frames != null:
		var idle_anim := _pick_idle_animation(sprite.sprite_frames)
		if idle_anim != "":
			sprite.play(idle_anim)
	_sync_character_sprites()
	queue_redraw()


func _sync_character_sprites() -> void:
    if not is_instance_valid(battle) or not is_instance_valid(sprite_container):
        return

    var selected_character := str(battle.get("selected_character"))
    var player_tile: Vector2i = battle.get("player_tile")
    var player_frames := _get_sprite_frames(selected_character)

    if player_frames != null:
        if not is_instance_valid(player_sprite):
            player_sprite = _create_unit_sprite(player_frames, selected_character)
        elif player_sprite.sprite_frames != player_frames:
            _apply_sprite_frames(player_sprite, player_frames, selected_character)
        _start_move_tween(player_sprite, "player", player_tile)
        player_sprite.visible = true
    elif is_instance_valid(player_sprite):
        player_sprite.visible = false

    var active_units := {}
    var enemies: Array = battle.get("enemies")

    for enemy in enemies:
        var unit := enemy["unit"] as EnemyBase
        if unit == null or not unit.is_alive():
            continue

        var frames := _get_sprite_frames(unit.display_name)
        if frames == null:
            continue

        active_units[unit] = true
        if not enemy_sprites.has(unit) or not is_instance_valid(enemy_sprites[unit]):
            enemy_sprites[unit] = _create_unit_sprite(frames, unit.display_name)

        var sprite: AnimatedSprite2D = enemy_sprites[unit]
        _start_move_tween(sprite, unit, enemy["tile"])
        sprite.visible = true

    for unit in enemy_sprites.keys():
        if not active_units.has(unit) and not animating_units.has(unit):
            if move_tweens.has(unit):
                var old_tween: Tween = move_tweens[unit]
                if old_tween != null and old_tween.is_valid():
                    old_tween.kill()
                move_tweens.erase(unit)
            unit_tiles.erase(unit)
            if is_instance_valid(enemy_sprites[unit]):
                enemy_sprites[unit].queue_free()
            enemy_sprites.erase(unit)
