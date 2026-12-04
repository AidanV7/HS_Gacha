class_name GristHud
extends VBoxContainer
## Small inventory panel: icon + quantity for each Grist type.

var labels: Dictionary = {}
var icons: Dictionary = {}


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override("separation", 2)
	for t in Grist.ORDER:
		var row := HBoxContainer.new()
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var icon := TextureRect.new()
		icon.texture = Grist.get_icon(t)
		icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		icon.custom_minimum_size = Vector2(20, 20)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(icon)
		var label := Label.new()
		label.add_theme_font_size_override("font_size", 14)
		label.add_theme_color_override("font_color", Grist.TYPES[t]["color"])
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(label)
		add_child(row)
		labels[t] = label
		icons[t] = icon
	refresh()
	GristInventory.grist_changed.connect(_on_grist_changed)


func _on_grist_changed(type: String) -> void:
	refresh(type)


func refresh(flash_type: String = "") -> void:
	for t in Grist.ORDER:
		labels[t].text = "%s: %d" % [Grist.TYPES[t]["name"], GristInventory.get_count(t)]
	if flash_type != "" and icons.has(flash_type):
		var icon: TextureRect = icons[flash_type]
		icon.pivot_offset = icon.size * 0.5
		var tw := create_tween()
		tw.tween_property(icon, "scale", Vector2(1.5, 1.5), 0.08)
		tw.tween_property(icon, "scale", Vector2.ONE, 0.12)
