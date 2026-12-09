extends PanelContainer

signal confirmed
signal cancelled


func _on_accept_button_pressed() -> void:
    confirmed.emit()


func _on_decline_button_pressed() -> void:
    cancelled.emit()


func _on_accept_button_button_up() -> void:
    pass


func _on_decline_button_button_up() -> void:
    pass
