
extends Control

signal battle_finished(enemy: Node, result: String)

@export_range(1, 3, 1) var party_size: int = 1

var player: Node
var enemy: Node
var enemy_type: String = ""

var party: Array[Dictionary] = []
var active_party_member: int = 0
var player_turn: bool = true
var battle_over: bool = false
var enemy_turn_running: bool = false

var title_label: Label
var message_label: Label
var status_labels: Array[Label] = []
var command_buttons: Array[Button] = []

var target_panel: PanelContainer
var skill_panel: PanelContainer
var item_panel: PanelContainer
var escape_button: Button

const COMMANDS: Array[String] = [
	"Attack",
	"Skills",
	"Items",
	"Defend"
]

const PARTY_COLORS: Array[Color] = [
	Color(0.18, 0.68, 0.96),
	Color(0.95, 0.70, 0.25),
	Color(0.42, 0.88, 0.55)
]


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	create_interface()
	queue_redraw()


func setup(player_ref: Node, enemy_ref: Node) -> void:
	player = player_ref
	enemy = enemy_ref

	if not is_instance_valid(player) or not is_instance_valid(enemy):
		return

	enemy_type = str(enemy.enemy_name)
	party.clear()

	var count: int = clampi(party_size, 1, 3)

	for i in range(count):
		if i == 0:
			party.append({
				"name": "Hero",
				"max_hp": int(player.max_health),
				"hp": int(player.health),
				"max_mp": 20,
				"mp": 20,
				"attack": int(player.attack),
				"defense": int(player.defense),
				"defending": false
			})
		elif i == 1:
			party.append({
				"name": "Ranger",
				"max_hp": 80,
				"hp": 80,
				"max_mp": 24,
				"mp": 24,
				"attack": 13,
				"defense": 4,
				"defending": false
			})
		else:
			party.append({
				"name": "Mage",
				"max_hp": 65,
				"hp": 65,
				"max_mp": 35,
				"mp": 35,
				"attack": 10,
				"defense": 3,
				"defending": false
			})

	active_party_member = 0
	player_turn = true
	battle_over = false
	enemy_turn_running = false

	title_label.text = "%s Encounter" % enemy_type
	message_label.text = "%s appeared!" % enemy_type

	refresh_interface()
	queue_redraw()


