extends PanelContainer
class_name SettingsPanel

signal closed

const SETTINGS_PATH := "user://game_settings.cfg"
const DARK := Color("#242321")
const ACCENT := Color("#d18b45")
const TEXT := Color("#eee7d8")
# Keeps music quieter than sound effects even when the music slider is at 100%.
const MUSIC_BASE_VOLUME_DB := -8.0

var master_slider: HSlider
var music_slider: HSlider
var sfx_slider: HSlider
var display_option: OptionButton
var resolution_option: OptionButton
var available_resolutions: Array[Vector2i] = []

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	custom_minimum_size = Vector2(520, 590)
	_ensure_audio_bus("Music")
	_ensure_audio_bus("SFX")
	_build_ui()
	_load_settings()

func _build_ui() -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = DARK
	style.border_color = ACCENT
	style.set_border_width_all(2)
	style.set_corner_radius_all(4)
	style.content_margin_left = 22
	style.content_margin_right = 22
	style.content_margin_top = 18
	style.content_margin_bottom = 18
	add_theme_stylebox_override("panel", style)

	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation", 12)
	add_child(layout)

	var title := Label.new()
	title.text = "SETTINGS"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 25)
	title.add_theme_color_override("font_color", ACCENT)
	layout.add_child(title)

	master_slider = _add_slider(layout, "MASTER VOLUME")
	music_slider = _add_slider(layout, "MUSIC VOLUME")
	sfx_slider = _add_slider(layout, "SOUND EFFECTS")

	var display_label := Label.new()
	display_label.text = "DISPLAY MODE"
	display_label.add_theme_color_override("font_color", TEXT)
	layout.add_child(display_label)

	display_option = OptionButton.new()
	display_option.add_item("Windowed")
	display_option.add_item("Fullscreen")
	display_option.item_selected.connect(_on_display_selected)
	layout.add_child(display_option)

	var resolution_label := Label.new()
	resolution_label.text = "RESOLUTION"
	resolution_label.add_theme_color_override("font_color", TEXT)
	layout.add_child(resolution_label)

	resolution_option = OptionButton.new()
	_get_available_resolutions()
	_fill_resolution_list()
	resolution_option.item_selected.connect(_on_resolution_selected)
	layout.add_child(resolution_option)

	var close_button := Button.new()
	close_button.text = "BACK"
	close_button.custom_minimum_size.y = 42
	close_button.pressed.connect(func(): closed.emit())
	layout.add_child(close_button)

func _add_slider(parent: VBoxContainer, label_text: String) -> HSlider:
	var label := Label.new()
	label.text = label_text
	label.add_theme_color_override("font_color", TEXT)
	parent.add_child(label)

	var slider := HSlider.new()
	slider.min_value = 0.0
	slider.max_value = 1.0
	slider.step = 0.01
	slider.value = 1.0
	slider.value_changed.connect(_on_volume_changed)
	parent.add_child(slider)
	return slider

func _load_settings() -> void:
	var config := ConfigFile.new()
	var error := config.load(SETTINGS_PATH)

	master_slider.value = float(config.get_value("audio", "master", 1.0))
	music_slider.value = float(config.get_value("audio", "music", 1.0))
	sfx_slider.value = float(config.get_value("audio", "sfx", 1.0))

	# Use the saved display mode if one exists.
	if error == OK and config.has_section_key("display", "fullscreen"):
		var fullscreen := bool(config.get_value("display", "fullscreen", false))
		display_option.select(1 if fullscreen else 0)

	if error == OK and config.has_section_key("display", "resolution"):
		var saved_resolution := str(config.get_value("display", "resolution", ""))
		for i in range(resolution_option.item_count):
			if resolution_option.get_item_text(i) == saved_resolution:
				resolution_option.select(i)
				break

	_apply_audio()

func _on_volume_changed(_value: float) -> void:
	_apply_audio()
	_save_settings()

func _apply_audio() -> void:
	_set_bus_volume("Master", master_slider.value)
	_set_bus_volume("Music", music_slider.value, MUSIC_BASE_VOLUME_DB)
	_set_bus_volume("SFX", sfx_slider.value)

