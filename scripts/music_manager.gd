extends Node

const MUSIC_FOLDER := "res://audio/music/"
const WIND_PATH := "res://audio/music/wind.mp3"

const FADE_IN_TIME := 2.0
const FADE_OUT_TIME := 1.5
const WIND_GAP := 8.0
const SILENT_DB := -50.0
const MUSIC_BASE_VOLUME_DB := -8.0
const SETTINGS_PATH := "user://game_settings.cfg"

var music_players: Array[AudioStreamPlayer] = []
var active_player: AudioStreamPlayer
var wind_player: AudioStreamPlayer
var wind_timer: Timer
var current_track: String = ""
var music_tween: Tween
var wind_tween: Tween


func _ready() -> void:
	_ensure_music_bus()
	_apply_saved_music_volume()

	# Two players allow the old and new tracks to overlap during a crossfade.
	for i in range(2):
		var player := AudioStreamPlayer.new()
		player.bus = "Music"
		player.volume_db = SILENT_DB
		add_child(player)
		music_players.append(player)

	active_player = music_players[0]
	active_player.finished.connect(_on_music_finished)

	wind_player = AudioStreamPlayer.new()
	wind_player.bus = "Music"
	wind_player.volume_db = -18.0
	add_child(wind_player)

	if ResourceLoader.exists(WIND_PATH):
		var wind := load(WIND_PATH) as AudioStream
		if wind != null:
			if wind is AudioStreamWAV:
				wind.loop_mode = AudioStreamWAV.LOOP_FORWARD
			wind_player.stream = wind
	else:
		push_warning("Wind file not found: " + WIND_PATH)

	wind_timer = Timer.new()
	wind_timer.one_shot = true
	wind_timer.wait_time = WIND_GAP
	add_child(wind_timer)
	wind_timer.timeout.connect(_play_current_track)


func _ensure_music_bus() -> void:
	if AudioServer.get_bus_index("Music") >= 0:
		return

	AudioServer.add_bus()
	var bus_index := AudioServer.bus_count - 1
	AudioServer.set_bus_name(bus_index, "Music")
	AudioServer.set_bus_send(bus_index, "Master")


func _apply_saved_music_volume() -> void:
	var config := ConfigFile.new()
	var error := config.load(SETTINGS_PATH)
	var music_volume := 1.0

	if error == OK:
		music_volume = float(config.get_value("audio", "music", 1.0))

	set_music_volume_linear(music_volume)


func play_music(path: String) -> void:
	if current_track == path:
		if active_player.playing or wind_timer.time_left > 0.0:
			return

	if not ResourceLoader.exists(path):
		push_warning("Music file not found: " + path)
		return

	var stream := load(path) as AudioStream
	if stream == null:
		push_warning("Could not load music: " + path)
		return

	# Cancel any previous transition.
	if music_tween != null and music_tween.is_running():
		music_tween.kill()
	if wind_tween != null and wind_tween.is_running():
		wind_tween.kill()

	wind_timer.stop()
	if wind_player.playing:
		wind_player.stop()

	var old_player := active_player
	var new_player := music_players[0] if active_player == music_players[1] else music_players[1]

	current_track = path
	new_player.stop()
	new_player.stream = stream
	new_player.volume_db = SILENT_DB
	new_player.play()
	active_player = new_player

	# Fade the new track in while fading the old track out.
	music_tween = create_tween()
	music_tween.set_parallel(true)
	music_tween.tween_property(new_player, "volume_db", 0.0, FADE_IN_TIME)
	if old_player.playing:
		music_tween.tween_property(old_player, "volume_db", SILENT_DB, FADE_OUT_TIME)
	music_tween.set_parallel(false)
	music_tween.tween_callback(func():
		if old_player != active_player:
			old_player.stop()
			old_player.stream = null
	)



func play_zone_music(zone_number: int) -> void:
	if zone_number < 1 or zone_number > 5:
		push_warning("Invalid zone number: " + str(zone_number))
		return

	play_music(MUSIC_FOLDER + "zone_%d.mp3" % zone_number)


# Kept so older scripts calling this function still work.
func play_level_music(zone_number: int) -> void:
	play_zone_music(zone_number)

func play_main_theme() -> void:
	play_music(MUSIC_FOLDER + "main_theme.mp3")


func play_boss_music() -> void:
	play_music(MUSIC_FOLDER + "boss_theme.mp3")


func play_harlequin_theme() -> void:
	play_music(MUSIC_FOLDER + "mspa_harlequin.mp3")


func play_vriska_theme() -> void:
	play_music(MUSIC_FOLDER + "VriskasTheme3.mp3")


func _on_music_finished() -> void:
	# Only start the wind break when the currently selected track finishes.
	if current_track.is_empty() or active_player.stream == null:
		return

	wind_timer.stop()
	if wind_player.stream != null:
		wind_player.play()
		wind_timer.start()
	else:
		_play_current_track()


func _play_current_track() -> void:
	if current_track.is_empty():
		return

	if wind_player.playing:
		wind_player.stop()

	active_player.volume_db = SILENT_DB
	active_player.play()

	if music_tween != null and music_tween.is_running():
		music_tween.kill()
	music_tween = create_tween()
	music_tween.tween_property(active_player, "volume_db", 0.0, FADE_IN_TIME)


func stop_music() -> void:
	wind_timer.stop()

	if music_tween != null and music_tween.is_running():
		music_tween.kill()
	if wind_tween != null and wind_tween.is_running():
		wind_tween.kill()

	var tween := create_tween()
	tween.set_parallel(true)
	for player in music_players:
		if player.playing:
			tween.tween_property(player, "volume_db", SILENT_DB, FADE_OUT_TIME)
	tween.tween_property(wind_player, "volume_db", SILENT_DB, FADE_OUT_TIME)
	tween.set_parallel(false)
	tween.tween_callback(func():
		for player in music_players:
			player.stop()
		wind_player.stop()
		current_track = ""
	)


func set_music_volume_linear(volume: float) -> void:
	# Slider value is 0.0-1.0. Music has a quieter baseline than SFX.
	var bus_index := AudioServer.get_bus_index("Music")
	if bus_index < 0:
		return

	var safe_volume := clampf(volume, 0.0, 1.0)
	AudioServer.set_bus_mute(bus_index, safe_volume <= 0.001)

	if safe_volume <= 0.001:
		AudioServer.set_bus_volume_db(bus_index, -80.0)
	else:
		AudioServer.set_bus_volume_db(
			bus_index,
			linear_to_db(safe_volume) + MUSIC_BASE_VOLUME_DB
		)


func set_music_volume(volume_db: float) -> void:
	# Kept for older scripts that pass a decibel value.
	var bus_index := AudioServer.get_bus_index("Music")
	if bus_index < 0:
		return

	AudioServer.set_bus_mute(bus_index, volume_db <= -79.0)
	AudioServer.set_bus_volume_db(bus_index, volume_db)


func set_wind_volume(volume_db: float) -> void:
	wind_player.volume_db = volume_db
