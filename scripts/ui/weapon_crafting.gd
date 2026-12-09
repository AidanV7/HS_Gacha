extends Control
class_name WeaponCraftingMenu

signal weapon_crafted(weapon_id: String)

const BG := Color("#142B33")
const SURFACE := Color("#1C3B43")
const SURFACE_HOVER := Color("#28535C")
const CREAM := Color("#F4F1DF")
const MUTED := Color("#B8CBC6")
const GOLD := Color("#F2C66D")
const GREEN := Color("#83C98B")
const LINE := Color("#47727A")

const RARITY_COLORS := {
	"Common": Color("#b9b4a8"),
	"Uncommon": Color("#8eaa72"),
	"Rare": Color("#7798bd"),
	"Epic": Color("#b18ac2"),
	"Legendary": Color("#d6ad62")
}

var weapon_manager: Node
var selected_character := "John"
var selected_weapon_id := ""

var ui_root: Control
var currency_label: Label
var status_label: Label
var list_container: VBoxContainer
var character_option: OptionButton
var detail_name: Label
var detail_rarity: Label
var detail_description: Label
var detail_stats: Label
var detail_cost: Label
var craft_button: Button


func _ready() -> void:
	weapon_manager = get_node_or_null("/root/WeaponManager")
	if weapon_manager == null:
		push_error("WeaponCraftingMenu: Autoload 'WeaponManager' was not found. Check Project Settings > Globals > Autoload.")
		return

	if not weapon_manager.has_method("get_blueprints_for") or not weapon_manager.has_method("craft_weapon"):
		push_error("WeaponCraftingMenu: '/root/WeaponManager' is not the WeaponManager script. Check the WeaponManager Autoload.")
		return

	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var canvas := CanvasLayer.new()
	canvas.layer = 30
	add_child(canvas)

	ui_root = Control.new()
	ui_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ui_root.mouse_filter = Control.MOUSE_FILTER_STOP
	canvas.add_child(ui_root)

	_build_ui()
	_refresh()


func _build_ui() -> void:
	var background := ColorRect.new()
	background.color = BG
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui_root.add_child(background)

	var top_accent := ColorRect.new()
	top_accent.color = GOLD.darkened(0.2)
	top_accent.anchor_right = 1.0
	top_accent.offset_bottom = 3.0
	top_accent.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui_root.add_child(top_accent)

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 42)
	margin.add_theme_constant_override("margin_right", 42)
	margin.add_theme_constant_override("margin_top", 20)
	margin.add_theme_constant_override("margin_bottom", 18)
	ui_root.add_child(margin)

	var page := VBoxContainer.new()
	page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	page.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page.add_theme_constant_override("separation", 10)
	margin.add_child(page)

	_build_header(page)
	_build_toolbar(page)
	_build_content(page)
	_build_footer(page)


func _build_header(parent: VBoxContainer) -> void:
	var header := HBoxContainer.new()
	header.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_theme_constant_override("separation", 18)
	parent.add_child(header)

	var title_stack := VBoxContainer.new()
	title_stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_stack.add_theme_constant_override("separation", 3)
	title_stack.add_child(_label("WEAPON FORGE", 30, CREAM))
	title_stack.add_child(_label("Turn discovered blueprints into usable equipment.", 14, MUTED))
	header.add_child(title_stack)

	currency_label = _label("CRAFTING GRIST: 0", 16, GOLD)
	currency_label.custom_minimum_size = Vector2(230, 0)
	currency_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	currency_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	header.add_child(currency_label)

	var back := _button("BACK", false)
	back.custom_minimum_size = Vector2(112, 46)
	back.pressed.connect(queue_free)
	header.add_child(back)

	parent.add_child(_rule())


func _build_toolbar(parent: VBoxContainer) -> void:
	var toolbar := HBoxContainer.new()
	toolbar.custom_minimum_size = Vector2(0, 54)
	toolbar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	toolbar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	toolbar.alignment = BoxContainer.ALIGNMENT_BEGIN
	toolbar.add_theme_constant_override("separation", 14)
	parent.add_child(toolbar)

	var craft_for_label := _label("CRAFT FOR", 13, GOLD)
	craft_for_label.custom_minimum_size = Vector2(92, 42)
	craft_for_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	craft_for_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	toolbar.add_child(craft_for_label)

	character_option = OptionButton.new()
	character_option.add_item("JOHN")
	character_option.add_item("ROSE")
	character_option.custom_minimum_size = Vector2(170, 42)
	character_option.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_style_option(character_option)
	character_option.item_selected.connect(_on_character_selected)
	toolbar.add_child(character_option)

	var divider := _rule()
	divider.custom_minimum_size = Vector2(1, 34)
	divider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	toolbar.add_child(divider)

	var hint := _label("Select an unlocked blueprint to view its stats and crafting cost.", 13, MUTED)
	hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hint.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	toolbar.add_child(hint)


