extends Node2D
## NPC with its own dialogue. Everything is set in the Inspector (or from code),
## so a new NPC needs no script changes:
##
##   speaker_sequence = "2112221"   who speaks on each line: 1 = right, 2 = left
##   texts            = one text per line (same count as the sequence)
##   expressions      = optional expression name per line ("happy", "worried", ...)
##   npc_expressions / player_expressions = expression name -> sprite (Texture2D)
##
## The home base scene checks the distance to the player and starts the
## dialogue when the player presses E near this NPC.

const DialogueBuilder = preload("res://scripts/dialogue/dialogue_builder.gd")
const SHEET_CELL_SIZE := Vector2i(16, 24)

@export var npc_name: String = "Stranger"
@export var player_name: String = "Player"
@export var interaction_distance: float = 130.0

## If set, pressing E near this NPC opens this scene instead of a dialogue
## (for example the gacha pull scene).
@export_file("*.tscn") var open_scene: String = ""

@export_group("Dialogue")
## 1 = right side (usually the NPC), 2 = left side (usually the player).
@export var speaker_sequence: String = "121"
@export var texts: PackedStringArray = PackedStringArray([
	"Hello there!",
	"Hi! Who are you?",
	"Just a test character.",
])
## Optional, one name per line. Empty or missing = "default".
@export var expressions: PackedStringArray = PackedStringArray()
## Expression name -> Texture2D. Include a "default" entry as a fallback.
@export var npc_expressions: Dictionary = {}
@export var player_expressions: Dictionary = {}

## Optional: dialogue as [speaker, text, sprite] turns (set from code). If it is
## not empty it is used instead of speaker_sequence and texts.
var custom_turns: Array = []

@export_group("Look")
## Which frame of NPC_front_frame_only.png is used for the body (column, row).
@export var body_cell: Vector2i = Vector2i.ZERO


func _ready() -> void:
	var sprite := get_node_or_null("Sprite2D") as Sprite2D

	if sprite != null:
		sprite.region_rect = Rect2(
			body_cell.x * SHEET_CELL_SIZE.x,
			body_cell.y * SHEET_CELL_SIZE.y,
			SHEET_CELL_SIZE.x,
			SHEET_CELL_SIZE.y
		)


func get_dialogue() -> Array:
	if not custom_turns.is_empty():
		return DialogueBuilder.from_turns(custom_turns)

	return DialogueBuilder.build(speaker_sequence, texts, expressions)
