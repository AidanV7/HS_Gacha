extends Node
class_name TutorialManager

const SAVE_PATH := "user://home_base_tutorials.cfg"

var tutorial_active: bool = false
var _tutorial_id: String = ""
var _steps: Array[String] = []
var _step_index: int = 0
var _completion_callback: Callable = Callable()
var _canvas: CanvasLayer
var _overlay: ColorRect
var _card: PanelContainer
var _title: Label
var _body: Label
var _step_label: Label
var _continue_button: Button
var _completed: Dictionary = {}

func _ready() -> void:
	_load_progress()
	_build_interface()

func is_completed(tutorial_id: String) -> bool:
	return bool(_completed.get(tutorial_id, false))

func start_tutorial(
	tutorial_id: String,
	title_text: String,
	steps: Array[String],
	completion_callback: Callable = Callable()
) -> void:
	if tutorial_active or is_completed(tutorial_id) or steps.is_empty():
		if completion_callback.is_valid():
			completion_callback.call()
		return

	_tutorial_id = tutorial_id
	_steps = steps
	_step_index = 0
	_completion_callback = completion_callback
	_title.text = title_text
	tutorial_active = true
	_overlay.visible = true
	_show_current_step()

func _build_interface() -> void:
	_canvas = CanvasLayer.new()
	_canvas.name = "TutorialCanvas"
	_canvas.layer = 40
	add_child(_canvas)

	_overlay = ColorRect.new()
	_overlay.name = "TutorialOverlay"
	_overlay.color = Color(0.015, 0.035, 0.07, 0.58)
	_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	_overlay.visible = false
	_canvas.add_child(_overlay)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_overlay.add_child(center)

	_card = PanelContainer.new()
	_card.custom_minimum_size = Vector2(480, 250)
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#183c50")
	style.border_color = Color("#72d6cf")
	style.set_border_width_all(2)
	style.set_corner_radius_all(18)
	style.content_margin_left = 28
	style.content_margin_right = 28
	style.content_margin_top = 24
	style.content_margin_bottom = 22
	_card.add_theme_stylebox_override("panel", style)
	center.add_child(_card)

	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation", 14)
	_card.add_child(layout)

	_title = Label.new()
	_title.add_theme_font_size_override("font_size", 25)
	_title.add_theme_color_override("font_color", Color("#f4f1df"))
	layout.add_child(_title)

	_body = Label.new()
	_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_body.custom_minimum_size.y = 95
	_body.add_theme_font_size_override("font_size", 17)
	_body.add_theme_color_override("font_color", Color("#d5e8e6"))
	layout.add_child(_body)

	_step_label = Label.new()
	_step_label.add_theme_font_size_override("font_size", 12)
	_step_label.add_theme_color_override("font_color", Color("#f2c66d"))
	layout.add_child(_step_label)

	_continue_button = Button.new()
	_continue_button.text = "CONTINUE"
	_continue_button.custom_minimum_size.y = 44
	_continue_button.add_theme_color_override("font_color", Color("#142b33"))
	var button_style := StyleBoxFlat.new()
	button_style.bg_color = Color("#83c98b")
	button_style.set_corner_radius_all(12)
	_continue_button.add_theme_stylebox_override("normal", button_style)
	_continue_button.pressed.connect(_advance)
	layout.add_child(_continue_button)

func _show_current_step() -> void:
	_body.text = _steps[_step_index]
	_step_label.text = "STEP %d OF %d" % [_step_index + 1, _steps.size()]
	_continue_button.text = "LET'S GO" if _step_index == _steps.size() - 1 else "CONTINUE"

func _advance() -> void:
	_step_index += 1
	if _step_index < _steps.size():
		_show_current_step()
		return

	_completed[_tutorial_id] = true
	_save_progress()
	tutorial_active = false
	_overlay.visible = false
	var callback := _completion_callback
	_completion_callback = Callable()
	if callback.is_valid():
		callback.call()

func _load_progress() -> void:
	var config := ConfigFile.new()
	if config.load(SAVE_PATH) != OK:
		return
	_completed = config.get_value("tutorials", "completed", {})

func _save_progress() -> void:
	var config := ConfigFile.new()
	config.set_value("tutorials", "completed", _completed)
	var error := config.save(SAVE_PATH)
	if error != OK:
		push_error("TutorialManager: Could not save tutorial progress.")
