extends Node2D

const TILE_SIZE: int = 32
const MAP_WIDTH: int = 160
const MAP_HEIGHT: int = 160


func _ready() -> void:
	queue_redraw()


func _draw() -> void:
	# Base terrain.
	draw_rect(
		Rect2(
			Vector2.ZERO,
			Vector2(MAP_WIDTH * TILE_SIZE, MAP_HEIGHT * TILE_SIZE)
		),
		Color(0.20, 0.29, 0.20),
		true
	)

	# Forest.
	draw_rect(
		Rect2(
			18 * TILE_SIZE, 18 * TILE_SIZE,
			48 * TILE_SIZE, 45 * TILE_SIZE
		),
		Color(0.13, 0.24, 0.16),
		true
	)

	# Ruins.
	draw_rect(
		Rect2(
			65 * TILE_SIZE, 25 * TILE_SIZE,
			32 * TILE_SIZE, 30 * TILE_SIZE
		),
		Color(0.38, 0.34, 0.23),
		true
	)

	# Cave region.
	draw_rect(
		Rect2(
			82 * TILE_SIZE, 58 * TILE_SIZE,
			31 * TILE_SIZE, 28 * TILE_SIZE
		),
		Color(0.22, 0.22, 0.25),
		true
	)

	# Guardian region.
	draw_rect(
		Rect2(
			106 * TILE_SIZE, 20 * TILE_SIZE,
			35 * TILE_SIZE, 33 * TILE_SIZE
		),
		Color(0.34, 0.30, 0.24),
		true
	)

	# Paths.
	draw_rect(
		Rect2(
			48 * TILE_SIZE, 48 * TILE_SIZE,
			55 * TILE_SIZE, 5 * TILE_SIZE
		),
		Color(0.55, 0.46, 0.31),
		true
	)

	draw_rect(
		Rect2(
			89 * TILE_SIZE, 47 * TILE_SIZE,
			5 * TILE_SIZE, 34 * TILE_SIZE
		),
		Color(0.55, 0.46, 0.31),
		true
	)

	draw_rect(
		Rect2(
			89 * TILE_SIZE, 77 * TILE_SIZE,
			39 * TILE_SIZE, 5 * TILE_SIZE
		),
		Color(0.55, 0.46, 0.31),
		true
	)

	# Trees.
	for x in range(20, 65, 4):
		for y in range(20, 62, 5):
			if (x * 3 + y * 7) % 5 != 0:
				var p := Vector2(
					x * TILE_SIZE + 16,
					y * TILE_SIZE + 16
				)
				draw_circle(p, 11.0, Color(0.07, 0.17, 0.10))
				draw_circle(
					p + Vector2(-2, -3),
					7.0,
					Color(0.10, 0.29, 0.14)
				)

	# Ruins stones.
	for x in range(68, 96, 7):
		for y in range(28, 52, 6):
			draw_rect(
				Rect2(
					x * TILE_SIZE + 5,
					y * TILE_SIZE + 5,
					22,
					22
				),
				Color(0.45, 0.43, 0.38),
				true
			)

	# Cave rocks.
	for x in range(85, 111, 5):
		for y in range(60, 84, 5):
			draw_circle(
				Vector2(
					x * TILE_SIZE + 16,
					y * TILE_SIZE + 16
				),
				8.0,
				Color(0.10, 0.10, 0.12)
			)

	# Subtle world grid.
	for x in range(0, MAP_WIDTH + 1, 10):
		draw_line(
			Vector2(x * TILE_SIZE, 0),
			Vector2(x * TILE_SIZE, MAP_HEIGHT * TILE_SIZE),
			Color(0.12, 0.18, 0.13, 0.22),
			1.0
		)

	for y in range(0, MAP_HEIGHT + 1, 10):
		draw_line(
			Vector2(0, y * TILE_SIZE),
			Vector2(MAP_WIDTH * TILE_SIZE, y * TILE_SIZE),
			Color(0.12, 0.18, 0.13, 0.22),
			1.0
		)