func create_interface() -> void:
	var background := ColorRect.new()
	background.color = Color(0.035, 0.045, 0.075)
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(background)
	move_child(background, 0)

	title_label = Label.new()
	title_label.position = Vector2(24, 15)
	title_label.add_theme_font_size_override("font_size", 26)
	title_label.add_theme_color_override(
		"font_color",
		Color(1.0, 0.85, 0.45)
	)
	add_child(title_label)

	message_label = Label.new()
	message_label.position = Vector2(24, 52)
	message_label.size = Vector2(650, 45)
	message_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	message_label.add_theme_font_size_override("font_size", 17)
	add_child(message_label)

	var action_panel := make_panel(
		Vector2(20, -205),
		Vector2(205, 185)
	)
	action_panel.anchor_top = 1.0
	action_panel.anchor_bottom = 1.0
	add_child(action_panel)

	var action_layout := VBoxContainer.new()
	action_layout.add_theme_constant_override("separation", 4)
	action_panel.add_child(action_layout)

	var command_title := Label.new()
	command_title.text = "COMMAND"
	command_title.add_theme_color_override(
		"font_color",
		Color(1.0, 0.82, 0.36)
	)
	action_layout.add_child(command_title)

	for command in COMMANDS:
		var button := Button.new()
		button.text = command
		button.custom_minimum_size = Vector2(170, 30)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.pressed.connect(_on_command_pressed.bind(command))
		action_layout.add_child(button)
		command_buttons.append(button)

	target_panel = make_panel(
		Vector2(235, -170),
		Vector2(210, 145)
	)
	target_panel.anchor_top = 1.0
	target_panel.anchor_bottom = 1.0
	add_child(target_panel)

	var target_layout := VBoxContainer.new()
	target_panel.add_child(target_layout)

	var target_title := Label.new()
	target_title.text = "CHOOSE TARGET"
	target_title.add_theme_color_override(
		"font_color",
		Color(1.0, 0.82, 0.36)
	)
	target_layout.add_child(target_title)

	var target_button := Button.new()
	target_button.text = "Attack Enemy"
	target_button.pressed.connect(_on_target_selected)
	target_layout.add_child(target_button)

	var target_back := Button.new()
	target_back.text = "Back"
	target_back.pressed.connect(_hide_submenus)
	target_layout.add_child(target_back)

	target_panel.visible = false

	skill_panel = make_panel(
		Vector2(235, -205),
		Vector2(220, 180)
	)
	skill_panel.anchor_top = 1.0
	skill_panel.anchor_bottom = 1.0
	add_child(skill_panel)

	var skill_layout := VBoxContainer.new()
	skill_panel.add_child(skill_layout)

	var skill_title := Label.new()
	skill_title.text = "SKILLS"
	skill_title.add_theme_color_override(
		"font_color",
		Color(1.0, 0.82, 0.36)
	)
	skill_layout.add_child(skill_title)

	var power_button := Button.new()
	power_button.text = "Power Strike (6 MP)"
	power_button.pressed.connect(
		_on_skill_selected.bind("Power Strike")
	)
	skill_layout.add_child(power_button)

	var heal_button := Button.new()
	heal_button.text = "Heal (8 MP)"
	heal_button.pressed.connect(
		_on_skill_selected.bind("Heal")
	)
	skill_layout.add_child(heal_button)

	var skill_back := Button.new()
	skill_back.text = "Back"
	skill_back.pressed.connect(_hide_submenus)
	skill_layout.add_child(skill_back)

	skill_panel.visible = false

	item_panel = make_panel(
		Vector2(235, -170),
		Vector2(210, 145)
	)
	item_panel.anchor_top = 1.0
	item_panel.anchor_bottom = 1.0
	add_child(item_panel)

	var item_layout := VBoxContainer.new()
	item_panel.add_child(item_layout)

	var item_title := Label.new()
	item_title.text = "ITEMS"
	item_title.add_theme_color_override(
		"font_color",
		Color(1.0, 0.82, 0.36)
	)
	item_layout.add_child(item_title)

	var potion_button := Button.new()
	potion_button.text = "Potion (+30 HP)"
	potion_button.pressed.connect(_on_potion_pressed)
	item_layout.add_child(potion_button)

	var item_back := Button.new()
	item_back.text = "Back"
	item_back.pressed.connect(_hide_submenus)
	item_layout.add_child(item_back)

	item_panel.visible = false

	var status_container := HBoxContainer.new()
	status_container.anchor_left = 1.0
	status_container.anchor_right = 1.0
	status_container.anchor_top = 1.0
	status_container.anchor_bottom = 1.0
	status_container.offset_left = -390
	status_container.offset_right = -15
	status_container.offset_top = -170
	status_container.offset_bottom = -15
	status_container.add_theme_constant_override("separation", 6)
	add_child(status_container)

	for i in range(3):
		var status_panel := make_panel(
			Vector2.ZERO,
			Vector2(120, 145)
		)
		status_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		status_container.add_child(status_panel)

		var status_label := Label.new()
		status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		status_label.add_theme_font_size_override("font_size", 14)
		status_panel.add_child(status_label)
		status_labels.append(status_label)

	escape_button = Button.new()
	escape_button.text = "Escape"
	escape_button.anchor_left = 1.0
	escape_button.anchor_right = 1.0
	escape_button.offset_left = -115
	escape_button.offset_right = -15
	escape_button.offset_top = 15
	escape_button.offset_bottom = 52
	escape_button.pressed.connect(_on_escape_pressed)
	add_child(escape_button)


func make_panel(
	panel_position: Vector2,
	panel_size: Vector2
) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.position = panel_position
	panel.size = panel_size

	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.055, 0.075, 0.12, 0.98)
	style.border_color = Color(0.45, 0.58, 0.72)
	style.set_border_width_all(2)
	style.set_corner_radius_all(5)

	panel.add_theme_stylebox_override("panel", style)
	return panel


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED and is_node_ready():
		queue_redraw()


