extends Node2D
## First Zone location: deterministic ground, a damaged service road and enterable ruins.
## Static collision is generated once in _ready(); drawing remains a single CanvasItem.

const WORLD_SIZE := Vector2(960.0, 540.0)
const ROAD_RECT := Rect2(0.0, 244.0, WORLD_SIZE.x, 68.0)
const RUIN_LAYOUT: Array[Vector4] = [
	Vector4(82.0, 72.0, 118.0, 82.0),
	Vector4(694.0, 64.0, 166.0, 106.0),
	Vector4(736.0, 382.0, 132.0, 86.0)
]
# x/y are the obstacle center, z/w are its dimensions.
const ROCK_LAYOUT: Array[Vector4] = [
	Vector4(320.0, 174.0, 22.0, 14.0),
	Vector4(442.0, 350.0, 28.0, 12.0),
	Vector4(596.0, 184.0, 20.0, 20.0),
	Vector4(300.0, 424.0, 18.0, 12.0),
	Vector4(876.0, 244.0, 24.0, 16.0)
]
const WALL_THICKNESS := 6.0
const DOOR_WIDTH := 32.0
const BOUNDARY_THICKNESS := 32.0

func _ready() -> void:
	_create_boundary_colliders()
	for ruin_data in RUIN_LAYOUT:
		_create_ruin_colliders(ruin_data)
	for rock_data in ROCK_LAYOUT:
		_add_collision_rect(
			Vector2(rock_data.x, rock_data.y),
			Vector2(rock_data.z, rock_data.w),
			"world_obstacles"
		)
	queue_redraw()

func _create_boundary_colliders() -> void:
	var half_thickness := BOUNDARY_THICKNESS * 0.5
	_add_collision_rect(
		Vector2(WORLD_SIZE.x * 0.5, -half_thickness),
		Vector2(WORLD_SIZE.x + BOUNDARY_THICKNESS, BOUNDARY_THICKNESS),
		"world_bounds"
	)
	_add_collision_rect(
		Vector2(WORLD_SIZE.x * 0.5, WORLD_SIZE.y + half_thickness),
		Vector2(WORLD_SIZE.x + BOUNDARY_THICKNESS, BOUNDARY_THICKNESS),
		"world_bounds"
	)
	_add_collision_rect(
		Vector2(-half_thickness, WORLD_SIZE.y * 0.5),
		Vector2(BOUNDARY_THICKNESS, WORLD_SIZE.y),
		"world_bounds"
	)
	_add_collision_rect(
		Vector2(WORLD_SIZE.x + half_thickness, WORLD_SIZE.y * 0.5),
		Vector2(BOUNDARY_THICKNESS, WORLD_SIZE.y),
		"world_bounds"
	)

func _create_ruin_colliders(data: Vector4) -> void:
	var origin := Vector2(data.x, data.y)
	var dimensions := Vector2(data.z, data.w)
	var half_wall := WALL_THICKNESS * 0.5
	var side_width := (dimensions.x - DOOR_WIDTH) * 0.5
	var south_y := origin.y + dimensions.y - half_wall

	_add_collision_rect(
		origin + Vector2(dimensions.x * 0.5, half_wall),
		Vector2(dimensions.x, WALL_THICKNESS),
		"world_ruin_walls"
	)
	_add_collision_rect(
		origin + Vector2(half_wall, dimensions.y * 0.5),
		Vector2(WALL_THICKNESS, dimensions.y),
		"world_ruin_walls"
	)
	_add_collision_rect(
		origin + Vector2(dimensions.x - half_wall, dimensions.y * 0.5),
		Vector2(WALL_THICKNESS, dimensions.y),
		"world_ruin_walls"
	)
	_add_collision_rect(
		Vector2(origin.x + side_width * 0.5, south_y),
		Vector2(side_width, WALL_THICKNESS),
		"world_ruin_walls"
	)
	_add_collision_rect(
		Vector2(origin.x + dimensions.x - side_width * 0.5, south_y),
		Vector2(side_width, WALL_THICKNESS),
		"world_ruin_walls"
	)

func _add_collision_rect(center: Vector2, dimensions: Vector2, specific_group: StringName) -> void:
	var body := StaticBody2D.new()
	body.position = center
	body.add_to_group("world_collision")
	body.add_to_group(specific_group)

	var shape := RectangleShape2D.new()
	shape.size = dimensions
	var collision := CollisionShape2D.new()
	collision.shape = shape
	body.add_child(collision)
	add_child(body)

