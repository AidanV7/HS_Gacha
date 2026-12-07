
extends CanvasLayer

# Add as an Autoload named DevMenu. F1 opens this menu in debug builds only.

var panel: PanelContainer
var status_label: Label
var menu_root: Control


func _ready() -> void:
	layer = 100
	_build_menu()
	menu_root.visible = false


func _input(event: InputEvent) -> void:
	if not OS.is_debug_build():
		return

	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F1:
		menu_root.visible = not menu_root.visible
		get_viewport().set_input_as_handled()


func _build_menu() -> void:
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(root)
	menu_root = root

	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 0.72)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(shade)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(center)

	panel = PanelContainer.new()
	panel.custom_minimum_size = Vector2(420, 440)
	center.add_child(panel)

	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation", 9)
	panel.add_child(layout)

	var title := Label.new()
	title.text = "DEVELOPER MENU"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 25)
	layout.add_child(title)

	var note := Label.new()
	note.text = "DEBUG BUILD ONLY  •  F1 TO CLOSE"
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	layout.add_child(note)

	_add_button(layout, "UNLOCK ALL 20 STAGES", _unlock_all_stages)
	_add_button(layout, "ADD ALL WEAPONS", _add_all_weapons)
	_add_button(layout, "ADD 1,000 GRIST", _add_1000_grist)
	_add_button(layout, "ADD 10,000 GRIST", _add_10000_grist)
	_add_button(layout, "RESET WEAPON INVENTORY", _reset_weapons)

	status_label = Label.new()
	status_label.text = "Ready."
	status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	layout.add_child(status_label)

	_add_button(layout, "CLOSE", func(): menu_root.visible = false)


func _add_button(parent: VBoxContainer, label_text: String, callback: Callable) -> void:
	var button := Button.new()
	button.text = label_text
	button.custom_minimum_size.y = 38
	button.pressed.connect(callback)
	parent.add_child(button)


func _unlock_all_stages() -> void:
	StageData.unlock_all_stages()
	_set_status("All 20 stages unlocked.")


func _add_all_weapons() -> void:
	WeaponManager.add_all_weapons()
	_set_status("All weapons added to inventory.")


func _add_1000_grist() -> void:
	WeaponManager.add_grist(1000)
	_set_status("Added 1,000 Grist.")


func _add_10000_grist() -> void:
	WeaponManager.add_grist(10000)
	_set_status("Added 10,000 Grist.")


func _reset_weapons() -> void:
	WeaponManager.reset_inventory()
	_set_status("Weapon inventory reset to starting weapons.")


func _set_status(message: String) -> void:
	if is_instance_valid(status_label):
		status_label.text = message
