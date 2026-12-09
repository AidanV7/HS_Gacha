extends Node2D

enum StatesEnum {IDLE = 0, PLACING = 1, MOVING = 2, REVISING = 3}

const FURNITURE_SCENE: PackedScene = preload("res://scenes/furniture.tscn")
const PAUSE_MENU_SCENE: PackedScene = preload("res://scenes/pause_menu.tscn")
const GACHA_MENU_SCENE: PackedScene = preload("res://scenes/gacha_menu.tscn")
const HOME_BASE_PLAYER_SCRIPT: Script = preload("res://scripts/home_base_player.gd")
const TUTORIAL_MANAGER_SCRIPT: Script = preload("res://scripts/tutorial/tutorial_manager.gd")
const STAGE_SELECT_PATH := "res://scenes/stage_select.tscn"
const MAIN_MENU_PATH := "res://scenes/main_menu.tscn"
const FURNITURE_SAVE_PATH := "user://home_base_furniture.cfg"

@onready var map: TileMapLayer = $Floor

var state = StatesEnum.IDLE
var selected_piece: Furniture = null
var occupied_slots: Array[Vector2i] = []
var furniture_list: Array[Furniture] = []
var furniture_info
var end_pos: Vector2i
var initial_pos: Vector2i
var original_piece_position: Vector2
var timer := 0
var is_dragging := false
var pause_menu: Control
var gacha_menu: Control
var ui_layer: CanvasLayer
var home_ui: Control
var menu_open := false
var home_player: CharacterBody2D
var tutorial_manager: Node
var interaction_prompt: Label
var nearby_interaction: String = ""


func _ready() -> void:
	MusicManager.play_main_theme()
	$Walls.rebuild()
	load_furniture_info()
	_create_ui_layer()
	_create_pause_menu()
	_connect_confirmation_buttons()

	var loaded_door := _load_furniture()
	if not loaded_door:
		add_the_door()

	update_occupied_slots()
	_create_tutorial_manager()
	_create_home_player()


func _input(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed and not event.echo):
		return

	if event.keycode == KEY_ESCAPE:
		if is_instance_valid(gacha_menu):
			gacha_menu.queue_free()
			get_viewport().set_input_as_handled()
			return

		if state == StatesEnum.PLACING and is_instance_valid(selected_piece):
			_cancel_placement()
			get_viewport().set_input_as_handled()
			return

		if state == StatesEnum.REVISING:
			_cancel_revision()
			get_viewport().set_input_as_handled()
			return

		if menu_open:
			_close_pause_menu()
		else:
			_open_pause_menu()
		get_viewport().set_input_as_handled()
		return

	if event.keycode == KEY_E and not menu_open and state == StatesEnum.IDLE:
		if tutorial_manager != null and bool(tutorial_manager.get("tutorial_active")):
			return
		if not nearby_interaction.is_empty():
			_interact_with_nearby_object()
			get_viewport().set_input_as_handled()


func _unhandled_input(event: InputEvent) -> void:
	if not event is InputEventMouseButton:
		return
	if event.button_index != MOUSE_BUTTON_LEFT:
		return

	if event.pressed:
		if state == StatesEnum.PLACING and timer > 10:
			_place_selected_piece()
			get_viewport().set_input_as_handled()
		elif (
			state == StatesEnum.REVISING
			and not home_ui.get_node("ReviseConfirmation").visible
			and timer > 10
		):
			_begin_revision()
			get_viewport().set_input_as_handled()
	else:
		if state == StatesEnum.REVISING and is_dragging:
			_finish_revision_drag()
			get_viewport().set_input_as_handled()


