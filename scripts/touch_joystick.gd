extends Control
## Minimal floating-position virtual joystick for Android touch input.

const RADIUS := 43.0

var _active := false
var _pointer_index := -1
var _output := Vector2.ZERO

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	queue_redraw()

func get_output() -> Vector2:
	return _output

func _gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed and _is_inside_stick(event.position):
			_active = true
			_pointer_index = event.index
			_update_output(event.position)
			accept_event()
		elif not event.pressed and _active and event.index == _pointer_index:
			_release_stick()
			accept_event()
	elif event is InputEventScreenDrag and _active and event.index == _pointer_index:
		_update_output(event.position)
		accept_event()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed and _is_inside_stick(event.position):
			_active = true
			_pointer_index = -2
			_update_output(event.position)
			accept_event()
		elif not event.pressed and _active and _pointer_index == -2:
			_release_stick()
			accept_event()
	elif event is InputEventMouseMotion and _active and _pointer_index == -2:
		if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
			_update_output(event.position)

func _is_inside_stick(point: Vector2) -> bool:
	return point.distance_to(size * 0.5) <= RADIUS * 1.55

func _update_output(point: Vector2) -> void:
	var offset := point - size * 0.5
	_output = (offset / RADIUS).limit_length(1.0)
	queue_redraw()

func _release_stick() -> void:
	_active = false
	_pointer_index = -1
	_output = Vector2.ZERO
	queue_redraw()

func _draw() -> void:
	var center := size * 0.5
	draw_circle(center, RADIUS + 5.0, Color(0.025, 0.035, 0.03, 0.36))
	draw_circle(center, RADIUS, Color(0.30, 0.34, 0.27, 0.34))
	draw_arc(center, RADIUS, 0.0, TAU, 48, Color(0.60, 0.61, 0.49, 0.45), 2.0)
	draw_circle(center + _output * RADIUS, 17.0, Color(0.68, 0.66, 0.53, 0.78))
	draw_arc(center + _output * RADIUS, 17.0, 0.0, TAU, 32, Color(0.88, 0.83, 0.65, 0.8), 2.0)
