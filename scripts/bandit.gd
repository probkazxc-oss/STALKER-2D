extends CharacterBody2D
## Lightweight bandit AI: patrol, suspicion, investigation, chase, search, return and cover.

enum State { PATROL, SUSPICIOUS, INVESTIGATE, CHASE, SEARCH, RETURN, TAKE_COVER }

const THINK_INTERVAL := 0.12
const ITEM_PICKUP_SCENE: PackedScene = preload("res://scenes/item_pickup.tscn")
const STEERING_PROBE_DISTANCE := 12.0
const STEERING_DIRECTIONS: Array[Vector2] = [
	Vector2.RIGHT, Vector2(1.0, 1.0), Vector2.DOWN, Vector2(-1.0, 1.0),
	Vector2.LEFT, Vector2(-1.0, -1.0), Vector2.UP, Vector2(1.0, -1.0)
]
const COVER_DIRECTIONS: Array[Vector2] = STEERING_DIRECTIONS

@export var move_speed := 34.0
@export_range(24.0, 360.0, 1.0) var view_distance := 156.0
@export_range(20.0, 180.0, 1.0) var view_angle_degrees := 105.0
@export_range(0.2, 8.0, 0.1) var lose_sight_seconds := 2.4
@export_range(0.5, 12.0, 0.1) var search_seconds := 4.5
@export_range(40.0, 400.0, 1.0) var hearing_distance := 210.0
@export_range(50.0, 180.0, 1.0) var attack_range := 118.0
@export_range(1, 30, 1) var attack_damage := 8
@export_range(0.3, 3.0, 0.05) var attack_interval := 1.2
@export_range(0, 60, 1) var ammo_drop_amount := 12
@export var patrol_points: Array[Vector2] = []

var state: State = State.PATROL
var facing_direction := Vector2.LEFT
var last_known_player_position := Vector2.ZERO

var _player: CharacterBody2D
var _home_position := Vector2.ZERO
var _patrol_index := 0
var _think_accumulator := 0.0
var _lost_sight_timer := 0.0
var _state_timer := 0.0
var _noise_position := Vector2.ZERO
var _noise_pending := false
var _player_visible := false
var _attack_cooldown_remaining := 0.0
var _shot_flash_remaining := 0.0
var _hit_flash_remaining := 0.0
var _last_health := 100
var _cover_position := Vector2.ZERO
var _is_dead := false
var _is_targeted := false
@onready var _health: Node = get_node_or_null("Health")

func _ready() -> void:
	_player = get_node_or_null("../Player") as CharacterBody2D
	if _health != null:
		_health.connect("died", Callable(self, "_on_health_depleted"))
		_health.connect("health_changed", Callable(self, "_on_health_changed"))
		_last_health = int(_health.get("current_health"))
	_home_position = global_position
	if patrol_points.is_empty():
		patrol_points = [_home_position + Vector2(-42.0, 0.0), _home_position + Vector2(42.0, 0.0)]
	add_to_group("bandits")
	queue_redraw()

func _physics_process(delta: float) -> void:
	if _is_dead:
		return
	_attack_cooldown_remaining = maxf(0.0, _attack_cooldown_remaining - delta)
	_shot_flash_remaining = maxf(0.0, _shot_flash_remaining - delta)
	var was_flashing := _hit_flash_remaining > 0.0
	_hit_flash_remaining = maxf(0.0, _hit_flash_remaining - delta)
	if _shot_flash_remaining == 0.0 or (was_flashing and _hit_flash_remaining == 0.0):
		queue_redraw()
	if _player == null or not is_instance_valid(_player):
		_player = get_node_or_null("../Player") as CharacterBody2D
		velocity = Vector2.ZERO
		return
	_think_accumulator += delta
	if _think_accumulator >= THINK_INTERVAL:
		var elapsed := _think_accumulator
		_think_accumulator = 0.0
		_update_ai(elapsed)
	_move_toward_current_goal(delta)

func is_targetable() -> bool:
	return not _is_dead and _health != null and bool(_health.call("is_alive"))

