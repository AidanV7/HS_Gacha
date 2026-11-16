extends Control
## Gacha pull scene.
##
## 1. A gif is shown, but not played. The only button says "Pull for 1 Loss of Self-Respect".
## 2. When the button is pressed the gif plays once, until its end.
## 3. Then the rewards screen opens and shows 10 items one after another.
##    - Fenestrated Wall (20% for each item): the character pull gif plays, then the
##      character screen is shown. A "continue" button goes to the next item.
##    - Any other item: the item card is shown with a "continue" button.
## 4. After the last item the game returns to the home base.
##
## Godot cannot play .gif files, so the gifs are converted to SpriteFrames resources
## with gacha/tools/gif_to_spriteframes.py (see gacha/README.md).

signal pulls_finished(results: Array)

enum State { IDLE, PULLING, REWARD_GIF, REWARD_SCREEN, DONE }

const HOME_BASE_PATH := "res://scenes/home_base.tscn"

const WALL := "fenestrated_wall"
const COMMON := "captchalogue_card"
const ITEM_NAMES := {
	WALL: "Fenestrated Wall",
	COMMON: "Captchalogue Card",
}

# Placeholder art. Replace these files (same names) or change the paths.
const PULL_FRAMES: SpriteFrames = preload("res://gacha/placeholder_pull.tres")
const CHARACTER_PULL_FRAMES: SpriteFrames = preload("res://gacha/placeholder_character_pull.tres")
const CHARACTER_SCREEN: Texture2D = preload("res://gacha/placeholder_character_screen.png")
const ITEM_CARD: Texture2D = preload("res://gacha/placeholder_item_card.png")

@export_range(0.0, 1.0) var wall_chance: float = 0.2
@export var pull_count: int = 10
@export_file("*.tscn") var home_scene_path: String = HOME_BASE_PATH
## Space kept free at the bottom of the screen for the button.
@export var gif_bottom_margin: float = 130.0

@onready var _gif: AnimatedSprite2D = %Gif
@onready var _pull_button: Button = %PullButton
@onready var _reward_layer: Control = %RewardLayer
@onready var _character_screen: TextureRect = %CharacterScreen
@onready var _item_screen: Control = %ItemScreen
@onready var _item_image: TextureRect = %ItemImage
@onready var _item_name: Label = %ItemName
@onready var _continue_button: Button = %ContinueButton
@onready var _progress_label: Label = %ProgressLabel

var _state := State.IDLE
var _results: Array[String] = []
var _index := 0


func _ready() -> void:
	_style_pull_button()
	_reward_layer.visible = false
	_character_screen.texture = CHARACTER_SCREEN
	_item_image.texture = ITEM_CARD

	_pull_button.text = "Pull for 1 Loss of Self-Respect"
	_pull_button.pressed.connect(_on_pull_pressed)
	_continue_button.pressed.connect(_on_continue_pressed)
	_gif.animation_finished.connect(_on_gif_finished)
	resized.connect(_fit_gif)

	# The gif is shown, but it is not played until the button is pressed.
	_load_gif(PULL_FRAMES)
	_pull_button.grab_focus()


## Decides what each of the pulls is. Public so it can be tested.
func roll_results() -> Array[String]:
	var results: Array[String] = []

	for i in pull_count:
		results.append(WALL if randf() < wall_chance else COMMON)

	return results


func _unhandled_input(event: InputEvent) -> void:
	if not (event.is_action_pressed("ui_accept") or event.is_action_pressed("interact")):
		return

	if _state == State.IDLE:
		get_viewport().set_input_as_handled()
		_on_pull_pressed()
	elif _state == State.REWARD_SCREEN:
		get_viewport().set_input_as_handled()
		_on_continue_pressed()


func _on_pull_pressed() -> void:
	if _state != State.IDLE:
		return

	_state = State.PULLING
	_pull_button.visible = false
	_results = roll_results()
	_index = 0
	_gif.play(&"default")


func _on_gif_finished() -> void:
	match _state:
		State.PULLING:
			_show_next_reward()
		State.REWARD_GIF:
			_show_character_screen()


func _on_continue_pressed() -> void:
	if _state != State.REWARD_SCREEN:
		return

	_index += 1
	_show_next_reward()