func _draw() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 481516

	# One base surface plus sparse detail keeps the draw-call count manageable.
	draw_rect(Rect2(Vector2.ZERO, WORLD_SIZE), Color(0.155, 0.185, 0.135, 1.0))
	for _i in range(430):
		var point := Vector2(
			rng.randi_range(4, int(WORLD_SIZE.x) - 4),
			rng.randi_range(4, int(WORLD_SIZE.y) - 4)
		)
		if not _is_ground_detail_allowed(point):
			continue
		var size := rng.randi_range(1, 2)
		var tint := rng.randf_range(0.0, 0.045)
		draw_rect(
			Rect2(point.x, point.y, size, size),
			Color(0.22 + tint, 0.245 + tint, 0.17 + tint, 0.78)
		)

	_draw_service_road()
	for ruin_data in RUIN_LAYOUT:
		_draw_ruin(ruin_data)
	for rock_data in ROCK_LAYOUT:
		_draw_rock(rock_data)
	_draw_ground_cover(rng)
	_draw_small_landmarks()

func _is_ground_detail_allowed(point: Vector2) -> bool:
	if ROAD_RECT.grow(5.0).has_point(point):
		return false
	for data in RUIN_LAYOUT:
		if Rect2(Vector2(data.x, data.y), Vector2(data.z, data.w)).grow(8.0).has_point(point):
			return false
	for data in ROCK_LAYOUT:
		if Rect2(
			Vector2(data.x - data.z * 0.5, data.y - data.w * 0.5),
			Vector2(data.z, data.w)
		).grow(5.0).has_point(point):
			return false
	return true

func _draw_service_road() -> void:
	draw_rect(Rect2(0.0, 242.0, WORLD_SIZE.x, 3.0), Color(0.28, 0.28, 0.22, 1.0))
	draw_rect(ROAD_RECT, Color(0.205, 0.205, 0.175, 1.0))
	draw_rect(Rect2(0.0, 246.0, WORLD_SIZE.x, 2.0), Color(0.245, 0.24, 0.20, 1.0))
	draw_rect(Rect2(0.0, 310.0, WORLD_SIZE.x, 3.0), Color(0.105, 0.125, 0.105, 1.0))
	for x in range(12, int(WORLD_SIZE.x), 64):
		draw_rect(Rect2(x, 276.0, 24.0, 2.0), Color(0.43, 0.39, 0.28, 0.42))
	# Cracks and worn patches are sparse rather than a full-screen tile grid.
	draw_line(Vector2(214.0, 252.0), Vector2(224.0, 260.0), Color(0.10, 0.11, 0.10, 0.8), 1.0)
	draw_line(Vector2(224.0, 260.0), Vector2(219.0, 268.0), Color(0.10, 0.11, 0.10, 0.8), 1.0)
	draw_rect(Rect2(510.0, 292.0, 36.0, 3.0), Color(0.12, 0.13, 0.11, 0.65))
	draw_rect(Rect2(780.0, 254.0, 18.0, 4.0), Color(0.14, 0.145, 0.125, 0.7))