func set_targeted(value: bool) -> void:
	if _is_targeted == value or (_is_dead and value):
		return
	_is_targeted = value
	queue_redraw()

func can_see_player() -> bool:
	if _player == null or not is_instance_valid(_player):
		return false
	var offset := _player.global_position - global_position
	var distance := offset.length()
	if distance > view_distance or distance < 0.001:
		return false
	if facing_direction.normalized().dot(offset / distance) < cos(deg_to_rad(view_angle_degrees * 0.5)):
		return false
	var query := PhysicsRayQueryParameters2D.create(global_position, _player.global_position)
	query.collision_mask = 5
	query.exclude = [get_rid()]
	var hit := get_world_2d().direct_space_state.intersect_ray(query)
	return not hit.is_empty() and hit.get("collider") == _player

func notify_noise(noise_position: Vector2, loudness: float = 1.0) -> void:
	var effective_radius := hearing_distance * clampf(loudness, 0.0, 1.0)
	if effective_radius <= 0.0 or global_position.distance_to(noise_position) > effective_radius:
		return
	_noise_position = noise_position
	_noise_pending = true

func _update_ai(delta: float) -> void:
	var heard_noise := _noise_pending
	_noise_pending = false
	var sees_player := can_see_player()
	_player_visible = sees_player
	if sees_player:
		last_known_player_position = _player.global_position
		_lost_sight_timer = 0.0
	match state:
		State.PATROL:
			if sees_player:
				_state_timer = 0.48
				_set_state(State.SUSPICIOUS)
			elif heard_noise:
				last_known_player_position = _noise_position
				_state_timer = 0.65
				_set_state(State.SUSPICIOUS)
		State.SUSPICIOUS:
			if sees_player:
				_set_state(State.CHASE)
			elif heard_noise:
				last_known_player_position = _noise_position
				_state_timer = 0.65
			else:
				_state_timer -= delta
				if _state_timer <= 0.0:
					_set_state(State.INVESTIGATE)
		State.INVESTIGATE:
			if sees_player:
				_set_state(State.CHASE)
			elif heard_noise:
				last_known_player_position = _noise_position
				_state_timer = 0.65
				_set_state(State.SUSPICIOUS)
			elif global_position.distance_to(last_known_player_position) <= 10.0:
				_state_timer = search_seconds
				_set_state(State.SEARCH)
		State.CHASE:
			if not sees_player and heard_noise:
				last_known_player_position = _noise_position
				_lost_sight_timer = 0.0
			elif not sees_player:
				_lost_sight_timer += delta
				if _lost_sight_timer >= lose_sight_seconds:
					_state_timer = search_seconds
					_set_state(State.SEARCH)
		State.SEARCH:
			if sees_player:
				_set_state(State.CHASE)
			elif heard_noise:
				last_known_player_position = _noise_position
				_state_timer = 0.65
				_set_state(State.SUSPICIOUS)
			elif global_position.distance_to(last_known_player_position) <= 10.0:
				_state_timer -= delta
				if _state_timer <= 0.0:
					_set_state(State.RETURN)
		State.RETURN:
			if sees_player:
				_set_state(State.CHASE)
			elif heard_noise:
				last_known_player_position = _noise_position
				_state_timer = 0.65
				_set_state(State.SUSPICIOUS)
			elif global_position.distance_to(_get_patrol_target()) <= 12.0:
				_set_state(State.PATROL)
		State.TAKE_COVER:
			if global_position.distance_to(_cover_position) <= 8.0:
				_state_timer -= delta
				if _state_timer <= 0.0:
					_set_state(State.CHASE)

func _set_state(next_state: State) -> void:
	if state == next_state:
		return
	state = next_state
	queue_redraw()

func _get_patrol_target() -> Vector2:
	return _home_position if patrol_points.is_empty() else patrol_points[_patrol_index % patrol_points.size()]