func _draw() -> void:
	var view_size: Vector2 = size

	if view_size.x <= 0.0 or view_size.y <= 0.0:
		return

	var ground_rect := Rect2(
		18,
		105,
		view_size.x - 36,
		maxf(180.0, view_size.y - 325.0)
	)

	draw_rect(ground_rect, get_terrain_color())
	draw_rect(
		ground_rect,
		get_terrain_color().lightened(0.12),
		false,
		3.0
	)

	for i in range(15):
		var line_x: float = (
			ground_rect.position.x
			+ float(i) * ground_rect.size.x / 14.0
		)

		draw_line(
			Vector2(line_x, ground_rect.position.y),
			Vector2(line_x, ground_rect.end.y),
			Color(1.0, 1.0, 1.0, 0.04),
			1.0
		)

	for i in range(party.size()):
		var character_position := Vector2(
			view_size.x * 0.20 + float(i) * 55.0,
			ground_rect.position.y + ground_rect.size.y * 0.63
		)

		draw_party_character(
			character_position,
			PARTY_COLORS[i],
			i == active_party_member
		)

	if is_instance_valid(enemy):
		var enemy_position := Vector2(
			view_size.x * 0.76,
			ground_rect.position.y + ground_rect.size.y * 0.55
		)

		draw_enemy_character(enemy_position)

		draw_string(
			ThemeDB.fallback_font,
			enemy_position + Vector2(-75, -55),
			enemy_type,
			HORIZONTAL_ALIGNMENT_CENTER,
			150,
			15,
			Color.WHITE
		)

		var hp_bar := Rect2(
			enemy_position.x - 50,
			enemy_position.y - 40,
			100,
			8
		)

		draw_rect(hp_bar, Color(0.15, 0.15, 0.18))

		var hp_ratio: float = 0.0
		if int(enemy.max_health) > 0:
			hp_ratio = clampf(
				float(enemy.health) / float(enemy.max_health),
				0.0,
				1.0
			)

		draw_rect(
			Rect2(
				hp_bar.position,
				Vector2(hp_bar.size.x * hp_ratio, hp_bar.size.y)
			),
			Color(0.85, 0.23, 0.24)
		)


func draw_party_character(
	center: Vector2,
	color: Color,
	active: bool
) -> void:
	draw_filled_ellipse(
		center + Vector2(0, 28),
		Vector2(23, 8),
		Color(0, 0, 0, 0.25)
	)

	if active:
		draw_arc(
			center + Vector2(0, 8),
			31,
			0.0,
			TAU,
			36,
			Color(1.0, 0.82, 0.30),
			3.0
		)

	draw_rect(
		Rect2(center + Vector2(-13, -7), Vector2(26, 30)),
		color.darkened(0.2)
	)
	draw_circle(
		center + Vector2(0, -19),
		13,
		Color(0.91, 0.72, 0.53)
	)
	draw_rect(
		Rect2(center + Vector2(-15, -34), Vector2(30, 8)),
		color.darkened(0.35)
	)
	draw_rect(
		Rect2(center + Vector2(-18, 4), Vector2(11, 22)),
		Color(0.18, 0.18, 0.22)
	)
	draw_rect(
		Rect2(center + Vector2(7, 4), Vector2(11, 22)),
		Color(0.18, 0.18, 0.22)
	)
	draw_line(
		center + Vector2(12, -2),
		center + Vector2(29, -20),
		Color(0.82, 0.86, 0.91),
		4.0
	)


func draw_enemy_character(center: Vector2) -> void:
	var radius: float = 27.0
	var color: Color = Color(0.75, 0.24, 0.22)

	if enemy_type == "Ancient Guardian":
		radius = 37.0
		color = Color(0.62, 0.22, 0.78)
	elif (
		enemy_type.contains("Forest")
		or enemy_type == "Wild Creature"
	):
		color = Color(0.32, 0.62, 0.28)
	elif enemy_type == "Cave Beast":
		color = Color(0.35, 0.43, 0.53)
	elif (
		enemy_type.contains("Ruins")
		or enemy_type.contains("Stone")
	):
		color = Color(0.55, 0.55, 0.58)

	draw_filled_ellipse(
		center + Vector2(0, 35),
		Vector2(radius + 12, 10),
		Color(0, 0, 0, 0.25)
	)
	draw_circle(center, radius, color.darkened(0.15))
	draw_circle(center + Vector2(-8, -5), radius * 0.62, color)
	draw_circle(center + Vector2(-14, -7), 4, Color.YELLOW)
	draw_circle(center + Vector2(3, -7), 4, Color.YELLOW)

	draw_line(
		center + Vector2(-radius * 0.5, radius * 0.45),
		center + Vector2(-radius, radius * 0.8),
		color.darkened(0.3),
		7.0
	)
	draw_line(
		center + Vector2(radius * 0.5, radius * 0.45),
		center + Vector2(radius, radius * 0.8),
		color.darkened(0.3),
		7.0
	)


