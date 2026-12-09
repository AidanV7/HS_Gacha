extends Node

const SAVE_PATH := "user://tutorial_progress.cfg"
const OVERLAY_SCRIPT := preload("res://scripts/tutorial/tutorial_overlay.gd")

var _completed: Dictionary = {}
var _active_id: String = ""
var _active_steps: Array = []
var _step_index: int = 0
var _overlay: TutorialOverlay
var _canvas: CanvasLayer


func _ready() -> void:
    _load_progress()

    _canvas = CanvasLayer.new()
    _canvas.name = "TutorialCanvas"
    _canvas.layer = 100
    add_child(_canvas)


func is_completed(tutorial_id: String) -> bool:
    return _completed.get(tutorial_id, false) == true


func is_tutorial_active() -> bool:
    return is_instance_valid(_overlay) and _active_id != ""


func start_tutorial(tutorial_id: String, force: bool = false) -> void:
    if is_instance_valid(_overlay):
        return

    if is_completed(tutorial_id) and not force:
        return

    var tutorial: Dictionary = TutorialData.get_tutorial(tutorial_id)
    if tutorial.is_empty():
        push_warning("TutorialManager: Unknown tutorial id '%s'." % tutorial_id)
        return

    _active_id = tutorial_id
    _active_steps = tutorial.get("steps", [])
    _step_index = 0

    _overlay = OVERLAY_SCRIPT.new() as TutorialOverlay
    if _overlay == null:
        push_error("TutorialManager: Could not create the tutorial overlay.")
        _clear_active_data()
        return

    _canvas.add_child(_overlay)
    _overlay.advance_requested.connect(_advance)
    _overlay.skip_requested.connect(_skip)
    _overlay.set_tutorial(
        str(tutorial.get("title", "TUTORIAL")),
        _active_steps,
        _step_index
    )


func replay_tutorial(tutorial_id: String) -> void:
    start_tutorial(tutorial_id, true)


func reset_tutorial_progress() -> void:
    _completed.clear()
    _save_progress()


func _advance() -> void:
    if not is_instance_valid(_overlay):
        return

    _step_index += 1

    if _step_index >= _active_steps.size():
        _complete_active()
        return

    var tutorial: Dictionary = TutorialData.get_tutorial(_active_id)
    _overlay.set_tutorial(
        str(tutorial.get("title", "TUTORIAL")),
        _active_steps,
        _step_index
    )


func _skip() -> void:
    # Skipping counts as dismissing this tutorial so it does not reopen
    # every time the player enters the Home Base.
    if _active_id != "":
        _completed[_active_id] = true
        _save_progress()
    _close_active()


func _complete_active() -> void:
    _completed[_active_id] = true
    _save_progress()
    _close_active()


func _close_active() -> void:
    if is_instance_valid(_overlay):
        _overlay.queue_free()

    _overlay = null
    _clear_active_data()


func _clear_active_data() -> void:
    _active_id = ""
    _active_steps.clear()
    _step_index = 0


func _load_progress() -> void:
    var config := ConfigFile.new()
    if config.load(SAVE_PATH) != OK:
        return

    var saved_progress: Variant = config.get_value("tutorials", "completed", {})
    if saved_progress is Dictionary:
        _completed = saved_progress
    else:
        _completed = {}


func _save_progress() -> void:
    var config := ConfigFile.new()
    config.set_value("tutorials", "completed", _completed)

    var error := config.save(SAVE_PATH)
    if error != OK:
        push_error("TutorialManager: Could not save tutorial progress.")
