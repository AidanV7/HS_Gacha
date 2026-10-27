
extends Node2D

signal battle_finished(result: String)

const MOVE_RANGE: int = 4
const TILE_W: float = 64.0
const TILE_H: float = 32.0

const ImpScript = preload("res://scripts/enemies/imp.gd")
const ArcherScript = preload("res://scripts/enemies/archer.gd")
const SprinterScript = preload("res://scripts/enemies/sprinter.gd")
const LususBruteScript = preload("res://scripts/enemies/lusus_brute.gd")

const STAGE_SELECT_PATH := "res://scenes/stage_select.tscn"

# ------------------------------------------------------------
# STAGE SETTINGS
# ------------------------------------------------------------

var map_columns: int = 16
var map_rows: int = 12
var enemy_count: int = 2
var obstacle_density: float = 0.05
var is_boss_stage: bool = false

var stage_name: String = "FIRST BLOOD"
var level_name: String = "THE OUTSKIRTS"
var terrain: String = "ruins"
var enemy_name: String = "Imp"
var difficulty: int = 1
var stage_index: int = 0
var map_seed: int = 1000
var stage_completed: bool = false

var map_rng := RandomNumberGenerator.new()

# ------------------------------------------------------------
# CHARACTER SELECTION
# ------------------------------------------------------------

var selected_character: String = ""
var character_chosen: bool = false
var selection_panel: PanelContainer
var john_choice_button: Button
var rose_choice_button: Button
var selection_details: Label
var start_battle_button: Button

# Only the selected character is used during battle.
var player_name: String = "John Egbert"
var player_role: String = "MELEE"
var player_health: int = 120
var player_max_health: int = 120
var player_attack: int = 25
var player_attack_range: int = 1
var player_tile := Vector2i(2, 2)
var player_moved: bool = false
var player_attacked: bool = false
var special_used: bool = false

# ------------------------------------------------------------
# BATTLEFIELD
# ------------------------------------------------------------

var enemies: Array[Dictionary] = []
var obstacles: Array[Vector2i] = []
var obstacle_styles: Dictionary = {}
var valid_tiles: Dictionary = {}

# ------------------------------------------------------------
# TURN STATE
# ------------------------------------------------------------

var battle_over: bool = false
var move_mode: bool = false
var selected_tile := Vector2i(-1, -1)
var setup_complete: bool = false
var battle_started: bool = false

# ------------------------------------------------------------
# UI
# ------------------------------------------------------------

var camera: Camera2D
var ui_layer: CanvasLayer
var ui_root: Control

var title_label: Label
var info_label: Label
var message_label: Label

var move_button: Button
var attack_button: Button
var ability_button: Button
var end_turn_button: Button
var back_button: Button

var background_color := Color("#191520")
var grid_color := Color("#93808d")
var tile_color := Color("#49404b")
var alternate_tile_color := Color("#5b4b56")
var obstacle_color := Color("#2c2734")


# ------------------------------------------------------------
# INITIALIZATION
# ------------------------------------------------------------

func _ready() -> void:
	_build_camera()
	_build_interface()

	if SaveManager.load_on_next_battle:
		var saved_data: Dictionary = SaveManager.get_battle_data()
		SaveManager.load_on_next_battle = false

		if not saved_data.is_empty():
			restore_saved_battle(saved_data)
			_start_loaded_battle()
			return

	_set_terrain_style()
	_generate_battlefield()
	_fit_camera()
	_update_interface()
	_show_character_selection()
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

	var view_size: Vector2 = get_viewport_rect().size

	var board_width: float = float(map_columns + map_rows) * TILE_W * 0.5
	var board_height: float = float(map_columns + map_rows) * TILE_H * 0.5

	var available_width: float = maxf(320.0, view_size.x - 80.0)
	var available_height: float = maxf(240.0, view_size.y - 220.0)

	var zoom_x: float = available_width / maxf(1.0, board_width)
	var zoom_y: float = available_height / maxf(1.0, board_height)
	var zoom_value: float = clampf(minf(zoom_x, zoom_y), 0.25, 1.0)

	camera.zoom = Vector2(zoom_value, zoom_value)
	camera.position = Vector2.ZERO


# ------------------------------------------------------------
# STAGE SETUP
# ------------------------------------------------------------

