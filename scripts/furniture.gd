extends Node2D
# class for furniture types
class_name Furniture
var furniture_name: String
var furniture_id 
var footprint_size
var sprite: Image
var sprite_offset
var hitbox: PackedVector2Array
var is_placed=false
var occupied_tiles: Array =[]
var initial_tile: Vector2i
var is_placeable=true
var id = UUID.v4()
var info = []
var footprint
var function
var timer=0

const STAGE_SELECT_PATH="res://scenes/stage_select.tscn"

func _ready() -> void:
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


func _on_hitbox_mouse_entered() -> void:
    pass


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
    
func _open_level_select() -> void:
    var tree := get_tree()
    if tree == null:
        return

    tree.paused = false
    LoadingScreen.go(get_tree(), STAGE_SELECT_PATH)
