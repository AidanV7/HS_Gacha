
extends Node2D

const TILE_SIZE: int = 32
const MAP_SIZE: int = 160

const TREES: Array[Vector2i] = [
	Vector2i(18, 22), Vector2i(20, 24), Vector2i(23, 21),
	Vector2i(25, 25), Vector2i(29, 20), Vector2i(31, 24),
	Vector2i(35, 22), Vector2i(38, 26), Vector2i(21, 31),
	Vector2i(25, 34), Vector2i(30, 32), Vector2i(34, 35),
	Vector2i(39, 31), Vector2i(43, 35), Vector2i(46, 30),
	Vector2i(76, 18), Vector2i(79, 21), Vector2i(83, 17),
	Vector2i(87, 22), Vector2i(91, 19), Vector2i(95, 23),
	Vector2i(99, 20), Vector2i(103, 24), Vector2i(108, 19),
	Vector2i(112, 22), Vector2i(116, 18), Vector2i(120, 24),
	Vector2i(124, 20), Vector2i(128, 23), Vector2i(132, 19),
	Vector2i(24, 67), Vector2i(28, 70), Vector2i(32, 65),
	Vector2i(37, 69), Vector2i(41, 66), Vector2i(45, 71),
	Vector2i(50, 67), Vector2i(54, 72), Vector2i(58, 68),
	Vector2i(65, 85), Vector2i(69, 89), Vector2i(73, 84),
	Vector2i(78, 88), Vector2i(82, 85), Vector2i(86, 90),
	Vector2i(100, 108), Vector2i(104, 112), Vector2i(109, 106),
	Vector2i(114, 110), Vector2i(119, 105), Vector2i(124, 111)
]

const ROCKS: Array[Vector2i] = [
	Vector2i(59, 37), Vector2i(62, 38), Vector2i(64, 41),
	Vector2i(68, 39), Vector2i(72, 42), Vector2i(75, 38),
	Vector2i(91, 58), Vector2i(94, 60), Vector2i(97, 57),
	Vector2i(100, 61), Vector2i(103, 58), Vector2i(107, 62),
	Vector2i(115, 82), Vector2i(119, 85), Vector2i(123, 81),
	Vector2i(128, 86), Vector2i(132, 82), Vector2i(137, 87),
	Vector2i(46, 99), Vector2i(50, 103), Vector2i(54, 100),
	Vector2i(58, 104), Vector2i(62, 101)
]


func _ready() -> void:
	create_obstacles()
	queue_redraw()


func create_obstacles() -> void:
	for tile in TREES:
		create_obstacle(
			tile,
			12.0,
			Vector2(0, -5)
		)

	for tile in ROCKS:
		create_obstacle(
			tile,
			10.0,
			Vector2.ZERO
		)


func create_obstacle(
	tile: Vector2i,
	radius: float,
	offset: Vector2
) -> void:
	var body := StaticBody2D.new()
	body.position = Vector2(
		tile.x * TILE_SIZE + TILE_SIZE / 2,
		tile.y * TILE_SIZE + TILE_SIZE / 2
	) + offset
	body.collision_layer = 1
	body.collision_mask = 0

	var collision := CollisionShape2D.new()
	var shape := CircleShape2D.new()
	shape.radius = radius
	collision.shape = shape
	body.add_child(collision)
	add_child(body)


func _draw() -> void:
	for y in range(MAP_SIZE):
		for x in range(MAP_SIZE):
			var tile := Vector2i(x, y)
			var rect := Rect2(
				Vector2(x * TILE_SIZE, y * TILE_SIZE),
				Vector2(TILE_SIZE, TILE_SIZE)
			)

			var color := get_terrain_color(tile)
			draw_rect(rect, color)

			if is_path(tile):
				draw_rect(
					rect,
					Color(0.46, 0.37, 0.24)
				)

	for tile in TREES:
		var center := Vector2(
			tile.x * TILE_SIZE + TILE_SIZE / 2,
			tile.y * TILE_SIZE + TILE_SIZE / 2
		)

		draw_circle(
			center + Vector2(0, 7),
			13.0,
			Color(0.12, 0.22, 0.12)
		)
		draw_circle(
			center + Vector2(0, -5),
			15.0,
			Color(0.12, 0.38, 0.18)
		)
		draw_circle(
			center + Vector2(-4, -9),
			8.0,
			Color(0.18, 0.46, 0.22)
		)

	for tile in ROCKS:
		var center := Vector2(
			tile.x * TILE_SIZE + TILE_SIZE / 2,
			tile.y * TILE_SIZE + TILE_SIZE / 2
		)

		draw_colored_polygon(
			PackedVector2Array([
				center + Vector2(-11, 5),
				center + Vector2(-6, -8),
				center + Vector2(5, -11),
				center + Vector2(12, 1),
				center + Vector2(8, 9),
				center + Vector2(-7, 10)
			]),
			Color(0.43, 0.43, 0.40)
		)


func is_path(tile: Vector2i) -> bool:
	var main_path_y: int = 53 + int(float(tile.x) * 0.12)
	var cross_path_x: int = 82

	return (
		abs(tile.y - main_path_y) <= 1
		or (
			abs(tile.x - cross_path_x) <= 1
			and tile.y >= 40
			and tile.y <= 105
		)
	)


func get_terrain_color(tile: Vector2i) -> Color:
	if tile.x >= 90 and tile.y <= 45:
		return Color(0.40, 0.39, 0.34)

	if (
		(tile.x >= 14 and tile.x <= 48 and tile.y >= 15 and tile.y <= 38)
		or (tile.x >= 22 and tile.x <= 60 and tile.y >= 62 and tile.y <= 77)
		or (tile.x >= 74 and tile.x <= 136 and tile.y >= 15 and tile.y <= 27)
		or (tile.x >= 98 and tile.x <= 128 and tile.y >= 102 and tile.y <= 116)
	):
		return Color(0.16, 0.31, 0.17)

	var variation: int = (tile.x * 17 + tile.y * 31) % 5

	if variation == 0:
		return Color(0.27, 0.43, 0.23)
	elif variation == 1:
		return Color(0.29, 0.45, 0.25)
	elif variation == 2:
		return Color(0.25, 0.40, 0.22)
	elif variation == 3:
		return Color(0.31, 0.46, 0.26)

	return Color(0.28, 0.42, 0.24)
