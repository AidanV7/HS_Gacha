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

	var texture_rect := $MarginContainer/VBoxContainer/TextureRect as TextureRect
	texture_rect.custom_minimum_size = Vector2(100, 88)
	texture_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	texture_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED

	_load_item_texture(texture_rect)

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


func _load_item_texture(texture_rect: TextureRect) -> void:
	if item_sprite.is_empty():
		push_warning("No texture path set for inventory item: " + item_name)
		return

	var texture_path := item_sprite.strip_edges()

	if not texture_path.begins_with("res://"):
		texture_path = "res://" + texture_path.trim_prefix("/")

	# Use ResourceLoader so the texture is loaded from the exported PCK.
	var loaded_texture := ResourceLoader.load(texture_path) as Texture2D

	if loaded_texture == null:
		push_warning("Could not load inventory item texture: " + texture_path)
		return

	texture_rect.texture = loaded_texture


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
