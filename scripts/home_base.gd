extends Control

const STAGE_SELECT_PATH := "res://scenes/stage_select.tscn"
const MAIN_MENU_PATH := "res://scenes/main_menu.tscn"
const PAUSE_MENU_SCENE: PackedScene = preload("res://scenes/pause_menu.tscn")
const PLAYER_SCENE: PackedScene = preload("res://scenes/player_character.tscn")
const NPC_SCENE: PackedScene = preload("res://scenes/npc.tscn")
const DIALOGUE_BOX_SCENE: PackedScene = preload("res://scenes/dialogue_box.tscn")
const DialogueBuilder = preload("res://scripts/dialogue/dialogue_builder.gd")
# Temporary art for the test NPCs: different frames of this sheet act as "expressions".
const NPC_SHEET: Texture2D = preload("res://characters/NPC_front_frame_only.png")

@export var move_speed: float = 220.0
@export var window_position_ratio: Vector2 = Vector2(0.63, 0.46)
@export var window_interaction_distance: float = 145.0
@export var wardrobe_position_ratio: Vector2 = Vector2(0.30, 0.48)
@export var wardrobe_interaction_distance: float = 125.0

const WHITE := Color("#f4efff")

var floor_polygon := PackedVector2Array([
    Vector2(0.462, 0.385),
    Vector2(0.137, 0.627),
    Vector2(0.503, 0.923),
    Vector2(0.840, 0.620)
])

var player: CharacterBody2D
var room_world: Node2D
var status_label: Label
var pause_menu: Control
var window_area: Area2D
var wardrobe_area: Area2D
var npcs: Array[Node2D] = []
var dialogue_box: CanvasLayer

var menu_open := false
var player_near_window := false
var player_near_wardrobe := false
var player_near_npc := false
var dialogue_open := false


func _ready() -> void:
    process_mode = Node.PROCESS_MODE_ALWAYS
    set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

    _setup_background()
    _create_player()
    _create_npcs()
    _create_dialogue_box()
    _create_pause_menu()
    _create_status_label()
    _create_window_trigger()
    _create_wardrobe_trigger()

    get_viewport().size_changed.connect(_on_viewport_resized)

    _position_player()
    _position_npcs()
    _close_pause_menu()


func _process(delta: float) -> void:
    if player == null or menu_open or dialogue_open or get_tree().paused:
        return

    var direction := Vector2.ZERO

    if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
        direction += Vector2(1, -0.5)
    if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
        direction += Vector2(-1, 0.5)
    if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
        direction += Vector2(-1, -0.5)
    if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
        direction += Vector2(1, 0.5)

    if direction != Vector2.ZERO:
        direction = direction.normalized()
        var movement: Vector2 = direction * move_speed * delta
        player.move_and_collide(movement)

    _update_interaction_proximity()


func _input(event: InputEvent) -> void:
    # While a dialogue is open, the dialogue box handles all input itself.
    if dialogue_open:
        return

    if not event is InputEventKey:
        return
    if not event.pressed or event.echo:
        return

    if event.keycode == KEY_ESCAPE:
        if menu_open:
            _close_pause_menu()
        else:
            _open_pause_menu()

        get_viewport().set_input_as_handled()
        return

    if event.keycode == KEY_E and not menu_open:
        if _is_player_near_window():
            _open_level_select()
        elif _is_player_near_wardrobe():
            _open_character_menu()
        elif _is_player_near_npc():
            # Mark the key as used first: some NPCs change the scene.
            get_viewport().set_input_as_handled()
            _start_npc_dialogue()


func _setup_background() -> void:
    var background := get_node_or_null("Room") as TextureRect

    if background == null:
        background = get_node_or_null("TextureRect") as TextureRect

    if background != null:
        background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
        background.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
        background.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
        background.mouse_filter = Control.MOUSE_FILTER_IGNORE
        background.z_index = -10


func _create_player() -> void:
    room_world = Node2D.new()
    room_world.name = "RoomWorld"
    room_world.z_index = 2
    room_world.y_sort_enabled = true
    add_child(room_world)

    var instance: Node = PLAYER_SCENE.instantiate()
    player = instance as CharacterBody2D

    if player == null:
        push_error("The root of player_character.tscn must be CharacterBody2D.")
        instance.free()
        return

    player.name = "Player"
    player.scale = Vector2(1.5, 1.5)
    player.add_to_group("player")
    room_world.add_child(player)


