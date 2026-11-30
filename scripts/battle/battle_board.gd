extends Node2D

const TILE_W := 64.0
const TILE_H := 32.0

var battle: Node2D

var previous_player_tile := Vector2i(-999, -999)
var previous_player_health := -1
var previous_enemy_state := ""
var previous_turn_state := ""
var previous_highlight_state := ""


func setup(battle_scene: Node2D) -> void:
	battle = battle_scene
	position = Vector2.ZERO

	if is_instance_valid(battle):
		previous_player_tile = battle.get("player_tile")
		previous_player_health = int(battle.get("player_health"))
		previous_enemy_state = get_enemy_state()
		previous_turn_state = "%s:%d" % [str(battle.get("is_player_turn")), int(battle.get("active_enemy_index"))]
		previous_highlight_state = get_highlight_state()


func _process(_delta: float) -> void:
	if not is_instance_valid(battle):
		return

	var current_player_tile: Vector2i = battle.get("player_tile")
	var current_player_health := int(battle.get("player_health"))
	var current_enemy_state := get_enemy_state()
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

	if current_turn_state != previous_turn_state:
		previous_turn_state = current_turn_state
		needs_redraw = true

	if current_highlight_state != previous_highlight_state:
		previous_highlight_state = current_highlight_state
		needs_redraw = true

	if needs_redraw:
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
	popup.text = ("-" if target_is_player else "-") + str(amount)
	if is_critical:
		popup.text = "CRITICAL! -" + str(amount)

	popup.position = tile_center(tile) + Vector2(-55, -88)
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

	# Large impact ring.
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

	# Short impact rays around the target.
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
	popup.position = tile_center(tile) + Vector2(-55, -92)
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
	popup.position = tile_center(tile) + Vector2(-55, -88)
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

	previous_player_tile = battle.get("player_tile")
	previous_player_health = int(battle.get("player_health"))
	previous_enemy_state = get_enemy_state()
	previous_turn_state = "%s:%d" % [str(battle.get("is_player_turn")), int(battle.get("active_enemy_index"))]
	previous_highlight_state = get_highlight_state()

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

	# Blue tiles show where the player can move.
	if not player_moved and (move_mode_active or not attack_mode_active):
		var reachable: Array = battle.call("get_reachable_move_tiles")
		for tile in reachable:
			draw_colored_polygon(
				tile_polygon(tile),
				Color(0.20, 0.62, 1.0, 0.30)
			)
			draw_polyline(
				PackedVector2Array([
					tile_polygon(tile)[0],
					tile_polygon(tile)[1],
					tile_polygon(tile)[2],
					tile_polygon(tile)[3],
					tile_polygon(tile)[0]
				]),
				Color("#70c5ff"),
				2.0
			)

	# Red tiles show enemies that can currently be attacked.
	if attack_mode_active:
		var target_indices: Array = battle.call("get_attackable_enemy_indices")
		var enemies: Array = battle.get("enemies")
		for target_index in target_indices:
			if target_index < 0 or target_index >= enemies.size():
				continue
			var target_tile: Vector2i = enemies[target_index]["tile"]
			draw_colored_polygon(
				tile_polygon(target_tile),
				Color(1.0, 0.20, 0.28, 0.28)
			)
			draw_polyline(
				PackedVector2Array([
					tile_polygon(target_tile)[0],
					tile_polygon(target_tile)[1],
					tile_polygon(target_tile)[2],
					tile_polygon(target_tile)[3],
					tile_polygon(target_tile)[0]
				]),
				Color("#ff6574"),
				3.0
			)

	# A gold outline marks the currently selected enemy.
	var selected_index := int(battle.get("selected_enemy_index"))
	if selected_index >= 0 and selected_index < battle.get("enemies").size():
		var selected_data: Dictionary = battle.get("enemies")[selected_index]
		var selected_unit := selected_data["unit"] as EnemyBase
		if selected_unit != null and selected_unit.is_alive():
			var selected_points := tile_polygon(selected_data["tile"])
			draw_polyline(
				PackedVector2Array([
					selected_points[0],
					selected_points[1],
					selected_points[2],
					selected_points[3],
					selected_points[0]
				]),
				Color("#ffe17a"),
				3.0
			)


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
	var player_is_active := bool(battle.get("is_player_turn"))

	draw_character(
		player_tile,
		Color("#62d6d0"),
		selected_character.to_upper(),
		int(battle.get("player_health")),
		int(battle.get("player_max_health")),
		Color("#62d68b"),
		player_is_active
	)

	var enemies: Array = battle.get("enemies")
	var active_enemy_index := int(battle.get("active_enemy_index"))

	for enemy_index in range(enemies.size()):
		var enemy: Dictionary = enemies[enemy_index]
		var unit := enemy["unit"] as EnemyBase

		if unit != null and unit.is_alive():
			draw_character(
				enemy["tile"],
				battle.call("_get_enemy_color", unit),
				unit.display_name,
				unit.health,
				unit.max_health,
				Color("#ed6474"),
				not player_is_active and enemy_index == active_enemy_index
			)

func draw_character(
	tile: Vector2i,
	character_color: Color,
	label_text: String,
	current_hp: int,
	maximum_hp: int,
	health_color: Color,
	is_active: bool
) -> void:
	var center := tile_center(tile)

	draw_colored_polygon(
		PackedVector2Array([
			center + Vector2(-19, 0),
			center + Vector2(0, 9),
			center + Vector2(19, 0),
			center + Vector2(0, -9)
		]),
		Color("#111019")
	)

	# Only the unit currently taking its turn gets a gold marker.
	if is_active:
		draw_arc(
			center + Vector2(0, -19),
			18.0,
			0.0,
			TAU,
			32,
			Color("#f5d76e"),
			2.5
		)

	draw_circle(
		center + Vector2(0, -19),
		13,
		character_color
	)

	draw_circle(
		center + Vector2(-4, -21),
		2.5,
		Color.WHITE
	)

	draw_circle(
		center + Vector2(4, -21),
		2.5,
		Color.WHITE
	)

	# Character name above the health bar.
	draw_string(
		ThemeDB.fallback_font,
		center + Vector2(-45, -61),
		label_text,
		HORIZONTAL_ALIGNMENT_CENTER,
		90,
		11,
		Color.WHITE
	)

	# Health bar background.
	var bar_width := 46.0
	var bar_height := 6.0
	var bar_position := center + Vector2(-bar_width * 0.5, -48.0)

	draw_rect(
		Rect2(bar_position, Vector2(bar_width, bar_height)),
		Color("#17151f")
	)

	# Current health fill.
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

	# Thin outline keeps the bar visible against different terrain.
	draw_rect(
		Rect2(bar_position, Vector2(bar_width, bar_height)),
		Color("#090910"),
		false,
		1.0
	)

	# Small HP value above the bar.
	draw_string(
		ThemeDB.fallback_font,
		center + Vector2(-35, -51),
		"%d/%d" % [current_hp, maximum_hp],
		HORIZONTAL_ALIGNMENT_CENTER,
		70,
		8,
		Color.WHITE
	)
