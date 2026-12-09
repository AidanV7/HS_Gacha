
class_name LoadingScreen
extends Control

const SCENE_PATH := "res://scripts/loading_screen/loading_screen.tscn"
const FRAME_PATH := "res://scripts/loading_screen/frame_%02d.png"
const FRAME_COUNT := 39
const FPS := 25.0
const FRAME_SIZE := Vector2(650, 450)
const MIN_DISPLAY_TIME := 1.6

static var next_scene := "res://scenes/stage_select.tscn"

var _sprite: AnimatedSprite2D
var _elapsed := 0.0
var _finished := false
var _request_started := false


static func go(tree: SceneTree, path: String) -> void:
    next_scene = path

    var error := tree.change_scene_to_file(SCENE_PATH)

    if error != OK:
        push_error("LoadingScreen: Could not open loading screen: " + SCENE_PATH)


func _ready() -> void:
    var background := ColorRect.new()
    background.color = Color.WHITE
    background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    background.mouse_filter = Control.MOUSE_FILTER_IGNORE
    add_child(background)

    _create_animation()

    var error := ResourceLoader.load_threaded_request(next_scene)

    if error != OK:
        push_error("LoadingScreen: Could not start threaded loading: " + next_scene)
        _request_started = false
        return

    _request_started = true


func _create_animation() -> void:
    var frames := SpriteFrames.new()
    frames.add_animation("default")
    frames.set_animation_speed("default", FPS)
    frames.set_animation_loop("default", true)

    for i in range(FRAME_COUNT):
        var frame_path := FRAME_PATH % i
        var frame := load(frame_path) as Texture2D

        if frame != null:
            frames.add_frame("default", frame)
        else:
            push_warning("LoadingScreen: Missing frame: " + frame_path)

    if frames.get_frame_count("default") == 0:
        push_warning("LoadingScreen: No animation frames found.")
        return

    _sprite = AnimatedSprite2D.new()
    _sprite.sprite_frames = frames
    add_child(_sprite)

    _fit()
    get_viewport().size_changed.connect(_fit)

    _sprite.play("default")


func _fit() -> void:
    if _sprite == null:
        return

    var view := get_viewport_rect().size
    _sprite.position = view / 2.0

    var scale_value := minf(
        view.x / FRAME_SIZE.x,
        view.y / FRAME_SIZE.y
    )

    _sprite.scale = Vector2(scale_value, scale_value)


func _process(delta: float) -> void:
    if _finished:
        return

    _elapsed += delta

    if not _request_started:
        if _elapsed >= MIN_DISPLAY_TIME:
            _load_scene_directly()
        return

    var status := ResourceLoader.load_threaded_get_status(next_scene)

    if status == ResourceLoader.THREAD_LOAD_LOADED:
        if _elapsed >= MIN_DISPLAY_TIME:
            _finish_loading()

    elif status == ResourceLoader.THREAD_LOAD_FAILED:
        push_error("LoadingScreen: Failed to load: " + next_scene)
        _load_scene_directly()

    elif status == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
        push_error("LoadingScreen: Invalid scene path: " + next_scene)
        _load_scene_directly()


func _finish_loading() -> void:
    if _finished:
        return

    var packed_scene := ResourceLoader.load_threaded_get(next_scene) as PackedScene

    if packed_scene == null:
        push_error("LoadingScreen: Could not get packed scene: " + next_scene)
        _load_scene_directly()
        return

    _finished = true

    var error := get_tree().change_scene_to_packed(packed_scene)

    if error != OK:
        _finished = false
        push_error("LoadingScreen: Could not change to: " + next_scene)
        _load_scene_directly()


func _load_scene_directly() -> void:
    if _finished:
        return

    var packed_scene := load(next_scene) as PackedScene

    if packed_scene == null:
        push_error("LoadingScreen: Could not load destination scene: " + next_scene)
        return

    _finished = true

    var error := get_tree().change_scene_to_packed(packed_scene)

    if error != OK:
        _finished = false
        push_error("LoadingScreen: Scene change failed.")