func _create_npcs() -> void:
    for definition in _npc_definitions():
        var instance: Node = NPC_SCENE.instantiate()
        var new_npc := instance as Node2D

        if new_npc == null:
            push_error("The root of npc.tscn must be Node2D.")
            instance.free()
            continue

        new_npc.name = "NPC_" + String(definition["name"])
        new_npc.scale = Vector2(1.5, 1.5)
        new_npc.npc_name = definition["name"]
        new_npc.speaker_sequence = definition.get("sequence", "")
        new_npc.texts = definition.get("texts", PackedStringArray())
        new_npc.expressions = definition.get("expressions", PackedStringArray())
        new_npc.custom_turns = definition.get("turns", [])
        new_npc.open_scene = definition.get("open_scene", "")
        new_npc.body_cell = definition.get("body_cell", Vector2i.ZERO)
        new_npc.npc_expressions = definition.get("npc_expressions", {})
        new_npc.player_expressions = _player_expressions()
        new_npc.set_meta("position_ratio", definition["position"])

        room_world.add_child(new_npc)
        npcs.append(new_npc)


func _cell(col: int, row: int) -> AtlasTexture:
    return DialogueBuilder.cell(NPC_SHEET, col, row)


func _player_expressions() -> Dictionary:
    return {
        "default": _cell(0, 1),
        "happy": _cell(2, 1),
        "surprised": _cell(1, 1),
    }


# Test NPCs. Speaker codes: 1 = right side, 2 = left side (the player).
# Each text has one expression name; the sprite changes with every line.
func _npc_definitions() -> Array[Dictionary]:
    return [
        {
            # Gamzee opens the gacha pull scene instead of a dialogue.
            "name": "Gamzee",
            "position": Vector2(0.40, 0.60),
            "body_cell": Vector2i(1, 2),
            "open_scene": "res://scenes/gacha_pull.tscn",
        },
        {
            "name": "Mira",
            "position": Vector2(0.68, 0.72),
            "body_cell": Vector2i(0, 0),
            "sequence": "2112221",
            "texts": PackedStringArray([
                "Hey, do you know anything about this room?",
                "A little. It has been empty for a long time.",
                "But the window was broken on purpose, I think.",
                "On purpose? Why would anyone do that?",
                "And why do you care so much about it?",
                "Sorry, I just woke up and nothing makes sense.",
                "Don't worry. Come back later and I will tell you more.",
            ]),
            "expressions": PackedStringArray([
                "default", "default", "worried", "surprised", "default", "happy", "happy",
            ]),
            "npc_expressions": {
                "default": _cell(0, 0),
                "happy": _cell(2, 0),
                "worried": _cell(1, 0),
            },
        },
        {
            "name": "Dan",
            "position": Vector2(0.47, 0.80),
            "body_cell": Vector2i(0, 2),
            "sequence": "1212111",
            "texts": PackedStringArray([
                "Oh, there you are! I was looking for you.",
                "Looking for me? Have we met?",
                "Not yet, but everyone here talks about you.",
                "Everyone? I only just arrived.",
                "News travels fast in a small room.",
                "Anyway, take my advice: check the window.",
                "And do not trust the shadows.",
            ]),
            "expressions": PackedStringArray([
                "happy", "surprised", "default", "surprised", "happy", "default", "worried",
            ]),
            "npc_expressions": {
                "default": _cell(0, 2),
                "happy": _cell(2, 2),
                "worried": _cell(1, 2),
            },
        },
        {
            "name": "Sora",
            "position": Vector2(0.33, 0.70),
            "body_cell": Vector2i(0, 3),
            # Same dialogue idea written as turns: [speaker, text, sprite].
            # Order here is 1 1 2 1 2 2 and every turn has its own sprite.
            "turns": [
                [1, "Shh, keep your voice down.", _cell(1, 3)],
                [1, "I am hiding from someone.", _cell(1, 3)],
                [2, "From who? There is nobody here.", _cell(0, 1)],
                [1, "Exactly. That is what makes it scary.", _cell(1, 3)],
                [2, "You are being dramatic.", _cell(2, 1)],
                [2, "Fine, I will keep quiet. Good luck.", _cell(0, 1)],
            ],
            "npc_expressions": {
                "default": _cell(0, 3),
                "worried": _cell(1, 3),
                "happy": _cell(1, 3),
            },
        },
    ]


