extends Control
## Read-only ammo and reload status display.

@onready var _player: Node = get_node_or_null("../../Player")

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if _player != null and _player.has_signal("ammo_changed"):
		_player.connect("ammo_changed", Callable(self, "_on_ammo_changed"))
	queue_redraw()

func _on_ammo_changed(_magazine: int, _reserve: int, _reload_left: float, _reload_duration: float) -> void:
	queue_redraw()

func _draw() -> void:
	var magazine := 0
	var reserve := 0
	var reload_left := 0.0
	var reload_duration := 1.0
	if _player != null:
		magazine = int(_player.get("current_ammo"))
		reserve = int(_player.get("reserve_ammo"))
		reload_left = float(_player.get("_reload_time_remaining"))
		reload_duration = maxf(0.01, float(_player.get("reload_duration")))
	draw_rect(Rect2(0.0, 0.0, 150.0, 34.0), Color(0.035, 0.045, 0.04, 0.82))
	draw_rect(Rect2(0.0, 0.0, 150.0, 34.0), Color(0.43, 0.45, 0.36, 0.85), false, 1.0)
	var ammo_color := Color(0.91, 0.89, 0.78, 1.0)
	if magazine == 0:
		ammo_color = Color(0.86, 0.36, 0.22, 1.0)
	draw_string(ThemeDB.fallback_font, Vector2(8.0, 14.0), "AMMO", HORIZONTAL_ALIGNMENT_LEFT, -1.0, 9, Color(0.86, 0.84, 0.72, 1.0))
	draw_string(ThemeDB.fallback_font, Vector2(140.0, 14.0), "%02d / %02d" % [magazine, reserve], HORIZONTAL_ALIGNMENT_RIGHT, 66.0, 10, ammo_color)
	if reload_left > 0.0:
		var progress := 1.0 - clampf(reload_left / reload_duration, 0.0, 1.0)
		draw_rect(Rect2(8.0, 21.0, 134.0, 5.0), Color(0.10, 0.12, 0.10, 1.0))
		draw_rect(Rect2(8.0, 21.0, 134.0 * progress, 5.0), Color(0.78, 0.59, 0.24, 1.0))
		draw_string(ThemeDB.fallback_font, Vector2(140.0, 32.0), "RELOADING", HORIZONTAL_ALIGNMENT_RIGHT, 80.0, 7, Color(0.86, 0.72, 0.42, 1.0))
	elif magazine == 0:
		draw_string(ThemeDB.fallback_font, Vector2(140.0, 31.0), "EMPTY", HORIZONTAL_ALIGNMENT_RIGHT, 80.0, 7, Color(0.86, 0.36, 0.22, 1.0))