func _draw_ruin(data: Vector4) -> void:
	var origin := Vector2(data.x, data.y)
	var dimensions := Vector2(data.z, data.w)
	var side_width := (dimensions.x - DOOR_WIDTH) * 0.5
	var wall := Color(0.31, 0.30, 0.255, 1.0)
	var wall_light := Color(0.40, 0.37, 0.30, 1.0)

	# Shadow and interior floor.
	draw_rect(Rect2(origin.x + 7.0, origin.y + 8.0, dimensions.x, dimensions.y), Color(0.055, 0.065, 0.055, 0.48))
	draw_rect(
		Rect2(origin.x + WALL_THICKNESS, origin.y + WALL_THICKNESS,
			dimensions.x - WALL_THICKNESS * 2.0, dimensions.y - WALL_THICKNESS * 2.0),
		Color(0.18, 0.19, 0.16, 1.0)
	)

	# Four wall sides with a real opening on the southern side.
	draw_rect(Rect2(origin.x, origin.y, dimensions.x, WALL_THICKNESS), wall)
	draw_rect(Rect2(origin.x, origin.y, WALL_THICKNESS, dimensions.y), wall)
	draw_rect(Rect2(origin.x + dimensions.x - WALL_THICKNESS, origin.y, WALL_THICKNESS, dimensions.y), wall)
	draw_rect(Rect2(origin.x, origin.y + dimensions.y - WALL_THICKNESS, side_width, WALL_THICKNESS), wall)
	draw_rect(
		Rect2(origin.x + dimensions.x - side_width, origin.y + dimensions.y - WALL_THICKNESS,
			side_width, WALL_THICKNESS),
		wall
	)

	# Broken concrete highlights, dark window recesses and interior debris.
	draw_rect(Rect2(origin.x + 9.0, origin.y + 1.0, 22.0, 2.0), wall_light)
	draw_rect(Rect2(origin.x + dimensions.x - 31.0, origin.y + 2.0, 19.0, 2.0), wall_light)
	draw_rect(Rect2(origin.x + 20.0, origin.y + 1.0, 12.0, 3.0), Color(0.07, 0.08, 0.07, 1.0))
	draw_rect(Rect2(origin.x + dimensions.x - 30.0, origin.y + 1.0, 12.0, 3.0), Color(0.07, 0.08, 0.07, 1.0))
	draw_rect(Rect2(origin.x + 17.0, origin.y + 25.0, 18.0, 5.0), Color(0.12, 0.13, 0.11, 1.0))
	draw_rect(Rect2(origin.x + dimensions.x - 34.0, origin.y + dimensions.y - 23.0, 16.0, 5.0), Color(0.34, 0.31, 0.25, 1.0))
	draw_line(
		origin + Vector2(dimensions.x * 0.52, 10.0),
		origin + Vector2(dimensions.x * 0.48, 23.0),
		Color(0.14, 0.15, 0.13, 1.0),
		1.0
	)
	draw_rect(
		Rect2(origin.x + dimensions.x * 0.5 - 8.0, origin.y + dimensions.y - 3.0, 16.0, 2.0),
		Color(0.47, 0.39, 0.27, 0.8)
	)

func _draw_rock(data: Vector4) -> void:
	var center := Vector2(data.x, data.y)
	var dimensions := Vector2(data.z, data.w)
	draw_rect(
		Rect2(center.x - dimensions.x * 0.5 + 3.0, center.y - dimensions.y * 0.5 + 4.0,
			dimensions.x, dimensions.y),
		Color(0.055, 0.065, 0.055, 0.42)
	)
	draw_rect(
		Rect2(center.x - dimensions.x * 0.5, center.y - dimensions.y * 0.5,
			dimensions.x, dimensions.y),
		Color(0.31, 0.30, 0.25, 1.0)
	)
	draw_rect(
		Rect2(center.x - dimensions.x * 0.5 + 3.0, center.y - dimensions.y * 0.5 + 2.0,
			dimensions.x * 0.42, 3.0),
		Color(0.43, 0.40, 0.32, 1.0)
	)
	draw_rect(
		Rect2(center.x + 2.0, center.y + 1.0, dimensions.x * 0.3, dimensions.y * 0.35),
		Color(0.20, 0.21, 0.18, 1.0)
	)

func _draw_ground_cover(rng: RandomNumberGenerator) -> void:
	for _i in range(92):
		var point := Vector2(
			rng.randf_range(8.0, WORLD_SIZE.x - 8.0),
			rng.randf_range(8.0, WORLD_SIZE.y - 8.0)
		)
		if not _is_ground_detail_allowed(point):
			continue
		var weed := Color(0.20, 0.27, 0.16, 0.88)
		draw_rect(Rect2(point.x, point.y, 2.0, 4.0), weed)
		draw_rect(Rect2(point.x - 2.0, point.y + 2.0, 6.0, 2.0), weed.darkened(0.12))

func _draw_small_landmarks() -> void:
	# Shallow contaminated puddle and discarded concrete near the road.
	draw_rect(Rect2(390.0, 88.0, 34.0, 12.0), Color(0.10, 0.17, 0.17, 0.82))
	draw_rect(Rect2(394.0, 91.0, 24.0, 3.0), Color(0.24, 0.31, 0.29, 0.66))
	draw_rect(Rect2(530.0, 356.0, 18.0, 8.0), Color(0.34, 0.32, 0.25, 1.0))
	draw_rect(Rect2(548.0, 360.0, 9.0, 6.0), Color(0.27, 0.28, 0.23, 1.0))
	draw_rect(Rect2(570.0, 354.0, 13.0, 4.0), Color(0.13, 0.15, 0.13, 0.9))
