extends CanvasLayer
## Dialogue overlay: character portraits on the left and right, text box in the center.
## The text is typed out character by character. The current speaker is brought
## to the front (bigger, bright, above the box) and the other one is pushed back.
##
## Usage:
##   dialogue_box.start([
##       {"side": "left",  "name": "Player", "text": "Hello!"},
##       {"side": "right", "name": "Stranger", "text": "Hi there."},
##   ], "Player", "Stranger")

signal dialogue_started
signal dialogue_finished

const LEFT := "left"
const RIGHT := "right"

@export var chars_per_second: float = 45.0
@export var front_scale: float = 1.05
@export var back_scale: float = 0.85
@export var back_color: Color = Color(0.38, 0.38, 0.45, 1.0)
@export var focus_time: float = 0.18

@onready var _left: Control = %LeftPortrait
@onready var _right: Control = %RightPortrait
@onready var _left_body: Control = %LeftBody
@onready var _right_body: Control = %RightBody
@onready var _name_label: Label = %NameLabel
@onready var _text_label: Label = %TextLabel
@onready var _hint_label: Label = %HintLabel

var _lines: Array = []
var _index := -1
var _typing := false
var _typed := 0.0
var _active := false
var _tween: Tween
var _left_name := "Left"
var _right_name := "Right"


func _ready() -> void:
	visible = false
	_left_body.resized.connect(_update_pivots)
	_right_body.resized.connect(_update_pivots)
	_update_pivots()


func is_active() -> bool:
	return _active


## lines: Array of Dictionary with keys "side" ("left" or "right"), "name", "text".
func start(
	lines: Array,
	left_name: String = "Left",
	right_name: String = "Right",
	left_texture: Texture2D = null,
	right_texture: Texture2D = null
) -> void:
	if _active or lines.is_empty():
		return

	_lines = lines
	_index = -1
	_active = true
	_left_name = left_name
	_right_name = right_name

	_setup_portrait(_left_body, left_name, left_texture)
	_setup_portrait(_right_body, right_name, right_texture)

	visible = true
	dialogue_started.emit()
	_next_line()


func close() -> void:
	if not _active:
		return

	_active = false
	_typing = false

	if _tween != null:
		_tween.kill()

	visible = false
	dialogue_finished.emit()


func _process(delta: float) -> void:
	if not _typing:
		return

	_typed += chars_per_second * delta
	var count := int(_typed)
	_text_label.visible_characters = count

	if count >= _text_label.text.length():
		_finish_typing()


func _input(event: InputEvent) -> void:
	# _input (not _unhandled_input) so the dialogue is modal: ESC or E never
	# reaches the pause menu or other scripts while it is open.
	if not _active:
		return

	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		close()
		return

	var advance := event.is_action_pressed("interact") or event.is_action_pressed("ui_accept")

	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		advance = true

	if advance:
		get_viewport().set_input_as_handled()
		_advance()


func _advance() -> void:
	if _typing:
		# First press shows the whole line, the next press goes to the next line.
		_finish_typing()
	else:
		_next_line()


func _next_line() -> void:
	_index += 1

	if _index >= _lines.size():
		close()
		return

	var line: Dictionary = _lines[_index]
	var side: String = String(line.get("side", LEFT))
	var default_name := _left_name if side == LEFT else _right_name

	_name_label.text = String(line.get("name", default_name))
	_name_label.horizontal_alignment = (
		HORIZONTAL_ALIGNMENT_LEFT if side == LEFT else HORIZONTAL_ALIGNMENT_RIGHT
	)

	_text_label.text = String(line.get("text", ""))
	_text_label.visible_characters = 0
	_typed = 0.0
	_typing = true
	_hint_label.visible = false

	_focus_speaker(side, _index == 0)


func _finish_typing() -> void:
	_typing = false
	_text_label.visible_characters = -1
	_hint_label.visible = true


func _focus_speaker(side: String, instant: bool) -> void:
	var left_is_front := side == LEFT

	# Front portrait is drawn above the other one and the text box, the back one is behind.
	_left.z_index = 2 if left_is_front else -1
	_right.z_index = -1 if left_is_front else 2

	if _tween != null:
		_tween.kill()
		_tween = null

	if not instant:
		_tween = create_tween().set_parallel(true)
		_tween.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

	_style_portrait(_left_body, left_is_front, instant)
	_style_portrait(_right_body, not left_is_front, instant)


func _style_portrait(body: Control, is_front: bool, instant: bool) -> void:
	var target_scale := Vector2.ONE * (front_scale if is_front else back_scale)
	var target_color := Color.WHITE if is_front else back_color

	if instant:
		body.scale = target_scale
		body.modulate = target_color
		return

	_tween.tween_property(body, "scale", target_scale, focus_time)
	_tween.tween_property(body, "modulate", target_color, focus_time)


func _setup_portrait(body: Control, display_name: String, texture: Texture2D) -> void:
	var image := body.get_node("Image") as TextureRect
	var placeholder := body.get_node("Placeholder") as ColorRect
	var tag := body.get_node("Placeholder/Tag") as Label

	image.texture = texture
	image.visible = texture != null
	placeholder.visible = texture == null
	tag.text = display_name


func _update_pivots() -> void:
	# Scale from the bottom center so the portraits "stand" on the same line.
	for body: Control in [_left_body, _right_body]:
		body.pivot_offset = Vector2(body.size.x * 0.5, body.size.y)
