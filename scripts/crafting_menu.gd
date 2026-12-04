extends Control

@onready var item_container = $PanelContainer/MarginContainer/VBoxContainer/MarginContainer/ItemFlowContainer
var blueprint_item_scene=preload("res://scenes/blueprint_item.tscn")
var tooltip_scene=preload("res://scenes/weapon_tooltip.tscn")
@onready var currency_label:RichTextLabel = $PanelContainer/MarginContainer/VBoxContainer/Header/Currency/RichTextLabel


func _ready() -> void:
	GristInventory.add("build", 100)
	GristInventory.add("shale", 100)
	GristInventory.add("amber", 100)
	GristInventory.add("quartz", 100)
	for weapon in WeaponManager.blueprint_inventory:
		var blueprint = blueprint_item_scene.instantiate()
		blueprint.item_id=weapon
		item_container.add_child(blueprint)
		blueprint.blueprint_clicked.connect(_on_blueprint_clicked)
	GristInventory.grist_changed.connect(_on_grist_changed)
	reset_grist_counter()
	
	
	
func reset_grist_counter():
	currency_label.clear()
	currency_label.add_image(ImageTexture.create_from_image(Image.load_from_file("res://assets/grist/build_grist.png")), 32, 32)
	currency_label.append_text(str(GristInventory.get_count("build"))+ " ")
	currency_label.add_image(ImageTexture.create_from_image(Image.load_from_file("res://assets/grist/shale.png")), 32, 32)
	currency_label.append_text(str(GristInventory.get_count("shale"))+ " ")
	currency_label.add_image(ImageTexture.create_from_image(Image.load_from_file("res://assets/grist/amber.png")), 32, 32)
	currency_label.append_text(str(GristInventory.get_count("amber"))+ " ")
	currency_label.add_image(ImageTexture.create_from_image(Image.load_from_file("res://assets/grist/quartz.png")), 32, 32)
	currency_label.append_text(str(GristInventory.get_count("quartz"))+ " ")

func _on_grist_changed(woke):
	reset_grist_counter()

func _on_blueprint_clicked(item_id):
	var tooltip=tooltip_scene.instantiate()
	tooltip.position=get_local_mouse_position()
	tooltip.item=item_id
	add_child(tooltip)