func _create_dialogue_box() -> void:
    var instance: Node = DIALOGUE_BOX_SCENE.instantiate()
    dialogue_box = instance as CanvasLayer

    if dialogue_box == null:
        push_error("The root of dialogue_box.tscn must be CanvasLayer.")
        instance.free()
        return

    dialogue_box.name = "DialogueBox"
    add_child(dialogue_box)
    dialogue_box.dialogue_finished.connect(_on_dialogue_finished)


func _create_pause_menu() -> void:
    var instance: Node = PAUSE_MENU_SCENE.instantiate()
    pause_menu = instance as Control

    if pause_menu == null:
        push_error("The root of pause_menu.tscn must be a Control node.")
        instance.free()
        return

    pause_menu.name = "PauseMenu"
    pause_menu.process_mode = Node.PROCESS_MODE_ALWAYS
    pause_menu.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

    # Add the menu above the room and player.
    pause_menu.z_index = 100
    pause_menu.hide()
    add_child(pause_menu)

    # Connect the buttons from the scene editor.
    var resume_button := pause_menu.find_child("ResumeButton", true, false) as Button
    var furniture_button := pause_menu.find_child("FurnitureButton", true, false) as Button
    var settings_button := pause_menu.find_child("SettingsButton", true, false) as Button
    var menu_button := pause_menu.find_child("MenuButton", true, false) as Button
    var quit_button := pause_menu.find_child("QuitButton", true, false) as Button

    if resume_button != null and not resume_button.pressed.is_connected(_close_pause_menu):
        resume_button.pressed.connect(_close_pause_menu)

    if furniture_button != null and not furniture_button.pressed.is_connected(_on_furniture_pressed):
        furniture_button.pressed.connect(_on_furniture_pressed)

    if settings_button != null and not settings_button.pressed.is_connected(_on_settings_pressed):
        settings_button.pressed.connect(_on_settings_pressed)

    if menu_button != null and not menu_button.pressed.is_connected(_on_main_menu_pressed):
        menu_button.pressed.connect(_on_main_menu_pressed)

    if quit_button != null and not quit_button.pressed.is_connected(_on_quit_pressed):
        quit_button.pressed.connect(_on_quit_pressed)


func _create_window_trigger() -> void:
    window_area = Area2D.new()
    window_area.name = "WindowInteractionPoint"
    add_child(window_area)
    _position_window_trigger()


func _create_wardrobe_trigger() -> void:
    wardrobe_area = Area2D.new()
    wardrobe_area.name = "WardrobeInteractionPoint"
    add_child(wardrobe_area)
    _position_wardrobe_trigger()


func _position_window_trigger() -> void:
    if window_area == null:
        return

    var screen_size := get_viewport_rect().size
    window_area.position = Vector2(
        screen_size.x * window_position_ratio.x,
        screen_size.y * window_position_ratio.y
    )


func _position_wardrobe_trigger() -> void:
    if wardrobe_area == null:
        return

    var screen_size := get_viewport_rect().size
    wardrobe_area.position = Vector2(
        screen_size.x * wardrobe_position_ratio.x,
        screen_size.y * wardrobe_position_ratio.y
    )


func _position_npcs() -> void:
    var screen_size := get_viewport_rect().size

    for npc_node in npcs:
        var ratio: Vector2 = npc_node.get_meta("position_ratio", Vector2(0.5, 0.7))
        npc_node.position = Vector2(screen_size.x * ratio.x, screen_size.y * ratio.y)


# Returns the closest NPC that is within its interaction distance, or null.
func _get_nearby_npc() -> Node2D:
    if player == null:
        return null

    var closest: Node2D = null
    var closest_distance := INF

    for npc_node in npcs:
        var distance := player.global_position.distance_to(npc_node.global_position)

        if distance <= npc_node.interaction_distance and distance < closest_distance:
            closest = npc_node
            closest_distance = distance

    return closest


func _is_player_near_npc() -> bool:
    return _get_nearby_npc() != null


func _start_npc_dialogue() -> void:
    var npc_node := _get_nearby_npc()

    if dialogue_box == null or npc_node == null:
        return

    # Some NPCs (like Gamzee) open another scene instead of a dialogue.
    if npc_node.open_scene != "":
        var error := get_tree().change_scene_to_file(npc_node.open_scene)

        if error != OK:
            push_error("Could not load: " + npc_node.open_scene)

        return

    dialogue_open = true
    dialogue_box.start(
        npc_node.get_dialogue(),
        npc_node.player_name,
        npc_node.npc_name,
        npc_node.player_expressions,
        npc_node.npc_expressions
    )
    _update_interaction_proximity()


