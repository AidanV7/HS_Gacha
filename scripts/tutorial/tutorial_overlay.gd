extends Control
class_name TutorialOverlay

signal advance_requested
signal skip_requested

const BG := Color("#10252B")
const PANEL := Color("#1C3B43")
const CREAM := Color("#F4F1DF")
const MUTED := Color("#B8CBC6")
const GOLD := Color("#F2C66D")
const CYAN := Color("#72D6CF")
const GREEN := Color("#83C98B")

var title_label: Label
var heading_label: Label
var body_label: Label
var progress_label: Label
var next_button: Button
var current_step: int = 0
var total_steps: int = 0

func _ready() -> void:
    set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    mouse_filter = Control.MOUSE_FILTER_STOP
    _build_ui()

func set_tutorial(title_text: String, steps: Array, step_index: int = 0) -> void:
    if not is_node_ready():
        await ready
    title_label.text = title_text
    total_steps = steps.size()
    current_step = clampi(step_index, 0, maxi(0, total_steps - 1))
    _show_step(steps)

func _build_ui() -> void:
    var dim := ColorRect.new()
    dim.color = Color(0.015, 0.035, 0.07, 0.82)
    dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    dim.mouse_filter = Control.MOUSE_FILTER_STOP
    add_child(dim)

    var center := CenterContainer.new()
    center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    dim.add_child(center)

    var card := PanelContainer.new()
    card.custom_minimum_size = Vector2(560, 310)
    var card_style := StyleBoxFlat.new()
    card_style.bg_color = PANEL
    card_style.border_color = GOLD
    card_style.set_border_width_all(2)
    card_style.set_corner_radius_all(12)
    card_style.content_margin_left = 28
    card_style.content_margin_right = 28
    card_style.content_margin_top = 24
    card_style.content_margin_bottom = 22
    card.add_theme_stylebox_override("panel", card_style)
    center.add_child(card)

    var layout := VBoxContainer.new()
    layout.add_theme_constant_override("separation", 14)
    card.add_child(layout)

    title_label = _make_label("TUTORIAL", 13, CYAN)
    layout.add_child(title_label)
    var rule := ColorRect.new()
    rule.color = GOLD.darkened(0.25)
    rule.custom_minimum_size.y = 2
    layout.add_child(rule)

    heading_label = _make_label("WELCOME", 25, GOLD)
    layout.add_child(heading_label)

    body_label = _make_label("", 17, CREAM)
    body_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    body_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
    body_label.custom_minimum_size.y = 100
    layout.add_child(body_label)

    progress_label = _make_label("STEP 1 OF 1", 12, MUTED)
    layout.add_child(progress_label)

    var buttons := HBoxContainer.new()
    buttons.add_theme_constant_override("separation", 10)
    layout.add_child(buttons)

    var skip_button := _make_button("SKIP TUTORIAL", false)
    skip_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    skip_button.pressed.connect(func(): skip_requested.emit())
    buttons.add_child(skip_button)

    next_button = _make_button("CONTINUE", true)
    next_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    next_button.pressed.connect(func(): advance_requested.emit())
    buttons.add_child(next_button)

func _show_step(steps: Array) -> void:
    if steps.is_empty():
        return
    var step: Dictionary = steps[current_step]
    heading_label.text = str(step.get("heading", "TUTORIAL"))
    body_label.text = str(step.get("body", ""))
    progress_label.text = "STEP %d OF %d" % [current_step + 1, total_steps]
    next_button.text = "FINISH" if current_step == total_steps - 1 else "CONTINUE"

func _make_label(value: String, size: int, color: Color) -> Label:
    var label := Label.new()
    label.text = value
    label.add_theme_font_size_override("font_size", size)
    label.add_theme_color_override("font_color", color)
    return label

func _make_button(value: String, primary: bool) -> Button:
    var button := Button.new()
    button.text = value
    button.custom_minimum_size.y = 44
    button.add_theme_font_size_override("font_size", 13)
    button.add_theme_color_override("font_color", CREAM)
    var style := StyleBoxFlat.new()
    style.bg_color = GREEN.darkened(0.35) if primary else Color.TRANSPARENT
    style.border_color = GREEN if primary else CYAN
    style.set_border_width_all(1)
    style.set_corner_radius_all(6)
    style.content_margin_left = 12
    style.content_margin_right = 12
    button.add_theme_stylebox_override("normal", style)
    var hover := style.duplicate() as StyleBoxFlat
    hover.bg_color = GREEN.darkened(0.12) if primary else PANEL
    hover.border_color = GOLD
    button.add_theme_stylebox_override("hover", hover)
    return button
