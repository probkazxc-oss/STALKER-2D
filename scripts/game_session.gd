extends Node2D
## Coordinates startup restore and manual/automatic local saves.

@onready var _player_state: Node = get_node("Player/PlayerSaveState")
@onready var _save_manager: Node = get_node("SaveManager")
@onready var _save_load_hud: Control = get_node("HUD/SaveLoadHUD")

func _ready() -> void:
	_save_load_hud.connect("save_requested", Callable(self, "_on_save_requested"))
	_save_load_hud.connect("load_requested", Callable(self, "_on_load_requested"))
	if bool(_save_manager.call("load_game", _player_state)):
		_save_load_hud.call("set_status", "LOADED")
		print("SAVE_SYSTEM: Existing progress restored.")
	else:
		_save_load_hud.call("set_status", "NEW GAME")
		print("SAVE_SYSTEM: No valid save loaded. Starting a new session.")

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_APPLICATION_PAUSED:
		_save_if_alive()

func _on_save_requested() -> void:
	if _save_if_alive():
		_save_load_hud.call("set_status", "SAVED")
	else:
		_save_load_hud.call("set_status", "SAVE FAILED")

func _on_load_requested() -> void:
	if bool(_save_manager.call("load_game", _player_state)):
		_save_load_hud.call("set_status", "LOADED")
	else:
		_save_load_hud.call("set_status", "NO VALID SAVE")

func _save_if_alive() -> bool:
	var player := _player_state.get_parent()
	if player == null or not player.is_physics_processing():
		return false
	var saved := bool(_save_manager.call("save_game", _player_state))
	if not saved:
		push_warning("Save failed: " + String(_save_manager.get("last_error")))
	return saved
