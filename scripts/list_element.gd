extends PanelContainer

signal inventory_item_clicked

var item_id: String
var item_name: String
var item_sprite: String
var build_cost: int = 0

func _ready() -> void:
    custom_minimum_size = Vector2(126, 166)
    mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
    add_theme_stylebox_override("panel", _card_style(Color("#292e40"), Color("#596078")))

    var image_path := item_sprite
    if not image_path.begins_with("res://"):
        image_path = "res://" + image_path
    var image := Image.load_from_file(ProjectSettings.globalize_path(image_path))
    var texture_rect := $MarginContainer/VBoxContainer/TextureRect as TextureRect
    if image != null and not image.is_empty():
        texture_rect.texture = ImageTexture.create_from_image(image)
    texture_rect.custom_minimum_size = Vector2(100, 88)

    var name_label := $MarginContainer/VBoxContainer/Label as Label
    name_label.text = item_name.to_upper()
    name_label.add_theme_color_override("font_color", Color("#f2f0e8"))
    name_label.add_theme_font_size_override("font_size", 13)

    var cost_label := $MarginContainer/VBoxContainer/CostLabel as RichTextLabel
    cost_label.bbcode_enabled = true
    cost_label.fit_content = true
    cost_label.scroll_active = false
    if build_cost <= 0:
        cost_label.text = "[center][color=#ffd166]FREE[/color][/center]"
    else:
        cost_label.text = "[center][color=#56d6d0]%d GRIST[/color][/center]" % build_cost

func _gui_input(event: InputEvent) -> void:
    if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
        inventory_item_clicked.emit(item_id)

func _notification(what: int) -> void:
    if what == NOTIFICATION_MOUSE_ENTER:
        add_theme_stylebox_override("panel", _card_style(Color("#353c52"), Color("#56d6d0")))
    elif what == NOTIFICATION_MOUSE_EXIT:
        add_theme_stylebox_override("panel", _card_style(Color("#292e40"), Color("#596078")))

func _card_style(fill: Color, border: Color) -> StyleBoxFlat:
    var style := StyleBoxFlat.new()
    style.bg_color = fill
    style.border_color = border
    style.set_border_width_all(2)
    style.set_corner_radius_all(7)
    style.content_margin_left = 7
    style.content_margin_right = 7
    style.content_margin_top = 7
    style.content_margin_bottom = 7
    return style