func _ensure_audio_bus(bus_name: String) -> void:
	if AudioServer.get_bus_index(bus_name) >= 0:
		return

	AudioServer.add_bus()
	AudioServer.set_bus_name(AudioServer.bus_count - 1, bus_name)
	AudioServer.set_bus_send(AudioServer.bus_count - 1, "Master")

func _set_bus_volume(bus_name: String, value: float, offset_db: float = 0.0) -> void:
	var bus_index := AudioServer.get_bus_index(bus_name)
	if bus_index < 0:
		push_warning("Audio bus not found: " + bus_name)
		return

	var safe_value := clampf(value, 0.0, 1.0)
	AudioServer.set_bus_mute(bus_index, safe_value <= 0.001)

	if safe_value <= 0.001:
		AudioServer.set_bus_volume_db(bus_index, -80.0)
	else:
		AudioServer.set_bus_volume_db(
			bus_index,
			linear_to_db(safe_value) + offset_db
		)

func _on_display_selected(index: int) -> void:
	var mode: DisplayServer.WindowMode = DisplayServer.WINDOW_MODE_FULLSCREEN if index == 1 else DisplayServer.WINDOW_MODE_WINDOWED
	DisplayServer.window_set_mode(mode)

	# Switch to windowed mode before changing the window size.
	if mode == DisplayServer.WINDOW_MODE_WINDOWED and resolution_option.selected >= 0:
		_apply_windowed_resolution(resolution_option.selected)

	_save_settings()

func _get_available_resolutions() -> void:
	available_resolutions.clear()

	var screen := DisplayServer.window_get_current_screen()
	var native_size := DisplayServer.screen_get_size(screen)

	var resolutions: Array[Vector2i] = [
		Vector2i(3840, 2160),
		Vector2i(2560, 1440),
		Vector2i(1920, 1080),
		Vector2i(1600, 900),
		Vector2i(1366, 768),
		Vector2i(1280, 720)
	]

	for size in resolutions:
		if size.x <= native_size.x and size.y <= native_size.y:
			available_resolutions.append(size)

	if not available_resolutions.has(native_size):
		available_resolutions.append(native_size)

	available_resolutions.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		return a.x * a.y > b.x * b.y
	)

func _fill_resolution_list() -> void:
	resolution_option.clear()

	for size in available_resolutions:
		resolution_option.add_item("%d x %d" % [size.x, size.y])

	if resolution_option.item_count > 0:
		resolution_option.select(0)

func _on_resolution_selected(index: int) -> void:
	if index < 0 or index >= available_resolutions.size():
		return

	if DisplayServer.window_get_mode() != DisplayServer.WINDOW_MODE_WINDOWED:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
		display_option.select(0)

	_apply_windowed_resolution(index)
	_save_settings()

func _apply_windowed_resolution(index: int) -> void:
	if index < 0 or index >= available_resolutions.size():
		return

	var target_size: Vector2i = available_resolutions[index]
	DisplayServer.window_set_size(target_size)

	# Center the window after resizing it.
	var screen: int = DisplayServer.window_get_current_screen()
	var screen_position: Vector2i = DisplayServer.screen_get_position(screen)
	var screen_size: Vector2i = DisplayServer.screen_get_size(screen)
	var centered_position: Vector2i = screen_position + (screen_size - target_size) / 2
	DisplayServer.window_set_position(centered_position)

func _apply_all_settings() -> void:
	_apply_audio()

func _save_settings() -> void:
	var config := ConfigFile.new()
	config.set_value("audio", "master", master_slider.value)
	config.set_value("audio", "music", music_slider.value)
	config.set_value("audio", "sfx", sfx_slider.value)
	config.set_value("display", "fullscreen", DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN)
	if resolution_option.selected >= 0:
		config.set_value("display", "resolution", resolution_option.get_item_text(resolution_option.selected))
	var error := config.save(SETTINGS_PATH)
	if error != OK:
		push_warning("Could not save settings.")
