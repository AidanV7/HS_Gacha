
extends Control

const BATTLE_SCENE: PackedScene = preload("res://scenes/battle_scene.tscn")

var stages: Array[Dictionary] = [
	{"name": "BROKEN KINGDOM", "enemy": "Imp", "terrain": "ruins"},
	{"name": "THE DEEP", "enemy": "Archer-kind", "terrain": "deep"},
	{"name": "ETERNAL STRIFE", "enemy": "Lusus Brute", "terrain": "forest"},
	{"name": "THE WILD PATH", "enemy": "Crawler", "terrain": "forest"}
]

var battle_instance: Control = null


func _ready() -> void:
	show()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_menu()


func _build_menu() -> void:
	for child in get_children():
		child.free()

	var background := ColorRect.new()
	background.name = "Background"
	background.color = Color("#494949")
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(background)

	var center := CenterContainer.new()
	center.name = "CenterContainer"
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var layout := VBoxContainer.new()
	layout.name = "StageLayout"
	layout.custom_minimum_size = Vector2(520, 0)
	layout.add_theme_constant_override("separation", 22)
	center.add_child(layout)

	var title := Label.new()
	title.text = "CHOOSE YOUR STAGE"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 34)
	layout.add_child(title)

	var subtitle := Label.new()
	subtitle.text = "FIGHT • SURVIVE"
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.add_theme_font_size_override("font_size", 18)
	subtitle.add_theme_color_override("font_color", Color("#a18bcf"))
	layout.add_child(subtitle)

	for stage in stages:
		var button := Button.new()
		button.text = str(stage["name"])
		button.custom_minimum_size = Vector2(520, 70)
		button.add_theme_font_size_override("font_size", 24)
		button.pressed.connect(_on_stage_selected.bind(stage))
		layout.add_child(button)


func _on_stage_selected(stage: Dictionary) -> void:
	if is_instance_valid(battle_instance):
		return

	var instance := BATTLE_SCENE.instantiate() as Control

	if instance == null:
		push_error("Battle scene root must be a Control node.")
		return

	battle_instance = instance
	battle_instance.battle_finished.connect(_on_battle_finished)

	get_tree().root.add_child(battle_instance)
	battle_instance.setup_stage(stage)


func _on_battle_finished(_result: String) -> void:
	if is_instance_valid(battle_instance):
		battle_instance.queue_free()

	battle_instance = null
	show()
	move_to_front()