func setup_stage(selected_stage: Variant) -> void:
	if not selected_stage is Dictionary:
		push_warning("BattleScene: setup_stage received invalid stage data.")
		return

	stage_index = int(selected_stage.get("stage_index", 0))
	stage_name = str(selected_stage.get("name", "BATTLE"))
	level_name = str(selected_stage.get("level_name", "UNKNOWN LEVEL"))
	terrain = str(selected_stage.get("terrain", "ruins"))
	enemy_name = str(selected_stage.get("enemy", "Imp"))
	difficulty = maxi(1, int(selected_stage.get("difficulty", 1)))
	map_seed = int(selected_stage.get("map_seed", 1000))

	map_columns = clampi(int(selected_stage.get("map_columns", 16)), 10, 30)
	map_rows = clampi(int(selected_stage.get("map_rows", 12)), 8, 24)
	enemy_count = clampi(int(selected_stage.get("enemy_count", 2)), 1, 12)
	obstacle_density = clampf(
		float(selected_stage.get("obstacle_density", 0.05)),
		0.0,
		0.25
	)
	is_boss_stage = bool(selected_stage.get("is_boss", false))

	stage_completed = false
	battle_over = false
	battle_started = false
	character_chosen = false
	selected_character = ""
	move_mode = false
	selected_tile = Vector2i(-1, -1)

	player_tile = Vector2i(2, 2)
	player_moved = false
	player_attacked = false
	special_used = false

	_set_terrain_style()
	_generate_battlefield()

	setup_complete = true

	if is_instance_valid(camera):
		_fit_camera()

	if is_instance_valid(title_label):
		_update_interface()
		_show_character_selection()

	queue_redraw()


# ------------------------------------------------------------
# CHARACTER SELECTION SCREEN
# ------------------------------------------------------------

func _show_character_selection() -> void:
	if not is_instance_valid(ui_layer):
		return

	if is_instance_valid(selection_panel):
		selection_panel.queue_free()

	selection_panel = PanelContainer.new()
	selection_panel.name = "CharacterSelectionPanel"
	selection_panel.set_anchors_preset(Control.PRESET_CENTER)
	selection_panel.offset_left = -280
	selection_panel.offset_top = -220
	selection_panel.offset_right = 280
	selection_panel.offset_bottom = 220
	selection_panel.custom_minimum_size = Vector2(560, 440)
	selection_panel.z_index = 100
	ui_layer.add_child(selection_panel)

	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color("#211b2a")
	panel_style.border_color = Color("#9b7bbd")
	panel_style.set_border_width_all(2)
	panel_style.set_corner_radius_all(12)
	panel_style.content_margin_left = 24
	panel_style.content_margin_right = 24
	panel_style.content_margin_top = 20
	panel_style.content_margin_bottom = 20
	selection_panel.add_theme_stylebox_override("panel", panel_style)

	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation", 12)
	selection_panel.add_child(layout)

	var heading := Label.new()
	heading.text = "CHOOSE YOUR CHARACTER"
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.add_theme_font_size_override("font_size", 26)
	layout.add_child(heading)

	var stage_label := Label.new()
	stage_label.text = "%s\n%s" % [level_name, stage_name]
	stage_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stage_label.add_theme_font_size_override("font_size", 17)
	layout.add_child(stage_label)

	var explanation := Label.new()
	explanation.text = "Choose one character. Only your choice will enter the battle."
	explanation.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	explanation.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	layout.add_child(explanation)

	john_choice_button = Button.new()
	john_choice_button.text = "JOHN EGBERT — MELEE"
	john_choice_button.custom_minimum_size = Vector2(0, 52)
	john_choice_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	john_choice_button.pressed.connect(_choose_john)
	layout.add_child(john_choice_button)

	rose_choice_button = Button.new()
	rose_choice_button.text = "ROSE LALONDE — RANGED"
	rose_choice_button.custom_minimum_size = Vector2(0, 52)
	rose_choice_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rose_choice_button.pressed.connect(_choose_rose)
	layout.add_child(rose_choice_button)

	selection_details = Label.new()
	selection_details.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	selection_details.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	selection_details.custom_minimum_size = Vector2(0, 65)
	layout.add_child(selection_details)

	start_battle_button = Button.new()
	start_battle_button.text = "START BATTLE"
	start_battle_button.custom_minimum_size = Vector2(0, 48)
	start_battle_button.disabled = true
	start_battle_button.pressed.connect(_start_selected_battle)
	layout.add_child(start_battle_button)

	var back_to_stages_button := Button.new()
	back_to_stages_button.text = "BACK TO STAGES"
	back_to_stages_button.custom_minimum_size = Vector2(0, 40)
	back_to_stages_button.pressed.connect(_return_to_stages)
	layout.add_child(back_to_stages_button)

	_choose_john()


