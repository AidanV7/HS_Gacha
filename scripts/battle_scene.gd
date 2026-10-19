
extends Control

signal battle_finished(result: String)

var stage_name: String = "BROKEN KINGDOM"
var terrain: String = "ruins"
var enemy_name: String = "Spider"

var player_health: int = 180
var enemy_health: int = 300
var player_attack: int = 75
var enemy_attack: int = 15

var grid_width: int = 12
var grid_height: int = 8
var player_tile: Vector2i = Vector2i(2, 4)
var enemy_tile: Vector2i = Vector2i(9, 4)
var obstacles: Array[Vector2i] = []

var player_moved: bool = false
var player_attacked: bool = false
var battle_over: bool = false
var returning_to_stages: bool = false

var layout: VBoxContainer
var arena: Control
var title_label: Label
var stats_label: Label
var message_label: Label
var attack_button: Button
var end_turn_button: Button
var back_button: Button

var ground_color: Color = Color("#81766d")
var grid_color: Color = Color("#c4b9af")
var arena_color: Color = Color("#51463f")

var tile_width: float = 32.0
var tile_height: float = 16.0
var map_center: Vector2 = Vector2.ZERO


func _ready() -> void:
	# IMPORTANT: Make the root Control fill the entire game viewport.
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	offset_left = 0
	offset_top = 0
	offset_right = 0
	offset_bottom = 0

	_build_interface()
	_create_obstacles()
	_set_terrain_style()
	_update_interface()

	get_viewport().size_changed.connect(_on_viewport_resized)

	call_deferred("_layout_interface")


func setup_stage(selected_stage: Variant = "BROKEN KINGDOM") -> void:
	if selected_stage is Dictionary:
		stage_name = str(selected_stage.get("name", "BROKEN KINGDOM"))
		terrain = str(selected_stage.get("terrain", "ruins")).to_lower()
		enemy_name = str(selected_stage.get("enemy", "Spider"))
	elif selected_stage is String:
		stage_name = selected_stage
		terrain = "ruins"
		enemy_name = "Spider"

	match terrain:
		"forest":
			grid_width = 12
			grid_height = 8
			enemy_health = 300
			enemy_attack = 15
		"cave":
			grid_width = 11
			grid_height = 8
			enemy_health = 320
			enemy_attack = 18
		"boss":
			grid_width = 14
			grid_height = 9
			enemy_health = 450
			enemy_attack = 22
		_:
			grid_width = 12
			grid_height = 8
			enemy_health = 300
			enemy_attack = 15

	player_health = 180
	player_tile = Vector2i(2, int(grid_height / 2))
	enemy_tile = Vector2i(grid_width - 3, int(grid_height / 2))

	player_moved = false
	player_attacked = false
	battle_over = false
	returning_to_stages = false

	_create_obstacles()
	_set_terrain_style()
	_update_interface()
	_layout_interface()


