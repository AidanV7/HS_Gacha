extends Control
class_name GachaMenu

# Main weapon gacha screen.
# WeaponManager must be an Autoload.

const BACKGROUND := Color("#171717")
const PANEL := Color("#242321")
const PANEL_LIGHT := Color("#302e2a")
const TEXT_MAIN := Color("#eee7d8")
const TEXT_MUTED := Color("#aaa397")
const CYAN := Color("#d18b45")
const PURPLE := Color("#bd8750")
const GOLD := Color("#e4b45d")

const RARITY_COLORS := {
	"Common": Color("#aeb6c4"),
	"Uncommon": Color("#68d391"),
	"Rare": Color("#62a8ff"),
	"Epic": Color("#c084fc"),
	"Legendary": Color("#e4b45d")
}

var selected_character: String = "John"

var grist_label: RichTextLabel
var status_label: Label
var result_name_label: Label
var result_rarity_label: Label
var result_description_label: Label
var result_stats_label: Label
var summon_icon: Label
var inventory_list: VBoxContainer
var character_option: OptionButton
var roll_button: Button
var inventory_count_label: Label
var is_rolling: bool = false
var ui_root: Control
var background: ColorRect
var tutorial_overlay: ColorRect
var tutorial_card: PanelContainer
var tutorial_title: Label
var tutorial_text: Label
var tutorial_button: Button
var tutorial_character_option: OptionButton
var tutorial_step: int = 0
var tutorial_active: bool = false
var waiting_for_equip: bool = false


func _ready() -> void:
	ui_root = self
	background = $CanvasLayer/Background
	grist_label = $CanvasLayer/Margin/Page/Header/GristLabel
	status_label = $CanvasLayer/Margin/Page/Columns/SummonPanel/SummonLayout/StatusLabel
	result_name_label = $CanvasLayer/Margin/Page/Columns/RightColumn/ResultPanel/ResultLayout/ResultNameLabel
	result_rarity_label = $CanvasLayer/Margin/Page/Columns/RightColumn/ResultPanel/ResultLayout/ResultRarityLabel
	result_description_label = $CanvasLayer/Margin/Page/Columns/RightColumn/ResultPanel/ResultLayout/ResultDescriptionLabel
	result_stats_label = $CanvasLayer/Margin/Page/Columns/RightColumn/ResultPanel/ResultLayout/ResultStatsLabel
	summon_icon = $CanvasLayer/Margin/Page/Columns/SummonPanel/SummonLayout/Display/DisplayCenter/DisplayStack/SummonIcon
	inventory_list = $CanvasLayer/Margin/Page/Columns/RightColumn/InventoryPanel/InventoryLayout/Scroll/InventoryList
	character_option = $CanvasLayer/Margin/Page/Columns/SummonPanel/SummonLayout/CharacterRow/CharacterOption
	roll_button = $CanvasLayer/Margin/Page/Columns/SummonPanel/SummonLayout/RollButton
	inventory_count_label = $CanvasLayer/Margin/Page/Columns/RightColumn/InventoryPanel/InventoryLayout/InventoryHeader/InventoryCountLabel
	tutorial_overlay = $CanvasLayer/TutorialOverlay
	tutorial_card = $CanvasLayer/TutorialOverlay/Center/TutorialCard
	tutorial_title = $CanvasLayer/TutorialOverlay/Center/TutorialCard/TutorialContent/TutorialTitle
	tutorial_text = $CanvasLayer/TutorialOverlay/Center/TutorialCard/TutorialContent/TutorialText
	tutorial_button = $CanvasLayer/TutorialOverlay/Center/TutorialCard/TutorialContent/TutorialButton
	tutorial_character_option = $CanvasLayer/TutorialOverlay/Center/TutorialCard/TutorialContent/TutorialCharacterOption

	_apply_static_styles()
	character_option.item_selected.connect(_on_character_selected)
	roll_button.pressed.connect(_on_roll_pressed)
	$CanvasLayer/Margin/Page/Header/BackButton.pressed.connect(_on_back_pressed)
	tutorial_character_option.item_selected.connect(_on_tutorial_character_selected)
	tutorial_button.pressed.connect(_on_tutorial_button_pressed)

	_refresh()
	tutorial_overlay.visible = false
	if not WeaponManager.gacha_tutorial_completed:
		_start_gacha_tutorial()


