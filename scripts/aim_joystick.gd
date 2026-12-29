extends Control
## Independent right-thumb aiming stick.

var _touch_index := -1
var _mouse_active := false
var _output := Vector2.ZERO
const RADIUS := 34.0

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	queue_redraw()

func get_output() -> Vector2:
	return _output

func _gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed and _touch_index == -1 and _inside(event.position):
			_touch_index = event.index
			_update_output(event.position)
			accept_event()
		elif not event.pressed and event.index == _touch_index:
			_touch_index = -1
			_output = Vector2.ZERO
			queue_redraw()
			accept_event()
	elif event is InputEventScreenDrag and event.index == _touch_index:
		_update_output(event.position)
		accept_event()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed and not _mouse_active and _inside(event.position):
			_mouse_active = true
			_update_output(event.position)
			accept_event()
		elif not event.pressed and _mouse_active:
			_mouse_active = false
			_output = Vector2.ZERO
			queue_redraw()
			accept_event()
	elif event is InputEventMouseMotion and _mouse_active:
		_update_output(event.position)
		accept_event()

func _inside(point: Vector2) -> bool:
	return point.distance_to(size * 0.5) <= RADIUS + 12.0

func _update_output(point: Vector2) -> void:
	_output = ((point - size * 0.5) / RADIUS).limit_length(1.0)
	if _output.length() < 0.16:
		_output = Vector2.ZERO
	queue_redraw()

func _draw() -> void:
	var center := size * 0.5
	draw_circle(center, RADIUS + 5.0, Color(0.035, 0.045, 0.04, 0.28))
	draw_arc(center, RADIUS + 4.0, 0.0, TAU, 40, Color(0.68, 0.66, 0.55, 0.42), 1.0)
	var knob := center + _output * RADIUS
	draw_circle(knob, 13.0, Color(0.48, 0.47, 0.38, 0.78))
	draw_arc(knob, 13.0, 0.0, TAU, 24, Color(0.88, 0.83, 0.67, 0.8), 1.0)