func _build_interface() -> void:
	for child in get_children():
		remove_child(child)
		child.free()

	var background := ColorRect.new()
	background.name = "Background"
	background.color = Color("#4a4a4a")
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(background)

	layout = VBoxContainer.new()
	layout.name = "BattleLayout"
	layout.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layout.offset_left = 24
	layout.offset_top = 12
	layout.offset_right = -24
	layout.offset_bottom = -12
	layout.add_theme_constant_override("separation", 8)
	add_child(layout)

	title_label = Label.new()
	title_label.name = "TitleLabel"
	title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title_label.add_theme_font_size_override("font_size", 30)
	title_label.custom_minimum_size.y = 38
	layout.add_child(title_label)

	stats_label = Label.new()
	stats_label.name = "StatsLabel"
	stats_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stats_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	stats_label.add_theme_font_size_override("font_size", 22)
	stats_label.custom_minimum_size.y = 32
	layout.add_child(stats_label)

	# The arena expands to the full width of the parent.
	arena = Control.new()
	arena.name = "BattleArena"
	arena.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	arena.size_flags_vertical = Control.SIZE_EXPAND_FILL
	arena.size_flags_stretch_ratio = 1.0
	arena.custom_minimum_size = Vector2(0, 200)
	arena.mouse_filter = Control.MOUSE_FILTER_STOP
	arena.draw.connect(_draw_arena)
	arena.gui_input.connect(_on_arena_input)
	layout.add_child(arena)

	message_label = Label.new()
	message_label.name = "MessageLabel"
	message_label.text = "YOUR TURN — Click a blue tile to move."
	message_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	message_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	message_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	message_label.add_theme_font_size_override("font_size", 18)
	message_label.custom_minimum_size.y = 32
	layout.add_child(message_label)

	var buttons := HBoxContainer.new()
	buttons.name = "BattleButtons"
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	buttons.custom_minimum_size.y = 48
	buttons.add_theme_constant_override("separation", 12)
	layout.add_child(buttons)

	attack_button = Button.new()
	attack_button.text = "ATTACK"
	attack_button.custom_minimum_size = Vector2(170, 46)
	attack_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	attack_button.pressed.connect(_attack)
	buttons.add_child(attack_button)

	end_turn_button = Button.new()
	end_turn_button.text = "END TURN"
	end_turn_button.custom_minimum_size = Vector2(170, 46)
	end_turn_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	end_turn_button.pressed.connect(_enemy_turn)
	buttons.add_child(end_turn_button)

	back_button = Button.new()
	back_button.text = "BACK TO STAGES"
	back_button.custom_minimum_size = Vector2(210, 46)
	back_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	back_button.pressed.connect(_return_to_stages)
	buttons.add_child(back_button)


func _layout_interface() -> void:
	if not is_instance_valid(layout) or not is_instance_valid(arena):
		return

	# Reapply full-screen anchors to prevent a fixed-size root.
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	offset_left = 0
	offset_top = 0
	offset_right = 0
	offset_bottom = 0

	var screen_size: Vector2 = get_viewport_rect().size

	if screen_size.x <= 0.0 or screen_size.y <= 0.0:
		return

	var margin_x: float = clampf(screen_size.x * 0.02, 12.0, 30.0)
	var margin_y: float = clampf(screen_size.y * 0.015, 8.0, 18.0)

	layout.offset_left = margin_x
	layout.offset_right = -margin_x
	layout.offset_top = margin_y
	layout.offset_bottom = -margin_y

	# The VBoxContainer allocates the remaining space to the arena.
	arena.custom_minimum_size = Vector2(0, 200)
	arena.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	arena.size_flags_vertical = Control.SIZE_EXPAND_FILL

	arena.queue_redraw()


func _on_viewport_resized() -> void:
	_layout_interface()
	if is_instance_valid(arena):
		arena.queue_redraw()


func _create_obstacles() -> void:
	obstacles.clear()

	match terrain:
		"forest":
			obstacles = [
				Vector2i(4, 2),
				Vector2i(4, 3),
				Vector2i(6, 5),
				Vector2i(8, 2)
			]
		"cave":
			obstacles = [
				Vector2i(4, 2),
				Vector2i(5, 2),
				Vector2i(6, 5),
				Vector2i(7, 5)
			]
		"boss":
			obstacles = [
				Vector2i(4, 2),
				Vector2i(4, 6),
				Vector2i(7, 2),
				Vector2i(7, 6),
				Vector2i(10, 2),
				Vector2i(10, 6)
			]
		_:
			obstacles = [
				Vector2i(4, 2),
				Vector2i(4, 3),
				Vector2i(6, 5),
				Vector2i(7, 2)
			]


