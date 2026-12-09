extends Control

# Shared weapon inventory screen.

const BG := Color("#142f35")
const PANEL := Color("#1b3b42")
const PANEL_ALT := Color("#28535b")
const TEXT := Color("#f3f0df")
const MUTED := Color("#a8c4c3")
const ACCENT := Color("#72d5cf")
const STRIFE_GREEN := Color("#56895f")
const JOHN_BLUE := Color("#4c9bd1")
const ROSE_PURPLE := Color("#c77acb")
const RARITY_COLORS := {
    "Common": Color("#829b9b"),
    "Uncommon": Color("#8eae54"),
    "Rare": Color("#62a9d5"),
    "Epic": Color("#bd7bc8"),
    "Legendary": Color("#e5b65b")
}
const RARITY_ORDER := ["Common", "Uncommon", "Rare", "Epic", "Legendary"]

var selected_character := "John"
var selected_item_id := ""
var selected_rarity := "All"
var selected_sort := "Rarity"

var item_grid: GridContainer
var detail_name: Label
var detail_rarity: Label
var detail_description: Label
var detail_stats: Label
var count_label: Label
var equip_button: Button
var unequip_button: Button
var character_picker: OptionButton
var rarity_picker: OptionButton
var sort_picker: OptionButton

func _ready() -> void:
    set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    _build_screen()
    _refresh_items()