func _apply_static_styles() -> void:
	background.color = BACKGROUND
	$CanvasLayer/TopLine.color = CYAN
	$CanvasLayer/Margin.add_theme_constant_override("margin_left", 34)
	$CanvasLayer/Margin.add_theme_constant_override("margin_right", 34)
	$CanvasLayer/Margin.add_theme_constant_override("margin_top", 22)
	$CanvasLayer/Margin.add_theme_constant_override("margin_bottom", 22)
	$CanvasLayer/Margin/Page.add_theme_constant_override("separation", 18)
	$CanvasLayer/Margin/Page/Header.add_theme_constant_override("separation", 14)
	$CanvasLayer/Margin/Page/Header/TitleStack.add_theme_constant_override("separation", 2)
	$CanvasLayer/Margin/Page/Columns.add_theme_constant_override("separation", 18)
	$CanvasLayer/Margin/Page/Columns/SummonPanel.add_theme_stylebox_override("panel", _panel_style(PANEL, Color("#51483d"), 1, 2))
	$CanvasLayer/Margin/Page/Columns/SummonPanel/SummonLayout.add_theme_constant_override("separation", 14)
	$CanvasLayer/Margin/Page/Columns/SummonPanel/SummonLayout/Display.add_theme_stylebox_override("panel", _panel_style(PANEL_LIGHT, Color("#5a5145"), 1, 2))
	$CanvasLayer/Margin/Page/Columns/RightColumn.add_theme_constant_override("separation", 18)
	$CanvasLayer/Margin/Page/Columns/RightColumn/ResultPanel.add_theme_stylebox_override("panel", _panel_style(PANEL, Color("#51483d"), 1, 2))
	$CanvasLayer/Margin/Page/Columns/RightColumn/InventoryPanel.add_theme_stylebox_override("panel", _panel_style(PANEL, Color("#51483d"), 1, 2))
	$CanvasLayer/TutorialOverlay.color = Color(0, 0, 0, 0.72)
	$CanvasLayer/TutorialOverlay/Center/TutorialCard.custom_minimum_size = Vector2(440, 220)
	$CanvasLayer/TutorialOverlay/Center/TutorialCard.add_theme_stylebox_override("panel", _panel_style(Color("#25231f"), Color("#d18b45"), 2, 2))
	$CanvasLayer/TutorialOverlay/Center/TutorialCard/TutorialContent.add_theme_constant_override("separation", 12)
	$CanvasLayer/Margin/Page/Columns/RightColumn/InventoryPanel/InventoryLayout.add_theme_constant_override("separation", 8)
	$CanvasLayer/Margin/Page/Columns/RightColumn/InventoryPanel/InventoryLayout/Scroll/InventoryList.add_theme_constant_override("separation", 7)

func _start_gacha_tutorial() -> void:
	tutorial_active = true
	tutorial_step = 0
	tutorial_overlay.visible = true
	_update_tutorial()


func _build_tutorial_overlay() -> void:
	# Tutorial controls are authored in gacha_menu.tscn.
	pass

func _update_tutorial() -> void:
	if not tutorial_active:
		return

	tutorial_character_option.visible = tutorial_step == 1

	match tutorial_step:
		0:
			tutorial_title.text = "WELCOME TO THE WEAPON TERMINAL"
			tutorial_text.text = "Weapons are collected here using Grist. You can equip different weapons to change your character's stats and special ability."
			tutorial_button.text = "START"
		1:
			tutorial_title.text = "CHOOSE YOUR CHARACTER"
			tutorial_text.text = "Choose who will receive the first weapon. John uses melee weapons. Rose uses ranged weapons. You can collect weapons for both later."
			tutorial_character_option.visible = true
			tutorial_character_option.select(0 if selected_character == "John" else 1)
			tutorial_button.text = "CONTINUE"
		2:
			tutorial_title.text = "YOUR FIRST WEAPON IS FREE"
			tutorial_text.text = "Your first summon costs no Grist. It is guaranteed to give you a weapon with a special ability. Press the highlighted FREE SUMMON button when you're ready."
			tutorial_button.text = "FREE SUMMON"
		3:
			tutorial_title.text = "EQUIP YOUR NEW WEAPON"
			tutorial_text.text = "Your new weapon is in Weapon Storage. Equip it before leaving. Its stat bonuses and special ability will be active in battle."
			tutorial_button.text = "GOT IT"
		4:
			tutorial_title.text = "YOU'RE READY"
			tutorial_text.text = "That's the weapon terminal. In battle, move into range, choose a target, attack, and use your weapon's special ability when it matters. Grist comes from defeated enemies."
			tutorial_button.text = "FINISH"
			waiting_for_equip = false