func _set_terrain_style() -> void:
	match terrain:
		"forest":
			arena_color = Color("#293d30")
			ground_color = Color("#426448")
			grid_color = Color("#a0b79a")
		"cave":
			arena_color = Color("#252b35")
			ground_color = Color("#414954")
			grid_color = Color("#87909a")
		"boss":
			arena_color = Color("#3d292b")
			ground_color = Color("#654044")
			grid_color = Color("#b28b87")
		_:
			arena_color = Color("#51463f")
			ground_color = Color("#81766d")
			grid_color = Color("#c4b9af"

			)

	if is_instance_valid(arena):
		arena.queue_redraw()


func _update_interface() -> void:
	if not is_instance_valid(title_label):
		return

	title_label.text = stage_name.to_upper()
	stats_label.text = "YOUR HP: %d     |     %s HP: %d" % [
		player_health,
		enemy_name.to_upper(),
		enemy_health
	]

	attack_button.disabled = battle_over or player_attacked
	end_turn_button.disabled = battle_over
	back_button.disabled = returning_to_stages

	if is_instance_valid(arena):
		arena.queue_redraw()


func _draw_arena() -> void:
	var area_size: Vector2 = arena.size

	if area_size.x <= 0.0 or area_size.y <= 0.0:
		return

	arena.draw_rect(Rect2(Vector2.ZERO, area_size), arena_color)

	# Fit the map to both dimensions of the available arena.
	var grid_sum: float = float(grid_width + grid_height)

	var available_width: float = area_size.x * 0.90
	var available_height: float = area_size.y * 0.82

	var width_from_x: float = available_width * 2.0 / grid_sum
	var width_from_y: float = available_height * 4.0 / grid_sum

	tile_width = minf(width_from_x, width_from_y)
	tile_width = maxf(tile_width, 8.0)
	tile_height = tile_width * 0.5

	var map_width: float = grid_sum * tile_width * 0.5
	var map_height: float = grid_sum * tile_height * 0.5

	# Center the complete isometric grid in the arena.
	map_center = Vector2(
		(area_size.x - map_width) * 0.5 + grid_height * tile_width * 0.5,
		(area_size.y - map_height) * 0.5
	)

	var top_point: Vector2 = _tile_to_screen(Vector2i(0, 0))
	var right_point: Vector2 = _tile_to_screen(Vector2i(grid_width, 0))
	var bottom_point: Vector2 = _tile_to_screen(Vector2i(grid_width, grid_height))
	var left_point: Vector2 = _tile_to_screen(Vector2i(0, grid_height))

	arena.draw_colored_polygon(
		PackedVector2Array([
			top_point,
			right_point,
			bottom_point,
			left_point
		]),
		ground_color
	)

	for diagonal in range(grid_width + grid_height - 1):
		for x in range(grid_width):
			var y: int = diagonal - x
			if y < 0 or y >= grid_height:
				continue
			_draw_tile(Vector2i(x, y))

	_draw_obstacles()
	_draw_character(player_tile, false)

	if enemy_health > 0:
		_draw_character(enemy_tile, true)

	arena.draw_polyline(
		PackedVector2Array([
			top_point,
			right_point,
			bottom_point,
			left_point,
			top_point
		]),
		grid_color,
		2.0
	)


func _tile_to_screen(tile: Vector2i) -> Vector2:
	return map_center + Vector2(
		float(tile.x - tile.y) * tile_width * 0.5,
		float(tile.x + tile.y) * tile_height * 0.5
	)


func _draw_tile(tile: Vector2i) -> void:
	var center: Vector2 = _tile_to_screen(tile)

	var points := PackedVector2Array([
		center + Vector2(0, -tile_height * 0.5),
		center + Vector2(tile_width * 0.5, 0),
		center + Vector2(0, tile_height * 0.5),
		center + Vector2(-tile_width * 0.5, 0)
	])

	var tile_color: Color = ground_color

	if not player_moved and _tile_is_moveable(tile):
		tile_color = Color("#428fc4")

	if obstacles.has(tile):
		tile_color = Color("#b8ada0")

	arena.draw_colored_polygon(points, tile_color)
	arena.draw_polyline(
		PackedVector2Array([
			points[0], points[1], points[2],
			points[3], points[0]
		]),
		grid_color,
		1.0
	)