func _choose_john() -> void:
	selected_character = "John"
	selection_details.text = (
		"JOHN EGBERT\n"
		+ "Role: Melee fighter\n"
		+ "Health: 120  |  Attack: 25  |  Range: 1 tile\n"
		+ "Special: Ghostly Strike — increased melee damage."
	)

	if is_instance_valid(john_choice_button):
		john_choice_button.disabled = true

	if is_instance_valid(rose_choice_button):
		rose_choice_button.disabled = false

	if is_instance_valid(start_battle_button):
		start_battle_button.disabled = false


func _choose_rose() -> void:
	selected_character = "Rose"
	selection_details.text = (
		"ROSE LALONDE\n"
		+ "Role: Ranged fighter\n"
		+ "Health: 80  |  Attack: 20  |  Range: 4 tiles\n"
		+ "Special: Tentacle Burst — damages nearby enemies."
	)

	if is_instance_valid(john_choice_button):
		john_choice_button.disabled = false

	if is_instance_valid(rose_choice_button):
		rose_choice_button.disabled = true

	if is_instance_valid(start_battle_button):
		start_battle_button.disabled = false


func _start_selected_battle() -> void:
	if selected_character.is_empty():
		return

	if selected_character == "John":
		player_name = "John Egbert"
		player_role = "MELEE"
		player_max_health = 120
		player_health = player_max_health
		player_attack = 25
		player_attack_range = 1
	else:
		player_name = "Rose Lalonde"
		player_role = "RANGED"
		player_max_health = 80
		player_health = player_max_health
		player_attack = 20
		player_attack_range = 4

	player_tile = _find_open_start_tile()
	player_moved = false
	player_attacked = false
	special_used = false
	battle_over = false
	battle_started = true
	character_chosen = true
	move_mode = false

	if is_instance_valid(selection_panel):
		selection_panel.queue_free()
		selection_panel = null

	message_label.text = "%s enters the battle!" % player_name
	_update_interface()
	_fit_camera()
	queue_redraw()


func _find_open_start_tile() -> Vector2i:
	var preferred := Vector2i(2, 2)

	if valid_tiles.has(preferred) and not obstacles.has(preferred):
		return preferred

	for value in valid_tiles.keys():
		var tile: Vector2i = value
		if not obstacles.has(tile):
			return tile

	return Vector2i.ZERO


func _start_loaded_battle() -> void:
	battle_started = true
	character_chosen = true
	selected_character = str(
		SaveManager.get_battle_data().get("selected_character", "John")
	)

	if selected_character == "Rose":
		player_name = "Rose Lalonde"
		player_role = "RANGED"
		player_max_health = 80
		player_attack = 20
		player_attack_range = 4
	else:
		selected_character = "John"
		player_name = "John Egbert"
		player_role = "MELEE"
		player_max_health = 120
		player_attack = 25
		player_attack_range = 1

	if is_instance_valid(selection_panel):
		selection_panel.queue_free()
		selection_panel = null

	_update_interface()
	queue_redraw()


# ------------------------------------------------------------
# ENEMY CREATION
# ------------------------------------------------------------

func _create_enemy(requested_name: String) -> EnemyBase:
	var enemy_type := requested_name.to_lower()
	var enemy_script: Script = ImpScript

	if enemy_type.contains("archer") or enemy_type.contains("ranged"):
		enemy_script = ArcherScript
	elif enemy_type.contains("crawler") or enemy_type.contains("sprinter") or enemy_type.contains("quick"):
		enemy_script = SprinterScript
	elif enemy_type.contains("lusus") or enemy_type.contains("brute") or enemy_type.contains("tank"):
		enemy_script = LususBruteScript

	var unit := enemy_script.new() as EnemyBase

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


