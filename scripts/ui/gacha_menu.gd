extends Control
class_name GachaMenu

# Weapon gacha screen.
# WeaponManager needs to be an Autoload.

# Colors used by the gacha screen.
const BACKGROUND := Color("#090b10")
const PANEL := Color("#171b22")
const PANEL_LIGHT := Color("#222832")
const TEXT_MAIN := Color("#f2f2f2")
const TEXT_MUTED := Color("#aeb5c0")
const CYAN := Color("#00e371") # Main accent
const PURPLE := Color("#b536da") # Rose color
const GOLD := Color("#f2a400") # Gold color
const JOHN_BLUE := Color("#0715cd")
const ROSE_PURPLE := Color("#b536da")
const STRIFE_GREEN := Color("#008c45")

const WEAPON_INVENTORY_SCRIPT := preload("res://scripts/ui/weapon_inventory.gd")

const RARITY_COLORS := {
	"Common": Color("#626262"),
	"Uncommon": Color("#416600"),
	"Rare": Color("#0715cd"),
	"Epic": Color("#b536da"),
	"Legendary": Color("#f2a400")
}

var selected_character: String = "John"
var selected_banner: String = "Weapon"

var grist_label: Label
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
var tutorial_overlay: ColorRect
var tutorial_card: PanelContainer
var tutorial_title: Label
var tutorial_text: Label
var tutorial_button: Button
var tutorial_character_option: OptionButton
var tutorial_step: int = 0
var tutorial_active: bool = false
var waiting_for_equip: bool = false

# Weapon roll animation.
var carousel_scroll: ScrollContainer
var carousel_track: HBoxContainer
var carousel_card_width: float = 160.0
var carousel_target_index: int = -1

func _ready() -> void:
	# Keep this menu on its own canvas so it fills the window.

	var canvas := CanvasLayer.new()
	canvas.layer = 20
	add_child(canvas)

	ui_root = Control.new()
	ui_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ui_root.mouse_filter = Control.MOUSE_FILTER_STOP
	canvas.add_child(ui_root)

	_build_interface()
	_refresh()

	if not WeaponManager.gacha_tutorial_completed:
		_start_gacha_tutorial()

func _build_interface() -> void:

	var background := ColorRect.new()
	background.color = BACKGROUND
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui_root.add_child(background)

	var top_line := ColorRect.new()
	top_line.color = STRIFE_GREEN
	top_line.anchor_right = 1.0
	top_line.offset_bottom = 4.0
	top_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui_root.add_child(top_line)

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 34)
	margin.add_theme_constant_override("margin_right", 34)
	margin.add_theme_constant_override("margin_top", 12)
	margin.add_theme_constant_override("margin_bottom", 12)
	ui_root.add_child(margin)

	var page := VBoxContainer.new()
	page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	page.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page.add_theme_constant_override("separation", 10)
	margin.add_child(page)

	_build_header(page)
	_build_main_content(page)

func _build_header(parent: VBoxContainer) -> void:
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 14)
	parent.add_child(header)

	var title_stack := VBoxContainer.new()
	title_stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_stack.add_theme_constant_override("separation", 2)
	header.add_child(title_stack)

	var title := _make_label("STRIFE DECK", 32, TEXT_MAIN)
	title_stack.add_child(title)

	var subtitle := _make_label("EQUIPMENT REQUISITION  //  GRIST EXCHANGE", 11, CYAN)
	title_stack.add_child(subtitle)

	grist_label = _make_label("GRIST: 0", 18, GOLD)
	grist_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	header.add_child(grist_label)

	var back_button := _make_button("BACK", PANEL_LIGHT)
	back_button.custom_minimum_size = Vector2(110, 44)
	back_button.pressed.connect(_on_back_pressed)
	header.add_child(back_button)

