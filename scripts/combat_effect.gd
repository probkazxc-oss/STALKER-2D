extends Node2D
## Tiny procedural muzzle and impact effects.

var effect_type := "impact"
var direction := Vector2.RIGHT
var _time_left := 0.16

func configure(kind: String, facing: Vector2) -> void:
	effect_type = kind
	direction = facing.normalized() if facing.length_squared() > 0.001 else Vector2.RIGHT
	_time_left = 0.09 if kind == "muzzle" else 0.16
	queue_redraw()

func _process(delta: float) -> void:
	_time_left -= delta
	if _time_left <= 0.0:
		queue_free()
	else:
		queue_redraw()

func _draw() -> void:
	var duration := 0.09 if effect_type == "muzzle" else 0.16
	var fade := clampf(_time_left / duration, 0.0, 1.0)
	if effect_type == "muzzle":
		var tip := direction * 8.0
		draw_line(Vector2.ZERO, tip, Color(1.0, 0.72, 0.30, fade), 3.0)
		draw_line(tip - direction.rotated(0.8) * 5.0, tip + direction.rotated(0.8) * 5.0, Color(1.0, 0.91, 0.58, fade), 2.0)
	else:
		for i in range(4):
			var ray := direction.rotated(TAU * float(i) / 4.0)
			draw_line(-ray * 2.0, ray * (5.0 * fade + 2.0), Color(1.0, 0.70, 0.30, fade), 2.0)
