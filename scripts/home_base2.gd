extends Node2D

enum StatesEnum {IDLE = 0, PLACING = 1, MOVING = 2, REVISING = 3}

const FURNITURE_SCENE: PackedScene = preload("res://scenes/furniture.tscn")
const PAUSE_MENU_SCENE: PackedScene = preload("res://scenes/pause_menu.tscn")
const GACHA_MENU_SCENE: PackedScene = preload("res://scenes/gacha_menu.tscn")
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
<<<<<<< Updated upstream
var menu_open: bool
func _input(event: InputEvent) -> void:
	$Control/Label.text=str(get_local_mouse_position())+"\\n"+str($Floor.local_to_map(get_local_mouse_position()))+"\\n"+str(occupied_slots)+'\\n'+str(state)

	# Press G in the home base to open the weapon gacha.
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_G and not menu_open and state == StatesEnum.IDLE:
			_open_gacha_menu()
			get_viewport().set_input_as_handled()
			return

	if Input.is_action_just_pressed("escape"):
		if menu_open:
			_close_pause_menu()
		else:
			_open_pause_menu()
=======
var menu_open := false

>>>>>>> Stashed changes

func _ready() -> void:
	MusicManager.play_main_theme()
	$Walls.rebuild()
	load_furniture_info()
	_create_ui_layer()
	_create_pause_menu()
<<<<<<< Updated upstream
	add_the_door()
	
func _process(delta: float) -> void:
	
	timer+=1
	match state:
		StatesEnum.PLACING:
			$Floor/OccupiedTiles.visible=true
			$Floor/PreviewTiles.visible=true
			selected_piece.position=map.map_to_local(map.local_to_map(get_local_mouse_position()))
			selected_piece.initial_tile=map.local_to_map(get_local_mouse_position())
			selected_piece.update_occupied_tiles()
			update_footprint_preview()
			if Input.is_action_just_pressed("escape"):
				selected_piece.queue_free()
				selected_piece=null
				state=StatesEnum.IDLE
			if Input.is_action_just_pressed("left_click") and timer>10:
				if is_furniture_placeable():
					selected_piece.on_anchored()
					furniture_list.append(selected_piece)
					update_occupied_slots()
					
					selected_piece=null
					
					state=StatesEnum.IDLE
				else:
					$Control/Status.override("Occupied")
		StatesEnum.REVISING:
			if $Control/ReviseConfirmation.visible==false:
				if Input.is_action_just_pressed("left_click") and timer >10:
					initial_pos=$Floor.local_to_map(get_local_mouse_position())
					print(initial_pos)
					is_dragging=true
				if is_dragging:
					end_pos=$Floor.local_to_map(get_local_mouse_position())
					$Floor/PreviewTiles.clear()
					for x in range(min(initial_pos.x, end_pos.x), max(initial_pos.x, end_pos.x)):
						for y in range(min(initial_pos.y, end_pos.y), max(initial_pos.y, end_pos.y)):
							$Floor/PreviewTiles.set_cell(Vector2i(x, y), 1, Vector2i(1,0))
					
					if Input.is_action_just_released("left_click"):
						print(end_pos)
						is_dragging=false
						$Control/ReviseConfirmation.position=$Control.get_local_mouse_position()
						$Control/ReviseConfirmation.visible=true
			if $Control/ReviseConfirmation.visible==true:
				if Input.is_action_just_pressed("ui_accept"):
					for x in range(min(initial_pos.x, end_pos.x), max(initial_pos.x, end_pos.x)):
						for y in range(min(initial_pos.y, end_pos.y), max(initial_pos.y, end_pos.y)):
							$Floor.set_cell(Vector2i(x, y), 0, Vector2i(0,0))
					$Control/ReviseConfirmation.visible=false
					$Floor/PreviewTiles.clear()
					state=StatesEnum.IDLE
					print("nunts")
				if Input.is_action_just_pressed("ui_cancel"):
					$Control/ReviseConfirmation.visible=false
					$Floor/PreviewTiles.clear()
					state=StatesEnum.IDLE
		_:
			$Floor/OccupiedTiles.clear()
			$Floor/PreviewTiles.clear()
			$Control/ReviseConfirmation.visible=false
				
			
		
