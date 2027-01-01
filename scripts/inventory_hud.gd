extends Control
## Small touch-friendly inventory overlay. It only handles taps on its own controls.

const BUTTON_SIZE := Vector2(52.0, 26.0)
const PANEL_WIDTH := 236.0
const ROW_HEIGHT := 24.0

var _inventory: Node
var _player: Node
var _is_open := false

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_process_input(true)
	_inventory = get_node_or_null("../../Player/Inventory")
	_player = get_node_or_null("../../Player")
	if _inventory != null and _inventory.has_signal("changed"):
		_inventory.connect("changed", Callable(self, "_on_inventory_changed"))
	queue_redraw()

func set_inventory_open(value: bool) -> void:
	if _is_open == value:
		return
	_is_open = value
	queue_redraw()

func is_inventory_open() -> bool:
	return _is_open

func _get_button_rect() -> Rect2:
	return Rect2(Vector2((size.x - BUTTON_SIZE.x) * 0.5, 12.0), BUTTON_SIZE)

func _get_panel_rect() -> Rect2:
	var entries: Array = [] if _inventory == null else _inventory.call("get_item_entries")
	var visible_rows := mini(6, maxi(1, entries.size()))
	var panel_height := 58.0 + float(visible_rows) * ROW_HEIGHT + 22.0
	var panel_size := Vector2(PANEL_WIDTH, minf(panel_height, size.y - 20.0))
	return Rect2((size - panel_size) * 0.5, panel_size)

func _input(event: InputEvent) -> void:
	var tap_position := Vector2.ZERO
	if event is InputEventScreenTouch and event.pressed:
		tap_position = event.position
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		tap_position = event.position
	else:
		return

	if _is_open:
		var panel := _get_panel_rect()
		if not panel.has_point(tap_position):
			set_inventory_open(false)
			get_viewport().set_input_as_handled()
			return
		var close_rect := Rect2(Vector2(panel.end.x - 28.0, panel.position.y + 7.0), Vector2(20.0, 18.0))
		if close_rect.has_point(tap_position):
			set_inventory_open(false)
			get_viewport().set_input_as_handled()
			return
		_try_use_item_at(tap_position, panel)
		get_viewport().set_input_as_handled()
		return

	if _get_button_rect().has_point(tap_position):
		set_inventory_open(true)
		get_viewport().set_input_as_handled()

func _try_use_item_at(tap_position: Vector2, panel: Rect2) -> void:
	if _inventory == null or _player == null or not _player.has_method("use_item"):
		return
	var entries: Array = _inventory.call("get_item_entries")
	for index in range(mini(entries.size(), 6)):
		var row_y := panel.position.y + 43.0 + float(index) * ROW_HEIGHT
		var use_rect := Rect2(Vector2(panel.end.x - 55.0, row_y - 15.0), Vector2(43.0, 20.0))
		if not use_rect.has_point(tap_position):
			continue
		var definition := entries[index].get("definition") as ItemDefinition
		if definition != null and definition.health_restore > 0:
			_player.call("use_item", StringName(entries[index].get("item_id", "")))
		return

func _on_inventory_changed() -> void:
	queue_redraw()

func _draw() -> void:
	if _inventory == null:
		return
	var button := _get_button_rect()
	draw_rect(button, Color(0.055, 0.067, 0.058, 0.92))
	draw_rect(button, Color(0.42, 0.43, 0.34, 0.95), false, 1.0)
	draw_string(ThemeDB.fallback_font, Vector2(button.position.x + 10.0, button.position.y + 18.0), "BAG", HORIZONTAL_ALIGNMENT_LEFT, 36.0, 10, Color(0.87, 0.84, 0.70, 1.0))

	if not _is_open:
		return

	var panel := _get_panel_rect()
	draw_rect(panel, Color(0.025, 0.033, 0.029, 0.96))
	draw_rect(panel, Color(0.48, 0.46, 0.35, 1.0), false, 1.0)
	draw_string(ThemeDB.fallback_font, panel.position + Vector2(12.0, 22.0), "INVENTORY", HORIZONTAL_ALIGNMENT_LEFT, 150.0, 11, Color(0.88, 0.82, 0.63, 1.0))
	draw_string(ThemeDB.fallback_font, panel.position + Vector2(panel.size.x - 25.0, 22.0), "X", HORIZONTAL_ALIGNMENT_LEFT, 14.0, 10, Color(0.88, 0.82, 0.63, 1.0))

	var entries: Array = _inventory.call("get_item_entries")
	if entries.is_empty():
		draw_string(ThemeDB.fallback_font, panel.position + Vector2(12.0, 62.0), "Empty", HORIZONTAL_ALIGNMENT_LEFT, 160.0, 9, Color(0.65, 0.67, 0.61, 1.0))
	else:
		for index in range(mini(entries.size(), 6)):
			var entry: Dictionary = entries[index]
			var definition := entry.get("definition") as ItemDefinition
			if definition == null:
				continue
			var row_y := panel.position.y + 43.0 + float(index) * ROW_HEIGHT
			draw_string(ThemeDB.fallback_font, Vector2(panel.position.x + 12.0, row_y), definition.display_name, HORIZONTAL_ALIGNMENT_LEFT, 125.0, 8, Color(0.80, 0.82, 0.74, 1.0))
			draw_string(ThemeDB.fallback_font, Vector2(panel.end.x - 85.0, row_y), "x" + str(entry.get("amount", 0)), HORIZONTAL_ALIGNMENT_LEFT, 28.0, 8, Color(0.85, 0.82, 0.69, 1.0))
			if definition.health_restore > 0:
				var use_rect := Rect2(Vector2(panel.end.x - 55.0, row_y - 15.0), Vector2(43.0, 20.0))
				draw_rect(use_rect, Color(0.18, 0.22, 0.16, 1.0))
				draw_rect(use_rect, Color(0.43, 0.47, 0.34, 1.0), false, 1.0)
				draw_string(ThemeDB.fallback_font, use_rect.position + Vector2(8.0, 14.0), "USE", HORIZONTAL_ALIGNMENT_LEFT, 30.0, 8, Color(0.91, 0.87, 0.69, 1.0))

	var carried_weight := float(_inventory.call("get_total_weight_kg"))
	var maximum_weight := float(_inventory.get("maximum_weight_kg"))
	var footer_y := panel.end.y - 8.0
	draw_string(ThemeDB.fallback_font, panel.position + Vector2(12.0, footer_y - panel.position.y), "WEIGHT  %.1f / %.1f KG" % [carried_weight, maximum_weight], HORIZONTAL_ALIGNMENT_LEFT, 190.0, 8, Color(0.63, 0.67, 0.59, 1.0))
