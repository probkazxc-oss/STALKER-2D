extends Control
## Minimal touch controls for manual save and load.

signal save_requested
signal load_requested

const BUTTON_SIZE := Vector2(48.0, 26.0)
var _status_text := ""

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_process_input(true)
	queue_redraw()

func set_status(value: String) -> void:
	_status_text = value
	queue_redraw()

func _get_save_rect() -> Rect2:
	return Rect2(Vector2(size.x * 0.5 - 86.0, 12.0), BUTTON_SIZE)

func _get_load_rect() -> Rect2:
	return Rect2(Vector2(size.x * 0.5 + 38.0, 12.0), BUTTON_SIZE)

func _input(event: InputEvent) -> void:
	var tap_position := Vector2.ZERO
	if event is InputEventScreenTouch and event.pressed:
		tap_position = event.position
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		tap_position = event.position
	else:
		return
	if _get_save_rect().has_point(tap_position):
		save_requested.emit()
		get_viewport().set_input_as_handled()
	elif _get_load_rect().has_point(tap_position):
		load_requested.emit()
		get_viewport().set_input_as_handled()

func _draw_button(rect: Rect2, label: String) -> void:
	draw_rect(rect, Color(0.055, 0.067, 0.058, 0.94))
	draw_rect(rect, Color(0.42, 0.43, 0.34, 0.95), false, 1.0)
	draw_string(ThemeDB.fallback_font, rect.position + Vector2(7.0, 17.0), label, HORIZONTAL_ALIGNMENT_LEFT, rect.size.x - 10.0, 8, Color(0.87, 0.84, 0.70, 1.0))

func _draw() -> void:
	_draw_button(_get_save_rect(), "SAVE")
	_draw_button(_get_load_rect(), "LOAD")
	if not _status_text.is_empty():
		draw_string(ThemeDB.fallback_font, Vector2(size.x * 0.5 - 35.0, 51.0), _status_text, HORIZONTAL_ALIGNMENT_CENTER, 70.0, 8, Color(0.86, 0.82, 0.66, 1.0))