func _move_toward_current_goal(_delta: float) -> void:
	var has_goal := true
	var target := global_position
	match state:
		State.PATROL:
			target = _get_patrol_target()
			if global_position.distance_to(target) <= 8.0:
				_patrol_index = (_patrol_index + 1) % maxi(1, patrol_points.size())
				target = _get_patrol_target()
		State.SUSPICIOUS:
			has_goal = false
		State.INVESTIGATE, State.CHASE:
			if state == State.CHASE and _player_visible and is_instance_valid(_player) and global_position.distance_to(_player.global_position) <= attack_range:
				velocity = Vector2.ZERO
				_try_attack_player()
				move_and_slide()
				return
			target = last_known_player_position
		State.SEARCH:
			has_goal = global_position.distance_to(last_known_player_position) > 10.0
			target = last_known_player_position
		State.RETURN:
			target = _get_patrol_target()
		State.TAKE_COVER:
			target = _cover_position
			has_goal = global_position.distance_to(_cover_position) > 8.0
	if not has_goal:
		velocity = Vector2.ZERO
		move_and_slide()
		return
	var desired := target - global_position
	if desired.length_squared() <= 4.0:
		velocity = Vector2.ZERO
		move_and_slide()
		return
	var direction := _get_steering_direction(desired.normalized())
	if direction.length_squared() > 0.01:
		facing_direction = direction
	velocity = direction * move_speed
	move_and_slide()

func _get_steering_direction(desired: Vector2) -> Vector2:
	if not test_move(global_transform, desired * STEERING_PROBE_DISTANCE):
		return desired
	var best_direction := Vector2.ZERO
	var best_score := -INF
	for candidate in STEERING_DIRECTIONS:
		var direction := candidate.normalized()
		if test_move(global_transform, direction * STEERING_PROBE_DISTANCE):
			continue
		var score := direction.dot(desired)
		if score > best_score:
			best_score = score
			best_direction = direction
	return best_direction

func apply_damage(amount: int, hit_direction: Vector2 = Vector2.ZERO) -> bool:
	if _is_dead or _health == null:
		return false
	var accepted := bool(_health.call("take_damage", amount))
	if accepted and hit_direction.length_squared() > 0.001:
		facing_direction = hit_direction.normalized()
	return accepted

func _seek_cover_after_hit() -> void:
	if _is_dead or _player == null or not is_instance_valid(_player):
		return
	var best_position := Vector2.ZERO
	var best_distance := INF
	for distance in [28.0, 40.0, 52.0]:
		for candidate in COVER_DIRECTIONS:
			var offset: Vector2 = candidate.normalized() * float(distance)
			if test_move(global_transform, offset):
				continue
			var candidate_position: Vector2 = global_position + offset
			var query := PhysicsRayQueryParameters2D.create(candidate_position, _player.global_position)
			query.collision_mask = 1
			query.exclude = [get_rid()]
			if get_world_2d().direct_space_state.intersect_ray(query).is_empty():
				continue
			if offset.length() < best_distance:
				best_distance = offset.length()
				best_position = candidate_position
	if best_position != Vector2.ZERO:
		_cover_position = best_position
		_state_timer = 2.2
		_set_state(State.TAKE_COVER)

func _try_attack_player() -> void:
	if _is_dead or _attack_cooldown_remaining > 0.0 or not is_instance_valid(_player):
		return
	var query := PhysicsRayQueryParameters2D.create(global_position, _player.global_position)
	query.collision_mask = 5
	query.exclude = [get_rid()]
	var hit := get_world_2d().direct_space_state.intersect_ray(query)
	if hit.is_empty() or hit.get("collider") != _player or not _player.has_method("apply_damage"):
		return
	_player.call("apply_damage", attack_damage)
	_attack_cooldown_remaining = attack_interval
	_shot_flash_remaining = 0.12
	queue_redraw()

func _on_health_changed(current: int, _maximum: int) -> void:
	if current < _last_health:
		_hit_flash_remaining = 0.18
		call_deferred("_seek_cover_after_hit")
	_last_health = current
	queue_redraw()

func _on_health_depleted() -> void:
	_is_dead = true
	velocity = Vector2.ZERO
	set_physics_process(false)
	collision_layer = 0
	collision_mask = 0
	var collision := get_node_or_null("CollisionShape2D") as CollisionShape2D
	if collision != null:
		collision.set_deferred("disabled", true)
	set_targeted(false)
	_spawn_item_pickup()
	queue_redraw()
	_remove_dead_bandit()