func _process(_delta: float) -> void:
	timer += 1
	var build_grist_label := home_ui.get_node_or_null("BuildGristLabel") as Label
	if build_grist_label != null:
		build_grist_label.text = "BUILD GRIST: %d" % WeaponManager.build_grist
	_update_player_control()
	_update_interaction_prompt()
	if is_instance_valid(home_player):
		var follow_camera := get_node_or_null("Camera2D") as Camera2D
		if follow_camera != null:
			follow_camera.position = home_player.position

	match state:
		StatesEnum.PLACING:
			$Floor/OccupiedTiles.visible = true
			$Floor/PreviewTiles.visible = true

			if is_instance_valid(selected_piece):
				var mouse_tile: Vector2i = map.local_to_map(map.get_local_mouse_position())
				selected_piece.position = map.map_to_local(mouse_tile)
				selected_piece.initial_tile = mouse_tile
				selected_piece.update_occupied_tiles()
				update_footprint_preview()

		StatesEnum.REVISING:
			$Floor/OccupiedTiles.visible = true
			$Floor/PreviewTiles.visible = true

			if is_dragging and is_instance_valid(selected_piece):
				var mouse_tile: Vector2i = map.local_to_map(map.get_local_mouse_position())
				selected_piece.position = map.map_to_local(mouse_tile)
				selected_piece.initial_tile = mouse_tile
				selected_piece.update_occupied_tiles()
				update_footprint_preview()

		_:
			$Floor/OccupiedTiles.visible = true
			$Floor/OccupiedTiles.clear()
			$Floor/PreviewTiles.clear()
			if home_ui.get_node("ReviseConfirmation").visible:
				home_ui.get_node("ReviseConfirmation").visible = false


func _create_tutorial_manager() -> void:
	tutorial_manager = TUTORIAL_MANAGER_SCRIPT.new()
	tutorial_manager.name = "TutorialManager"
	add_child(tutorial_manager)


func _create_home_player() -> void:
	var floor_rect: Rect2i = map.get_used_rect()
	var center_tile: Vector2i = floor_rect.position + floor_rect.size / 2
	var player := CharacterBody2D.new()
	player.name = "HomeBasePlayer"
	player.set_script(HOME_BASE_PLAYER_SCRIPT)
	player.position = map.map_to_local(center_tile)
	add_child(player)
	home_player = player

	var first_corner: Vector2 = map.map_to_local(floor_rect.position)
	var last_corner: Vector2 = map.map_to_local(floor_rect.position + floor_rect.size - Vector2i.ONE)
	var bounds_position := Vector2(minf(first_corner.x, last_corner.x), minf(first_corner.y, last_corner.y))
	var bounds_end := Vector2(maxf(first_corner.x, last_corner.x), maxf(first_corner.y, last_corner.y))
	for piece: Furniture in furniture_list:
		if not is_instance_valid(piece):
			continue
		if _get_furniture_interaction_type(piece) != "":
			bounds_position.x = minf(bounds_position.x, piece.position.x - 90.0)
			bounds_position.y = minf(bounds_position.y, piece.position.y - 70.0)
			bounds_end.x = maxf(bounds_end.x, piece.position.x + 90.0)
			bounds_end.y = maxf(bounds_end.y, piece.position.y + 70.0)
	if home_player.get("movement_bounds") != null:
		home_player.set("movement_bounds", Rect2(bounds_position + Vector2(35, 20), bounds_end - bounds_position - Vector2(70, 40)))

	var camera := get_node_or_null("Camera2D") as Camera2D
	if camera != null:
		camera.position = player.position


func _update_player_control() -> void:
	if not is_instance_valid(home_player):
		return
	var tutorial_is_open := tutorial_manager != null and bool(tutorial_manager.get("tutorial_active"))
	var can_move := state == StatesEnum.IDLE and not menu_open and not tutorial_is_open
	home_player.set("movement_enabled", can_move)


func _update_interaction_prompt() -> void:
	if not is_instance_valid(interaction_prompt):
		return
	nearby_interaction = ""
	if not is_instance_valid(home_player) or menu_open or state != StatesEnum.IDLE:
		interaction_prompt.visible = false
		return
	if tutorial_manager != null and bool(tutorial_manager.get("tutorial_active")):
		interaction_prompt.visible = false
		return

	var closest_distance := 115.0
	for piece: Furniture in furniture_list:
		if not is_instance_valid(piece):
			continue
		var interaction_type := _get_furniture_interaction_type(piece)
		if interaction_type.is_empty():
			continue
		var distance := home_player.global_position.distance_to(piece.global_position)
		if distance <= closest_distance:
			closest_distance = distance
			nearby_interaction = interaction_type

	interaction_prompt.visible = not nearby_interaction.is_empty()
	if nearby_interaction == "alchemiter":
		interaction_prompt.text = "E   USE ALCHEMITER"
	elif nearby_interaction == "door":
		interaction_prompt.text = "E   SELECT EXPEDITION"