func _build_main_content(parent: VBoxContainer) -> void:
	var columns := HBoxContainer.new()
	columns.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	columns.size_flags_vertical = Control.SIZE_EXPAND_FILL
	columns.add_theme_constant_override("separation", 18)
	parent.add_child(columns)

	var summon_panel := _make_panel(PANEL)
	summon_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	summon_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	columns.add_child(summon_panel)

	var summon_layout := VBoxContainer.new()
	summon_layout.add_theme_constant_override("separation", 8)
	summon_panel.add_child(summon_layout)

	var banner := _make_label("// STRIFE DECK  /  EQUIPMENT TERMINAL", 13, CYAN)
	banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	summon_layout.add_child(banner)

	var character_row := HBoxContainer.new()
	character_row.alignment = BoxContainer.ALIGNMENT_CENTER
	character_row.add_theme_constant_override("separation", 10)
	summon_layout.add_child(character_row)

	character_row.add_child(_make_label("CHARACTER", 12, TEXT_MUTED))
	character_option = OptionButton.new()
	character_option.add_item("JOHN")
	character_option.add_item("ROSE")
	character_option.custom_minimum_size = Vector2(150, 38)
	character_option.add_theme_font_size_override("font_size", 15)
	character_option.add_theme_color_override("font_color", TEXT_MAIN)
	character_option.add_theme_stylebox_override("normal", _panel_style(PANEL_LIGHT, JOHN_BLUE, 2, 0))
	character_option.item_selected.connect(_on_character_selected)
	character_row.add_child(character_option)

	var banner_row := HBoxContainer.new()
	banner_row.alignment = BoxContainer.ALIGNMENT_CENTER
	banner_row.add_theme_constant_override("separation", 10)
	summon_layout.add_child(banner_row)
	var weapon_banner_button := _make_button("WEAPONS", JOHN_BLUE)
	weapon_banner_button.custom_minimum_size = Vector2(130, 38)
	weapon_banner_button.pressed.connect(_select_banner.bind("Weapon"))
	banner_row.add_child(weapon_banner_button)

	var storage_row := HBoxContainer.new()
	storage_row.alignment = BoxContainer.ALIGNMENT_CENTER
	storage_row.add_theme_constant_override("separation", 10)
	summon_layout.add_child(storage_row)
	var weapon_storage_button := _make_button("OPEN WEAPON STORAGE", PANEL_LIGHT)
	weapon_storage_button.custom_minimum_size = Vector2(180, 36)
	weapon_storage_button.pressed.connect(_open_inventory.bind("Weapon"))
	storage_row.add_child(weapon_storage_button)

	var display := PanelContainer.new()
	display.custom_minimum_size = Vector2(0, 230)
	display.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	display.add_theme_stylebox_override("panel", _panel_style(PANEL_LIGHT, STRIFE_GREEN, 1, 2))
	summon_layout.add_child(display)

	var display_center := CenterContainer.new()
	display.add_child(display_center)

	var display_stack := VBoxContainer.new()
	display_stack.alignment = BoxContainer.ALIGNMENT_CENTER
	display_stack.add_theme_constant_override("separation", 6)
	display_center.add_child(display_stack)

	var marker := _make_label("▼", 22, GOLD)
	marker.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	display_stack.add_child(marker)

	carousel_scroll = ScrollContainer.new()
	carousel_scroll.custom_minimum_size = Vector2(0, 96)
	carousel_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	carousel_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	carousel_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	carousel_scroll.clip_contents = true
	display_stack.add_child(carousel_scroll)

	carousel_track = HBoxContainer.new()
	carousel_track.add_theme_constant_override("separation", 10)
	carousel_track.size_flags_vertical = Control.SIZE_EXPAND_FILL
	carousel_scroll.add_child(carousel_track)

	summon_icon = _make_label("READY TO SUMMON", 25, JOHN_BLUE)
	summon_icon.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	summon_icon.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	display_stack.add_child(summon_icon)

	var prompt := _make_label("WEAPON REQUISITION // SELECT YOUR DROP", 12, TEXT_MUTED)
	prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	display_stack.add_child(prompt)

	var rates := _make_label("COMMON 50%   /   UNCOMMON 30%   /   RARE 15%\nEPIC 4%   /   LEGENDARY 1%", 11, TEXT_MUTED)
	rates.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rates.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	summon_layout.add_child(rates)

	roll_button = _make_button("SUMMON WEAPON  •  %d GRIST" % WeaponManager.ROLL_COST, STRIFE_GREEN)
	roll_button.custom_minimum_size = Vector2(0, 50)
	roll_button.add_theme_font_size_override("font_size", 18)
	roll_button.pressed.connect(_on_roll_pressed)
	summon_layout.add_child(roll_button)

	status_label = _make_label("Choose a banner and character, then summon equipment.", 12, TEXT_MUTED)
	status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	summon_layout.add_child(status_label)

	var right_column := VBoxContainer.new()
	right_column.custom_minimum_size.x = 340
	right_column.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_column.add_theme_constant_override("separation", 18)
	columns.add_child(right_column)

	var result_panel := _make_panel(PANEL)
	result_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_column.add_child(result_panel)

	var result_layout := VBoxContainer.new()
	result_layout.add_theme_constant_override("separation", 9)
	result_panel.add_child(result_layout)

	result_layout.add_child(_make_label("// LAST DROP", 13, CYAN))
	result_rarity_label = _make_label("NO RESULT YET", 12, TEXT_MUTED)
	result_layout.add_child(result_rarity_label)
	result_name_label = _make_label("No item yet", 23, TEXT_MAIN)
	result_name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	result_layout.add_child(result_name_label)
	result_description_label = _make_label("Your next pull will be recorded here.", 12, TEXT_MUTED)
	result_description_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	result_layout.add_child(result_description_label)
	result_stats_label = _make_label("", 12, TEXT_MAIN)
	result_stats_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	result_layout.add_child(result_stats_label)

	var inventory_panel := _make_panel(PANEL)
	inventory_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_column.add_child(inventory_panel)

	var inventory_layout := VBoxContainer.new()
	inventory_layout.add_theme_constant_override("separation", 8)
	inventory_panel.add_child(inventory_layout)

	var inventory_header := HBoxContainer.new()
	inventory_layout.add_child(inventory_header)

	var inventory_title := _make_label("// YOUR COLLECTION", 14, TEXT_MAIN)
	inventory_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	inventory_header.add_child(inventory_title)

	inventory_count_label = _make_label("0", 12, TEXT_MUTED)
	inventory_header.add_child(inventory_count_label)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	inventory_layout.add_child(scroll)

	inventory_list = VBoxContainer.new()
	inventory_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	inventory_list.add_theme_constant_override("separation", 7)
	scroll.add_child(inventory_list)