func _spawn_item_pickup() -> void:
	if ammo_drop_amount <= 0 or get_parent() == null:
		return
	var pickup := ITEM_PICKUP_SCENE.instantiate() as Area2D
	if pickup == null:
		push_error("Bandit could not instantiate an item pickup.")
		return
	pickup.set("item_id", &"9mm_ammo")
	pickup.set("amount", ammo_drop_amount)
	get_parent().add_child(pickup)
	pickup.global_position = global_position

func _remove_dead_bandit() -> void:
	await get_tree().create_timer(0.65).timeout
	if is_instance_valid(self):
		queue_free()

func _draw() -> void:
	if _is_targeted and not _is_dead:
		draw_arc(Vector2(0.0, 0.0), 17.0, 0.0, TAU, 32, Color(0.94, 0.48, 0.20, 0.95), 1.5)
		draw_line(Vector2(-5.0, -21.0), Vector2(-1.0, -21.0), Color(0.98, 0.72, 0.39, 1.0), 1.5)
		draw_line(Vector2(1.0, -21.0), Vector2(5.0, -21.0), Color(0.98, 0.72, 0.39, 1.0), 1.5)
	if _is_dead:
		draw_rect(Rect2(-8.0, -3.0, 16.0, 7.0), Color(0.16, 0.09, 0.075, 1.0))
		draw_rect(Rect2(-5.0, -5.0, 10.0, 4.0), Color(0.25, 0.16, 0.13, 1.0))
		return
	draw_rect(Rect2(-6.0, -2.0, 12.0, 10.0), Color(0.035, 0.04, 0.035, 0.5))
	draw_rect(Rect2(-5.0, -4.0, 10.0, 10.0), Color(0.25, 0.16, 0.13, 1.0))
	draw_rect(Rect2(-4.0, -10.0, 8.0, 7.0), Color(0.34, 0.25, 0.19, 1.0))
	draw_rect(Rect2(-4.0, -7.0, 8.0, 3.0), Color(0.12, 0.10, 0.085, 1.0))
	draw_rect(Rect2(-4.0, 1.0, 8.0, 3.0), Color(0.12, 0.11, 0.09, 1.0))
	var weapon_end := facing_direction.normalized() * 13.0
	draw_line(facing_direction * 4.0, weapon_end, Color(0.045, 0.05, 0.045, 1.0), 2.0)
	draw_rect(Rect2(weapon_end.x - 1.0, weapon_end.y - 1.0, 3.0, 3.0), Color(0.40, 0.37, 0.29, 1.0))
	if state == State.SUSPICIOUS or state == State.SEARCH:
		draw_rect(Rect2(-1.0, -16.0, 2.0, 3.0), Color(0.88, 0.62, 0.20, 1.0))
	elif state == State.CHASE:
		draw_rect(Rect2(-1.0, -17.0, 2.0, 4.0), Color(0.78, 0.18, 0.12, 1.0))
	elif state == State.TAKE_COVER:
		draw_rect(Rect2(-1.0, -17.0, 2.0, 4.0), Color(0.72, 0.58, 0.22, 1.0))
	if _health != null:
		var hp := int(_health.get("current_health"))
		var max_hp := int(_health.get("maximum_health"))
		draw_rect(Rect2(-11.0, -22.0, 22.0, 3.0), Color(0.07, 0.08, 0.07, 0.9))
		draw_rect(Rect2(-10.0, -21.0, 20.0 * float(hp) / float(max_hp), 1.0), Color(0.68, 0.22, 0.15, 1.0))
	if _shot_flash_remaining > 0.0:
		draw_line(facing_direction * 8.0, facing_direction * 25.0, Color(1.0, 0.78, 0.38, 0.95), 2.0)
	if _hit_flash_remaining > 0.0:
		draw_rect(Rect2(-6.0, -10.0, 12.0, 16.0), Color(1.0, 0.68, 0.48, 0.72))