func load_furniture_info():
	var json=JSON.new()
	var file = FileAccess.open("res://data/furniture_types.json", FileAccess.READ)
	var content = file.get_as_text()
	var json_error = json.parse(content)
	furniture_info = json.data

func is_furniture_placeable()->bool:
	for tile in selected_piece.occupied_tiles:
		if tile in occupied_slots:
			return false
		
			
	return true
	
func _on_inventory_item_clicked(id) -> void:
	state=StatesEnum.PLACING
	timer=0
	selected_piece=furniture.instantiate()
	selected_piece.furniture_id=id
	selected_piece.footprint_size=Vector2i(2,2)
	add_child(selected_piece)

func update_footprint_preview()->void:
	$Floor/PreviewTiles.clear()
	
	for tile in selected_piece.occupied_tiles:
		if is_furniture_placeable():
			$Floor/PreviewTiles.set_cell(tile, 1, Vector2i(1,0))
		else:
			if tile not in occupied_slots:
				$Floor/PreviewTiles.set_cell(tile, 1, Vector2i(0, 1))

func update_occupied_slots()->void:
	occupied_slots=[]
	for furniture: Furniture in furniture_list:
		for tile in furniture.occupied_tiles:
			occupied_slots.append(tile)
			$Floor/OccupiedTiles.set_cell(tile, 1, Vector2i(0,0))

func _on_revise_button_pressed() -> void:
	$Floor/PreviewTiles.visible=true
	state=StatesEnum.REVISING
	timer=0

func add_the_door():
	var door=furniture.instantiate()
	door.furniture_id="door"
	door.position=map.map_to_local(map.local_to_map(Vector2i(-100,-40)))
	door.initial_tile=map.local_to_map(Vector2i(-100,-40))
	add_child(door)
	door.on_anchored()
	furniture_list.append(door)
	door.update_occupied_tiles()
=======
	_connect_confirmation_buttons()

	var loaded_door := _load_furniture()
	if not loaded_door:
		add_the_door()

	update_occupied_slots()


func _input(event: InputEvent) -> void:
	if $Control/Label != null:
		$Control/Label.text = (
			str(get_local_mouse_position())
			+ "\n" + str($Floor.local_to_map(get_local_mouse_position()))
			+ "\n" + str(occupied_slots)
			+ "\n" + str(state)
		)

	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_G and not menu_open and state == StatesEnum.IDLE:
			_open_gacha_menu()
			get_viewport().set_input_as_handled()
			return

		if event.keycode == KEY_ESCAPE:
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
			and not $Control/ReviseConfirmation.visible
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
			if $Control/ReviseConfirmation.visible:
				$Control/ReviseConfirmation.visible = false


func _place_selected_piece() -> void:
	if not is_instance_valid(selected_piece):
		state = StatesEnum.IDLE
		return

	selected_piece.update_occupied_tiles()
	if not is_furniture_placeable():
		$Control/Status.override("Occupied")
		return

	var cost := maxi(0, selected_piece.build_cost)
	if cost > 0 and not WeaponManager.spend_grist(cost):
		$Control/Status.override("Need %d Build Grist" % cost)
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

	if is_instance_valid($Control/Inventory):
		$Control/Inventory.visible = false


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
	$Control/Status.override("Select furniture to move.")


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

	$Control/Status.override("Select a piece of furniture.")


func _finish_revision_drag() -> void:
	if not is_instance_valid(selected_piece):
		_cancel_revision()
		return

	is_dragging = false
	end_pos = selected_piece.initial_tile
	$Floor/PreviewTiles.clear()
	$Control/ReviseConfirmation.position = $Control.get_local_mouse_position()
	$Control/ReviseConfirmation.visible = true