func _get_furniture_interaction_type(piece: Furniture) -> String:
	var furniture_id := piece.furniture_id.to_lower()
	var furniture_function := str(piece.function).to_lower()
	var furniture_name := piece.furniture_name.to_lower()
	if furniture_id.contains("alchemiter") or furniture_function.contains("alchemiter") or furniture_name.contains("alchemiter"):
		return "alchemiter"
	if furniture_id.contains("door") or furniture_function.contains("door") or furniture_name.contains("door"):
		return "door"
	return ""


func _interact_with_nearby_object() -> void:
	match nearby_interaction:
		"alchemiter":
			var steps: Array[String] = [
				"The Alchemiter is where you discover weapon blueprints. Walk up to it and press E whenever you want to use it.",
				"Blueprint Grist pays for rolls. A roll unlocks a blueprint, but does not give you the weapon. Open Weapon Forge to spend Crafting Grist and build it."
			]
			tutorial_manager.start_tutorial("alchemiter_intro", "THE ALCHEMITER", steps, _open_gacha_menu)
			if tutorial_manager.is_completed("alchemiter_intro"):
				_open_gacha_menu()
		"door":
			var steps: Array[String] = [
				"This door leads out of your base and into the expedition menu.",
				"Choose an unlocked stage. Each stage has its own enemies and difficulty.",
				"Win battles to earn Grist, then return here to roll blueprints, craft weapons, and improve your base."
			]
			tutorial_manager.start_tutorial("expedition_intro", "YOUR FIRST EXPEDITION", steps, _open_level_select)
			if tutorial_manager.is_completed("expedition_intro"):
				_open_level_select()


func _on_gacha_menu_closed() -> void:
	gacha_menu = null
	if pause_menu == null or not pause_menu.visible:
		menu_open = false


func _place_selected_piece() -> void:
	if not is_instance_valid(selected_piece):
		state = StatesEnum.IDLE
		return

	selected_piece.update_occupied_tiles()
	if not is_furniture_placeable():
		home_ui.get_node("Status").override("Occupied")
		return

	var cost := maxi(0, selected_piece.build_cost)
	if cost > 0 and not WeaponManager.spend_build_grist(cost):
		home_ui.get_node("Status").override("Need %d Build Grist" % cost)
		return

	selected_piece.on_anchored()
	furniture_list.append(selected_piece)
	selected_piece = null
	update_occupied_slots()
	save_furniture()
	state = StatesEnum.IDLE


func _cancel_placement() -> void:
	if is_instance_valid(selected_piece):
		selected_piece.queue_free()

	selected_piece = null
	state = StatesEnum.IDLE
	$Floor/PreviewTiles.clear()
	$Floor/PreviewTiles.visible = false
	$Floor/OccupiedTiles.clear()

	if is_instance_valid(home_ui.get_node("Inventory")):
		home_ui.get_node("Inventory").visible = false


func load_furniture_info() -> void:
	var file := FileAccess.open("res://data/furniture_types.json", FileAccess.READ)
	if file == null:
		push_error("Could not open res://data/furniture_types.json")
		return

	var json := JSON.new()
	var json_error := json.parse(file.get_as_text())
	if json_error != OK:
		push_error("Furniture JSON error: " + json.get_error_message())
		return

	furniture_info = json.data


func is_furniture_placeable() -> bool:
	if not is_instance_valid(selected_piece):
		return false

	for tile in selected_piece.occupied_tiles:
		if tile in occupied_slots:
			return false

	return true


func _on_inventory_item_clicked(id: String) -> void:
	if state != StatesEnum.IDLE or menu_open:
		return

	timer = 0
	selected_piece = FURNITURE_SCENE.instantiate() as Furniture
	if selected_piece == null:
		push_error("Could not instance furniture.tscn.")
		return

	selected_piece.furniture_id = id
	add_child(selected_piece)
	$Floor/PreviewTiles.clear()
	$Floor/PreviewTiles.visible = true
	state = StatesEnum.PLACING


