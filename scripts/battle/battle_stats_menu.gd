extends Control

signal stats_changed

var selected_character: String = "John"
var battle_stats: Dictionary = {}

var stats_title_label: Label
var stats_details_label: Label
var stats_points_label: Label


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_menu()
	visible = false


func _build_menu() -> void:
	var overlay := ColorRect.new()
	overlay.name = "Overlay"
	overlay.color = Color(0.04, 0.03, 0.07, 0.88)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(overlay)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.offset_left = 16
	center.offset_right = -16
	center.offset_top = 16
	center.offset_bottom = -16
	overlay.add_child(center)

	var panel := PanelContainer.new()
	panel.name = "StatsPanel"
	panel.custom_minimum_size = Vector2(480, 0)
	panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	panel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	center.add_child(panel)

	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 12)
	panel.add_child(content)

	stats_title_label = Label.new()
	stats_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stats_title_label.add_theme_font_size_override("font_size", 28)
	content.add_child(stats_title_label)

	stats_details_label = Label.new()
	stats_details_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stats_details_label.add_theme_font_size_override("font_size", 18)
	content.add_child(stats_details_label)

	stats_points_label = Label.new()
	stats_points_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stats_points_label.add_theme_font_size_override("font_size", 20)
	content.add_child(stats_points_label)

	var upgrade_title := Label.new()
	upgrade_title.text = "UPGRADE CHARACTER"
	upgrade_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	upgrade_title.add_theme_font_size_override("font_size", 21)
	content.add_child(upgrade_title)

	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(0, 200)
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_child(scroll)

	var upgrade_list := VBoxContainer.new()
	upgrade_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	upgrade_list.add_theme_constant_override("separation", 8)
	scroll.add_child(upgrade_list)

	var upgrade_stats := [
		["hp", "HP (+10)"],
		["damage", "DAMAGE (+3)"],
		["dodge", "DODGE (+2%)"],
		["critical", "CRITICAL (+2%)"],
		["movement", "MOVEMENT (+1)"],
		["defense", "DEFENSE (+2)"]
	]

	for stat_info in upgrade_stats:
		var row := HBoxContainer.new()
		row.custom_minimum_size = Vector2(0, 42)
		upgrade_list.add_child(row)

		var stat_label := Label.new()
		stat_label.text = str(stat_info[1])
		stat_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		stat_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		row.add_child(stat_label)

		var upgrade_button := Button.new()
		upgrade_button.text = "UPGRADE"
		upgrade_button.custom_minimum_size = Vector2(130, 40)
		upgrade_button.pressed.connect(
			_upgrade_stat.bind(str(stat_info[0]))
		)
		row.add_child(upgrade_button)

	var close_button := Button.new()
	close_button.text = "CLOSE"
	close_button.custom_minimum_size = Vector2(180, 44)
	close_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	close_button.pressed.connect(close_menu)
	content.add_child(close_button)


func configure(character_name: String, current_stats: Dictionary) -> void:
	selected_character = character_name
	battle_stats = current_stats.duplicate(true)
	_refresh_menu()


func update_battle_stats(current_stats: Dictionary) -> void:
	battle_stats = current_stats.duplicate(true)
	_refresh_menu()


func open_menu() -> void:
	_refresh_menu()
	visible = true


func close_menu() -> void:
	visible = false


func is_open() -> bool:
	return visible


func _refresh_menu() -> void:
	if not is_instance_valid(stats_title_label):
		return

	var data: Dictionary = CharacterProgression.get_character_data(
		selected_character
	)

	stats_title_label.text = "%s - LEVEL %d" % [
		selected_character.to_upper(),
		int(data.get("level", 1))
	]

	stats_details_label.text = (
		"HP: %d / %d\n"
		+ "Damage: %d\n"
		+ "Dodge: %.0f%%\n"
		+ "Critical: %.0f%%\n"
		+ "Movement: %d\n"
		+ "Defense: %d\n"
		+ "XP: %d / %d"
	) % [
		int(battle_stats.get("health", 0)),
		int(battle_stats.get("max_hp", 0)),
		int(battle_stats.get("attack", 0)),
		float(battle_stats.get("dodge", 0.0)),
		float(battle_stats.get("critical", 0.0)),
		int(battle_stats.get("movement", 0)),
		int(battle_stats.get("defense", 0)),
		int(data.get("xp", 0)),
		int(data.get("xp_next", 100))
	]

	stats_points_label.text = "AVAILABLE UPGRADE POINTS: %d" % int(
		data.get("points", 0)
	)


func _upgrade_stat(stat_name: String) -> void:
	if CharacterProgression.spend_point(selected_character, stat_name):
		stats_changed.emit()
		_refresh_menu()
	else:
		stats_points_label.text = "NO POINTS AVAILABLE OR STAT LIMIT REACHED"
