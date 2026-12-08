class_name LoadingScreen
extends Control

const SCENE_PATH := "res://scripts/loading_screen/loading_screen.tscn"
const FRAME_PATH := "res://scripts/loading_screen/frame_%02d.png"
const FRAME_COUNT := 39
const FPS := 25.0
const FRAME_SIZE := Vector2(650, 450)
const MIN_LOOPS := 1

static var next_scene := "res://scenes/stage_select.tscn"

var _sprite: AnimatedSprite2D
var _loops := 0
var _loaded := false


static func go(tree: SceneTree, path: String) -> void:
    next_scene = path
    tree.change_scene_to_file(SCENE_PATH)


func _ready() -> void:
    var background := ColorRect.new()
    background.color = Color.WHITE
    background.set_anchors_preset(Control.PRESET_FULL_RECT)
    add_child(background)

    var frames := SpriteFrames.new()
    frames.set_animation_speed("default", FPS)
    frames.set_animation_loop("default", true)
    for i in FRAME_COUNT:
        frames.add_frame("default", load(FRAME_PATH % i))

    _sprite = AnimatedSprite2D.new()
    _sprite.sprite_frames = frames
    add_child(_sprite)
    _fit()
    get_viewport().size_changed.connect(_fit)
    _sprite.animation_looped.connect(_on_animation_looped)
    _sprite.play("default")

    ResourceLoader.load_threaded_request(next_scene)


func _fit() -> void:
    var view := get_viewport_rect().size
    _sprite.position = view / 2.0
    var s := minf(view.x / FRAME_SIZE.x, view.y / FRAME_SIZE.y)
    _sprite.scale = Vector2(s, s)


func _process(_delta: float) -> void:
    var status := ResourceLoader.load_threaded_get_status(next_scene)
    if status == ResourceLoader.THREAD_LOAD_LOADED:
        _loaded = true
        set_process(false)
        _try_finish()
    elif status == ResourceLoader.THREAD_LOAD_FAILED or status == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
        push_error("LoadingScreen: cannot load " + next_scene)
        set_process(false)


func _on_animation_looped() -> void:
    _loops += 1
    _try_finish()


func _try_finish() -> void:
    if _loaded and _loops >= MIN_LOOPS:
        var packed := ResourceLoader.load_threaded_get(next_scene) as PackedScene
        get_tree().change_scene_to_packed(packed)