func _build_content(parent: VBoxContainer) -> void:
	var content := HBoxContainer.new()
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", 18)
	parent.add_child(content)

	var list_panel := PanelContainer.new()
	list_panel.custom_minimum_size.x = 320
	list_panel.size_flags_horizontal = Control.SIZE_FILL
	list_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	list_panel.size_flags_stretch_ratio = 0.38
	list_panel.add_theme_stylebox_override("panel", _style(SURFACE, LINE, 1))
	content.add_child(list_panel)

	var left := VBoxContainer.new()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left.add_theme_constant_override("separation", 8)
	list_panel.add_child(left)

	var list_header := HBoxContainer.new()
	left.add_child(list_header)

	var list_title := _label("BLUEPRINT COLLECTION", 16, GOLD)
	list_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list_header.add_child(list_title)

	left.add_child(_label("UNLOCKED WEAPONS", 11, MUTED))
	left.add_child(_rule())

	var scroll := ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	left.add_child(scroll)

	list_container = VBoxContainer.new()
	list_container.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list_container.add_theme_constant_override("separation", 6)
	scroll.add_child(list_container)

	var detail_panel := PanelContainer.new()
	detail_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	detail_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	detail_panel.size_flags_stretch_ratio = 0.62
	detail_panel.add_theme_stylebox_override("panel", _style(Color("#172F36"), GOLD.darkened(0.45), 1))
	content.add_child(detail_panel)

	var detail := VBoxContainer.new()
	detail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	detail.size_flags_vertical = Control.SIZE_EXPAND_FILL
	detail.add_theme_constant_override("separation", 8)
	detail_panel.add_child(detail)

	detail.add_child(_label("SELECTED BLUEPRINT", 13, GOLD))
	detail.add_child(_rule())

	detail_name = _label("Choose a blueprint", 29, CREAM)
	detail.add_child(detail_name)

	detail_rarity = _label("NO BLUEPRINT SELECTED", 12, MUTED)
	detail.add_child(detail_rarity)

	detail_description = _label(
		"Your unlocked weapon blueprints will appear in this collection. Select one to inspect it.",
		14,
		MUTED
	)
	detail_description.custom_minimum_size.y = 0
	detail_description.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	detail.add_child(detail_description)

	detail.add_child(_rule())
	detail.add_child(_label("WEAPON ATTRIBUTES", 12, GOLD))

	detail_stats = _label("Select a blueprint to view its combat attributes.", 14, CREAM)
	detail_stats.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	detail_stats.add_theme_constant_override("line_spacing", 1)
	detail.add_child(detail_stats)

	detail.add_child(_rule())

	detail_cost = _label("CRAFTING COST: —", 15, GOLD)
	detail.add_child(detail_cost)

	craft_button = _button("CRAFT WEAPON", true)
	craft_button.custom_minimum_size = Vector2(0, 48)
	craft_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	craft_button.pressed.connect(_on_craft_pressed)
	detail.add_child(craft_button)


func _build_footer(parent: VBoxContainer) -> void:
	var footer_row := HBoxContainer.new()
	footer_row.add_theme_constant_override("separation", 12)
	parent.add_child(footer_row)

	footer_row.add_child(_rule())

	status_label = _label("Crafted weapons are added to Weapon Storage.", 12, MUTED)
	status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	status_label.custom_minimum_size.x = 420
	footer_row.add_child(status_label)

	footer_row.add_child(_rule())


func _refresh() -> void:
	if not is_instance_valid(list_container):
		return

	currency_label.text = "CRAFTING GRIST: %d" % _get_crafting_grist()

	for child in list_container.get_children():
		child.queue_free()

	var blueprints: Array = weapon_manager.call("get_blueprints_for", selected_character)

	if blueprints.is_empty():
		list_container.add_child(_label(
			"No blueprints unlocked yet. Visit the Gacha to discover weapons.",
			13,
			MUTED
		))
		selected_weapon_id = ""
		_show_selected_blueprint({})
		return

	var selected_still_exists := false

	for blueprint in blueprints:
		var weapon_id := str(blueprint.get("id", ""))
		if weapon_id == selected_weapon_id:
			selected_still_exists = true

		var rarity := str(blueprint.get("rarity", "Common"))
		var crafted := bool(blueprint.get("crafted", false))

		var row_button := Button.new()
		row_button.text = str(blueprint.get("name", "Weapon")) + ("   ✓" if crafted else "")
		row_button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		row_button.custom_minimum_size = Vector2(0, 48)
		row_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row_button.add_theme_font_size_override("font_size", 15)

		# Use the weapon's rarity color in the collection itself.
		# The same color is used for its name, border, and selected state.
		var rarity_color: Color = RARITY_COLORS.get(rarity, MUTED)
		row_button.add_theme_color_override("font_color", rarity_color)
		row_button.add_theme_color_override("font_hover_color", rarity_color.lightened(0.25))
		row_button.add_theme_color_override("font_pressed_color", CREAM)
		row_button.add_theme_stylebox_override("normal", _style(Color.TRANSPARENT, rarity_color.darkened(0.55), 1))
		row_button.add_theme_stylebox_override("hover", _style(SURFACE_HOVER, rarity_color, 1))
		row_button.add_theme_stylebox_override("pressed", _style(SURFACE, rarity_color, 2))
		row_button.pressed.connect(_select_blueprint.bind(weapon_id))
		list_container.add_child(row_button)

	if not selected_still_exists:
		selected_weapon_id = str(blueprints[0].get("id", ""))

	var selected_data: Dictionary = {}
	for blueprint in blueprints:
		if str(blueprint.get("id", "")) == selected_weapon_id:
			selected_data = blueprint
			break

	_show_selected_blueprint(selected_data)


