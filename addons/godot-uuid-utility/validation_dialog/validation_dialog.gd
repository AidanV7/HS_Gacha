@tool
class_name ValidationDialog
extends ConfirmationDialog

var addon_name: String = ""

@onready var _input: LineEdit = %Input
@onready var _result: Label = %Result


func _ready() -> void:
    register_text_enter(_input)


func open() -> void:
    _input.clear()
    _result.text = ""
    popup_centered()
    _input.grab_focus.call_deferred()


func _show_results(uuid_string: String, result: String, font_color: Color = Color("#81C995")) -> void:
    _result["theme_override_colors/font_color"] = font_color
    _result.text = result
    print("[%s] %s: %s" % [addon_name, result, uuid_string])


func _on_input_text_changed(_new_text: String) -> void:
    _result.text = ""


func _on_confirmed() -> void:
    if UUID.is_string_valid(_input.text):
        _show_results(_input.text, "The UUID is a valid UUIDv%s" % UUID.from_string(_input.text).get_version())
    elif UUID.nil().to_string() == _input.text:
        _show_results(_input.text, "The UUID is a valid Nil UUID", Color("8AB4F8"))
    elif UUID.max().to_string() == _input.text.to_lower():
        _show_results(_input.text, "The UUID is a valid Max UUID", Color("8AB4F8"))
    else:
        _show_results(_input.text, "The UUID is not valid", Color("#E86464"))