func _draw_obstacles() -> void:
	for tile in obstacles:
		var center: Vector2 = _tile_to_screen(tile)
		var height: float = tile_width * 0.28
		var width: float = tile_width * 0.26

		var top := PackedVector2Array([
			center + Vector2(0, -height),
			center + Vector2(width, -height * 0.5),
			center,
			center + Vector2(-width, -height * 0.5)
		])

		var left_side := PackedVector2Array([
			center + Vector2(-width, -height * 0.5),
			center,
			center + Vector2(0, height * 0.5),
			center + Vector2(-width, 0)
		])

		var right_side := PackedVector2Array([
			center + Vector2(width, -height * 0.5),
			center,
			center + Vector2(0, height * 0.5),
			center + Vector2(width, 0)
		])

		arena.draw_colored_polygon(left_side, Color("#8c8176"))
		arena.draw_colored_polygon(right_side, Color("#6d6259"))
		arena.draw_colored_polygon(top, Color("#c7bbae"))


func _draw_character(tile: Vector2i, is_enemy: bool) -> void:
	var pos: Vector2 = _tile_to_screen(tile)
	var body_height: float = tile_width * 0.58
	var head_radius: float = tile_width * 0.13
	var body_width: float = tile_width * 0.24

	arena.draw_colored_polygon(
		PackedVector2Array([
			pos + Vector2(-body_width, -2),
			pos + Vector2(0, -tile_height * 0.25),
			pos + Vector2(body_width, -2),
			pos + Vector2(0, tile_height * 0.2)
		]),
		Color(0, 0, 0, 0.3)
	)

	if is_enemy:
		var enemy_color: Color = Color("#b94d4d")

		match terrain:
			"forest":
				enemy_color = Color("#78934c")
			"cave":
				enemy_color = Color("#858a99")
			"boss":
				enemy_color = Color("#9e3548")

		arena.draw_colored_polygon(
			PackedVector2Array([
				pos + Vector2(-body_width, -body_height * 0.4),
				pos + Vector2(-body_width * 0.7, -body_height),
				pos + Vector2(body_width * 0.7, -body_height),
				pos + Vector2(body_width, -body_height * 0.4),
				pos + Vector2(body_width * 0.7, -tile_height * 0.15),
				pos + Vector2(-body_width * 0.7, -tile_height * 0.15)
			]),
			enemy_color
		)

		var head_pos: Vector2 = pos + Vector2(
			0,
			-body_height - head_radius * 0.4
		)

		arena.draw_circle(head_pos, head_radius, Color("#292329"))
		arena.draw_circle(
			head_pos + Vector2(-head_radius * 0.35, 0),
			maxf(2.0, head_radius * 0.15),
			Color("#f5dfb5")
		)
		arena.draw_circle(
			head_pos + Vector2(head_radius * 0.35, 0),
			maxf(2.0, head_radius * 0.15),
			Color("#f5dfb5")
		)
	else:
		arena.draw_line(
			pos + Vector2(-body_width * 0.4, -tile_height * 0.25),
			pos + Vector2(-body_width * 0.7, 0),
			Color("#29272c"),
			maxf(2.0, tile_width * 0.07)
		)

		arena.draw_line(
			pos + Vector2(body_width * 0.4, -tile_height * 0.25),
			pos + Vector2(body_width * 0.7, 0),
			Color("#29272c"),
			maxf(2.0, tile_width * 0.07)
		)

		arena.draw_colored_polygon(
			PackedVector2Array([
				pos + Vector2(-body_width * 0.7, -body_height * 0.45),
				pos + Vector2(-body_width * 0.5, -body_height),
				pos + Vector2(body_width * 0.5, -body_height),
				pos + Vector2(body_width * 0.7, -body_height * 0.45)
			]),
			Color("#419fe7")
		)

		arena.draw_circle(
			pos + Vector2(0, -body_height - head_radius * 0.35),
			head_radius * 0.75,
			Color("#e1d0b8")
		)