func _select_blueprint(weapon_id: String) -> void:
	selected_weapon_id = weapon_id
	_refresh()


func _show_selected_blueprint(blueprint: Dictionary) -> void:
	if blueprint.is_empty():
		detail_name.text = "Choose a blueprint"
		detail_name.add_theme_color_override("font_color", CREAM)
		detail_rarity.text = "NO BLUEPRINT SELECTED"
		detail_rarity.add_theme_color_override("font_color", MUTED)
		detail_description.text = "Your unlocked weapon blueprints will appear in this collection."
		detail_stats.text = ""
		detail_cost.text = "CRAFTING COST: —"
		craft_button.text = "CRAFT WEAPON"
		craft_button.disabled = true
		return

	var rarity := str(blueprint.get("rarity", "Common"))
	var crafted := bool(blueprint.get("crafted", false))
	var cost := int(blueprint.get("crafting_cost", 0))

	var rarity_color: Color = RARITY_COLORS.get(rarity, MUTED)

	# Make the selected weapon name and rarity label match its rarity.
	detail_name.text = str(blueprint.get("name", "Weapon"))
	detail_name.add_theme_color_override("font_color", rarity_color)
	detail_rarity.text = "%s  •  %s" % [rarity.to_upper(), selected_character.to_upper()]
	detail_rarity.add_theme_color_override("font_color", rarity_color)
	detail_description.text = str(blueprint.get("description", "No description available."))

	detail_stats.text = "ATTACK       +%s\nDEFENSE      +%s\nCRITICAL     +%s%%\nDODGE        +%s%%\nMOVEMENT     +%s\nRANGE        +%s\nABILITY      %s" % [
		str(blueprint.get("attack", 0)),
		str(blueprint.get("defense", 0)),
		str(blueprint.get("critical", 0.0)),
		str(blueprint.get("dodge", 0.0)),
		str(blueprint.get("movement", 0)),
		str(blueprint.get("range", 0)),
		str(blueprint.get("ability", "none")).replace("_", " ").to_upper()
	]

	detail_cost.text = "ALREADY CRAFTED" if crafted else "CRAFTING COST: %d GRIST" % cost
	craft_button.text = "CRAFTED" if crafted else "CRAFT WEAPON"
	craft_button.disabled = crafted or _get_crafting_grist() < cost


func _on_character_selected(index: int) -> void:
	selected_character = "John" if index == 0 else "Rose"
	selected_weapon_id = ""
	_refresh()


func _on_craft_pressed() -> void:
	if selected_weapon_id.is_empty():
		return

	var result: Dictionary = weapon_manager.call("craft_weapon", selected_weapon_id)
	status_label.text = str(result.get("message", "Crafting failed."))

	if bool(result.get("success", false)):
		weapon_crafted.emit(selected_weapon_id)

	_refresh()


func _get_crafting_grist() -> int:
	if weapon_manager == null:
		return 0

	for property_info in weapon_manager.get_property_list():
		if str(property_info.get("name", "")) == "crafting_grist":
			return int(weapon_manager.get("crafting_grist"))

	push_error("WeaponCraftingMenu: WeaponManager is missing the 'crafting_grist' variable. Check the WeaponManager Autoload.")
	return 0


func _label(value: String, size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = value
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return label


func _button(value: String, primary: bool) -> Button:
	var button := Button.new()
	button.text = value
	button.add_theme_font_size_override("font_size", 14)
	button.add_theme_color_override("font_color", CREAM)

	var fill := GREEN.darkened(0.35) if primary else Color.TRANSPARENT
	button.add_theme_stylebox_override("normal", _style(fill, GREEN if primary else LINE, 1))
	button.add_theme_stylebox_override("hover", _style(GREEN.darkened(0.15) if primary else SURFACE_HOVER, GOLD, 1))
	button.add_theme_stylebox_override("pressed", _style(GREEN.darkened(0.3), GOLD, 1))
	button.add_theme_stylebox_override("disabled", _style(SURFACE, LINE, 1))
	return button


func _style(fill: Color, border: Color, width: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.set_border_width_all(width)
	style.set_corner_radius_all(5)
	style.content_margin_left = 12
	style.content_margin_right = 12
	style.content_margin_top = 9
	style.content_margin_bottom = 9
	return style


func _rule() -> ColorRect:
	var line := ColorRect.new()
	line.color = LINE
	line.custom_minimum_size.y = 1
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return line


func _style_option(option: OptionButton) -> void:
	option.add_theme_font_size_override("font_size", 14)
	option.add_theme_color_override("font_color", CREAM)
	option.add_theme_stylebox_override("normal", _style(SURFACE, LINE, 1))
	option.add_theme_stylebox_override("hover", _style(SURFACE_HOVER, GOLD, 1))
