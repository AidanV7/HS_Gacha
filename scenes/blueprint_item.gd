extends MarginContainer

var item_id: String
var item = []
@onready var item_image=$VBoxContainer/CaptchaCard/ItemImage
@onready var check = $VBoxContainer/CaptchaCard/CheckImage
@onready var label = $VBoxContainer/Label
signal blueprint_clicked(item_id)

func _ready() -> void:
		item=WeaponManager.weapon_data[item_id]
		if item.has("image"):
			item_image.texture=ImageTexture.create_from_image(Image.load_from_file(item["image"]))
		if WeaponManager.inventory.has(item_id):
			check.visible=true
		label.text=item.name



func _on_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.button_index==MOUSE_BUTTON_LEFT and event.pressed==true:
			blueprint_clicked.emit(item_id)