func update_footprint_preview() -> void:
	$Floor/PreviewTiles.clear()

	if not is_instance_valid(selected_piece):
		return

	for tile in selected_piece.occupied_tiles:
		if is_furniture_placeable():
			$Floor/PreviewTiles.set_cell(tile, 1, Vector2i(1, 0))
		elif tile not in occupied_slots:
			$Floor/PreviewTiles.set_cell(tile, 1, Vector2i(0, 1))


func update_occupied_slots() -> void:
	occupied_slots.clear()
	$Floor/OccupiedTiles.clear()

	for piece: Furniture in furniture_list:
		if not is_instance_valid(piece):
			continue
		if piece == selected_piece and is_dragging:
			continue

		piece.update_occupied_tiles()
		for tile: Vector2i in piece.occupied_tiles:
			occupied_slots.append(tile)
			$Floor/OccupiedTiles.set_cell(tile, 1, Vector2i(0, 0))


func _on_revise_button_pressed() -> void:
	if state != StatesEnum.IDLE or menu_open:
		return

	$Floor/PreviewTiles.visible = true
	$Floor/OccupiedTiles.visible = true
	state = StatesEnum.REVISING
	timer = 0
	home_ui.get_node("Status").override("Select furniture to move.")


func _begin_revision() -> void:
	var clicked_tile: Vector2i = map.local_to_map(map.get_local_mouse_position())

	for piece: Furniture in furniture_list:
		if not is_instance_valid(piece):
			continue

		piece.update_occupied_tiles()
		if clicked_tile in piece.occupied_tiles:
			selected_piece = piece
			initial_pos = piece.initial_tile
			end_pos = piece.initial_tile
			original_piece_position = piece.position
			is_dragging = true
			update_occupied_slots()
			return

	home_ui.get_node("Status").override("Select a piece of furniture.")


func _finish_revision_drag() -> void:
	if not is_instance_valid(selected_piece):
		_cancel_revision()
		return

	is_dragging = false
	end_pos = selected_piece.initial_tile
	$Floor/PreviewTiles.clear()
	home_ui.get_node("ReviseConfirmation").position = home_ui.get_local_mouse_position()
	home_ui.get_node("ReviseConfirmation").visible = true


func _connect_confirmation_buttons() -> void:
	var confirmation := home_ui.get_node("ReviseConfirmation")

	if not confirmation.is_connected("confirmed", _confirm_revision):
		confirmation.connect("confirmed", _confirm_revision)
	if not confirmation.is_connected("cancelled", _cancel_revision):
		confirmation.connect("cancelled", _cancel_revision)


func _confirm_revision() -> void:
	if not is_instance_valid(selected_piece):
		_cancel_revision()
		return

	selected_piece.initial_tile = end_pos
	selected_piece.position = map.map_to_local(end_pos)
	selected_piece.update_occupied_tiles()

	if not is_furniture_placeable():
		home_ui.get_node("Status").override("That space is occupied.")
		_cancel_revision()
		return

	selected_piece.on_anchored()
	home_ui.get_node("ReviseConfirmation").visible = false
	$Floor/PreviewTiles.clear()
	is_dragging = false
	selected_piece = null
	state = StatesEnum.IDLE
	update_occupied_slots()
	save_furniture()
	home_ui.get_node("Status").override("Furniture moved.")


func _cancel_revision() -> void:
	if is_instance_valid(selected_piece):
		_restore_revision_piece()

	home_ui.get_node("ReviseConfirmation").visible = false
	$Floor/PreviewTiles.clear()
	is_dragging = false
	selected_piece = null
	state = StatesEnum.IDLE
	update_occupied_slots()


func _restore_revision_piece() -> void:
	if not is_instance_valid(selected_piece):
		return

	selected_piece.initial_tile = initial_pos
	selected_piece.position = original_piece_position
	selected_piece.update_occupied_tiles()
	selected_piece.on_anchored()


func add_the_door() -> void:
	var door := FURNITURE_SCENE.instantiate() as Furniture
	if door == null:
		return

	door.furniture_id = "door"
	var door_tile := map.local_to_map(Vector2i(-100, -40))
	door.initial_tile = door_tile
	door.position = map.map_to_local(door_tile)
	add_child(door)
	door.on_anchored()
	door.update_occupied_tiles()
	furniture_list.append(door)
	update_occupied_slots()


