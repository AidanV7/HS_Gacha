extends MarginContainer

var item_id: String
var item = []
@onready var item_image=$VBoxContainer/CaptchaCard/ItemImage
@onready var check = $VBoxContainer/CaptchaCard/CheckImage
@onready var label = $VBoxContainer/Label

func _ready() -> void:
		item=WeaponManager.weapon_data[item_id]
		if item.has("image"):
			item_image.texture=ImageTexture.create_from_image(Image.load_from_file(item["image"]))
		if WeaponManager.inventory.has(item_id):
			check.visible=true
		label.text=item.name