func _connect_confirmation_buttons() -> void:
	var confirmation := $Control/ReviseConfirmation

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
		$Control/Status.override("That space is occupied.")
		_cancel_revision()
		return

	selected_piece.on_anchored()
	$Control/ReviseConfirmation.visible = false
	$Floor/PreviewTiles.clear()
	is_dragging = false
	selected_piece = null
	state = StatesEnum.IDLE
	update_occupied_slots()
	save_furniture()
	$Control/Status.override("Furniture moved.")


func _cancel_revision() -> void:
	if is_instance_valid(selected_piece):
		_restore_revision_piece()

	$Control/ReviseConfirmation.visible = false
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
>>>>>>> Stashed changes


func _create_ui_layer() -> void:
	ui_layer = CanvasLayer.new()
	ui_layer.name = "ScreenUI"
	ui_layer.layer = 10
	add_child(ui_layer)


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
<<<<<<< Updated upstream

	# Screen UI belongs on a CanvasLayer so the Camera2D cannot move it.
=======
>>>>>>> Stashed changes
	pause_menu.z_index = 0
	pause_menu.hide()
	ui_layer.add_child(pause_menu)

	var resume_button := pause_menu.find_child("ResumeButton", true, false) as Button
	var menu_button := pause_menu.find_child("MenuButton", true, false) as Button
	var quit_button := pause_menu.find_child("QuitButton", true, false) as Button

	if resume_button != null and not resume_button.pressed.is_connected(_close_pause_menu):
		resume_button.pressed.connect(_close_pause_menu)
<<<<<<< Updated upstream


=======
>>>>>>> Stashed changes
	if menu_button != null and not menu_button.pressed.is_connected(_on_main_menu_pressed):
		menu_button.pressed.connect(_on_main_menu_pressed)
	if quit_button != null and not quit_button.pressed.is_connected(_on_quit_pressed):
		quit_button.pressed.connect(_on_quit_pressed)

<<<<<<< Updated upstream
	if quit_button != null and not quit_button.pressed.is_connected(_on_quit_pressed):
		quit_button.pressed.connect(_on_quit_pressed)
		
=======
>>>>>>> Stashed changes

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

	gacha_menu.name = "GachaMenu"
	gacha_menu.process_mode = Node.PROCESS_MODE_ALWAYS
	gacha_menu.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	gacha_menu.offset_left = 0.0
	gacha_menu.offset_top = 0.0
	gacha_menu.offset_right = 0.0
	gacha_menu.offset_bottom = 0.0
	gacha_menu.z_index = 1
	ui_layer.add_child(gacha_menu)


func _on_furniture_pressed() -> void:
	$Control/Status.override("FURNITURE — COMING SOON")


func _on_settings_pressed() -> void:
	$Control/Status.override("SETTINGS — COMING SOON")


func _on_main_menu_pressed() -> void:
	var tree := get_tree()
<<<<<<< Updated upstream

	if tree == null:
		return

	tree.paused = false

	var error := tree.change_scene_to_file(MAIN_MENU_PATH)

	if error != OK:
		push_error("Could not open Main Menu: " + MAIN_MENU_PATH)
		
=======
	if tree == null:
		return

	tree.paused = false
	var error := tree.change_scene_to_file(MAIN_MENU_PATH)
	if error != OK:
		push_error("Could not open Main Menu: " + MAIN_MENU_PATH)


>>>>>>> Stashed changes
func _on_quit_pressed() -> void:
	var tree := get_tree()
	if tree == null:
		return

	tree.paused = false
	tree.quit()


func _open_character_menu() -> void:
	$Control/Status.override("CHARACTER CUSTOMISATION — COMING SOON")


func _open_level_select() -> void:
	var tree := get_tree()
	if tree == null:
		return

	tree.paused = false
<<<<<<< Updated upstream
	var error := tree.change_scene_to_file(STAGE_SELECT_PATH)

	if error != OK:
		push_error("Could not open Level Select: " + STAGE_SELECT_PATH)
=======
	LoadingScreen.go(tree, STAGE_SELECT_PATH)
>>>>>>> Stashed changes