func _on_tutorial_character_selected(index: int) -> void:
	selected_character = "John" if index == 0 else "Rose"
	character_option.select(index)
	_refresh()


func _on_tutorial_button_pressed() -> void:
	if not tutorial_active:
		return

	match tutorial_step:
		0:
			tutorial_step = 1
			_update_tutorial()
		1:
			tutorial_step = 2
			_update_tutorial()
		2:
			if not WeaponManager.gacha_free_roll_available:
				tutorial_step = 3
				_update_tutorial()
				return
			tutorial_overlay.visible = false
			_on_roll_pressed()
		3:
			tutorial_overlay.visible = false
			status_label.text = "Equip the weapon in Weapon Storage to continue."
			waiting_for_equip = true
		4:
			_finish_gacha_tutorial()


func _finish_gacha_tutorial() -> void:
	tutorial_active = false
	WeaponManager.gacha_tutorial_completed = true
	WeaponManager.save_tutorial_progress()
	if is_instance_valid(tutorial_overlay):
		tutorial_overlay.queue_free()
	_refresh()


func _make_label(value: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = value
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	return label


func _make_button(value: String, color: Color) -> Button:
	var button := Button.new()
	button.text = value
	button.add_theme_font_size_override("font_size", 14)
	button.add_theme_color_override("font_color", TEXT_MAIN)
	button.add_theme_stylebox_override("normal", _panel_style(color, color.lightened(0.12), 1, 9))
	button.add_theme_stylebox_override("hover", _panel_style(color.lightened(0.13), CYAN, 2, 9))
	button.add_theme_stylebox_override("pressed", _panel_style(color.darkened(0.15), CYAN, 2, 9))
	button.add_theme_stylebox_override("disabled", _panel_style(color.darkened(0.25), color.darkened(0.2), 1, 9))
	return button


func _make_panel(color: Color) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", _panel_style(color, Color("#51483d"), 1, 2))
	return panel


func _panel_style(fill: Color, border: Color, border_width: int, radius: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.set_border_width_all(border_width)
	style.set_corner_radius_all(mini(radius, 3))
	style.content_margin_left = 14
	style.content_margin_right = 14
	style.content_margin_top = 12
	style.content_margin_bottom = 12
	return style


func _on_character_selected(index: int) -> void:
	selected_character = "John" if index == 0 else "Rose"
	_refresh()


func _on_roll_pressed() -> void:
	if is_rolling:
		return

	is_rolling = true
	roll_button.disabled = true
	status_label.text = "Processing requisition..."
	result_rarity_label.text = "SUMMONING..."
	result_name_label.text = "Processing..."
	result_description_label.text = ""
	result_stats_label.text = ""

	var pulse := create_tween()
	pulse.set_loops(3)
	pulse.tween_property(summon_icon, "scale", Vector2(1.25, 1.25), 0.18)
	pulse.tween_property(summon_icon, "scale", Vector2(0.85, 0.85), 0.18)
	pulse.parallel().tween_property(summon_icon, "rotation", TAU, 0.36)
	await pulse.finished

	var result: Dictionary
	if WeaponManager.gacha_free_roll_available:
		result = WeaponManager.roll_tutorial_weapon(selected_character)
	else:
		result = WeaponManager.roll_weapon(selected_character)
	if not bool(result.get("success", false)):
		status_label.text = str(result.get("message", "Roll failed."))
		result_rarity_label.text = "SUMMON FAILED"
		result_name_label.text = "No weapon received"
		result_description_label.text = ""
		result_stats_label.text = ""
	else:
		_show_result(result)
		if tutorial_active:
			tutorial_step = 3
			_update_tutorial()
			if is_instance_valid(tutorial_overlay):
				tutorial_overlay.visible = true

	is_rolling = false
	roll_button.disabled = false
	_refresh()


func _show_result(result: Dictionary) -> void:
	var rarity := str(result.get("rarity", "Common"))
	var rarity_color: Color = RARITY_COLORS.get(rarity, TEXT_MAIN)
	var duplicate_text := "\nDUPLICATE WEAPON" if bool(result.get("duplicate", false)) else ""

	result_rarity_label.text = rarity.to_upper()
	result_rarity_label.add_theme_color_override("font_color", rarity_color)
	result_name_label.text = str(result.get("name", "Unknown Weapon"))
	result_name_label.add_theme_color_override("font_color", rarity_color)
	result_description_label.text = str(result.get("description", "")) + duplicate_text

	result_stats_label.text = "ATK +%s   CRIT +%s%%\nDEF +%s   DODGE +%s%%\nMOVE +%s   RANGE +%s\nABILITY: %s" % [
		str(result.get("attack", 0)),
		str(result.get("critical", 0.0)),
		str(result.get("defense", 0)),
		str(result.get("dodge", 0.0)),
		str(result.get("movement", 0)),
		str(result.get("range", 0)),
		str(result.get("ability", "none")).replace("_", " ").to_upper()
	]

	status_label.text = "Weapon summoned."
	summon_icon.add_theme_color_override("font_color", rarity_color)

	var reveal := create_tween()
	summon_icon.scale = Vector2(0.5, 0.5)
	reveal.tween_property(summon_icon, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _refresh() -> void:
	if not is_instance_valid(grist_label):
		return


	if WeaponManager.gacha_free_roll_available:
		roll_button.text = "FIRST SUMMON  •  FREE"
	else:
		roll_button.text = "SUMMON WEAPON  •  %d GRIST" % WeaponManager.ROLL_COST
	roll_button.disabled = is_rolling

	for child in inventory_list.get_children():
		child.queue_free()

	var weapons: Array[Dictionary] = WeaponManager.get_inventory_for(selected_character)
	var equipped: Dictionary = WeaponManager.get_equipped_weapon(selected_character)
	var equipped_id := str(equipped.get("id", ""))
	inventory_count_label.text = "%d OWNED" % weapons.size()

	if weapons.is_empty():
		var empty_label := _make_label("No weapons collected yet.", 12, TEXT_MUTED)
		inventory_list.add_child(empty_label)

	for weapon in weapons:
		var weapon_id := str(weapon.get("id", ""))
		var rarity := str(weapon.get("rarity", "Common"))
		var rarity_color: Color = RARITY_COLORS.get(rarity, TEXT_MUTED)
		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", _panel_style(PANEL_LIGHT, rarity_color, 2, 8))
		inventory_list.add_child(card)

		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		card.add_child(row)

		var details := VBoxContainer.new()
		details.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		details.add_theme_constant_override("separation", 3)
		row.add_child(details)

		var weapon_name := _make_label(str(weapon.get("name", "Weapon")), 13, TEXT_MAIN)
		weapon_name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		details.add_child(weapon_name)

		var weapon_info := _make_label("%s  •  ATK +%d" % [rarity.to_upper(), int(weapon.get("attack", 0))], 10, rarity_color)
		details.add_child(weapon_info)

		var equip_button := _make_button("EQUIPPED" if weapon_id == equipped_id else "EQUIP", Color("#465c48"))
		equip_button.disabled = weapon_id == equipped_id
		equip_button.custom_minimum_size = Vector2(92, 36)
		equip_button.pressed.connect(_on_equip_pressed.bind(weapon_id))
		row.add_child(equip_button)


func _on_equip_pressed(weapon_id: String) -> void:
	if WeaponManager.equip_weapon(selected_character, weapon_id):
		status_label.text = "%s equipped." % WeaponManager.get_weapon_name(weapon_id)
		if tutorial_active and tutorial_step == 3:
			tutorial_step = 4
			_update_tutorial()
			if is_instance_valid(tutorial_overlay):
				tutorial_overlay.visible = true
	_refresh()


func _on_back_pressed() -> void:
	queue_free()
