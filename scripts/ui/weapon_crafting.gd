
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
var fit_container: Control
const DESIGN_SIZE := Vector2(1400.0, 800.0)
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
        push_error("WeaponCraftingMenu: '/root/WeaponManager' is not the WeaponManager script. Set its Autoload path to res://scripts/weapon_manager.gd.")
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
    get_viewport().size_changed.connect(_fit_menu_to_viewport)
    _fit_menu_to_viewport()
    _refresh()

    # Start the Weapon Forge tutorial the first time this screen is opened.
    # TutorialManager is an Autoload; the lookup keeps the Forge usable if it
    # has not been added yet while the rest of the project is being configured.
    var tutorial_manager := get_node_or_null("/root/TutorialManager")
    if tutorial_manager != null and tutorial_manager.has_method("start_tutorial"):
        tutorial_manager.call_deferred("start_tutorial", "crafting")

func _build_ui() -> void:
    var background := ColorRect.new()
    background.color = BG
    background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    background.mouse_filter = Control.MOUSE_FILTER_IGNORE
    ui_root.add_child(background)

    var top_rule := ColorRect.new()
    top_rule.color = GOLD.darkened(0.25)
    top_rule.anchor_right = 1.0
    top_rule.offset_bottom = 2.0
    top_rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
    ui_root.add_child(top_rule)

    var margin := MarginContainer.new()
    margin.set_anchors_preset(Control.PRESET_TOP_LEFT)
    margin.position = Vector2.ZERO
    margin.size = DESIGN_SIZE
    for key in ["margin_left", "margin_right"]:
        margin.add_theme_constant_override(key, 48)
    margin.add_theme_constant_override("margin_top", 32)
    margin.add_theme_constant_override("margin_bottom", 28)
    ui_root.add_child(margin)
    fit_container = margin

    var page := VBoxContainer.new()
    page.custom_minimum_size = Vector2.ZERO
    page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    page.size_flags_vertical = Control.SIZE_EXPAND_FILL
    page.add_theme_constant_override("separation", 20)
    margin.add_child(page)

    var header := HBoxContainer.new()
    header.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    header.add_theme_constant_override("separation", 20)
    page.add_child(header)
    var title_stack := VBoxContainer.new()
    title_stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    title_stack.add_child(_label("WEAPON FORGE", 30, CREAM))
    title_stack.add_child(_label("Turn discovered blueprints into usable equipment", 14, MUTED))
    header.add_child(title_stack)
    currency_label = _label("CRAFTING GRIST  0", 15, GOLD)
    currency_label.custom_minimum_size.x = 210
    currency_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
    currency_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    header.add_child(currency_label)
    var back := _button("BACK", false)
    back.custom_minimum_size = Vector2(112, 42)
    back.pressed.connect(queue_free)
    header.add_child(back)

    var separator := _rule()
    page.add_child(separator)

    var toolbar := HBoxContainer.new()
    toolbar.custom_minimum_size.y = 48
    toolbar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    toolbar.add_theme_constant_override("separation", 12)
    page.add_child(toolbar)
    var craft_for_label := _label("CRAFT FOR", 12, MUTED)
    craft_for_label.custom_minimum_size.x = 82
    craft_for_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    toolbar.add_child(craft_for_label)
    character_option = OptionButton.new()
    character_option.add_item("JOHN")
    character_option.add_item("ROSE")
    character_option.custom_minimum_size = Vector2(180, 42)
    _style_option(character_option)
    character_option.item_selected.connect(_on_character_selected)
    toolbar.add_child(character_option)
    var hint := _label("Select a blueprint to see its details and crafting cost.", 13, MUTED)
    hint.custom_minimum_size.x = 260
    hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    toolbar.add_child(hint)

    var content := HBoxContainer.new()
    content.custom_minimum_size.y = 0
    content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    content.size_flags_vertical = Control.SIZE_EXPAND_FILL
    content.add_theme_constant_override("separation", 36)
    page.add_child(content)

    var left := VBoxContainer.new()
    left.custom_minimum_size.x = 340
    left.size_flags_horizontal = Control.SIZE_FILL
    left.size_flags_vertical = Control.SIZE_EXPAND_FILL
    left.add_theme_constant_override("separation", 12)
    content.add_child(left)
    left.add_child(_label("UNLOCKED BLUEPRINTS", 13, GOLD))
    var list_rule := _rule()
    left.add_child(list_rule)
    var scroll := ScrollContainer.new()
    scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
    scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    left.add_child(scroll)
    list_container = VBoxContainer.new()
    list_container.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    list_container.add_theme_constant_override("separation", 4)
    scroll.add_child(list_container)

    var detail := VBoxContainer.new()
    detail.custom_minimum_size.x = 420
    detail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    detail.size_flags_vertical = Control.SIZE_EXPAND_FILL
    detail.add_theme_constant_override("separation", 14)
    content.add_child(detail)
    detail.add_child(_label("SELECTED BLUEPRINT", 13, GOLD))
    detail.add_child(_rule())
    detail_name = _label("Choose a blueprint", 27, CREAM)
    detail.add_child(detail_name)
    detail_rarity = _label("NO BLUEPRINT SELECTED", 12, MUTED)
    detail.add_child(detail_rarity)
    detail_description = _label("Your unlocked weapon blueprints will appear in the list. Select one to inspect it.", 14, MUTED)
    detail_description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    detail_description.custom_minimum_size.y = 56
    detail.add_child(detail_description)
    detail.add_child(_rule())
    detail_stats = _label("", 14, CREAM)
    detail_stats.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    detail.add_child(detail_stats)
    detail_cost = _label("CRAFTING COST  —", 15, GOLD)
    detail.add_child(detail_cost)
    craft_button = _button("CRAFT WEAPON", true)
    craft_button.custom_minimum_size = Vector2(0, 56)
    craft_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    craft_button.pressed.connect(_on_craft_pressed)
    detail.add_child(craft_button)

    status_label = _label("Weapons you craft are added to Weapon Storage.", 13, MUTED)
    status_label.custom_minimum_size.y = 24
    page.add_child(status_label)