func _start_gacha_tutorial() -> void:
	tutorial_active = true
	tutorial_step = 0
	_build_tutorial_overlay()
	_update_tutorial()

func _build_tutorial_overlay() -> void:
	tutorial_overlay = ColorRect.new()
	tutorial_overlay.color = Color(0, 0, 0, 0.72)
	tutorial_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	tutorial_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	ui_root.add_child(tutorial_overlay)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	tutorial_overlay.add_child(center)

	tutorial_card = PanelContainer.new()
	tutorial_card.custom_minimum_size = Vector2(500, 240)
	tutorial_card.add_theme_stylebox_override(
		"panel",
		_panel_style(Color("#171b22"), STRIFE_GREEN, 1, 0)
	)
	center.add_child(tutorial_card)

	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 12)
	tutorial_card.add_child(content)

	tutorial_title = _make_label("FIRST WEAPON", 22, GOLD)
	content.add_child(tutorial_title)

	tutorial_text = _make_label("", 14, TEXT_MAIN)
	tutorial_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tutorial_text.custom_minimum_size.y = 86
	content.add_child(tutorial_text)

	tutorial_character_option = OptionButton.new()
	tutorial_character_option.add_item("JOHN")
	tutorial_character_option.add_item("ROSE")
	tutorial_character_option.custom_minimum_size = Vector2(0, 38)
	tutorial_character_option.item_selected.connect(_on_tutorial_character_selected)
	content.add_child(tutorial_character_option)

	tutorial_button = _make_button("CONTINUE", STRIFE_GREEN)
	tutorial_button.custom_minimum_size = Vector2(0, 42)
	tutorial_button.pressed.connect(_on_tutorial_button_pressed)
	content.add_child(tutorial_button)

func _update_tutorial() -> void:
	if not tutorial_active:
		return

	tutorial_character_option.visible = tutorial_step == 1

	match tutorial_step:
		0:
			tutorial_title.text = "STRIFE DECK // FIRST USE"
			tutorial_text.text = "Use Grist to requisition weapons. Weapons change your attacks and abilities. Your first weapon pull is free."
			tutorial_button.text = "START"
		1:
			tutorial_title.text = "CHOOSE YOUR CHARACTER"
			tutorial_text.text = "Choose who gets the starter weapon. John fights up close. Rose attacks from range. You can collect weapons for both later."
			tutorial_character_option.visible = true
			tutorial_character_option.select(0 if selected_character == "John" else 1)
			tutorial_button.text = "CONTINUE"
		2:
			tutorial_title.text = "YOUR FIRST WEAPON IS FREE"
			tutorial_text.text = "Your first weapon pull costs no Grist. It gives you a guaranteed starter weapon and its ability."
			tutorial_button.text = "FREE SUMMON"
		3:
			tutorial_title.text = "EQUIP YOUR NEW WEAPON"
			tutorial_text.text = "Your new weapon is in Weapon Storage. Equip it before leaving. Its bonuses and ability will be active in battle."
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
	button.add_theme_stylebox_override("normal", _panel_style(color, Color("#68717f"), 1, 0))
	button.add_theme_stylebox_override("hover", _panel_style(color.lightened(0.10), CYAN, 2, 0))
	button.add_theme_stylebox_override("pressed", _panel_style(color.darkened(0.12), CYAN, 2, 0))
	button.add_theme_stylebox_override("disabled", _panel_style(color.darkened(0.25), color.darkened(0.2), 2, 0))
	return button

