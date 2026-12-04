extends Control

const BATTLE_SCENE: PackedScene = preload("res://scenes/battle_scene.tscn")
const HOME_BASE_PATH := "res://scenes/home_base.tscn"

var selected_stage: Dictionary = {}
var home_button: Button


func _ready() -> void:
    _build_stage_select()


func _build_stage_select() -> void:
    var root := VBoxContainer.new()
    root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    root.add_theme_constant_override("separation", 12)
    root.add_theme_constant_override("margin_left", 24)
    root.add_theme_constant_override("margin_right", 24)
    root.add_theme_constant_override("margin_top", 20)
    root.add_theme_constant_override("margin_bottom", 20)
    add_child(root)

    var header := HBoxContainer.new()
    root.add_child(header)

    home_button = Button.new()
    home_button.text = "BACK TO HOME BASE"
    home_button.custom_minimum_size = Vector2(190, 42)
    home_button.pressed.connect(_on_home_pressed)
    header.add_child(home_button)

    var title := Label.new()
    title.text = "SELECT A STAGE"
    title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    title.add_theme_font_size_override("font_size", 28)
    header.add_child(title)

    var spacer := Control.new()
    spacer.custom_minimum_size = Vector2(190, 1)
    header.add_child(spacer)

    var scroll := ScrollContainer.new()
    scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
    scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    root.add_child(scroll)

    var stage_list := VBoxContainer.new()
    stage_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    stage_list.add_theme_constant_override("separation", 14)
    scroll.add_child(stage_list)

    if not StageData.has_method("get_stage"):
        push_error("StageData is missing get_stage().")
        return

    var stages: Array = StageData.stages

    for level_index in range(5):
        var level_box := VBoxContainer.new()
        level_box.add_theme_constant_override("separation", 6)
        stage_list.add_child(level_box)

        var level_title := Label.new()
        level_title.text = "LEVEL %d" % (level_index + 1)
        level_title.add_theme_font_size_override("font_size", 21)
        level_box.add_child(level_title)

        var stage_grid := GridContainer.new()
        stage_grid.columns = 4
        stage_grid.add_theme_constant_override("h_separation", 10)
        stage_grid.add_theme_constant_override("v_separation", 10)
        level_box.add_child(stage_grid)

        for stage in stages:
            if int(stage.get("level_index", 0)) != level_index:
                continue

            var stage_index := int(stage.get("stage_index", 0))
            var stage_button := Button.new()
            var unlocked := StageData.is_stage_unlocked(stage_index)

            stage_button.text = str(stage.get("name", "STAGE"))
            stage_button.custom_minimum_size = Vector2(180, 70)
            stage_button.disabled = not unlocked

            if not unlocked:
                stage_button.text += "\nLOCKED"

            stage_button.pressed.connect(
                _on_stage_pressed.bind(stage)
            )

            stage_grid.add_child(stage_button)


func _on_stage_pressed(stage: Dictionary) -> void:
    selected_stage = stage

    var battle := BATTLE_SCENE.instantiate()

    if battle == null:
        push_error("Could not create battle scene.")
        return

    if battle.has_method("setup_stage"):
        battle.setup_stage(selected_stage)

    get_tree().root.add_child(battle)
    get_tree().current_scene = battle
    queue_free()


func _on_home_pressed() -> void:
    var error := get_tree().change_scene_to_file(HOME_BASE_PATH)

    if error != OK:
        push_error("Could not return to home base: " + HOME_BASE_PATH)
