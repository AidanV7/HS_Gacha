extends Node

const MIN_ZOOM := 0.25
const MAX_ZOOM := 1.8
const TILE_W := 64.0
const TILE_H := 32.0
# Negative moves the board DOWN on screen; positive moves the board UP.
const CAMERA_Y_OFFSET := -80.0

var battle: Node2D
var camera: Camera2D


func setup(battle_scene: Node2D) -> void:
	battle = battle_scene
	_build_camera()


func _build_camera() -> void:
	camera = Camera2D.new()
	camera.name = "BattleCamera"
	camera.position = Vector2.ZERO
	camera.offset = Vector2(0.0, CAMERA_Y_OFFSET)
	camera.enabled = true

	battle.add_child(camera)
	camera.make_current()


func fit_camera() -> void:
	if not is_instance_valid(camera):
		return

	var view := battle.get_viewport_rect().size

	var board_width := float(
		battle.map_columns + battle.map_rows
	) * TILE_W * 0.5

	var board_height := float(
		battle.map_columns + battle.map_rows
	) * TILE_H * 0.5

	var available_width := maxf(320.0, view.x - 80.0)
	var available_height := maxf(240.0, view.y - 250.0)

	var zoom_x := available_width / board_width
	var zoom_y := available_height / board_height

	var zoom_value := clampf(
		minf(zoom_x, zoom_y),
		MIN_ZOOM,
		1.0
	)

	camera.zoom = Vector2(zoom_value, zoom_value)
	camera.position = Vector2.ZERO
	camera.offset = Vector2(0.0, CAMERA_Y_OFFSET)


func zoom_camera(factor: float) -> void:
	if not is_instance_valid(camera):
		return

	var zoom_value := clampf(
		camera.zoom.x * factor,
		MIN_ZOOM,
		MAX_ZOOM
	)

	camera.zoom = Vector2(zoom_value, zoom_value)


func pan_camera(direction: Vector2) -> void:
	if not is_instance_valid(camera):
		return

	camera.position += direction * 40.0


func drag_camera(relative_motion: Vector2) -> void:
	if not is_instance_valid(camera):
		return

	camera.position -= relative_motion / camera.zoom.x


func get_camera() -> Camera2D:
	return camera