func draw_filled_ellipse(
	center: Vector2,
	radii: Vector2,
	color: Color
) -> void:
	var points := PackedVector2Array()

	for i in range(25):
		var angle: float = TAU * float(i) / 24.0
		points.append(
			center + Vector2(
				cos(angle) * radii.x,
				sin(angle) * radii.y
			)
		)

	draw_colored_polygon(points, color)


func get_terrain_color() -> Color:
	match enemy_type:
		"Forest Creature", "Forest Stalker", "Wild Creature":
			return Color(0.13, 0.25, 0.15)
		"Ruins Guard", "Stone Warrior":
			return Color(0.30, 0.29, 0.30)
		"Cave Beast":
			return Color(0.12, 0.15, 0.21)
		"Ancient Guardian":
			return Color(0.20, 0.13, 0.29)
		_:
			return Color(0.22, 0.28, 0.20)


func _on_command_pressed(command: String) -> void:
	if battle_over or not player_turn:
		return

	_hide_submenus()

	match command:
		"Attack":
			target_panel.visible = true
			message_label.text = "Choose an enemy to attack."

		"Skills":
			skill_panel.visible = true
			message_label.text = "Choose a skill."

		"Items":
			item_panel.visible = true
			message_label.text = "Choose an item."

		"Defend":
			party[active_party_member]["defending"] = true
			finish_party_action(
				"%s takes a defensive stance."
				% str(party[active_party_member]["name"])
			)


func _on_target_selected() -> void:
	if battle_over or not is_instance_valid(enemy):
		return

	var member: Dictionary = party[active_party_member]
	var damage: int = maxi(
		1,
		int(member["attack"]) - int(enemy.defense)
	)

	enemy.health = maxi(0, int(enemy.health) - damage)
	_hide_submenus()

	if int(enemy.health) <= 0:
		enemy.health = 0
		win_battle(
			"%s dealt %d damage. Victory!"
			% [str(member["name"]), damage]
		)
		return

	finish_party_action(
		"%s dealt %d damage."
		% [str(member["name"]), damage]
	)


func _on_skill_selected(skill_name: String) -> void:
	if battle_over or not player_turn:
		return

	var member: Dictionary = party[active_party_member]

	if skill_name == "Power Strike":
		if int(member["mp"]) < 6:
			message_label.text = "Not enough MP."
			return

		member["mp"] = int(member["mp"]) - 6

		var damage: int = maxi(
			1,
			int(member["attack"]) * 2 - int(enemy.defense)
		)

		enemy.health = maxi(0, int(enemy.health) - damage)
		_hide_submenus()

		if int(enemy.health) <= 0:
			enemy.health = 0
			win_battle(
				"%s used Power Strike for %d damage!"
				% [str(member["name"]), damage]
			)
		else:
			finish_party_action(
				"%s used Power Strike for %d damage."
				% [str(member["name"]), damage]
			)

	elif skill_name == "Heal":
		if int(member["mp"]) < 8:
			message_label.text = "Not enough MP."
			return

		member["mp"] = int(member["mp"]) - 8

		var heal_amount: int = mini(
			30,
			int(member["max_hp"]) - int(member["hp"])
		)

		member["hp"] = int(member["hp"]) + heal_amount
		_sync_player_health()
		_hide_submenus()

		finish_party_action(
			"%s restored %d HP."
			% [str(member["name"]), heal_amount]
		)


func _on_potion_pressed() -> void:
	if battle_over or not player_turn:
		return

	var member: Dictionary = party[active_party_member]
	var heal_amount: int = mini(
		30,
		int(member["max_hp"]) - int(member["hp"])
	)

	if heal_amount <= 0:
		message_label.text = "HP is already full."
		return

	member["hp"] = int(member["hp"]) + heal_amount
	_sync_player_health()
	_hide_submenus()

	finish_party_action(
		"%s used a Potion and restored %d HP."
		% [str(member["name"]), heal_amount]
	)


