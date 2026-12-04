extends Control

@onready var item_container = $PanelContainer/MarginContainer/VBoxContainer/MarginContainer/ItemFlowContainer
var blueprint_item_scene=preload("res://scenes/blueprint_item.tscn")

func _ready() -> void:
	for weapon in WeaponManager.weapon_data.keys():
		var blueprint = blueprint_item_scene.instantiate()
		blueprint.item_id=weapon
		item_container.add_child(blueprint)
		