# ------------------------------------------------------------
# BATTLEFIELD GENERATION
# ------------------------------------------------------------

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

			if tile.distance_to(Vector2(2, 2)) < 3.5:
				continue

			if obstacle_density > 0.0 and map_rng.randf() < obstacle_density:
				obstacles.append(tile)
				obstacle_styles[tile] = map_rng.randi_range(0, 2)

	for x in range(mini(7, map_columns)):
		for y in range(mini(6, map_rows)):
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

	for x in range(mini(7, map_columns)):
		for y in range(mini(6, map_rows)):
			valid_tiles[Vector2i(x, y)] = true


func _spawn_enemies() -> void:
	for i in range(enemy_count):
		var candidates: Array[Vector2i] = []

		for value in valid_tiles.keys():
			var tile: Vector2i = value

			if obstacles.has(tile) or _is_enemy_at(tile):
				continue

			if _manhattan_distance(Vector2i(2, 2), tile) < 5:
				continue

			candidates.append(tile)

		if candidates.is_empty():
			break

		var unit := _create_enemy(_get_enemy_for_spawn(i))
		if unit == null:
			continue

		var chosen_tile: Vector2i = candidates[
			map_rng.randi_range(0, candidates.size() - 1)
		]

		enemies.append({
			"unit": unit,
			"tile": chosen_tile
		})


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


# ------------------------------------------------------------
# BATTLE UI
# ------------------------------------------------------------

func _build_interface() -> void:
	ui_layer = CanvasLayer.new()
	ui_layer.name = "BattleUI"
	add_child(ui_layer)

	ui_root = Control.new()
	ui_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ui_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui_layer.add_child(ui_root)

	var top := VBoxContainer.new()
	top.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top.offset_left = 16
	top.offset_right = -16
	top.offset_top = 8
	top.offset_bottom = 88
	top.add_theme_constant_override("separation", 2)
	ui_root.add_child(top)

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
	ui_root.add_child(bottom)

	message_label = Label.new()
	message_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	message_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	bottom.add_child(message_label)

	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override("separation", 8)
	bottom.add_child(buttons)

	move_button = _make_button("MOVE", buttons, _on_move_pressed)
	attack_button = _make_button("ATTACK", buttons, _attack)
	ability_button = _make_button("SPECIAL", buttons, _use_special_ability)
	end_turn_button = _make_button("END TURN", buttons, _enemy_turn)
	back_button = _make_button("BACK TO STAGES", buttons, _return_to_stages)


func _make_button(label_text: String, parent: Node, callback: Callable) -> Button:
	var button := Button.new()
	button.text = label_text
	button.custom_minimum_size = Vector2(125, 42)
	button.pressed.connect(callback)
	parent.add_child(button)
	return button


# ------------------------------------------------------------
# CAMERA INPUT
# ------------------------------------------------------------

func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_UP:
			_zoom_camera(1.12)
		elif event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_zoom_camera(0.89)

	elif event is InputEventMouseMotion and Input.is_mouse_button_pressed(MOUSE_BUTTON_MIDDLE):
		if is_instance_valid(camera) and battle_started:
			camera.position -= event.relative / camera.zoom.x
			get_viewport().set_input_as_handled()

	elif event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_R:
			_fit_camera()
		elif event.keycode == KEY_ESCAPE:
			if not battle_started:
				_return_to_stages()
			else:
				_return_to_stages()


func _zoom_camera(factor: float) -> void:
	if not is_instance_valid(camera):
		return

	var zoom_value := clampf(camera.zoom.x * factor, 0.25, 1.8)
	camera.zoom = Vector2(zoom_value, zoom_value)


# ------------------------------------------------------------
# BATTLEFIELD DRAWING
# ------------------------------------------------------------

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
				PackedVector2Array([points[0], points[1], points[2], points[3], points[0]]),
				grid_color,
				1.0
			)

	_draw_obstacles()

	if battle_started and player_health > 0:
		var player_color := Color("#62d6d0") if selected_character == "John" else Color("#d5a0ed")
		_draw_character(player_tile, player_color, "JOHN" if selected_character == "John" else "ROSE")

	for enemy in enemies:
		var unit := enemy["unit"] as EnemyBase
		if unit != null and unit.is_alive():
			_draw_character(enemy["tile"], _get_enemy_color(unit), unit.display_name)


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
	var center := _tile_center(tile)
	return PackedVector2Array([
		center + Vector2(0, -TILE_H * 0.5),
		center + Vector2(TILE_W * 0.5, 0),
		center + Vector2(0, TILE_H * 0.5),
		center + Vector2(-TILE_W * 0.5, 0)
	])