func _build_screen() -> void:
    var background := ColorRect.new()
    background.color = BG
    background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    background.mouse_filter = Control.MOUSE_FILTER_IGNORE
    add_child(background)

    var margin := MarginContainer.new()
    margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    margin.add_theme_constant_override("margin_left", 36)
    margin.add_theme_constant_override("margin_right", 36)
    margin.add_theme_constant_override("margin_top", 24)
    margin.add_theme_constant_override("margin_bottom", 24)
    add_child(margin)

    var page := VBoxContainer.new()
    page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    page.size_flags_vertical = Control.SIZE_EXPAND_FILL
    page.add_theme_constant_override("separation", 16)
    margin.add_child(page)

    var header := HBoxContainer.new()
    page.add_child(header)
    var title_stack := VBoxContainer.new()
    title_stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    header.add_child(title_stack)
    title_stack.add_child(_label("STRIFE DECK", 28, TEXT))
    title_stack.add_child(_label("WEAPON STORAGE  /  YOUR COLLECTION", 11, ACCENT))
    count_label = _label("0 ITEMS", 15, MUTED)
    count_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    header.add_child(count_label)
    var back := _button("BACK", Color("#18383e"))
    back.custom_minimum_size = Vector2(110, 48)
    back.pressed.connect(queue_free)
    header.add_child(back)

    var filters := HBoxContainer.new()
    filters.add_theme_constant_override("separation", 12)
    page.add_child(filters)
    filters.add_child(_label("CHARACTER", 11, MUTED))
    character_picker = OptionButton.new()
    character_picker.add_item("JOHN")
    character_picker.add_item("ROSE")
    character_picker.item_selected.connect(_on_character_changed)
    character_picker.add_theme_color_override("font_color", TEXT)
    character_picker.add_theme_font_size_override("font_size", 13)
    character_picker.custom_minimum_size = Vector2(130, 44)
    character_picker.add_theme_stylebox_override("normal", _style(PANEL_ALT, JOHN_BLUE, 2))
    filters.add_child(character_picker)

    filters.add_child(_label("RARITY", 11, MUTED))
    rarity_picker = OptionButton.new()
    rarity_picker.add_item("ALL RARITIES")
    for rarity in RARITY_ORDER:
        rarity_picker.add_item(rarity.to_upper())
    rarity_picker.item_selected.connect(_on_rarity_changed)
    rarity_picker.add_theme_color_override("font_color", TEXT)
    rarity_picker.add_theme_font_size_override("font_size", 13)
    rarity_picker.custom_minimum_size = Vector2(170, 44)
    rarity_picker.add_theme_stylebox_override("normal", _style(PANEL_ALT, STRIFE_GREEN, 2))
    filters.add_child(rarity_picker)

    filters.add_child(_label("SORT", 11, MUTED))
    sort_picker = OptionButton.new()
    sort_picker.add_item("RARITY")
    sort_picker.add_item("NAME")
    sort_picker.add_item("ATTACK")
    sort_picker.add_item("DEFENSE")
    sort_picker.add_item("HEALTH")
    sort_picker.item_selected.connect(_on_sort_changed)
    sort_picker.add_theme_color_override("font_color", TEXT)
    sort_picker.add_theme_font_size_override("font_size", 13)
    sort_picker.custom_minimum_size = Vector2(140, 44)
    sort_picker.add_theme_stylebox_override("normal", _style(PANEL_ALT, STRIFE_GREEN, 2))
    filters.add_child(sort_picker)

    var body := HBoxContainer.new()
    body.size_flags_vertical = Control.SIZE_EXPAND_FILL
    body.add_theme_constant_override("separation", 16)
    page.add_child(body)

    var collection_panel := _panel(PANEL)
    collection_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    collection_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
    body.add_child(collection_panel)
    var collection_margin := MarginContainer.new()
    collection_margin.add_theme_constant_override("margin_left", 16)
    collection_margin.add_theme_constant_override("margin_right", 16)
    collection_margin.add_theme_constant_override("margin_top", 14)
    collection_margin.add_theme_constant_override("margin_bottom", 14)
    collection_panel.add_child(collection_margin)

    var collection_layout := VBoxContainer.new()
    collection_layout.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    collection_layout.size_flags_vertical = Control.SIZE_EXPAND_FILL
    collection_layout.add_theme_constant_override("separation", 12)
    collection_margin.add_child(collection_layout)

    var collection_header := HBoxContainer.new()
    collection_layout.add_child(collection_header)
    var storage_title := _label("WEAPON STORAGE", 15, TEXT)
    storage_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    collection_header.add_child(storage_title)
    var storage_hint := _label("SELECT A RECORD TO VIEW DETAILS", 10, MUTED)
    collection_header.add_child(storage_hint)

    var scroll := ScrollContainer.new()
    scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
    scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    collection_layout.add_child(scroll)
    item_grid = GridContainer.new()
    item_grid.columns = 1
    item_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    item_grid.add_theme_constant_override("h_separation", 0)
    item_grid.add_theme_constant_override("v_separation", 8)
    scroll.add_child(item_grid)

    var detail_panel := _panel(PANEL_ALT)
    detail_panel.custom_minimum_size.x = 330
    detail_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
    body.add_child(detail_panel)
    var detail_margin := MarginContainer.new()
    detail_margin.add_theme_constant_override("margin_left", 18)
    detail_margin.add_theme_constant_override("margin_right", 18)
    detail_margin.add_theme_constant_override("margin_top", 18)
    detail_margin.add_theme_constant_override("margin_bottom", 18)
    detail_panel.add_child(detail_margin)
    var detail_layout := VBoxContainer.new()
    detail_layout.add_theme_constant_override("separation", 14)
    detail_margin.add_child(detail_layout)
    detail_layout.add_child(_label("// SELECTED WEAPON", 12, ACCENT))
    detail_name = _label("Select a weapon", 24, TEXT)
    detail_name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    detail_layout.add_child(detail_name)
    detail_rarity = _label("NO WEAPON SELECTED", 12, MUTED)
    detail_layout.add_child(detail_rarity)
    detail_description = _label("Choose a weapon from storage to inspect its stats and ability.", 14, MUTED)
    detail_description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    detail_layout.add_child(detail_description)
    detail_stats = _label("", 14, TEXT)
    detail_stats.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    detail_layout.add_child(detail_stats)
    var spacer := Control.new()
    spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
    detail_layout.add_child(spacer)
    equip_button = _button("EQUIP WEAPON", STRIFE_GREEN)
    equip_button.custom_minimum_size.y = 42
    equip_button.pressed.connect(_equip_selected)
    detail_layout.add_child(equip_button)
    unequip_button = _button("UNEQUIP", PANEL)
    unequip_button.custom_minimum_size.y = 38
    unequip_button.visible = false
    detail_layout.add_child(unequip_button)
    _refresh_detail()