func _on_dialogue_finished() -> void:
    dialogue_open = false
    _update_interaction_proximity()


func _is_player_near_window() -> bool:
    if player == null or window_area == null:
        return false

    return player.global_position.distance_to(
        window_area.global_position
    ) <= window_interaction_distance


func _is_player_near_wardrobe() -> bool:
    if player == null or wardrobe_area == null:
        return false

    return player.global_position.distance_to(
        wardrobe_area.global_position
    ) <= wardrobe_interaction_distance


func _update_interaction_proximity() -> void:
    if status_label == null:
        return

    player_near_window = _is_player_near_window()
    player_near_wardrobe = _is_player_near_wardrobe()
    player_near_npc = _is_player_near_npc()

    if dialogue_open:
        status_label.text = "E / ENTER / CLICK: NEXT | ESC: SKIP"
    elif menu_open:
        status_label.text = "PAUSED | ESC: RESUME"
    elif player_near_window:
        status_label.text = "E: OPEN LEVEL SELECT | ESC: PAUSE"
    elif player_near_wardrobe:
        status_label.text = "E: CHANGE CHARACTER | ESC: PAUSE"
    elif player_near_npc:
        var near_npc := _get_nearby_npc()
        status_label.text = "E: TALK TO %s | ESC: PAUSE" % [near_npc.npc_name if near_npc != null else "NPC"]
    else:
        status_label.text = "WASD / ARROWS: MOVE | ESC: PAUSE"


func _position_player() -> void:
    if player == null:
        return

    var screen_size := get_viewport_rect().size
    player.position = Vector2(
        screen_size.x * 0.50,
        screen_size.y * 0.68
    )


func _create_status_label() -> void:
    status_label = Label.new()
    status_label.name = "StatusLabel"
    status_label.position = Vector2(24, get_viewport_rect().size.y - 42)
    status_label.size = Vector2(get_viewport_rect().size.x - 48, 30)
    status_label.add_theme_font_size_override("font_size", 17)
    status_label.add_theme_color_override("font_color", WHITE)
    status_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
    status_label.process_mode = Node.PROCESS_MODE_ALWAYS
    status_label.z_index = 50
    add_child(status_label)


func _on_viewport_resized() -> void:
    if status_label != null:
        var screen_size := get_viewport_rect().size
        status_label.position = Vector2(24, screen_size.y - 42)
        status_label.size = Vector2(screen_size.x - 48, 30)

    _position_window_trigger()
    _position_wardrobe_trigger()
    _position_npcs()


func _open_pause_menu() -> void:
    if pause_menu == null:
        push_error("Pause menu is missing. Check res://scenes/pause_menu.tscn.")
        return

    menu_open = true
    pause_menu.show()
    get_tree().paused = true
    _update_interaction_proximity()


func _close_pause_menu() -> void:
    menu_open = false

    if pause_menu != null:
        pause_menu.hide()

    get_tree().paused = false
    _update_interaction_proximity()


func _on_furniture_pressed() -> void:
    if status_label != null:
        status_label.text = "FURNITURE — COMING SOON"


func _on_settings_pressed() -> void:
    if status_label != null:
        status_label.text = "SETTINGS — COMING SOON"


func _on_main_menu_pressed() -> void:
    var tree := get_tree()

    if tree == null:
        return

    tree.paused = false

    var error := tree.change_scene_to_file(MAIN_MENU_PATH)

    if error != OK:
        push_error("Could not open Main Menu: " + MAIN_MENU_PATH)
        
func _on_quit_pressed() -> void:
    var tree := get_tree()
    if tree == null:
        return

    tree.paused = false
    tree.quit()


func _open_character_menu() -> void:
    if status_label != null:
        status_label.text = "WARDROBE — CHARACTER CUSTOMIZATION COMING SOON"


func _open_level_select() -> void:
    var tree := get_tree()
    if tree == null:
        return

    tree.paused = false
    var error := tree.change_scene_to_file(STAGE_SELECT_PATH)

    if error != OK:
        push_error("Could not open Level Select: " + STAGE_SELECT_PATH)