func _show_next_reward() -> void:
	if _index >= _results.size():
		_finish()
		return

	_progress_label.text = "%d / %d" % [_index + 1, _results.size()]

	if _results[_index] == WALL:
		_reward_layer.visible = false
		_state = State.REWARD_GIF
		_load_gif(CHARACTER_PULL_FRAMES)
		_gif.play(&"default")
	else:
		_show_item_screen(_results[_index])


func _show_character_screen() -> void:
	_state = State.REWARD_SCREEN
	_reward_layer.visible = true
	_character_screen.visible = true
	_item_screen.visible = false

	# The picture already has a drawn "continue" button, the real button is invisible
	# and lies on top of it.
	_continue_button.text = ""
	_style_continue_button(false)
	_continue_button.grab_focus()


func _show_item_screen(item_id: String) -> void:
	_state = State.REWARD_SCREEN
	_reward_layer.visible = true
	_character_screen.visible = false
	_item_screen.visible = true
	_item_name.text = ITEM_NAMES.get(item_id, item_id)

	_continue_button.text = "continue"
	_style_continue_button(true)
	_continue_button.grab_focus()


func _finish() -> void:
	_state = State.DONE
	pulls_finished.emit(_results)

	var error := get_tree().change_scene_to_file(home_scene_path)

	if error != OK:
		push_error("Could not load: " + home_scene_path)


# Shows the first frame of a gif and waits (does not play).
func _load_gif(frames: SpriteFrames) -> void:
	_gif.sprite_frames = frames
	_gif.animation = &"default"
	_gif.set_frame_and_progress(0, 0.0)
	_gif.stop()
	_gif.visible = true
	_fit_gif()


func _fit_gif() -> void:
	if _gif == null or _gif.sprite_frames == null:
		return

	var texture := _gif.sprite_frames.get_frame_texture(&"default", 0)

	if texture == null:
		return

	var area := Vector2(size.x, maxf(size.y - gif_bottom_margin, 1.0))
	var fit := minf(
		area.x * 0.9 / texture.get_width(),
		area.y * 0.95 / texture.get_height()
	)

	_gif.scale = Vector2.ONE * fit
	_gif.position = area * 0.5
	# Small gifs are enlarged a lot, so keep their pixels sharp.
	_gif.texture_filter = (
		CanvasItem.TEXTURE_FILTER_NEAREST if fit >= 2.0 else CanvasItem.TEXTURE_FILTER_LINEAR
	)


func _box(background: Color, border: Color) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = background
	box.border_color = border
	box.set_border_width_all(4)
	return box


func _style_pull_button() -> void:
	_pull_button.add_theme_font_size_override("font_size", 30)
	_pull_button.add_theme_color_override("font_color", Color.BLACK)
	_pull_button.add_theme_color_override("font_hover_color", Color.BLACK)
	_pull_button.add_theme_color_override("font_pressed_color", Color.BLACK)
	_pull_button.add_theme_color_override("font_focus_color", Color.BLACK)
	_pull_button.add_theme_stylebox_override("normal", _box(Color.WHITE, Color.BLACK))
	_pull_button.add_theme_stylebox_override("hover", _box(Color(0.9, 0.9, 0.9), Color.BLACK))
	_pull_button.add_theme_stylebox_override("pressed", _box(Color(0.75, 0.75, 0.75), Color.BLACK))
	_pull_button.add_theme_stylebox_override("focus", _box(Color.WHITE, Color(0.7, 0.25, 0.85)))


func _style_continue_button(visible_box: bool) -> void:
	if visible_box:
		_continue_button.add_theme_font_size_override("font_size", 44)
		_continue_button.add_theme_color_override("font_color", Color.BLACK)
		_continue_button.add_theme_color_override("font_hover_color", Color.BLACK)
		_continue_button.add_theme_color_override("font_pressed_color", Color.BLACK)
		_continue_button.add_theme_color_override("font_focus_color", Color.BLACK)
		_continue_button.add_theme_stylebox_override("normal", _box(Color.WHITE, Color.BLACK))
		_continue_button.add_theme_stylebox_override("hover", _box(Color(0.9, 0.9, 0.9), Color.BLACK))
		_continue_button.add_theme_stylebox_override("pressed", _box(Color(0.75, 0.75, 0.75), Color.BLACK))
		_continue_button.add_theme_stylebox_override("focus", _box(Color.WHITE, Color(0.7, 0.25, 0.85)))
	else:
		var empty := StyleBoxEmpty.new()

		for style_name in ["normal", "hover", "pressed", "focus", "disabled"]:
			_continue_button.add_theme_stylebox_override(style_name, empty)