func _refresh_items() -> void:
    for child in item_grid.get_children():
        child.queue_free()
    var all_items: Array[Dictionary] = WeaponManager.get_inventory_for(selected_character)
    var items: Array[Dictionary] = []
    for item in all_items:
        if selected_rarity != "All" and str(item.get("rarity", "Common")) != selected_rarity:
            continue
        items.append(item)
    _sort_items(items)
    count_label.text = "%d ITEMS" % items.size()
    if items.is_empty():
        item_grid.add_child(_label("NO WEAPONS FOUND FOR THESE FILTERS.", 13, MUTED))
        selected_item_id = ""
        _refresh_detail()
        return
    for item in items:
        var item_id := str(item.get("id", ""))
        var rarity := str(item.get("rarity", "Common"))
        var rarity_color: Color = RARITY_COLORS.get(rarity, TEXT)
        var card := _button(_get_card_text(item), PANEL_ALT)
        card.custom_minimum_size = Vector2(0, 76)
        card.alignment = HORIZONTAL_ALIGNMENT_LEFT
        card.add_theme_color_override("font_color", TEXT)
        card.add_theme_color_override("font_hover_color", TEXT)
        card.add_theme_color_override("font_pressed_color", TEXT)
        card.add_theme_color_override("font_focus_color", TEXT)
        card.add_theme_color_override("font_disabled_color", TEXT)
        card.add_theme_stylebox_override("normal", _style(PANEL_ALT, rarity_color, 2))
        card.add_theme_stylebox_override("hover", _style(Color("#32636a"), rarity_color.lightened(0.22), 2))
        card.add_theme_stylebox_override("pressed", _style(Color("#21484f"), rarity_color, 2))
        card.pressed.connect(_select_item.bind(item_id))
        item_grid.add_child(card)
    if selected_item_id == "" or not _contains_item(items, selected_item_id):
        selected_item_id = str(items[0].get("id", ""))
    _refresh_detail()

func _sort_items(items: Array[Dictionary]) -> void:
    match selected_sort:
        "Name":
            items.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return str(a.get("name", "")) < str(b.get("name", "")))
        "Attack":
            items.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.get("attack", 0)) > int(b.get("attack", 0)))
        "Defense":
            items.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.get("defense", 0)) > int(b.get("defense", 0)))
        "Health":
            items.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.get("hp", 0)) > int(b.get("hp", 0)))
        _:
            items.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return _rarity_index(str(a.get("rarity", "Common"))) > _rarity_index(str(b.get("rarity", "Common"))))

func _get_card_text(item: Dictionary) -> String:
    return "%s     [%s]     ATK +%d     CRIT +%s%%" % [str(item.get("name", "Weapon")), str(item.get("rarity", "Common")).to_upper(), int(item.get("attack", 0)), str(item.get("critical", 0.0))]

