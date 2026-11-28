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

var enemies: Array[Dictionary] = []
var obstacles: Array[Vector2i] = []
var obstacle_styles: Dictionary = {}
var valid_tiles: Dictionary = {}

var player_moved := false
var player_attacked := false
var battle_over := false
var move_mode := false
var attack_mode := false
var selected_enemy_index := -1
var selected_tile := Vector2i(-1, -1)

var camera: Camera2D
var ui_layer: CanvasLayer

var title_label: Label
var info_label: Label
var message_label: Label

var move_button: Button
var attack_button: Button
var end_turn_button: Button
var back_button: Button
var stats_button: Button

var stats_menu: Control

var background_color := Color("#191520")
var grid_color := Color("#93808d")
var tile_color := Color("#49404b")
var alternate_tile_color := Color("#5b4b56")
var obstacle_color := Color("#2c2734")

var setup_complete := false
var stage_was_selected := false


func _ready() -> void:
	_create_components()
	_build_camera()
	build_interface()

	if SaveManager.load_on_next_battle:
		var saved_data: Dictionary = SaveManager.get_battle_data()
		SaveManager.load_on_next_battle = false

		if not saved_data.is_empty():
			restore_saved_battle(saved_data)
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
	var available_height := maxf(240.0, view.y - 220.0)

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
	stage_name = str(selected_stage.get("name", "BATTLE"))
	level_name = str(selected_stage.get("level_name", "UNKNOWN LEVEL"))
	terrain = str(selected_stage.get("terrain", "ruins"))
	enemy_name = str(selected_stage.get("enemy", "Imp"))

	difficulty = maxi(
		1,
		int(selected_stage.get("difficulty", 1))
	)

	map_seed = int(selected_stage.get("map_seed", 1000))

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

	stage_completed = false
	player_tile = Vector2i(2, 2)

	player_moved = false
	player_attacked = false
	battle_over = false
	move_mode = false
	attack_mode = false
	selected_enemy_index = -1
	selected_tile = Vector2i(-1, -1)

	apply_character_stats(true)

	if is_instance_valid(board):
		set_terrain_style()
		generate_battlefield()
		update_interface()
		fit_camera()
		queue_redraw()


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


func on_move_pressed() -> void:
	if battle_over:
		return

	if player_moved:
		message_label.text = "You have already moved this turn."
		return

	move_mode = true

	message_label.text = (
		"Click a tile within %d spaces to move."
		% player_move_range
	)


func try_move_player(destination: Vector2i) -> void:
	if battle_over or destination == player_tile:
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
	selected_tile = destination

	message_label.text = "Moved. Attack or end your turn."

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
	message_label.text = "Click the enemy you want to attack."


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

	move_button = make_button(
		"MOVE",
		buttons,
		on_move_pressed
	)

	attack_button = make_button(
		"ATTACK",
		buttons,
		attack
	)

	end_turn_button = make_button(
		"END TURN",
		buttons,
		enemy_turn
	)

	back_button = make_button(
		"BACK TO STAGES",
		buttons,
		return_to_stages
	)

	stats_button = make_button(
		"STATS",
		buttons,
		toggle_stats_panel
	)

	stats_menu = StatsMenuScript.new()
	stats_menu.name = "BattleStatsMenu"
	root.add_child(stats_menu)

	stats_menu.configure(
		selected_character,
		get_stats_menu_data()
	)

	stats_menu.stats_changed.connect(on_stats_changed)


func make_button(
	label_text: String,
	parent: Node,
	callback: Callable
) -> Button:
	var button := Button.new()
	button.text = label_text
	button.custom_minimum_size = Vector2(125, 42)
	button.pressed.connect(callback)
	parent.add_child(button)

	return button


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

	title_label.text = "LEVEL: %s  |  %s" % [
		level_name,
		stage_name
	]

	title_label.add_theme_color_override(
		"font_color",
		Color("#f0e5f0")
	)

	info_label.text = (
		"%s  |  LV %d  |  %d/%d HP  |  ATK %d  |  "
		+ "ENEMIES %d/%d  |  DIFFICULTY %d"
	) % [
		selected_character.to_upper(),
		CharacterProgression.get_level(selected_character),
		player_health,
		player_max_health,
		player_attack,
		count_living_enemies(),
		enemies.size(),
		difficulty
	]

	move_button.disabled = battle_over or player_moved

	attack_button.disabled = (
		battle_over
		or player_attacked
		or get_adjacent_enemy_index() == -1
	)

	end_turn_button.disabled = battle_over
	stats_button.disabled = false

	queue_redraw()


# Input

func _input(event: InputEvent) -> void:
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
		if event.keycode == KEY_R:
			fit_camera()

		elif event.keycode == KEY_ESCAPE:
			if is_instance_valid(stats_menu) and stats_menu.is_open():
				stats_menu.close_menu()
			else:
				return_to_stages()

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

		if attack_mode:
			var target_index := get_enemy_index_at_tile(tile)

			if target_index == -1:
				message_label.text = "Click on an enemy to target it."
				return

			var target_data: Dictionary = enemies[target_index]
			var target_unit := target_data["unit"] as EnemyBase

			if target_unit == null or not target_unit.is_alive():
				message_label.text = "That enemy cannot be targeted."
				return

			var distance := manhattan_distance(player_tile, target_data["tile"])
			if distance > player_attack_range:
				message_label.text = "That enemy is outside attack range."
				return

			attack_mode = false
			selected_enemy_index = target_index
			combat.attack(target_index)
			update_interface()
			queue_redraw()
			return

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
