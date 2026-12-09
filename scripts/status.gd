extends Label

var timer: float = 0.0

func _ready() -> void:
    add_theme_color_override("font_color", Color("#f2f0e8"))
    add_theme_color_override("font_shadow_color", Color("#10121b"))
    add_theme_constant_override("shadow_offset_x", 2)
    add_theme_constant_override("shadow_offset_y", 2)
    add_theme_font_size_override("font_size", 16)

func _process(delta: float) -> void:
    if timer > 0.0:
        timer -= delta
        if timer <= 0.0:
            text = ""

func override(message: String, time: float = 2.0) -> void:
    text = message
    timer = time / 60.0 if time > 10.0 else time