func _refresh_detail() -> void:
    var item := _find_item(selected_item_id)
    if item.is_empty():
        detail_name.text = "Select a weapon"
        detail_rarity.text = "NO WEAPON SELECTED"
        detail_description.text = "Choose a weapon from the collection to view its details."
        detail_stats.text = ""
        equip_button.disabled = true
        unequip_button.disabled = true
        return
    var rarity := str(item.get("rarity", "Common"))
    detail_name.text = str(item.get("name", "Weapon"))
    detail_rarity.text = rarity.to_upper()
    detail_rarity.add_theme_color_override("font_color", RARITY_COLORS.get(rarity, TEXT).lightened(0.48))
    detail_description.text = str(item.get("description", "No description."))
    detail_stats.text = "ATTACK  +%d\nDEFENSE  +%d\nCRITICAL  +%s%%\nDODGE  +%s%%\nMOVEMENT  +%d\nRANGE  +%d\n\nABILITY\n%s" % [int(item.get("attack", 0)), int(item.get("defense", 0)), str(item.get("critical", 0.0)), str(item.get("dodge", 0.0)), int(item.get("movement", 0)), int(item.get("range", 0)), str(item.get("ability", "none")).replace("_", " ").to_upper()]
    var equipped: Dictionary = WeaponManager.get_equipped_weapon(selected_character)
    equip_button.text = "EQUIPPED" if str(equipped.get("id", "")) == selected_item_id else "EQUIP WEAPON"
    equip_button.disabled = str(equipped.get("id", "")) == selected_item_id
    unequip_button.visible = false

func _find_item(item_id: String) -> Dictionary:
    if item_id.is_empty():
        return {}
    for item in WeaponManager.get_inventory_for(selected_character):
        if str(item.get("id", "")) == item_id:
            return item
    return {}

func _select_item(item_id: String) -> void:
    selected_item_id = item_id
    _refresh_detail()

func _equip_selected() -> void:
    if selected_item_id.is_empty():
        return
    if WeaponManager.equip_weapon(selected_character, selected_item_id):
        _refresh_items()

func _on_character_changed(index: int) -> void:
    selected_character = "John" if index == 0 else "Rose"
    var character_color: Color = JOHN_BLUE if selected_character == "John" else ROSE_PURPLE
    character_picker.add_theme_stylebox_override("normal", _style(PANEL_ALT, character_color, 2))
    selected_item_id = ""
    _refresh_items()

func _on_rarity_changed(index: int) -> void:
    selected_rarity = "All" if index == 0 else RARITY_ORDER[index - 1]
    _refresh_items()

func _on_sort_changed(index: int) -> void:
    var values: Array[String] = ["Rarity", "Name", "Attack", "Defense", "Health"]
    selected_sort = values[index]
    _refresh_items()

func _contains_item(items: Array[Dictionary], item_id: String) -> bool:
    for item in items:
        if str(item.get("id", "")) == item_id:
            return true
    return false

func _rarity_index(rarity: String) -> int:
    return RARITY_ORDER.find(rarity)

func _label(value: String, size: int, color: Color) -> Label:
    var label := Label.new()
    label.text = value
    label.add_theme_font_size_override("font_size", size)
    label.add_theme_color_override("font_color", color)
    return label

func _button(value: String, fill: Color) -> Button:
    var button := Button.new()
    button.text = value
    button.add_theme_font_size_override("font_size", 13)
    button.add_theme_color_override("font_color", TEXT)
    button.add_theme_color_override("font_hover_color", TEXT)
    button.add_theme_color_override("font_pressed_color", TEXT)
    button.add_theme_stylebox_override("normal", _style(fill, Color("#596270"), 1))
    button.add_theme_stylebox_override("hover", _style(fill.lightened(0.10), ACCENT, 2))
    button.add_theme_stylebox_override("pressed", _style(fill.darkened(0.12), ACCENT, 2))
    return button

func _panel(fill: Color) -> PanelContainer:
    var panel := PanelContainer.new()
    panel.add_theme_stylebox_override("panel", _style(fill, Color("#42656a"), 1))
    return panel

func _style(fill: Color, border: Color, width: int) -> StyleBoxFlat:
    var style := StyleBoxFlat.new()
    style.bg_color = fill
    style.border_color = border
    style.set_border_width_all(width)
    style.set_corner_radius_all(7)
    style.content_margin_left = 14
    style.content_margin_right = 14
    style.content_margin_top = 12
    style.content_margin_bottom = 12
    return style
