extends Node

signal finished

const FONT_PATH := "res://fonts/CourierPrime-Regular.ttf"
const CHARS_PER_SECOND := 40.0
const DIM := Color(0.55, 0.55, 0.55)

var active := false

var _turns: Array = []
var _index := 0
var _shown := 0.0
var _streaming := false

var _layer: CanvasLayer
var _sprites := {}
var _name_label: Label
var _text_label: Label
var _next_label: Label

const DEFAULT_NAME_COLOR := Color(1.0, 0.8, 0.2)
const DEFAULT_TEXT_COLOR := Color.WHITE


func _ready() -> void:
    # Keep running while the game is paused, so a battle may pause beneath it.
    process_mode = Node.PROCESS_MODE_ALWAYS
    var font: Font = load(FONT_PATH)

    _layer = CanvasLayer.new()
    _layer.layer = 100
    _layer.visible = false
    add_child(_layer)

    # Full screen control that swallows mouse clicks meant for the scene beneath.
    var root := Control.new()
    _place(root, 0, 0, 1, 1)
    root.mouse_filter = Control.MOUSE_FILTER_STOP
    root.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST # crisp pixel art; delete for smooth art
    _layer.add_child(root)

    for side in ["left", "right"]:
        var tr := TextureRect.new()
        tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
        tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
        tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
        if side == "left":
            _place(tr, 0.03, 0.40, 0.30, 0.90)
        else:
            _place(tr, 0.70, 0.30, 0.97, 0.90)
        root.add_child(tr)
        _sprites[side] = tr

    # The box: square corners are the default of StyleBoxFlat, so no radius is set.
    var box := Panel.new()
    _place(box, 0.29, 0.69, 0.71, 0.94)
    var style := StyleBoxFlat.new()
    style.bg_color = Color(0.07, 0.07, 0.13)
    style.border_color = Color.WHITE
    style.set_border_width_all(4)
    box.add_theme_stylebox_override("panel", style)
    root.add_child(box)

    _name_label = _make_label(font, 34, DEFAULT_NAME_COLOR)
    _name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
    _place(_name_label, 0, 0, 1, 0)
    _name_label.offset_top = 10
    _name_label.offset_bottom = 60
    _name_label.offset_right = -24
    box.add_child(_name_label)

    _text_label = _make_label(font, 32, DEFAULT_TEXT_COLOR)
    _text_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    _place(_text_label, 0, 0, 1, 1)
    _text_label.offset_left = 24
    _text_label.offset_top = 70
    _text_label.offset_right = -24
    _text_label.offset_bottom = -50
    box.add_child(_text_label)

    _next_label = _make_label(font, 22, Color(0.8, 0.8, 0.85))
    _next_label.text = "E / Enter >"
    _next_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
    _place(_next_label, 0, 1, 1, 1)
    _next_label.offset_top = -44
    _next_label.offset_right = -24
    box.add_child(_next_label)

    var hint := _make_label(font, 24, Color(1, 1, 1, 0.45))
    hint.text = "E / ENTER / CLICK: NEXT | ESC: SKIP"
    _place(hint, 0.02, 0.93, 0.5, 0.99)
    root.add_child(hint)


# turns: array of dictionaries. Keys:
#   "text"   required, the words to stream
#   "name"   speaker name
#   "sprite" path string or Texture2D; omit to keep the sprite already on that side
#   "side"   "left" or "right", default "left"
func play(turns: Array) -> void:
    if active or turns.is_empty():
        return
    _turns = turns
    _index = 0
    active = true
    _layer.visible = true
    for s in _sprites.values():
        s.texture = null
    _show_turn()
    await finished


func _show_turn() -> void:
    var turn: Dictionary = _turns[_index]
    var side: String = turn.get("side", "left")

    if turn.has("sprite"):
        var spr = turn["sprite"]
        _sprites[side].texture = load(spr) if spr is String else spr
    for s in _sprites:
        _sprites[s].modulate = Color.WHITE if s == side else DIM

    _name_label.text = turn.get("name", "")
    _text_label.text = turn["text"]
    _name_label.add_theme_color_override("font_color", _to_color(turn.get("name_color"), DEFAULT_NAME_COLOR))
    _text_label.add_theme_color_override("font_color", _to_color(turn.get("text_color"), DEFAULT_TEXT_COLOR))
    _text_label.visible_characters = 0
    _shown = 0.0
    _streaming = true
    _next_label.visible = false


func _process(delta: float) -> void:
    if not _streaming:
        return
    _shown += delta * CHARS_PER_SECOND
    _text_label.visible_characters = int(_shown)
    if int(_shown) >= _text_label.text.length():
        _finish_streaming()


func _finish_streaming() -> void:
    _streaming = false
    _text_label.visible_characters = -1 # -1 means show everything
    _next_label.visible = true


func _input(event: InputEvent) -> void:
    if not active:
        return
    var advance := false
    var skip := false
    if event is InputEventKey and event.pressed and not event.echo:
        match event.keycode:
            KEY_E, KEY_ENTER, KEY_KP_ENTER:
                advance = true
            KEY_ESCAPE:
                skip = true
    elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
        advance = true

    if skip:
        _close()
    elif advance:
        if _streaming:
            _finish_streaming() # first press completes the line
        else:
            _index += 1
            if _index >= _turns.size():
                _close()
            else:
                _show_turn()

    # Keys and clicks never reach the scene beneath while the box is open.
    if event is InputEventKey or event is InputEventMouseButton:
        get_viewport().set_input_as_handled()


func _close() -> void:
    active = false
    _streaming = false
    _layer.visible = false
    finished.emit()


# Anchors are fractions of the screen, so the layout scales with the window.
func _place(c: Control, l: float, t: float, r: float, b: float) -> void:
    c.anchor_left = l
    c.anchor_top = t
    c.anchor_right = r
    c.anchor_bottom = b
    c.offset_left = 0
    c.offset_top = 0
    c.offset_right = 0
    c.offset_bottom = 0


func _make_label(font: Font, size: int, color: Color) -> Label:
    var l := Label.new()
    l.add_theme_font_override("font", font)
    l.add_theme_font_size_override("font_size", size)
    l.add_theme_color_override("font_color", color)
    l.mouse_filter = Control.MOUSE_FILTER_IGNORE
    return l

func _to_color(value: Variant, fallback: Color) -> Color:
    if value is Color:
        return value
    if value is String:
        return Color.from_string(value, fallback)
    return fallback
