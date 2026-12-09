extends PanelContainer

signal inventory_item_clicked

const INVENTORY_ITEM_SCENE: PackedScene = preload("res://scenes/inventory_item.tscn")

func _ready() -> void:
    var file := FileAccess.open("res://data/furniture_types.json", FileAccess.READ)
    if file == null:
        push_error("Could not open furniture_types.json.")
        return

    var json := JSON.new()
    var error := json.parse(file.get_as_text())
    if error != OK:
        push_error("Furniture data JSON error: " + json.get_error_message())
        return

    var item_container := get_node_or_null("VBoxContainer/MarginContainer/ContainerList") as FlowContainer
    if item_container == null:
        push_error("Inventory item container is missing.")
        return

    item_container.add_theme_constant_override("h_separation", 10)
    item_container.add_theme_constant_override("v_separation", 10)

    for item_data in json.data:
        if not item_data is Dictionary:
            continue
        var item := INVENTORY_ITEM_SCENE.instantiate()
        item.item_id = str(item_data.get("item_id", ""))
        item.item_name = str(item_data.get("name", "ITEM"))
        item.item_sprite = str(item_data.get("texture", ""))
        item.build_cost = int(item_data.get("build_cost", 0))
        item_container.add_child(item)
        item.inventory_item_clicked.connect(_on_inventory_item_clicked)

func _on_inventory_item_clicked(id: String) -> void:
    inventory_item_clicked.emit(id)
    get_viewport().set_input_as_handled()
