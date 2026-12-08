extends Node2D
# class for furniture types
class_name Furniture

var furniture_name: String
var furniture_id: String
var footprint_size: Vector2i
var sprite: Image
var sprite_offset: Vector2
var hitbox: PackedVector2Array = PackedVector2Array()
var is_placed := false
var occupied_tiles: Array = []
var initial_tile: Vector2i
var is_placeable := true
var id = UUID.v4()
var info: Dictionary = {}
var footprint = []
var function
var timer := 0
var build_cost: int = 0

const STAGE_SELECT_PATH := "res://scenes/stage_select.tscn"
const FURNITURE_DATA_PATH := "res://data/furniture_types.json"

func _ready() -> void:
<<<<<<< Updated upstream
	var json=JSON.new()
	var file = FileAccess.open("res://data/furniture_types.json", FileAccess.READ)
	var content = file.get_as_text()
	var error = json.parse(content)
	if error != 200:
		print(str(error))
	var data_received = json.data
	for item in data_received:
		if item.item_id==furniture_id:
			info=item
	if not info:
		push_error("furniture item with id " + str(furniture_id)+ "not found")
	
	furniture_name=info.name
	footprint_size=Vector2(info.footprint_tiles[0],info.footprint_tiles[1])
	sprite=Image.load_from_file(info.texture)
	sprite_offset=Vector2(info.sprite_offset[0],info.sprite_offset[1])
	if info.hitbox:
		hitbox=PackedVector2Array()
		for point in info.hitbox:
			
			hitbox.append(Vector2(point[0], point[1]))
		$Hitbox/CollisionPolygon2D.polygon=hitbox
		print(hitbox)
		print($Hitbox/CollisionPolygon2D.polygon)
	$Sprite2D.texture=ImageTexture.create_from_image(sprite)
	$Sprite2D.offset=sprite_offset
	if info.function:
		function=info.function
	
	
func _process(delta: float) -> void:
	timer+=1
	
func update_occupied_tiles()->void:
	occupied_tiles=[]
	for x in range(footprint_size.x):
		for y in range(footprint_size.y):
			occupied_tiles.append(initial_tile+Vector2i(-x, y))

func on_anchored():
	if hitbox:
		pass
	if info.footprint:
		footprint=info.footprint
	is_placed=true
	
func _on_footprint_mouse_entered() -> void:
	pass

=======
	var file := FileAccess.open(FURNITURE_DATA_PATH, FileAccess.READ)
	if file == null:
		push_error("Could not open furniture data: " + FURNITURE_DATA_PATH)
		return

	var json := JSON.new()
	var error := json.parse(file.get_as_text())
	if error != OK:
		push_error("Furniture data JSON error: " + json.get_error_message())
		return

	var data_received: Array = json.data
	for item in data_received:
		if str(item.get("item_id", "")) == furniture_id:
			info = item
			break

	if info.is_empty():
		push_error("Furniture item with id " + str(furniture_id) + " was not found.")
		return

	furniture_name = str(info.get("name", furniture_id))
	var footprint_data: Array = info.get("footprint_tiles", [1, 1])
	footprint_size = Vector2i(int(footprint_data[0]), int(footprint_data[1]))
	build_cost = maxi(0, int(info.get("build_cost", 0)))
	sprite_offset = Vector2(info.get("sprite_offset", [0, 0])[0], info.get("sprite_offset", [0, 0])[1])

	var texture_path := str(info.get("texture", ""))
	if not texture_path.begins_with("res://"):
		texture_path = "res://" + texture_path
	var image_path := ProjectSettings.globalize_path(texture_path)
	sprite = Image.load_from_file(image_path)
	if sprite == null or sprite.is_empty():
		push_error("Could not load furniture texture: " + texture_path)
	else:
		$Sprite2D.texture = ImageTexture.create_from_image(sprite)
		$Sprite2D.offset = sprite_offset
		var sprite_scale_data: Array = info.get("sprite_scale", [1.0, 1.0])
		$Sprite2D.scale = Vector2(
			float(sprite_scale_data[0]),
			float(sprite_scale_data[1])
		)

	var hitbox_data: Array = info.get("hitbox", [])
	if not hitbox_data.is_empty():
		hitbox = PackedVector2Array()
		for point in hitbox_data:
			hitbox.append(Vector2(float(point[0]), float(point[1])))
		$Hitbox/CollisionPolygon2D.polygon = hitbox

	function = info.get("function")

func _process(_delta: float) -> void:
	timer += 1

func update_occupied_tiles() -> void:
	occupied_tiles = []
	for x in range(footprint_size.x):
		for y in range(footprint_size.y):
			occupied_tiles.append(initial_tile + Vector2i(-x, y))

func on_anchored() -> void:
	if info.get("footprint", []):
		footprint = info["footprint"]
	is_placed = true

func _on_footprint_mouse_entered() -> void:
	pass
>>>>>>> Stashed changes

func _on_hitbox_mouse_entered() -> void:
	pass

func _on_hitbox_input_event(_viewport: Node, event: InputEvent, _shape_idx: int) -> void:
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			if function == null or str(function).is_empty():
				return
			if has_method(str(function)):
				callv(str(function), [])
			else:
				push_error("Function does not exist: " + str(function))

<<<<<<< Updated upstream
func _on_hitbox_input_event(viewport: Node, event: InputEvent, shape_idx: int) -> void:
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			print("Furniture clicked: ", furniture_name)
			print("Function: ", function)

			if function == null or str(function).is_empty():
				push_warning("No function assigned to this furniture.")
				return

			if has_method(str(function)):
				callv(str(function), [])
			else:
				push_error("Function does not exist: " + str(function))
		
func _on_alchemiter_clicked():
	print("hello world")

func _on_door_clicked():
	_open_level_select()
	
=======
func _on_alchemiter_clicked() -> void:
	print("hello world")

func _on_door_clicked() -> void:
	_open_level_select()

>>>>>>> Stashed changes
func _open_level_select() -> void:
	var tree := get_tree()
	if tree == null:
		return
<<<<<<< Updated upstream

	tree.paused = false
	var error := tree.change_scene_to_file(STAGE_SELECT_PATH)

	if error != OK:
		push_error("Could not open Level Select: " + STAGE_SELECT_PATH)
=======
	tree.paused = false
	LoadingScreen.go(tree, STAGE_SELECT_PATH)
>>>>>>> Stashed changes