func _tile_is_moveable(tile: Vector2i) -> bool:
	if tile.x < 0 or tile.x >= grid_width:
		return false
	if tile.y < 0 or tile.y >= grid_height:
		return false
	if obstacles.has(tile) or tile == enemy_tile:
		return false

	var distance: int = (
		absi(tile.x - player_tile.x)
		+ absi(tile.y - player_tile.y)
	)

	return distance > 0 and distance <= 4


func _on_arena_input(event: InputEvent) -> void:
	if battle_over or player_moved:
		return
	if not event is InputEventMouseButton:
		return

	var mouse_event := event as InputEventMouseButton

	if mouse_event.button_index != MOUSE_BUTTON_LEFT or not mouse_event.pressed:
		return

	var clicked_tile: Vector2i = _screen_to_tile(mouse_event.position)

	if not _tile_is_moveable(clicked_tile):
		message_label.text = "Choose a blue tile you can move to."
		return

	player_tile = clicked_tile
	player_moved = true
	message_label.text = "Moved. Attack if close enough, or end your turn."
	_update_interface()


func _screen_to_tile(screen_position: Vector2) -> Vector2i:
	var relative: Vector2 = screen_position - map_center

	var grid_x: float = (
		relative.x / tile_width + relative.y / tile_height
	)
	var grid_y: float = (
		relative.y / tile_height - relative.x / tile_width
	)

	return Vector2i(roundi(grid_x), roundi(grid_y))


func _attack() -> void:
	if battle_over or player_attacked or enemy_health <= 0:
		return

	var distance: int = (
		absi(enemy_tile.x - player_tile.x)
		+ absi(enemy_tile.y - player_tile.y)
	)

	if distance > 2:
		message_label.text = "Too far away! Move closer first."
		return

	enemy_health = maxi(0, enemy_health - player_attack)
	player_attacked = true

	if enemy_health <= 0:
		battle_over = true
		message_label.text = "VICTORY! You defeated %s." % enemy_name
	else:
		message_label.text = "You hit %s for %d damage. End your turn." % [
			enemy_name,
			player_attack
		]

	_update_interface()


func _enemy_turn() -> void:
	if battle_over:
		return

	player_moved = false
	player_attacked = false

	if enemy_health <= 0:
		_update_interface()
		return

	var distance: int = (
		absi(enemy_tile.x - player_tile.x)
		+ absi(enemy_tile.y - player_tile.y)
	)

	if distance > 2:
		var possible_moves: Array[Vector2i] = [
			enemy_tile + Vector2i(-1, 0),
			enemy_tile + Vector2i(1, 0),
			enemy_tile + Vector2i(0, -1),
			enemy_tile + Vector2i(0, 1)
		]

		for next_tile in possible_moves:
			if next_tile.x < 0 or next_tile.x >= grid_width:
				continue
			if next_tile.y < 0 or next_tile.y >= grid_height:
				continue
			if obstacles.has(next_tile) or next_tile == player_tile:
				continue

			var new_distance: int = (
				absi(next_tile.x - player_tile.x)
				+ absi(next_tile.y - player_tile.y)
			)

			if new_distance < distance:
				enemy_tile = next_tile
				distance = new_distance
				break

	if distance <= 2:
		player_health = maxi(0, player_health - enemy_attack)
		message_label.text = "%s attacks for %d damage!" % [
			enemy_name,
			enemy_attack
		]
	else:
		message_label.text = "%s moves closer. Your turn." % enemy_name

	if player_health <= 0:
		battle_over = true
		message_label.text = "DEFEATED"

	_update_interface()


func _return_to_stages() -> void:
	if returning_to_stages:
		return

	returning_to_stages = true
	back_button.disabled = true
	battle_finished.emit("escaped")