func _fit_menu_to_viewport() -> void:
    if not is_instance_valid(fit_container) or not is_instance_valid(ui_root):
        return
    var viewport_size := get_viewport_rect().size
    if viewport_size.x <= 0.0 or viewport_size.y <= 0.0:
        return
    fit_container.size = DESIGN_SIZE
    fit_container.scale = Vector2.ONE * minf(1.0, minf(viewport_size.x / DESIGN_SIZE.x, viewport_size.y / DESIGN_SIZE.y))
    fit_container.position = (viewport_size - DESIGN_SIZE * fit_container.scale) * 0.5

func _refresh() -> void:
    if not is_instance_valid(list_container):
        return
    currency_label.text = "CRAFTING GRIST  %d" % _get_crafting_grist()
    for child in list_container.get_children():
        child.queue_free()
    var blueprints: Array = weapon_manager.call("get_blueprints_for", selected_character)
    if blueprints.is_empty():
        list_container.add_child(_label("No blueprints unlocked yet. Visit the Gacha to discover weapons.", 13, MUTED))
        selected_weapon_id = ""
        _show_selected_blueprint({})
        return
    var selected_still_exists := false
    for blueprint in blueprints:
        var weapon_id := str(blueprint.get("id", ""))
        if weapon_id == selected_weapon_id:
            selected_still_exists = true
        var rarity := str(blueprint.get("rarity", "Common"))
        var row_button := Button.new()
        row_button.text = str(blueprint.get("name", "Weapon")) + ("   ✓" if bool(blueprint.get("crafted", false)) else "")
        row_button.alignment = HORIZONTAL_ALIGNMENT_LEFT
        row_button.custom_minimum_size = Vector2(0, 46)
        row_button.add_theme_font_size_override("font_size", 15)
        row_button.add_theme_color_override("font_color", CREAM)
        row_button.add_theme_stylebox_override("normal", _style(Color.TRANSPARENT, Color.TRANSPARENT, 0))
        row_button.add_theme_stylebox_override("hover", _style(SURFACE_HOVER, Color.TRANSPARENT, 0))
        row_button.add_theme_stylebox_override("pressed", _style(SURFACE, GOLD, 1))
        row_button.pressed.connect(_select_blueprint.bind(weapon_id))
        list_container.add_child(row_button)
        var sub := _label(rarity.to_upper(), 10, RARITY_COLORS.get(rarity, MUTED))
        sub.position = Vector2(10, 30)
        # Rarity is shown in the detail pane; the list remains uncluttered.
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
        detail_rarity.text = "NO BLUEPRINT SELECTED"
        detail_description.text = "Your unlocked weapon blueprints will appear in the list."
        detail_stats.text = ""
        detail_cost.text = "CRAFTING COST  —"
        craft_button.disabled = true
        return
    var rarity := str(blueprint.get("rarity", "Common"))
    var crafted := bool(blueprint.get("crafted", false))
    var cost := int(blueprint.get("crafting_cost", 0))
    detail_name.text = str(blueprint.get("name", "Weapon"))
    detail_rarity.text = "%s  /  %s" % [rarity.to_upper(), selected_character.to_upper()]
    detail_rarity.add_theme_color_override("font_color", RARITY_COLORS.get(rarity, MUTED))
    detail_description.text = str(blueprint.get("description", "No description available."))
    detail_stats.text = "ATTACK  +%s\nDEFENSE  +%s\nCRITICAL  +%s%%\nDODGE  +%s%%\nMOVEMENT  +%s   •   RANGE  +%s\nABILITY  %s" % [
        str(blueprint.get("attack", 0)), str(blueprint.get("defense", 0)),
        str(blueprint.get("critical", 0.0)), str(blueprint.get("dodge", 0.0)),
        str(blueprint.get("movement", 0)), str(blueprint.get("range", 0)),
        str(blueprint.get("ability", "none")).replace("_", " ").to_upper()
    ]
    detail_cost.text = "ALREADY CRAFTED" if crafted else "CRAFTING COST  %d GRIST" % cost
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
    push_error("WeaponCraftingMenu: WeaponManager is missing the 'crafting_grist' variable. Make sure the correct weapon_manager.gd is assigned to the WeaponManager Autoload.")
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
    button.add_theme_font_size_override("font_size", 13)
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
