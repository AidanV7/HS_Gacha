extends Control
class_name GachaMenu

# Attach this script to a Control node in a Gacha/Weapon menu scene.
# Add WeaponManager as an Autoload before opening this scene.

var selected_character: String = "John"
var status_label: Label
var grist_label: Label
var inventory_list: VBoxContainer
var character_option: OptionButton


func _ready() -> void:
	_build_interface()
	_refresh()


func _build_interface() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.position = Vector2(-260, -300)
	panel.size = Vector2(520, 600)
	add_child(panel)

	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation", 10)
	panel.add_child(layout)

	var title := Label.new()
	title.text = "WEAPON GACHA"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 28)
	layout.add_child(title)

	grist_label = Label.new()
	grist_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	layout.add_child(grist_label)

	character_option = OptionButton.new()
	character_option.add_item("John")
	character_option.add_item("Rose")
	character_option.item_selected.connect(_on_character_selected)
	layout.add_child(character_option)

	var roll_button := Button.new()
	roll_button.text = "ROLL WEAPON - %d GRIST" % WeaponManager.ROLL_COST
	roll_button.custom_minimum_size.y = 48
	roll_button.pressed.connect(_on_roll_pressed)
	layout.add_child(roll_button)

	status_label = Label.new()
	status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	layout.add_child(status_label)

	var inventory_title := Label.new()
	inventory_title.text = "WEAPONS"
	inventory_title.add_theme_font_size_override("font_size", 20)
	layout.add_child(inventory_title)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	layout.add_child(scroll)

	inventory_list = VBoxContainer.new()
	inventory_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(inventory_list)

	var close_button := Button.new()
	close_button.text = "BACK"
	close_button.pressed.connect(_on_back_pressed)
	layout.add_child(close_button)


func _on_character_selected(index: int) -> void:
	selected_character = "John" if index == 0 else "Rose"
	_refresh()


func _on_roll_pressed() -> void:
	var result: Dictionary = WeaponManager.roll_weapon(selected_character)
	if not bool(result.get("success", false)):
		status_label.text = str(result.get("message", "Roll failed."))
	else:
		status_label.text = "You got: %s [%s]\n%s" % [
			result.get("name", "Unknown"),
			result.get("rarity", "Common"),
			result.get("description", "")
		]
	_refresh()


func _refresh() -> void:
	if not is_instance_valid(grist_label):
		return
	grist_label.text = "GRIST: %d" % WeaponManager.grist

	for child in inventory_list.get_children():
		child.queue_free()

	var weapons: Array[Dictionary] = WeaponManager.get_inventory_for(selected_character)
	var equipped: Dictionary = WeaponManager.get_equipped_weapon(selected_character)
	var equipped_id := str(equipped.get("id", ""))

	for weapon in weapons:
		var row := HBoxContainer.new()
		inventory_list.add_child(row)

		var label := Label.new()
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.text = "%s [%s]  ATK +%d  CRIT +%s%%" % [
			weapon.get("name", "Weapon"),
			weapon.get("rarity", "Common"),
			int(weapon.get("attack", 0)),
			str(weapon.get("critical", 0.0))
		]
		if str(weapon.get("id", "")) == equipped_id:
			label.text += "  (EQUIPPED)"
		row.add_child(label)

		var equip_button := Button.new()
		equip_button.text = "EQUIP"
		equip_button.disabled = str(weapon.get("id", "")) == equipped_id
		equip_button.pressed.connect(
			_on_equip_pressed.bind(str(weapon.get("id", "")))
		)
		row.add_child(equip_button)


func _on_equip_pressed(weapon_id: String) -> void:
	if WeaponManager.equip_weapon(selected_character, weapon_id):
		status_label.text = "%s equipped." % WeaponManager.get_weapon_name(weapon_id)
	_refresh()


func _on_back_pressed() -> void:
	queue_free()
