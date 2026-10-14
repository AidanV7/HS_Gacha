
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
var battle_log: Array[String] = []

var title_label: Label
var message_label: Label
var turn_label: Label
var enemy_name_label: Label
var enemy_hp_label: Label
var log_label: Label
var command_buttons: Array[Button] = []
var status_labels: Array[Label] = []
var status_panels: Array[PanelContainer] = []

var target_panel: PanelContainer
var skill_panel: PanelContainer
var item_panel: PanelContainer
var escape_button: Button

var battlefield: Control
var player_visuals: Array[Control] = []
var enemy_visual: Control

const TEAL := Color(0.24, 0.91, 0.85)
const GOLD := Color(1.0, 0.79, 0.34)
const PURPLE := Color(0.60, 0.32, 0.91)
const DARK := Color(0.035, 0.025, 0.075)
const PARTY_COLORS: Array[Color] = [
	Color(0.18, 0.82, 0.80),
	Color(0.92, 0.60, 0.27),
	Color(0.72, 0.48, 0.94)
]


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	create_interface()


func setup(player_ref: Node, enemy_ref: Node) -> void:
	player = player_ref
	enemy = enemy_ref

	if not is_instance_valid(player) or not is_instance_valid(enemy):
		return

	enemy_type = str(enemy.enemy_name)
	party.clear()

	var count := clampi(party_size, 1, 3)

	for i in range(count):
		if i == 0:
			party.append({
				"name": "HEIR",
				"class": "PROTAGONIST",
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
				"name": "SEER",
				"class": "SUPPORT",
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
				"name": "KNIGHT",
				"class": "STRIKER",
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
	battle_log.clear()

	title_label.text = "STRIFE // " + enemy_type.to_upper()
	message_label.text = enemy_type + " appeared!"
	enemy_name_label.text = enemy_type.to_upper()

	build_battlefield()
	add_log(party[0]["name"] + " entered the encounter.")
	refresh_interface()


func create_interface() -> void:
	var background := ColorRect.new()
	background.color = DARK
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(background)

	# Header
	var header := make_panel(
		Vector2(20, 16),
		Vector2(620, 82),
		Color(0.045, 0.035, 0.10),
		TEAL
	)
	add_child(header)

	var header_layout := VBoxContainer.new()
	header_layout.add_theme_constant_override("separation", 0)
	header.add_child(header_layout)

	title_label = make_label("STRIFE // ENCOUNTER", 25, GOLD)
	header_layout.add_child(title_label)

	message_label = make_label("Waiting for encounter...", 16, Color.WHITE)
	header_layout.add_child(message_label)

	turn_label = make_label("YOUR TURN", 17, TEAL)
	turn_label.anchor_left = 1.0
	turn_label.anchor_right = 1.0
	turn_label.offset_left = -250
	turn_label.offset_right = -135
	turn_label.offset_top = 27
	turn_label.offset_bottom = 55
	turn_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	add_child(turn_label)

	escape_button = Button.new()
	escape_button.text = "ESCAPE"
	escape_button.anchor_left = 1.0
	escape_button.anchor_right = 1.0
	escape_button.offset_left = -120
	escape_button.offset_right = -20
	escape_button.offset_top = 20
	escape_button.offset_bottom = 58
	escape_button.pressed.connect(_on_escape_pressed)
	add_child(escape_button)

	# Battlefield background and visual placeholders
	battlefield = Control.new()
	battlefield.anchor_left = 0.0
	battlefield.anchor_right = 1.0
	battlefield.anchor_top = 0.0
	battlefield.anchor_bottom = 1.0
	battlefield.offset_left = 20
	battlefield.offset_right = -20
	battlefield.offset_top = 115
	battlefield.offset_bottom = -245
	battlefield.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(battlefield)

	# Command panel
	var command_panel := make_panel(
		Vector2(20, -225),
		Vector2(205, 205),
		Color(0.055, 0.045, 0.12),
		TEAL
	)
	command_panel.anchor_top = 1.0
	command_panel.anchor_bottom = 1.0
	add_child(command_panel)

	var command_layout := VBoxContainer.new()
	command_layout.add_theme_constant_override("separation", 4)
	command_panel.add_child(command_layout)

	command_layout.add_child(make_label("COMMAND", 18, GOLD))

	for command in ["Attack", "Skills", "Items", "Defend"]:
		var button := Button.new()
		button.text = command
		button.custom_minimum_size = Vector2(170, 32)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.pressed.connect(_on_command_pressed.bind(command))
		command_layout.add_child(button)
		command_buttons.append(button)

	# Party panels
	var party_row := HBoxContainer.new()
	party_row.anchor_left = 1.0
	party_row.anchor_right = 1.0
	party_row.anchor_top = 1.0
	party_row.anchor_bottom = 1.0
	party_row.offset_left = -435
	party_row.offset_right = -20
	party_row.offset_top = -165
	party_row.offset_bottom = -20
	party_row.add_theme_constant_override("separation", 8)
	add_child(party_row)

	for i in range(3):
		var panel := make_panel(
			Vector2.ZERO,
			Vector2(125, 140),
			Color(0.035, 0.06, 0.12),
			PARTY_COLORS[i]
		)
		panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		party_row.add_child(panel)
		status_panels.append(panel)

		var status := make_label("EMPTY SLOT", 14, Color.WHITE)
		status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		panel.add_child(status)
		status_labels.append(status)

	# Enemy information
	var enemy_panel := make_panel(
		Vector2(-310, 105),
		Vector2(290, 86),
		Color(0.055, 0.045, 0.12),
		PURPLE
	)
	enemy_panel.anchor_left = 1.0
	enemy_panel.anchor_right = 1.0
	add_child(enemy_panel)

	var enemy_layout := VBoxContainer.new()
	enemy_panel.add_child(enemy_layout)

	enemy_name_label = make_label("ENEMY", 18, GOLD)
	enemy_layout.add_child(enemy_name_label)

	enemy_hp_label = make_label("HP: -- / --", 15, TEAL)
	enemy_layout.add_child(enemy_hp_label)

	# Battle log
	var log_panel := make_panel(
		Vector2(-310, 205),
		Vector2(290, 105),
		Color(0.035, 0.03, 0.08),
		Color(0.36, 0.28, 0.58)
	)
	log_panel.anchor_left = 1.0
	log_panel.anchor_right = 1.0
	add_child(log_panel)

	log_label = make_label("BATTLE LOG", 13, Color(0.8, 0.85, 1.0))
	log_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	log_panel.add_child(log_label)

	# Submenus
	target_panel = make_submenu(
		Vector2(238, -155),
		Vector2(210, 135),
		"SELECT TARGET"
	)
	var target_layout := target_panel.get_child(0) as VBoxContainer

	var attack_target := Button.new()
	attack_target.text = "Attack Enemy"
	attack_target.pressed.connect(_on_target_selected)
	target_layout.add_child(attack_target)

	var target_back := Button.new()
	target_back.text = "Back"
	target_back.pressed.connect(_hide_submenus)
	target_layout.add_child(target_back)
	target_panel.visible = false

	skill_panel = make_submenu(
		Vector2(238, -200),
		Vector2(220, 180),
		"SKILLS"
	)
	var skill_layout := skill_panel.get_child(0) as VBoxContainer

	var power := Button.new()
	power.text = "Power Strike (6 MP)"
	power.pressed.connect(_on_skill_selected.bind("Power Strike"))
	skill_layout.add_child(power)

	var heal := Button.new()
	heal.text = "Heal (8 MP)"
	heal.pressed.connect(_on_skill_selected.bind("Heal"))
	skill_layout.add_child(heal)

	var skill_back := Button.new()
	skill_back.text = "Back"
	skill_back.pressed.connect(_hide_submenus)
	skill_layout.add_child(skill_back)
	skill_panel.visible = false

	item_panel = make_submenu(
		Vector2(238, -155),
		Vector2(210, 135),
		"ITEMS"
	)
	var item_layout := item_panel.get_child(0) as VBoxContainer

	var potion := Button.new()
	potion.text = "Potion (+30 HP)"
	potion.pressed.connect(_on_potion_pressed)
	item_layout.add_child(potion)

	var item_back := Button.new()
	item_back.text = "Back"
	item_back.pressed.connect(_hide_submenus)
	item_layout.add_child(item_back)
	item_panel.visible = false


func make_label(
	text_value: String,
	font_size: int,
	font_color: Color
) -> Label:
	var label := Label.new()
	label.text = text_value
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", font_color)
	return label


func make_panel(
	panel_position: Vector2,
	panel_size: Vector2,
	background_color: Color,
	border_color: Color
) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.position = panel_position
	panel.size = panel_size

	var style := StyleBoxFlat.new()
	style.bg_color = background_color
	style.border_color = border_color
	style.set_border_width_all(2)
	style.set_corner_radius_all(3)

	panel.add_theme_stylebox_override("panel", style)
	return panel


func make_submenu(
	panel_position: Vector2,
	panel_size: Vector2,
	heading: String
) -> PanelContainer:
	var panel := make_panel(
		panel_position,
		panel_size,
		Color(0.055, 0.045, 0.12),
		GOLD
	)
	panel.anchor_top = 1.0
	panel.anchor_bottom = 1.0
	add_child(panel)

	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation", 5)
	panel.add_child(layout)
	layout.add_child(make_label(heading, 15, GOLD))

	return panel


func build_battlefield() -> void:
	for child in battlefield.get_children():
		child.queue_free()

	player_visuals.clear()
	enemy_visual = null

	var ground := ColorRect.new()
	ground.color = get_terrain_color()
	ground.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ground.mouse_filter = Control.MOUSE_FILTER_IGNORE
	battlefield.add_child(ground)

	# Decorative battlefield stripes
	for i in range(9):
		var stripe := ColorRect.new()
		stripe.color = Color(0.55, 0.45, 0.85, 0.10)
		stripe.position = Vector2(0, 22 + i * 38)
		stripe.size = Vector2(1200, 2)
		stripe.mouse_filter = Control.MOUSE_FILTER_IGNORE
		battlefield.add_child(stripe)

	# Comic-style accent marks
	for i in range(5):
		var accent := ColorRect.new()
		accent.color = Color(0.24, 0.91, 0.85, 0.18)
		accent.position = Vector2(30 + i * 32, 20 + i * 9)
		accent.size = Vector2(18, 3)
		accent.rotation = -0.2
		accent.mouse_filter = Control.MOUSE_FILTER_IGNORE
		battlefield.add_child(accent)

	for i in range(3):
		var character := create_character(
			"EMPTY",
			PARTY_COLORS[i],
			false
		)
		character.position = Vector2(100 + i * 75, 145)
		battlefield.add_child(character)
		player_visuals.append(character)

	enemy_visual = create_character(
		enemy_type.to_upper(),
		get_enemy_color(),
		true
	)
	enemy_visual.position = Vector2(0, 125)
	battlefield.add_child(enemy_visual)

	position_battle_characters()


func create_character(
	character_name: String,
	character_color: Color,
	is_enemy: bool
) -> Control:
	var root := Control.new()
	root.custom_minimum_size = Vector2(100, 135)
	root.size = Vector2(100, 135)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var shadow := ColorRect.new()
	shadow.color = Color(0.0, 0.0, 0.0, 0.35)
	shadow.position = Vector2(14, 110)
	shadow.size = Vector2(72, 14)
	shadow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(shadow)

	var body := ColorRect.new()
	body.name = "Body"
	body.color = character_color
	body.position = Vector2(27, 45)
	body.size = Vector2(46, 55)
	body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(body)

	var head := ColorRect.new()
	head.color = Color(0.91, 0.72, 0.55) if not is_enemy else character_color.lightened(0.18)
	head.position = Vector2(32, 18)
	head.size = Vector2(36, 32)
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(head)

	var hair := ColorRect.new()
	hair.color = character_color.darkened(0.45)
	hair.position = Vector2(28, 13)
	hair.size = Vector2(44, 10)
	hair.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(hair)

	var left_leg := ColorRect.new()
	left_leg.color = Color(0.12, 0.12, 0.20)
	left_leg.position = Vector2(29, 96)
	left_leg.size = Vector2(16, 20)
	left_leg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(left_leg)

	var right_leg := ColorRect.new()
	right_leg.color = Color(0.12, 0.12, 0.20)
	right_leg.position = Vector2(55, 96)
	right_leg.size = Vector2(16, 20)
	right_leg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(right_leg)

	var left_eye := ColorRect.new()
	left_eye.color = Color(0.04, 0.04, 0.08) if not is_enemy else GOLD
	left_eye.position = Vector2(38, 29)
	left_eye.size = Vector2(6, 5)
	left_eye.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(left_eye)

	var right_eye := ColorRect.new()
	right_eye.color = Color(0.04, 0.04, 0.08) if not is_enemy else GOLD
	right_eye.position = Vector2(56, 29)
	right_eye.size = Vector2(6, 5)
	right_eye.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(right_eye)

	var name_tag := make_label(character_name, 11, Color.WHITE)
	name_tag.position = Vector2(-15, 0)
	name_tag.size = Vector2(130, 18)
	name_tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(name_tag)

	if is_enemy and enemy_type == "Ancient Guardian":
		root.scale = Vector2(1.35, 1.35)

	return root


func position_battle_characters() -> void:
	if battlefield == null:
		return

	var field_width: float = battlefield.size.x
	var field_height: float = battlefield.size.y

	for i in range(player_visuals.size()):
		var character: Control = player_visuals[i]

		if i < party.size():
			character.visible = true
			character.position = Vector2(
				field_width * 0.12 + i * 95.0,
				field_height * 0.43 + (i % 2) * 12.0
			)

			var name_tag := character.get_child(8) as Label
			name_tag.text = str(party[i]["name"])

			var body := character.get_node("Body") as ColorRect
			body.color = PARTY_COLORS[i]
		else:
			character.visible = false

	if is_instance_valid(enemy_visual):
		var enemy_x: float = field_width * 0.72
		var enemy_y: float = field_height * 0.36

		if enemy_type == "Ancient Guardian":
			enemy_y = field_height * 0.28

		enemy_visual.position = Vector2(enemy_x, enemy_y)
		enemy_visual.visible = true


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED and is_node_ready():
		if battlefield != null and is_instance_valid(enemy_visual):
			position_battle_characters()


func get_terrain_color() -> Color:
	match enemy_type:
		"Forest Creature", "Forest Stalker", "Wild Creature":
			return Color(0.07, 0.19, 0.15)
		"Ruins Guard", "Stone Warrior":
			return Color(0.18, 0.17, 0.28)
		"Cave Beast":
			return Color(0.08, 0.08, 0.17)
		"Ancient Guardian":
			return Color(0.16, 0.06, 0.22)
		_:
			return Color(0.10, 0.13, 0.20)


func get_enemy_color() -> Color:
	if enemy_type == "Ancient Guardian":
		return Color(0.48, 0.22, 0.78)
	if enemy_type.contains("Forest") or enemy_type == "Wild Creature":
		return Color(0.28, 0.58, 0.32)
	if enemy_type == "Cave Beast":
		return Color(0.32, 0.42, 0.58)
	if enemy_type.contains("Ruins") or enemy_type.contains("Stone"):
		return Color(0.53, 0.54, 0.62)
	return Color(0.68, 0.22, 0.42)


func _on_command_pressed(command: String) -> void:
	if battle_over or not player_turn:
		return

	_hide_submenus()

	match command:
		"Attack":
			target_panel.visible = true
			message_label.text = "Choose a target."
		"Skills":
			skill_panel.visible = true
			message_label.text = "Choose a skill."
		"Items":
			item_panel.visible = true
			message_label.text = "Choose an item."
		"Defend":
			party[active_party_member]["defending"] = true
			finish_party_action(
				str(party[active_party_member]["name"]) + " braces for impact."
			)


func _on_target_selected() -> void:
	if battle_over or not is_instance_valid(enemy):
		return

	var member: Dictionary = party[active_party_member]
	var damage: int = maxi(1, int(member["attack"]) - int(enemy.defense))
	enemy.health = maxi(0, int(enemy.health) - damage)
	_hide_submenus()

	add_log("%s attacks for %d damage." % [str(member["name"]), damage])

	if int(enemy.health) <= 0:
		enemy.health = 0
		win_battle("Victory! You dealt %d damage." % damage)
		return

	finish_party_action("You dealt %d damage." % damage)


func _on_skill_selected(skill_name: String) -> void:
	if battle_over or not player_turn:
		return

	var member: Dictionary = party[active_party_member]

	if skill_name == "Power Strike":
		if int(member["mp"]) < 6:
			message_label.text = "Not enough MP."
			return

		member["mp"] = int(member["mp"]) - 6
		var damage: int = maxi(1, int(member["attack"]) * 2 - int(enemy.defense))
		enemy.health = maxi(0, int(enemy.health) - damage)
		_hide_submenus()

		if int(enemy.health) <= 0:
			enemy.health = 0
			win_battle("POWER STRIKE! %d damage." % damage)
		else:
			add_log("Power Strike dealt %d damage." % damage)
			finish_party_action("Power Strike dealt %d damage." % damage)

	elif skill_name == "Heal":
		if int(member["mp"]) < 8:
			message_label.text = "Not enough MP."
			return

		member["mp"] = int(member["mp"]) - 8
		var amount: int = mini(30, int(member["max_hp"]) - int(member["hp"]))
		member["hp"] = int(member["hp"]) + amount
		_sync_player_health()
		_hide_submenus()
		add_log("Restored %d HP." % amount)
		finish_party_action("Restored %d HP." % amount)


func _on_potion_pressed() -> void:
	if battle_over or not player_turn:
		return

	var member: Dictionary = party[active_party_member]
	var amount: int = mini(30, int(member["max_hp"]) - int(member["hp"]))

	if amount <= 0:
		message_label.text = "HP is already full."
		return

	member["hp"] = int(member["hp"]) + amount
	_sync_player_health()
	_hide_submenus()
	add_log("Potion restored %d HP." % amount)
	finish_party_action("Potion restored %d HP." % amount)


func finish_party_action(message: String) -> void:
	message_label.text = message
	_sync_player_health()
	refresh_interface()

	active_party_member += 1

	while active_party_member < party.size() and int(party[active_party_member]["hp"]) <= 0:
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


func enemy_turn() -> void:
	if battle_over or enemy_turn_running or not is_instance_valid(enemy):
		return

	enemy_turn_running = true
	player_turn = false
	turn_label.text = "ENEMY TURN"
	refresh_interface()

	for i in range(party.size()):
		var member: Dictionary = party[i]

		if int(member["hp"]) <= 0:
			continue

		var damage: int = maxi(1, int(enemy.attack) - int(member["defense"]))

		if bool(member["defending"]):
			damage = maxi(1, int(ceil(float(damage) / 2.0)))

		member["hp"] = maxi(0, int(member["hp"]) - damage)
		party[i] = member

		message_label.text = "%s attacks %s for %d damage." % [
			enemy_type,
			str(member["name"]),
			damage
		]

		add_log("%s takes %d damage." % [str(member["name"]), damage])
		_sync_player_health()
		refresh_interface()

		await get_tree().create_timer(0.45).timeout

	var alive := false

	for member in party:
		if int(member["hp"]) > 0:
			alive = true
			break

	if not alive:
		enemy_turn_running = false
		battle_over = true
		player.health = 0
		title_label.text = "STRIFE // DEFEAT"
		message_label.text = "The party has fallen."
		escape_button.text = "RETURN"
		escape_button.pressed.disconnect(_on_escape_pressed)
		escape_button.pressed.connect(_on_return_after_defeat)
		refresh_interface()
		return

	for i in range(party.size()):
		party[i]["defending"] = false

	active_party_member = 0

	while active_party_member < party.size() and int(party[active_party_member]["hp"]) <= 0:
		active_party_member += 1

	player_turn = true
	enemy_turn_running = false
	turn_label.text = "YOUR TURN"
	message_label.text = "Choose an action for %s." % str(party[active_party_member]["name"])
	refresh_interface()


func win_battle(message: String) -> void:
	battle_over = true
	player_turn = false
	turn_label.text = "STRIFE COMPLETE"
	title_label.text = "STRIFE // VICTORY"
	message_label.text = message
	add_log("ENCOUNTER COMPLETE.")
	escape_button.text = "RETURN"
	escape_button.pressed.disconnect(_on_escape_pressed)
	escape_button.pressed.connect(_on_return_after_victory)
	refresh_interface()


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

	enemy_hp_label.text = "HP: %d / %d" % [
		int(enemy.health),
		int(enemy.max_health)
	]

	for i in range(3):
		if i < party.size():
			var member: Dictionary = party[i]
			var marker := ""

			if i == active_party_member and player_turn and not battle_over:
				marker = "▶ "

			status_labels[i].text = "%s%s\n%s\nHP %d/%d\nMP %d/%d" % [
				marker,
				str(member["name"]),
				str(member["class"]),
				int(member["hp"]),
				int(member["max_hp"]),
				int(member["mp"]),
				int(member["max_mp"])
			]

			status_panels[i].modulate = Color.WHITE if int(member["hp"]) > 0 else Color(0.45, 0.45, 0.5)
		else:
			status_labels[i].text = "EMPTY SLOT\n\nAdd party member"
			status_panels[i].modulate = Color(0.55, 0.55, 0.65, 0.7)

	for button in command_buttons:
		button.disabled = battle_over or not player_turn

	if battlefield != null:
		position_battle_characters()


func add_log(entry: String) -> void:
	battle_log.append(entry)

	while battle_log.size() > 5:
		battle_log.pop_front()

	if log_label != null:
		log_label.text = "BATTLE LOG\n" + "\n".join(battle_log)


func _on_escape_pressed() -> void:
	if not battle_over:
		battle_finished.emit(enemy, "escaped")


func _on_return_after_victory() -> void:
	battle_finished.emit(enemy, "victory")


func _on_return_after_defeat() -> void:
	battle_finished.emit(enemy, "defeat")