func finish_party_action(message: String) -> void:
	message_label.text = message
	_sync_player_health()
	refresh_interface()
	queue_redraw()

	active_party_member += 1

	while (
		active_party_member < party.size()
		and int(party[active_party_member]["hp"]) <= 0
	):
		active_party_member += 1

	if active_party_member >= party.size():
		await get_tree().create_timer(0.5).timeout
		enemy_turn()
	else:
		message_label.text = "%s Next: %s." % [
			message,
			str(party[active_party_member]["name"])
		]
		refresh_interface()
		queue_redraw()


func enemy_turn() -> void:
	if battle_over or enemy_turn_running:
		return

	if not is_instance_valid(enemy):
		return

	enemy_turn_running = true
	player_turn = false
	refresh_interface()

	for i in range(party.size()):
		if battle_over:
			enemy_turn_running = false
			return

		var member: Dictionary = party[i]

		if int(member["hp"]) <= 0:
			continue

		var damage: int = maxi(
			1,
			int(enemy.attack) - int(member["defense"])
		)

		if bool(member["defending"]):
			damage = maxi(1, int(ceil(float(damage) / 2.0)))

		member["hp"] = maxi(0, int(member["hp"]) - damage)
		party[i] = member

		message_label.text = "%s attacks %s for %d damage." % [
			enemy_type,
			str(member["name"]),
			damage
		]

		_sync_player_health()
		refresh_interface()
		queue_redraw()

		await get_tree().create_timer(0.5).timeout

	var anyone_alive: bool = false

	for member in party:
		if int(member["hp"]) > 0:
			anyone_alive = true
			break

	if not anyone_alive:
		enemy_turn_running = false
		battle_over = true
		player.health = 0
		title_label.text = "DEFEAT"
		message_label.text = "Your party has been defeated."
		escape_button.text = "Return to Overworld"
		escape_button.pressed.disconnect(_on_escape_pressed)
		escape_button.pressed.connect(_on_return_after_defeat)
		refresh_interface()
		queue_redraw()
		return

	for i in range(party.size()):
		party[i]["defending"] = false

	active_party_member = 0

	while (
		active_party_member < party.size()
		and int(party[active_party_member]["hp"]) <= 0
	):
		active_party_member += 1

	player_turn = true
	enemy_turn_running = false

	message_label.text = "Your turn. Choose an action."
	refresh_interface()
	queue_redraw()


func win_battle(message: String) -> void:
	battle_over = true
	player_turn = false
	title_label.text = "VICTORY"
	message_label.text = message
	escape_button.text = "Return to Overworld"
	escape_button.pressed.disconnect(_on_escape_pressed)
	escape_button.pressed.connect(_on_return_after_victory)
	refresh_interface()
	queue_redraw()


func _hide_submenus() -> void:
	target_panel.visible = false
	skill_panel.visible = false
	item_panel.visible = false


func _sync_player_health() -> void:
	if is_instance_valid(player) and not party.is_empty():
		player.health = int(party[0]["hp"])


func refresh_interface() -> void:
	if not is_instance_valid(player) or not is_instance_valid(enemy):
		return

	for i in range(status_labels.size()):
		if i < party.size():
			var member: Dictionary = party[i]
			var active_marker: String = ""

			if i == active_party_member and player_turn and not battle_over:
				active_marker = "> "

			status_labels[i].text = "%s%s\nHP: %d/%d\nMP: %d/%d" % [
				active_marker,
				str(member["name"]),
				int(member["hp"]),
				int(member["max_hp"]),
				int(member["mp"]),
				int(member["max_mp"])
			]

			status_labels[i].visible = true
		else:
			status_labels[i].visible = false

	for button in command_buttons:
		button.disabled = battle_over or not player_turn

	queue_redraw()


func _on_escape_pressed() -> void:
	if not battle_over:
		battle_finished.emit(enemy, "escaped")


func _on_return_after_victory() -> void:
	battle_finished.emit(enemy, "victory")


func _on_return_after_defeat() -> void:
	battle_finished.emit(enemy, "defeat")
