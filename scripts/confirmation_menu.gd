extends PanelContainer


func _on_accept_button_pressed() -> void:
	var event := InputEventAction.new()
	event.action = "ui_accept"
	event.pressed = true
	Input.parse_input_event(event)





func _on_decline_button_pressed() -> void:
	var event := InputEventAction.new()
	event.action = "ui_cancel"
	event.pressed = true
	Input.parse_input_event(event)


func _on_accept_button_button_up() -> void:
	var event := InputEventAction.new()
	event.action = "ui_accept"
	event.pressed = false
	Input.parse_input_event(event)


func _on_decline_button_button_up() -> void:
	var event := InputEventAction.new()
	event.action = "ui_cancel"
	event.pressed = false
	Input.parse_input_event(event)