func _make_panel(color: Color) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", _panel_style(color, Color("#414956"), 1, 0))
	return panel

func _panel_style(fill: Color, border: Color, border_width: int, radius: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.set_border_width_all(border_width)
	style.set_corner_radius_all(0)
	style.content_margin_left = 14
	style.content_margin_right = 14
	style.content_margin_top = 12
	style.content_margin_bottom = 12
	return style

func _on_character_selected(index: int) -> void:
	selected_character = "John" if index == 0 else "Rose"
	var character_color := JOHN_BLUE if selected_character == "John" else ROSE_PURPLE
	character_option.add_theme_stylebox_override("normal", _panel_style(PANEL_LIGHT, character_color, 2, 0))
	_refresh()

func _on_roll_pressed() -> void:
	if is_rolling:
		return

	is_rolling = true
	roll_button.disabled = true
	character_option.disabled = true
	status_label.text = "Processing requisition..."
	result_rarity_label.text = "SUMMONING..."
	result_name_label.text = "Processing..."
	result_description_label.text = ""
	result_stats_label.text = ""
	summon_icon.text = "SEARCHING FOR DROP..."
	summon_icon.add_theme_color_override("font_color", TEXT_MAIN)

	# Choose the weapon before the animation starts.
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
		summon_icon.text = "REQUISITION FAILED"
		is_rolling = false
		character_option.disabled = false
		_refresh()
		return

	carousel_target_index = _build_weapon_carousel(result)
	await _animate_weapon_carousel(carousel_target_index)

	_show_result(result)

	if tutorial_active:
		tutorial_step = 3
		_update_tutorial()
		if is_instance_valid(tutorial_overlay):
			tutorial_overlay.visible = true

	is_rolling = false
	character_option.disabled = false
	roll_button.disabled = false
	_refresh()

func _build_weapon_carousel(winning_weapon: Dictionary) -> int:
	for child in carousel_track.get_children():
		child.queue_free()

	var weapon_ids: Array[String] = []
	for weapon_key in WeaponManager.weapon_data.keys():
		var weapon_id := str(weapon_key)
		var weapon: Dictionary = WeaponManager.weapon_data[weapon_id]
		if str(weapon.get("character", "")) == selected_character:
			weapon_ids.append(weapon_id)

	if weapon_ids.is_empty():
		return -1

	var winning_id := str(winning_weapon.get("id", ""))
	if not weapon_ids.has(winning_id):
		return -1

	var target_index := -1
	var card_index := 0

	# Repeat the cards so the carousel has room to scroll.
	for round_index in range(5):
		for weapon_id in weapon_ids:
			var weapon: Dictionary = WeaponManager.weapon_data[weapon_id]
			var rarity := str(weapon.get("rarity", "Common"))
			var rarity_color: Color = RARITY_COLORS.get(rarity, TEXT_MUTED)

			var card := PanelContainer.new()
			card.custom_minimum_size = Vector2(carousel_card_width, 84)
			card.size_flags_vertical = Control.SIZE_EXPAND_FILL
			card.add_theme_stylebox_override(
				"panel",
				_panel_style(PANEL, rarity_color, 2, 0)
			)
			carousel_track.add_child(card)

			var card_content := VBoxContainer.new()
			card_content.alignment = BoxContainer.ALIGNMENT_CENTER
			card_content.add_theme_constant_override("separation", 7)
			card.add_child(card_content)

			var weapon_label := _make_label(
				str(weapon.get("name", "Weapon")),
				14,
				TEXT_MAIN
			)
			weapon_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			weapon_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			card_content.add_child(weapon_label)

			var rarity_label := _make_label(rarity.to_upper(), 11, rarity_color.lightened(0.35))
			rarity_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			card_content.add_child(rarity_label)

			if round_index == 4 and weapon_id == winning_id:
				target_index = card_index

			card_index += 1

	return target_index

func _animate_weapon_carousel(target_index: int) -> void:
	if target_index < 0:
		summon_icon.text = "WEAPON ACQUIRED"
		return

	# Wait for the cards to finish loading.
	for frame in range(6):
		await get_tree().process_frame

	var scrollbar: HScrollBar = carousel_scroll.get_h_scroll_bar()
	var maximum_scroll: float = maxf(0.0, scrollbar.max_value - scrollbar.page)

	if maximum_scroll <= 0.0:
		push_warning("Weapon carousel has no scrollable width. Check the carousel card layout.")
		return

	var card_step: float = carousel_card_width + 10.0
	var viewport_width: float = carousel_scroll.size.x

	# Move the winning card to the center.
	var target_scroll: float = (
		float(target_index) * card_step
		- viewport_width * 0.5
		+ carousel_card_width * 0.5
	)
	target_scroll = clampf(target_scroll, 0.0, maximum_scroll)

	# Animate the scrollbar.

	scrollbar.value = 0.0
	await get_tree().process_frame

	var tween := create_tween()
	tween.set_trans(Tween.TRANS_CUBIC)
	tween.set_ease(Tween.EASE_OUT)
	tween.tween_property(scrollbar, "value", target_scroll, 4.5)

	await tween.finished

	# Make the result flash briefly.
	var pulse := create_tween()
	pulse.tween_property(summon_icon, "scale", Vector2(1.12, 1.12), 0.16)
	pulse.tween_property(summon_icon, "scale", Vector2.ONE, 0.22)
	await pulse.finished

func _show_result(result: Dictionary) -> void:
	var rarity := str(result.get("rarity", "Common"))
	var rarity_color: Color = RARITY_COLORS.get(rarity, TEXT_MAIN)
	var duplicate_text := "\nDUPLICATE WEAPON" if bool(result.get("duplicate", false)) else ""

	result_rarity_label.text = rarity.to_upper()
	result_rarity_label.add_theme_color_override("font_color", rarity_color.lightened(0.48))
	result_name_label.text = str(result.get("name", "Unknown Weapon"))
	summon_icon.text = str(result.get("name", "WEAPON")).to_upper()
	result_name_label.add_theme_color_override("font_color", rarity_color.lightened(0.48))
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
	summon_icon.scale = Vector2.ONE
	reveal.tween_property(summon_icon, "modulate", Color("#ffffff"), 0.22)

func _open_inventory(_inventory_type: String = "Weapon") -> void:
	var inventory_screen := WEAPON_INVENTORY_SCRIPT.new() as Control
	ui_root.add_child(inventory_screen)

func _select_banner(_banner_name: String = "Weapon") -> void:
	selected_banner = "Weapon"
	if is_instance_valid(status_label):
		status_label.text = "Weapon banner selected."
	_refresh()

func _refresh() -> void:
	if not is_instance_valid(grist_label):
		return

	selected_banner = "Weapon"
	grist_label.text = "GRIST: %d" % WeaponManager.grist
	if WeaponManager.gacha_free_roll_available:
		roll_button.text = "FIRST SUMMON  •  FREE"
	else:
		roll_button.text = "SUMMON WEAPON  •  %d GRIST" % WeaponManager.ROLL_COST
	roll_button.disabled = is_rolling or (not WeaponManager.gacha_free_roll_available and WeaponManager.grist < WeaponManager.ROLL_COST)

	for child in inventory_list.get_children():
		child.queue_free()

	_set_inventory_heading("WEAPON STORAGE")
	var weapons: Array[Dictionary] = WeaponManager.get_inventory_for(selected_character)
	var equipped_weapon: Dictionary = WeaponManager.get_equipped_weapon(selected_character)
	var equipped_id := str(equipped_weapon.get("id", ""))
	inventory_count_label.text = "%d OWNED" % weapons.size()
	if weapons.is_empty():
		inventory_list.add_child(_make_label("No weapons collected yet.", 12, TEXT_MUTED))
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
		row.add_child(details)
		details.add_child(_make_label(str(weapon.get("name", "Weapon")), 13, TEXT_MAIN))
		details.add_child(_make_label("%s  •  ATK +%d" % [rarity.to_upper(), int(weapon.get("attack", 0))], 10, rarity_color.lightened(0.48)))
		var equip_button := _make_button("EQUIPPED" if weapon_id == equipped_id else "EQUIP", STRIFE_GREEN)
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

func _set_inventory_heading(value: String) -> void:
	var inventory_layout: Node = inventory_list.get_parent().get_parent()
	var inventory_header: Node = inventory_layout.get_child(0)
	var title_label := inventory_header.get_child(0) as Label
	title_label.text = value

func _on_back_pressed() -> void:
	queue_free()
