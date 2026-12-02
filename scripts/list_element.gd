extends PanelContainer

signal inventory_item_clicked 
var item_id 
var item_name
var item_sprite

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.is_action("left_click") and event.pressed:
		inventory_item_clicked.emit(item_id)
		
func _ready() -> void:
	$MarginContainer/VBoxContainer/TextureRect.texture=ImageTexture.create_from_image(Image.load_from_file(item_sprite))
	$MarginContainer/VBoxContainer/Label.text=item_name
	
