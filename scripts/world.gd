extends Node2D
## Temporary procedural environment for the first playable slice.
## Art will be replaced by authored sprite sheets as the visual direction is locked.

const WORLD_SIZE := Vector2(960, 540)
const TILE_SIZE := 16

func _ready() -> void:
	queue_redraw()

func _draw() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 481516

	# Base ground with restrained color variation and pixel-sized debris.
	for y in range(0, int(WORLD_SIZE.y), TILE_SIZE):
		for x in range(0, int(WORLD_SIZE.x), TILE_SIZE):
			var shade := rng.randf_range(-0.012, 0.012)
			var ground := Color(0.16 + shade, 0.19 + shade, 0.14 + shade, 1.0)
			draw_rect(Rect2(x, y, TILE_SIZE, TILE_SIZE), ground)
			for _i in range(2):
				var px := x + rng.randi_range(2, 13)
				var py := y + rng.randi_range(2, 13)
				draw_rect(Rect2(px, py, 1, 1), Color(0.25, 0.27, 0.19, 0.65))

	# Old cracked service road.
	draw_rect(Rect2(0, 246, WORLD_SIZE.x, 62), Color(0.20, 0.20, 0.17, 1))
	draw_rect(Rect2(0, 248, WORLD_SIZE.x, 2), Color(0.28, 0.27, 0.22, 1))
	draw_rect(Rect2(0, 304, WORLD_SIZE.x, 2), Color(0.12, 0.14, 0.12, 1))
	for x in range(8, int(WORLD_SIZE.x), 48):
		draw_rect(Rect2(x, 276, 20, 2), Color(0.42, 0.38, 0.27, 0.45))

	# Ruined structures, rubble and dark window openings.
	_draw_ruin(Vector2(82, 72), Vector2(118, 82))
	_draw_ruin(Vector2(694, 64), Vector2(166, 106))
	_draw_ruin(Vector2(736, 382), Vector2(132, 86))

	# Scrub, weeds and scattered debris.
	for i in range(115):
		var p := Vector2(rng.randf_range(8, WORLD_SIZE.x - 8), rng.randf_range(8, WORLD_SIZE.y - 8))
		if Rect2(0, 238, WORLD_SIZE.x, 76).has_point(p):
			continue
		var weed_color := Color(0.22, 0.29, 0.17, 0.9)
		draw_rect(Rect2(p.x, p.y, 2, 4), weed_color)
		draw_rect(Rect2(p.x - 2, p.y + 2, 6, 2), weed_color.darkened(0.12))

	# Small pools and pieces of concrete.
	draw_rect(Rect2(390, 88, 34, 12), Color(0.10, 0.17, 0.17, 0.8))
	draw_rect(Rect2(394, 91, 24, 3), Color(0.24, 0.31, 0.29, 0.65))
	draw_rect(Rect2(530, 356, 18, 8), Color(0.34, 0.32, 0.25, 1))
	draw_rect(Rect2(548, 360, 9, 6), Color(0.27, 0.28, 0.23, 1))

func _draw_ruin(origin: Vector2, dimensions: Vector2) -> void:
	# Offset shadow, broken concrete shell and exposed interior.
	draw_rect(Rect2(origin.x + 7, origin.y + 8, dimensions.x, dimensions.y), Color(0.07, 0.08, 0.07, 0.55))
	draw_rect(Rect2(origin.x, origin.y, dimensions.x, dimensions.y), Color(0.30, 0.29, 0.24, 1))
	draw_rect(Rect2(origin.x + 5, origin.y + 5, dimensions.x - 10, dimensions.y - 10), Color(0.19, 0.20, 0.17, 1))
	draw_rect(Rect2(origin.x + 17, origin.y + 14, 20, 18), Color(0.055, 0.07, 0.065, 1))
	draw_rect(Rect2(origin.x + dimensions.x - 39, origin.y + 18, 22, 16), Color(0.055, 0.07, 0.065, 1))
	draw_rect(Rect2(origin.x + 10, origin.y + dimensions.y - 17, dimensions.x - 20, 5), Color(0.38, 0.34, 0.27, 1))
