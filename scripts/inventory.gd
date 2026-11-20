extends PanelContainer
var inventory_item=preload("res://scenes/inventory_item.tscn")
signal inventory_item_clicked 

func _ready() -> void:
	var json=JSON.new()
	var file = FileAccess.open("res://data/furniture_types.json", FileAccess.READ)
	var content = file.get_as_text()
	var error = json.parse(content)
	var data_received = json.data
	for item_data in data_received:
		var item=inventory_item.instantiate()
		
		item.item_id=item_data.item_id
		item.item_name=item_data.name
		item.item_sprite=item_data.texture
		$VBoxContainer/MarginContainer/ContainerList.add_child(item)
		item.inventory_item_clicked.connect(_on_inventory_item_clicked)

func _on_inventory_item_clicked(id):
	inventory_item_clicked.emit(id)
	get_viewport().set_input_as_handled()