func _draw_obstacles() -> void:
	for tile in obstacles:
		var center := _tile_center(tile)
		draw_colored_polygon(_tile_polygon(tile), obstacle_color)
		var style := int(obstacle_styles.get(tile, 0))

		if terrain.to_lower() == "forest":
			draw_colored_polygon(
				PackedVector2Array([
					center + Vector2(-16, 0),
					center + Vector2(0, -45 - style * 4),
					center + Vector2(16, 0)
				]),
				Color("#183327")
			)
			draw_rect(Rect2(center + Vector2(-4, 0), Vector2(8, 10)), Color("#59402c"))
		elif terrain.to_lower() in ["deep", "water", "ocean"]:
			draw_circle(center + Vector2(0, -7), 13.0 + float(style) * 2.0, Color("#152a40"))
			draw_arc(center + Vector2(0, -7), 14.0, 0.0, TAU, 16, Color("#638ca4"), 2.0)
		else:
			draw_rect(Rect2(center + Vector2(-10, -25), Vector2(20, 25)), Color("#292430"))
			draw_line(center + Vector2(-10, -25), center + Vector2(0, -32), grid_color, 2.0)


func _draw_character(tile: Vector2i, character_color: Color, label_text: String) -> void:
	var center := _tile_center(tile)

	draw_colored_polygon(
		PackedVector2Array([
			center + Vector2(-19, 0),
			center + Vector2(0, 9),
			center + Vector2(19, 0),
			center + Vector2(0, -9)
		]),
		Color("#111019")
	)

	draw_circle(center + Vector2(0, -19), 13, character_color)
	draw_circle(center + Vector2(-4, -21), 2.5, Color.WHITE)
	draw_circle(center + Vector2(4, -21), 2.5, Color.WHITE)
	draw_string(
		ThemeDB.fallback_font,
		center + Vector2(-45, -40),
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


# ------------------------------------------------------------
# GRID INPUT AND PATHFINDING
# ------------------------------------------------------------

func _unhandled_input(event: InputEvent) -> void:
	if not battle_started or battle_over:
		return

	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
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
	return [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]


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
			if _is_enemy_at(next):
				continue

			visited[next] = true
			came_from[next] = current
			frontier.append(next)

	return []


func _is_enemy_at(tile: Vector2i) -> bool:
	for enemy in enemies:
		var unit := enemy["unit"] as EnemyBase
		if unit != null and unit.is_alive() and enemy["tile"] == tile:
			return true
	return false


func _on_move_pressed() -> void:
	if not battle_started or battle_over:
		return
	if player_moved:
		message_label.text = "%s has already moved this turn." % player_name
		return

	move_mode = true
	message_label.text = "Click a tile within %d spaces to move." % MOVE_RANGE


func _try_move_player(destination: Vector2i) -> void:
	if battle_over or player_moved:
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
	message_label.text = "%s moved." % player_name
	_update_interface()
	save_current_battle()
	queue_redraw()


# ------------------------------------------------------------
# ATTACKING AND SPECIAL ABILITIES
# ------------------------------------------------------------

func _get_target_enemy_index(max_range: int) -> int:
	var best_index := -1
	var best_distance := 999

	for i in range(enemies.size()):
		var unit := enemies[i]["unit"] as EnemyBase
		if unit == null or not unit.is_alive():
			continue

		var distance := _manhattan_distance(player_tile, enemies[i]["tile"])
		if distance <= max_range and distance < best_distance:
			best_index = i
			best_distance = distance

	return best_index


func _attack() -> void:
	if not battle_started or battle_over:
		return
	if player_attacked:
		message_label.text = "You have already attacked this turn."
		return

	var target_index := _get_target_enemy_index(player_attack_range)
	if target_index == -1:
		message_label.text = "No enemy is in attack range."
		return

	var unit := enemies[target_index]["unit"] as EnemyBase
	unit.take_damage(player_attack)
	player_attacked = true

	if not unit.is_alive():
		message_label.text = "%s defeated %s!" % [player_name, unit.display_name]
	else:
		message_label.text = "%s dealt %d damage to %s." % [
			player_name, player_attack, unit.display_name
		]

	if _count_living_enemies() == 0:
		_complete_stage()

	_update_interface()
	save_current_battle()
	queue_redraw()


func _use_special_ability() -> void:
	if not battle_started or battle_over:
		return
	if special_used:
		message_label.text = "Your special ability has already been used this turn."
		return

	if selected_character == "John":
		var target_index := _get_target_enemy_index(1)
		if target_index == -1:
			message_label.text = "Ghostly Strike requires an adjacent enemy."
			return

		var unit := enemies[target_index]["unit"] as EnemyBase
		var damage := int(round(float(player_attack) * 1.5))
		unit.take_damage(damage)
		message_label.text = "John used Ghostly Strike for %d damage!" % damage
		special_used = true
		player_attacked = true
	else:
		var hit_count := 0
		var damage := player_attack * 2

		for i in range(enemies.size()):
			var unit := enemies[i]["unit"] as EnemyBase
			if unit == null or not unit.is_alive():
				continue

			if _manhattan_distance(player_tile, enemies[i]["tile"]) <= 2:
				unit.take_damage(damage)
				hit_count += 1

		if hit_count == 0:
			message_label.text = "Tentacle Burst needs an enemy within 2 tiles."
			return

		message_label.text = "Rose used Tentacle Burst and hit %d enemies!" % hit_count
		special_used = true
		player_attacked = true

	if _count_living_enemies() == 0:
		_complete_stage()

	_update_interface()
	save_current_battle()
	queue_redraw()


# ------------------------------------------------------------
# ENEMY TURN
# ------------------------------------------------------------

func _enemy_turn() -> void:
	if not battle_started or battle_over:
		return

	var messages: Array[String] = []

	for i in range(enemies.size()):
		var unit := enemies[i]["unit"] as EnemyBase
		if unit == null or not unit.is_alive():
			continue

		var enemy_tile: Vector2i = enemies[i]["tile"]
		var distance := _manhattan_distance(enemy_tile, player_tile)

		if distance > unit.attack_range:
			enemy_tile = _move_enemy_toward_player(
				enemy_tile,
				unit.move_range,
				i
			)
			enemies[i]["tile"] = enemy_tile
			distance = _manhattan_distance(enemy_tile, player_tile)

		if distance <= unit.attack_range:
			player_health = maxi(0, player_health - unit.attack_damage)
			messages.append(
				"%s hit %s for %d damage." % [
					unit.display_name,
					player_name,
					unit.attack_damage
				]
			)

		if player_health <= 0:
			break

	if player_health <= 0:
		battle_over = true
		message_label.text = "%s has been defeated. Return to stages to try again." % player_name
		battle_finished.emit("defeat")
	elif _count_living_enemies() == 0:
		_complete_stage()
	else:
		player_moved = false
		player_attacked = false
		special_used = false
		move_mode = false
		message_label.text = " ".join(messages) if not messages.is_empty() else "The enemies advance. Your turn."

	_update_interface()
	save_current_battle()
	queue_redraw()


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
			if next != goal and _is_enemy_at_except(next, enemy_index):
				continue

			visited[next] = true
			came_from[next] = current
			frontier.append(next)

	return []


func _is_enemy_at_except(tile: Vector2i, ignored_index: int) -> bool:
	for i in range(enemies.size()):
		if i == ignored_index:
			continue

		var unit := enemies[i]["unit"] as EnemyBase
		if unit != null and unit.is_alive() and enemies[i]["tile"] == tile:
			return true

	return false


# ------------------------------------------------------------
# STAGE COMPLETION
# ------------------------------------------------------------

func _count_living_enemies() -> int:
	var count := 0
	for enemy in enemies:
		var unit := enemy["unit"] as EnemyBase
		if unit != null and unit.is_alive():
			count += 1
	return count


func _complete_stage() -> void:
	if stage_completed:
		return

	stage_completed = true
	battle_over = true
	message_label.text = "VICTORY! You defeated every enemy."
	StageData.unlock_next_stage(stage_index)
	battle_finished.emit("victory")
	_update_interface()
	save_current_battle()


# ------------------------------------------------------------
# UI UPDATE
# ------------------------------------------------------------

func _update_interface() -> void:
	if not is_instance_valid(title_label):
		return

	title_label.text = "%s  |  %s" % [level_name, stage_name]
	info_label.text = (
		"%s (%s): %d/%d HP  |  ATK: %d  |  RANGE: %d  |  "
		+ "ENEMIES: %d/%d  |  DIFFICULTY: %d"
	) % [
		player_name,
		player_role,
		player_health,
		player_max_health,
		player_attack,
		player_attack_range,
		_count_living_enemies(),
		enemies.size(),
		difficulty
	]

	move_button.disabled = not battle_started or battle_over or player_moved
	attack_button.disabled = (
		not battle_started
		or battle_over
		or player_attacked
		or _get_target_enemy_index(player_attack_range) == -1
	)
	ability_button.disabled = not battle_started or battle_over or special_used
	end_turn_button.disabled = not battle_started or battle_over
	back_button.disabled = false
	queue_redraw()


# ------------------------------------------------------------
# SAVE BATTLE
# ------------------------------------------------------------

func save_current_battle() -> void:
	if not battle_started:
		return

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
		"selected_character": selected_character,
		"player_name": player_name,
		"player_role": player_role,
		"player_health": player_health,
		"player_max_health": player_max_health,
		"player_attack": player_attack,
		"player_attack_range": player_attack_range,
		"player_x": player_tile.x,
		"player_y": player_tile.y,
		"player_moved": player_moved,
		"player_attacked": player_attacked,
		"special_used": special_used,
		"battle_over": battle_over,
		"stage_completed": stage_completed,
		"enemies": enemy_saves,
		"obstacles": obstacle_saves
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
	map_columns = clampi(int(data.get("map_columns", 16)), 10, 30)
	map_rows = clampi(int(data.get("map_rows", 12)), 8, 24)
	enemy_count = int(data.get("enemy_count", 1))
	obstacle_density = float(data.get("obstacle_density", 0.0))
	is_boss_stage = bool(data.get("is_boss_stage", false))

	selected_character = str(data.get("selected_character", "John"))
	player_name = str(data.get("player_name", "John Egbert"))
	player_role = str(data.get("player_role", "MELEE"))
	player_max_health = int(data.get("player_max_health", 120))
	player_health = clampi(int(data.get("player_health", player_max_health)), 0, player_max_health)
	player_attack = int(data.get("player_attack", 25))
	player_attack_range = int(data.get("player_attack_range", 1))
	player_tile = Vector2i(int(data.get("player_x", 2)), int(data.get("player_y", 2)))
	player_moved = bool(data.get("player_moved", false))
	player_attacked = bool(data.get("player_attacked", false))
	special_used = bool(data.get("special_used", false))
	battle_over = bool(data.get("battle_over", false))
	stage_completed = bool(data.get("stage_completed", false))

	move_mode = false
	selected_tile = Vector2i(-1, -1)

	_set_terrain_style()
	_generate_battlefield()

	obstacles.clear()
	obstacle_styles.clear()
	for obstacle_data in data.get("obstacles", []):
		var tile := Vector2i(
			int(obstacle_data.get("x", 0)),
			int(obstacle_data.get("y", 0))
		)
		obstacles.append(tile)
		obstacle_styles[tile] = int(obstacle_data.get("style", 0))

	enemies.clear()
	for enemy_data in data.get("enemies", []):
		var unit := _create_enemy(str(enemy_data.get("name", "Imp")))
		if unit == null:
			continue

		unit.max_health = int(enemy_data.get("max_health", 100))
		unit.health = clampi(int(enemy_data.get("health", unit.max_health)), 0, unit.max_health)
		unit.attack_damage = int(enemy_data.get("attack_damage", 15))
		unit.move_range = int(enemy_data.get("move_range", 1))
		unit.attack_range = int(enemy_data.get("attack_range", 1))

		enemies.append({
			"unit": unit,
			"tile": Vector2i(
				int(enemy_data.get("x", 0)),
				int(enemy_data.get("y", 0))
			)
		})

	setup_complete = true
	battle_started = true
	character_chosen = true
	_update_interface()
	_fit_camera()
	queue_redraw()


# ------------------------------------------------------------
# RETURN TO STAGES
# ------------------------------------------------------------

func _return_to_stages() -> void:
	if battle_started:
		save_current_battle()

	var error := get_tree().change_scene_to_file(STAGE_SELECT_PATH)
	if error != OK:
		push_error("Could not return to stage select: " + STAGE_SELECT_PATH)