func save_furniture() -> void:
	var config := ConfigFile.new()
	var saved_items: Array[Dictionary] = []

	for piece: Furniture in furniture_list:
		if not is_instance_valid(piece):
			continue

		saved_items.append({
			"furniture_id": piece.furniture_id,
			"tile_x": piece.initial_tile.x,
			"tile_y": piece.initial_tile.y
		})

	config.set_value("home_base", "furniture", saved_items)
	var error := config.save(FURNITURE_SAVE_PATH)
	if error != OK:
		push_error("Could not save home base furniture. Error: %s" % error)


func _load_furniture() -> bool:
	var config := ConfigFile.new()
	var error := config.load(FURNITURE_SAVE_PATH)
	if error != OK:
		return false

	var saved_items: Array = config.get_value("home_base", "furniture", [])
	var loaded_door := false

	for item in saved_items:
		if not item is Dictionary:
			continue

		var furniture_id := str(item.get("furniture_id", ""))
		if furniture_id.is_empty():
			continue

		var piece := FURNITURE_SCENE.instantiate() as Furniture
		if piece == null:
			continue

		piece.furniture_id = furniture_id
		var tile := Vector2i(
			int(item.get("tile_x", 0)),
			int(item.get("tile_y", 0))
		)
		piece.initial_tile = tile
		piece.position = map.map_to_local(tile)
		add_child(piece)
		piece.on_anchored()
		piece.update_occupied_tiles()
		furniture_list.append(piece)

		if furniture_id == "door":
			loaded_door = true

	update_occupied_slots()
	return loaded_door


func _create_ui_layer() -> void:
	ui_layer = CanvasLayer.new()
	ui_layer.name = "ScreenUI"
	ui_layer.layer = 10
	add_child(ui_layer)

	# Keep the home base interface fixed to the screen instead of the camera.
	home_ui = get_node("Control") as Control
	remove_child(home_ui)
	ui_layer.add_child(home_ui)
	home_ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	home_ui.offset_left = 0.0
	home_ui.offset_top = 0.0
	home_ui.offset_right = 0.0
	home_ui.offset_bottom = 0.0
	home_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var title := home_ui.get_node("Label") as Label
	title.position = Vector2(24, 16)
	title.size = Vector2(300, 42)
	title.text = "HOME BASE"

	var status := home_ui.get_node("Status") as Label
	status.position = Vector2(26, 62)
	status.size = Vector2(420, 30)

	var build_grist_label := Label.new()
	build_grist_label.name = "BuildGristLabel"
	build_grist_label.position = Vector2(26, 94)
	build_grist_label.size = Vector2(260, 26)
	build_grist_label.add_theme_font_size_override("font_size", 16)
	build_grist_label.add_theme_color_override("font_color", Color("#f2a400"))
	build_grist_label.text = "BUILD GRIST: %d" % WeaponManager.build_grist
	home_ui.add_child(build_grist_label)

	interaction_prompt = Label.new()
	interaction_prompt.name = "InteractionPrompt"
	interaction_prompt.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	interaction_prompt.position = Vector2(-170, -72)
	interaction_prompt.size = Vector2(340, 42)
	interaction_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	interaction_prompt.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	interaction_prompt.add_theme_font_size_override("font_size", 18)
	interaction_prompt.add_theme_color_override("font_color", Color("#f4f1df"))
	interaction_prompt.text = ""
	interaction_prompt.visible = false
	interaction_prompt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	home_ui.add_child(interaction_prompt)

	var revise_button := home_ui.get_node("ReviseButton") as Button
	revise_button.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	revise_button.offset_left = -230
	revise_button.offset_top = 16
	revise_button.offset_right = -136
	revise_button.offset_bottom = 110
	revise_button.custom_minimum_size = Vector2(94, 94)

	var place_button := home_ui.get_node("PlaceButton") as Button
	place_button.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	place_button.offset_left = -104
	place_button.offset_top = 16
	place_button.offset_right = -10
	place_button.offset_bottom = 110
	place_button.custom_minimum_size = Vector2(94, 94)

	var inventory := home_ui.get_node("Inventory") as PanelContainer
	inventory.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	inventory.offset_left = -454
	inventory.offset_top = 122
	inventory.offset_right = -10
	inventory.offset_bottom = 490
	inventory.custom_minimum_size = Vector2(444, 368)
	inventory.visible = false

	var confirmation := home_ui.get_node("ReviseConfirmation") as PanelContainer
	confirmation.set_anchors_preset(Control.PRESET_TOP_LEFT)
	confirmation.position = Vector2(24, 110)


