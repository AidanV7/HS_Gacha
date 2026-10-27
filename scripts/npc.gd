extends Node2D
## Simple test NPC. The home base scene checks the distance to the player
## and starts the dialogue when the player presses E near this NPC.

@export var npc_name: String = "Stranger"
@export var interaction_distance: float = 130.0
## Portrait shown on the right side of the dialogue. Empty = placeholder.
@export var portrait: Texture2D

const PLAYER_NAME := "Player"


func get_dialogue() -> Array:
	return [
		{"side": "right", "name": npc_name, "text": "Oh, you finally woke up. This room is quiet today, isn't it?"},
		{"side": "left", "name": PLAYER_NAME, "text": "Who are you? And how did you get in here?"},
		{"side": "right", "name": npc_name, "text": "Just a test character. My only job is to help check that this dialogue menu works."},
		{"side": "left", "name": PLAYER_NAME, "text": "Okay, so the text is typed out letter by letter, and whoever speaks comes to the front?"},
		{"side": "right", "name": npc_name, "text": "Exactly. Press E or Enter to skip the typing, and once more to go to the next line."},
	]
