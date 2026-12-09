extends Control
class_name GachaMenu

# Main weapon gacha screen.
# WeaponManager must be an Autoload.

# Homestuck palette based on the Strife deck and the kids' text colors.
const BACKGROUND := Color("#142B33")
const PANEL := Color("#1C3B43")
const PANEL_LIGHT := Color("#28535C")
const TEXT_MAIN := Color("#F4F1DF")
const TEXT_MUTED := Color("#B8CBC6")
const CYAN := Color("#72D6CF")
const PURPLE := Color("#C5A0E8")
const GOLD := Color("#F2C66D")
const JOHN_BLUE := Color("#83BDF0")
const ROSE_PURPLE := Color("#E3A6D2")
const STRIFE_GREEN := Color("#83C98B")

const WEAPON_INVENTORY_SCRIPT := preload("res://scripts/ui/weapon_inventory.gd")
const WEAPON_CRAFTING_SCRIPT := preload("res://scripts/ui/weapon_crafting.gd")

const RARITY_COLORS := {
    "Common": Color("#b9b4a8"),
    "Uncommon": Color("#8eaa72"),
    "Rare": Color("#7798bd"),
    "Epic": Color("#b18ac2"),
    "Legendary": Color("#d6ad62")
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
var fit_container: Control
const DESIGN_SIZE := Vector2(1500.0, 850.0)
var tutorial_overlay: ColorRect
var tutorial_card: PanelContainer
var tutorial_title: Label
var tutorial_text: Label
var tutorial_button: Button
var tutorial_character_option: OptionButton
var tutorial_step: int = 0
var tutorial_active: bool = false
var waiting_for_equip: bool = false

# Weapon case-opening carousel.
var carousel_scroll: ScrollContainer
var carousel_track: HBoxContainer
var carousel_card_width: float = 160.0
var carousel_target_index: int = -1


func _ready() -> void:
    # Put the menu on its own canvas so it always uses the full game window,
    # even when this scene is instanced under a Node2D.
    var canvas := CanvasLayer.new()
    canvas.layer = 20
    add_child(canvas)

    ui_root = Control.new()
    ui_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    ui_root.mouse_filter = Control.MOUSE_FILTER_STOP
    canvas.add_child(ui_root)

    _build_interface()
    get_viewport().size_changed.connect(_fit_menu_to_viewport)
    _fit_menu_to_viewport()
    _refresh()

    if StageData.has_completed_battle_tutorial():
        if WeaponManager.gacha_tutorial_completed and not StageData.has_completed_gacha_tutorial():
            StageData.complete_gacha_tutorial()
        elif not StageData.has_completed_gacha_tutorial():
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
    margin.set_anchors_preset(Control.PRESET_TOP_LEFT)
    margin.position = Vector2.ZERO
    margin.size = DESIGN_SIZE
    margin.add_theme_constant_override("margin_left", 34)
    margin.add_theme_constant_override("margin_right", 34)
    margin.add_theme_constant_override("margin_top", 22)
    margin.add_theme_constant_override("margin_bottom", 22)
    ui_root.add_child(margin)
    fit_container = margin

    var page := VBoxContainer.new()
    page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    page.size_flags_vertical = Control.SIZE_EXPAND_FILL
    page.add_theme_constant_override("separation", 12)
    margin.add_child(page)

    _build_header(page)
    _build_main_content(page)


func _fit_menu_to_viewport() -> void:
    if not is_instance_valid(fit_container) or not is_instance_valid(ui_root):
        return
    var viewport_size := get_viewport_rect().size
    if viewport_size.x <= 0.0 or viewport_size.y <= 0.0:
        return
    fit_container.size = DESIGN_SIZE
    fit_container.scale = Vector2.ONE * minf(viewport_size.x / DESIGN_SIZE.x, viewport_size.y / DESIGN_SIZE.y)
    fit_container.position = (viewport_size - DESIGN_SIZE * fit_container.scale) * 0.5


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

    var subtitle := _make_label("Discover weapons. Build your collection.", 11, CYAN)
    title_stack.add_child(subtitle)

    grist_label = _make_label("BUILD: 0  |  BLUEPRINT: 0  |  CRAFT: 0", 13, GOLD)
    grist_label.custom_minimum_size.x = 300
    grist_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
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

    # Main summon area.
    var summon_panel := _make_panel(PANEL)
    summon_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    summon_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
    summon_panel.size_flags_stretch_ratio = 1.8
    columns.add_child(summon_panel)

    var summon_layout := VBoxContainer.new()
    summon_layout.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    summon_layout.size_flags_vertical = Control.SIZE_EXPAND_FILL
    summon_layout.add_theme_constant_override("separation", 10)
    summon_panel.add_child(summon_layout)

    var summon_header := HBoxContainer.new()
    summon_header.add_theme_constant_override("separation", 12)
    summon_layout.add_child(summon_header)

    var banner_title := _make_label("WEAPON BLUEPRINTS", 18, TEXT_MAIN)
    banner_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    summon_header.add_child(banner_title)
    summon_header.add_child(_make_label("STRIFE DECK // SUMMON", 10, CYAN))

    var selection_row := HBoxContainer.new()
    selection_row.add_theme_constant_override("separation", 10)
    summon_layout.add_child(selection_row)
    selection_row.add_child(_make_label("SUMMON FOR", 11, TEXT_MUTED))

    character_option = OptionButton.new()
    character_option.add_item("JOHN")
    character_option.add_item("ROSE")
    character_option.custom_minimum_size = Vector2(150, 38)
    character_option.add_theme_font_size_override("font_size", 14)
    character_option.add_theme_color_override("font_color", TEXT_MAIN)
    character_option.add_theme_stylebox_override("normal", _panel_style(PANEL_LIGHT, Color("#494638"), 1, 6))
    character_option.item_selected.connect(_on_character_selected)
    selection_row.add_child(character_option)

    var storage_button := _make_button("WEAPON STORAGE", PANEL_LIGHT)
    storage_button.custom_minimum_size = Vector2(170, 38)
    storage_button.pressed.connect(_open_inventory.bind("Weapon"))
    selection_row.add_child(storage_button)

    var crafting_button := _make_button("OPEN WEAPON FORGE", STRIFE_GREEN)
    crafting_button.custom_minimum_size = Vector2(190, 38)
    crafting_button.pressed.connect(_open_crafting)
    selection_row.add_child(crafting_button)

    # The reel is deliberately compact. It only needs enough room to show the
    # rolling cards and the current summon message, not fill half the screen.
    var display := PanelContainer.new()
    display.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    # Do not let the reel consume all remaining vertical space.
    # Keeping this fixed-height leaves room for the summon button,
    # drop rates, and status text below it.
    display.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
    display.custom_minimum_size = Vector2(0, 180)
    display.add_theme_stylebox_override("panel", _panel_style(Color("#172E35"), Color("#536B61"), 1, 8))
    summon_layout.add_child(display)

    var display_stack := VBoxContainer.new()
    display_stack.alignment = BoxContainer.ALIGNMENT_CENTER
    display_stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    display_stack.size_flags_vertical = Control.SIZE_EXPAND_FILL
    display_stack.add_theme_constant_override("separation", 5)
    display.add_child(display_stack)

    var marker := _make_label("▼", 16, GOLD)
    marker.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    display_stack.add_child(marker)

    carousel_scroll = ScrollContainer.new()
    carousel_scroll.custom_minimum_size = Vector2(0, 76)
    carousel_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    carousel_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
    carousel_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    carousel_scroll.clip_contents = true
    display_stack.add_child(carousel_scroll)

    carousel_track = HBoxContainer.new()
    carousel_track.add_theme_constant_override("separation", 8)
    carousel_track.size_flags_vertical = Control.SIZE_EXPAND_FILL
    carousel_track.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
    carousel_scroll.add_child(carousel_track)

    summon_icon = _make_label("READY TO SUMMON", 22, JOHN_BLUE)
    summon_icon.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    summon_icon.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    display_stack.add_child(summon_icon)

    var action_row := HBoxContainer.new()
    action_row.add_theme_constant_override("separation", 12)
    summon_layout.add_child(action_row)

    roll_button = _make_button("SUMMON BLUEPRINT  •  %d BLUEPRINT GRIST" % WeaponManager.BLUEPRINT_ROLL_COST, STRIFE_GREEN)
    roll_button.custom_minimum_size = Vector2(0, 54)
    roll_button.add_theme_font_size_override("font_size", 17)
    roll_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    roll_button.pressed.connect(_on_roll_pressed)
    action_row.add_child(roll_button)

    var rates_panel := _make_panel(PANEL_LIGHT)
    rates_panel.custom_minimum_size.x = 280
    action_row.add_child(rates_panel)
    var rates := _make_label("DROP RATES\nCOMMON 50%  •  UNCOMMON 30%\nRARE 15%  •  EPIC 4%  •  LEGENDARY 1%", 10, TEXT_MUTED)
    rates.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    rates.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    rates_panel.add_child(rates)

    status_label = _make_label("Choose a character and discover a weapon blueprint.", 12, TEXT_MUTED)
    status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    summon_layout.add_child(status_label)

    # Right column: latest result and owned weapons.
    var right_column := VBoxContainer.new()
    right_column.custom_minimum_size.x = 350
    right_column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    right_column.size_flags_vertical = Control.SIZE_EXPAND_FILL
    right_column.size_flags_stretch_ratio = 1.0
    right_column.add_theme_constant_override("separation", 10)
    columns.add_child(right_column)

    var result_panel := _make_panel(PANEL)
    result_panel.size_flags_vertical = Control.SIZE_FILL
    result_panel.custom_minimum_size.y = 210
    right_column.add_child(result_panel)

    var result_layout := VBoxContainer.new()
    result_layout.add_theme_constant_override("separation", 8)
    result_panel.add_child(result_layout)
    result_layout.add_child(_make_label("LATEST DISCOVERY", 13, CYAN))
    result_rarity_label = _make_label("NO RESULT YET", 11, TEXT_MUTED)
    result_layout.add_child(result_rarity_label)
    result_name_label = _make_label("No blueprint yet", 21, TEXT_MAIN)
    result_name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    result_layout.add_child(result_name_label)
    result_description_label = _make_label("Your newest summon will appear here.", 12, TEXT_MUTED)
    result_description_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    result_layout.add_child(result_description_label)
    result_stats_label = _make_label("", 11, TEXT_MAIN)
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
    var inventory_title := _make_label("YOUR COLLECTION", 14, TEXT_MAIN)
    inventory_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    inventory_header.add_child(inventory_title)
    inventory_count_label = _make_label("0 OWNED", 11, TEXT_MUTED)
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
        _panel_style(PANEL, STRIFE_GREEN, 1, 8)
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
            tutorial_text.text = "Use Blueprint Grist to unlock weapon blueprints. Crafting Grist turns those blueprints into weapons. Your first blueprint is free."
            tutorial_button.text = "START"
        1:
            tutorial_title.text = "CHOOSE YOUR CHARACTER"
            tutorial_text.text = "Choose who receives the free blueprint. John fights up close. Rose attacks from range. You can collect weapons for both later."
            tutorial_character_option.visible = true
            tutorial_character_option.select(0 if selected_character == "John" else 1)
            tutorial_button.text = "CONTINUE"
        2:
            tutorial_title.text = "YOUR FIRST BLUEPRINT IS FREE"
            tutorial_text.text = "Your first summon unlocks a blueprint for free. It does not give you the weapon yet."
            tutorial_button.text = "FREE SUMMON"
        3:
            tutorial_title.text = "CRAFT YOUR WEAPON"
            tutorial_text.text = "Open the Weapon Forge and spend Crafting Grist to turn your new blueprint into a weapon."
            tutorial_button.text = "OPEN FORGE"
        4:
            tutorial_title.text = "EQUIP YOUR NEW WEAPON"
            tutorial_text.text = "Your crafted weapon is now in Weapon Storage. Equip it to use its stats and ability in battle."
            tutorial_button.text = "GOT IT"
        5:
            tutorial_title.text = "YOU'RE READY"
            tutorial_text.text = "You finished the first requisition. Defeat enemies to earn Build, Blueprint, and Crafting Grist. Use each currency for its own system."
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
            _open_crafting()
        4:
            tutorial_overlay.visible = false
            status_label.text = "Equip the crafted weapon in Weapon Storage to continue."
            waiting_for_equip = true
        5:
            _finish_gacha_tutorial()


func _finish_gacha_tutorial() -> void:
    tutorial_active = false
    WeaponManager.gacha_tutorial_completed = true
    WeaponManager.save_tutorial_progress()
    StageData.complete_gacha_tutorial()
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
    var primary := color == STRIFE_GREEN
    var normal_fill := STRIFE_GREEN.darkened(0.35) if primary else Color.TRANSPARENT
    button.add_theme_stylebox_override("normal", _panel_style(normal_fill, STRIFE_GREEN if primary else Color("#494638"), 1, 6))
    button.add_theme_stylebox_override("hover", _panel_style(STRIFE_GREEN.darkened(0.12) if primary else PANEL_LIGHT, GOLD, 1, 6))
    button.add_theme_stylebox_override("pressed", _panel_style(STRIFE_GREEN.darkened(0.28), GOLD, 1, 6))
    button.add_theme_stylebox_override("disabled", _panel_style(PANEL, Color("#494638"), 1, 6))
    return button


func _make_panel(_color: Color) -> PanelContainer:
    var panel := PanelContainer.new()
    panel.add_theme_stylebox_override("panel", _panel_style(PANEL, Color("#39382f"), 0, 8))
    return panel


func _panel_style(fill: Color, border: Color, border_width: int, radius: int) -> StyleBoxFlat:
    var style := StyleBoxFlat.new()
    style.bg_color = fill
    style.border_color = border
    style.set_border_width_all(border_width)
    style.set_corner_radius_all(radius)
    style.content_margin_left = 16
    style.content_margin_right = 16
    style.content_margin_top = 14
    style.content_margin_bottom = 14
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
    status_label.text = "Searching for a blueprint..."
    # Keep the latest-result panel still while the center reel spins.
    summon_icon.text = "SEARCHING FOR DROP..."
    summon_icon.add_theme_color_override("font_color", TEXT_MAIN)

    # The manager chooses and records the reward before the animation.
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

    # Five passes give the reel enough distance to build up speed.
    for round_index in range(5):
        for weapon_id in weapon_ids:
            var weapon: Dictionary = WeaponManager.weapon_data[weapon_id]
            var rarity := str(weapon.get("rarity", "Common"))
            var rarity_color: Color = RARITY_COLORS.get(rarity, TEXT_MUTED)

            var card := PanelContainer.new()
            card.custom_minimum_size = Vector2(carousel_card_width, 100)
            card.size_flags_vertical = Control.SIZE_EXPAND_FILL
            card.add_theme_stylebox_override(
                "panel",
                _panel_style(PANEL, rarity_color.darkened(0.25), 1, 6)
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

    # Give the ScrollContainer the full reel width. Without this, Godot can
    # size the HBoxContainer to the viewport, leaving nothing to scroll.
    var card_step: float = carousel_card_width + 10.0
    carousel_track.custom_minimum_size.x = float(card_index) * card_step
    carousel_track.size.x = carousel_track.custom_minimum_size.x

    return target_index



func _animate_weapon_carousel(target_index: int) -> void:
    # The center reel is the only element that moves during a summon.
    # The right-side panel remains a static record of the previous result
    # until the new blueprint has been revealed.
    if not is_instance_valid(carousel_scroll) or not is_instance_valid(carousel_track):
        return

    summon_icon.text = "ROLLING..."
    summon_icon.add_theme_color_override("font_color", GOLD)
    carousel_scroll.scroll_horizontal = 0

    # Wait for Godot to calculate the ScrollContainer and reel dimensions.
    await get_tree().process_frame
    await get_tree().process_frame

    if target_index < 0:
        # If the reward is not represented in the reel, keep the reel moving
        # through its contents and reveal the result in the normal result panel.
        var fallback_target := maxi(0, int(carousel_track.size.x - carousel_scroll.size.x))
        var fallback_tween := create_tween()
        fallback_tween.tween_property(carousel_scroll, "scroll_horizontal", fallback_target, 3.8).set_trans(Tween.TRANS_QUINT).set_ease(Tween.EASE_OUT)
        await fallback_tween.finished
        summon_icon.text = "BLUEPRINT FOUND"
        return

    var card_step: float = carousel_card_width + 10.0
    var winning_card_center: float = float(target_index) * card_step + carousel_card_width * 0.5
    var viewport_center: float = carousel_scroll.size.x * 0.5
    var max_scroll: int = maxi(0, int(carousel_track.size.x - carousel_scroll.size.x))
    var final_scroll: int = clampi(roundi(winning_card_center - viewport_center), 0, max_scroll)

    # The long ease-out makes the reel move quickly at first and slow down
    # with the winning blueprint stopping beneath the center pointer.
    var reel_tween := create_tween()
    reel_tween.tween_property(
        carousel_scroll,
        "scroll_horizontal",
        final_scroll,
        4.2
    ).set_trans(Tween.TRANS_QUINT).set_ease(Tween.EASE_OUT)
    await reel_tween.finished

    summon_icon.text = "BLUEPRINT FOUND"
    summon_icon.add_theme_color_override("font_color", STRIFE_GREEN)
    var reveal_tween := create_tween()
    reveal_tween.tween_property(summon_icon, "scale", Vector2(1.12, 1.12), 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
    reveal_tween.tween_property(summon_icon, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
    await reveal_tween.finished



func _show_result(result: Dictionary) -> void:
    var rarity := str(result.get("rarity", "Common"))
    var rarity_color: Color = RARITY_COLORS.get(rarity, TEXT_MAIN)
    var duplicate_text := "\nDUPLICATE BLUEPRINT" if bool(result.get("duplicate", false)) else "\nBLUEPRINT UNLOCKED"

    result_rarity_label.text = rarity.to_upper()
    result_rarity_label.add_theme_color_override("font_color", rarity_color.lightened(0.48))
    result_name_label.text = str(result.get("name", "Unknown Weapon"))
    result_name_label.scale = Vector2.ONE
    result_name_label.modulate = Color.WHITE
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

    status_label.text = "Blueprint unlocked. Craft it using Crafting Grist." if not bool(result.get("crafted", false)) else "Tutorial weapon blueprint unlocked and crafted."
    summon_icon.add_theme_color_override("font_color", rarity_color)

    var reveal := create_tween()
    summon_icon.scale = Vector2.ONE
    reveal.tween_property(summon_icon, "modulate", Color("#ffffff"), 0.22)


func _open_crafting() -> void:
    # Show the Forge as its own screen. Hide the Gacha interface underneath
    # so the two translucent backgrounds and panels do not blend together.
    if is_instance_valid(ui_root):
        ui_root.visible = false

    var crafting_screen := WEAPON_CRAFTING_SCRIPT.new() as Control
    if crafting_screen == null:
        if is_instance_valid(ui_root):
            ui_root.visible = true
        push_error("GachaMenu: Could not create WeaponCraftingMenu.")
        return

    crafting_screen.tree_exiting.connect(_on_crafting_closed)
    if crafting_screen.has_signal("weapon_crafted"):
        crafting_screen.weapon_crafted.connect(_on_tutorial_weapon_crafted)
    ui_root.add_child(crafting_screen)


func _on_crafting_closed() -> void:
    # Return to the Gacha screen when the Forge is closed.
    if is_instance_valid(ui_root):
        ui_root.visible = true
    _refresh()


func _on_tutorial_weapon_crafted(_weapon_id: String) -> void:
    if not tutorial_active or tutorial_step != 3:
        return
    tutorial_step = 4
    _update_tutorial()
    if is_instance_valid(tutorial_overlay):
        tutorial_overlay.visible = true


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
    grist_label.text = "BUILD: %d  |  BLUEPRINT: %d  |  CRAFT: %d" % [WeaponManager.build_grist, WeaponManager.blueprint_grist, WeaponManager.crafting_grist]
    if WeaponManager.gacha_free_roll_available:
        roll_button.text = "FIRST SUMMON  •  FREE"
    else:
        roll_button.text = "ROLL BLUEPRINT  •  %d BLUEPRINT GRIST" % WeaponManager.BLUEPRINT_ROLL_COST
    roll_button.disabled = is_rolling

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
        card.add_theme_stylebox_override("panel", _panel_style(PANEL_LIGHT, rarity_color.darkened(0.25), 1, 6))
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
        if tutorial_active and tutorial_step == 4:
            tutorial_step = 5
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