func _create_pause_menu() -> void:
	var instance: Node = PAUSE_MENU_SCENE.instantiate()
	pause_menu = instance as Control

	if pause_menu == null:
		push_error("The root of pause_menu.tscn must be a Control node.")
		instance.free()
		return

	pause_menu.name = "PauseMenu"
	pause_menu.process_mode = Node.PROCESS_MODE_ALWAYS
	pause_menu.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pause_menu.offset_left = 0.0
	pause_menu.offset_top = 0.0
	pause_menu.offset_right = 0.0
	pause_menu.offset_bottom = 0.0
	pause_menu.z_index = 0
	pause_menu.hide()
	ui_layer.add_child(pause_menu)

	var resume_button := pause_menu.find_child("ResumeButton", true, false) as Button
	var menu_button := pause_menu.find_child("MenuButton", true, false) as Button
	var quit_button := pause_menu.find_child("QuitButton", true, false) as Button

	if resume_button != null and not resume_button.pressed.is_connected(_close_pause_menu):
		resume_button.pressed.connect(_close_pause_menu)
	if menu_button != null and not menu_button.pressed.is_connected(_on_main_menu_pressed):
		menu_button.pressed.connect(_on_main_menu_pressed)
	if quit_button != null and not quit_button.pressed.is_connected(_on_quit_pressed):
		quit_button.pressed.connect(_on_quit_pressed)


func _open_pause_menu() -> void:
	if pause_menu == null:
		push_error("Pause menu is missing. Check res://scenes/pause_menu.tscn.")
		return

	menu_open = true
	pause_menu.show()
	get_tree().paused = true


func _close_pause_menu() -> void:
	menu_open = false

	if pause_menu != null:
		pause_menu.hide()

	get_tree().paused = false


func _open_gacha_menu() -> void:
	if is_instance_valid(gacha_menu):
		return

	var instance := GACHA_MENU_SCENE.instantiate()
	gacha_menu = instance as Control

	if gacha_menu == null:
		push_error("The root of gacha_menu.tscn must be a Control node.")
		instance.free()
		return

	menu_open = true
	gacha_menu.name = "GachaMenu"
	gacha_menu.process_mode = Node.PROCESS_MODE_ALWAYS
	gacha_menu.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	gacha_menu.offset_left = 0.0
	gacha_menu.offset_top = 0.0
	gacha_menu.offset_right = 0.0
	gacha_menu.offset_bottom = 0.0
	gacha_menu.z_index = 1
	gacha_menu.tree_exiting.connect(_on_gacha_menu_closed)
	ui_layer.add_child(gacha_menu)


func _on_furniture_pressed() -> void:
	home_ui.get_node("Status").override("FURNITURE — COMING SOON")


func _on_settings_pressed() -> void:
	home_ui.get_node("Status").override("SETTINGS — COMING SOON")


func _on_main_menu_pressed() -> void:
	var tree := get_tree()
	if tree == null:
		return

	tree.paused = false
	var error := tree.change_scene_to_file(MAIN_MENU_PATH)
	if error != OK:
		push_error("Could not open Main Menu: " + MAIN_MENU_PATH)


func _on_quit_pressed() -> void:
	var tree := get_tree()
	if tree == null:
		return

	tree.paused = false
	tree.quit()


func _open_character_menu() -> void:
	home_ui.get_node("Status").override("CHARACTER CUSTOMISATION — COMING SOON")


func _open_level_select() -> void:
	var tree := get_tree()
	if tree == null:
		return

	tree.paused = false
	LoadingScreen.go(tree, STAGE_SELECT_PATH)
