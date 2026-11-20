extends Control



func _on_place_button_pressed() -> void:
	$Inventory.visible=true
	
func _on_inventory_item_clicked(id) -> void:
	$Inventory.visible=false
