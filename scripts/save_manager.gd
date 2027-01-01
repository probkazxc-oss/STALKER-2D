extends Node
## Versioned local save storage with a temporary write and one recoverable backup.

const SAVE_VERSION := 1
@export var save_path := "user://savegame.json"
var last_error := ""

func save_game(player_state: Node) -> bool:
	last_error = ""
	if player_state == null or not player_state.has_method("to_save_data") or not player_state.has_method("validate_save_data"):
		last_error = "Player save interface is unavailable."
		return false
	var player := player_state.get_parent()
	if player == null or not player.is_physics_processing():
		last_error = "A dead or inactive player cannot be saved."
		return false
	var player_data: Dictionary = player_state.call("to_save_data")
	if not bool(player_state.call("validate_save_data", player_data)):
		last_error = "Player state failed save validation."
		return false

	var payload := {"save_version": SAVE_VERSION, "player": player_data}
	var temporary_path := save_path + ".tmp"
	var backup_path := save_path + ".bak"
	var file := FileAccess.open(temporary_path, FileAccess.WRITE)
	if file == null:
		last_error = "Cannot open temporary save file: " + error_string(FileAccess.get_open_error())
		return false
	file.store_string(JSON.stringify(payload))
	file.flush()
	var write_error := file.get_error()
	file.close()
	if write_error != OK:
		last_error = "Writing temporary save failed: " + error_string(write_error)
		_remove_file(temporary_path)
		return false

	if FileAccess.file_exists(backup_path) and not _remove_file(backup_path):
		last_error = "Cannot rotate the previous backup save."
		_remove_file(temporary_path)
		return false
	var had_primary := FileAccess.file_exists(save_path)
	if had_primary and not _rename_file(save_path, backup_path):
		last_error = "Cannot move the previous save into backup."
		_remove_file(temporary_path)
		return false
	if not _rename_file(temporary_path, save_path):
		last_error = "Cannot publish the new save file."
		if had_primary and FileAccess.file_exists(backup_path):
			_rename_file(backup_path, save_path)
		_remove_file(temporary_path)
		return false
	last_error = ""
	return true

func load_game(player_state: Node) -> bool:
	last_error = ""
	if player_state == null or not player_state.has_method("validate_save_data") or not player_state.has_method("restore_save_data"):
		last_error = "Player restore interface is unavailable."
		return false
	for candidate in [save_path, save_path + ".bak"]:
		if not FileAccess.file_exists(candidate):
			continue
		var payload := _read_payload(candidate)
		if payload.is_empty():
			continue
		var version: Variant = payload.get("save_version", null)
		var player_data: Variant = payload.get("player", null)
		if not _is_integer_number(version) or int(version) != SAVE_VERSION:
			last_error = "Unsupported or invalid save version in " + candidate
			continue
		if typeof(player_data) != TYPE_DICTIONARY or not bool(player_state.call("validate_save_data", player_data)):
			last_error = "Save data failed validation in " + candidate
			continue
		if not bool(player_state.call("restore_save_data", player_data)):
			last_error = "Player rejected validated save data in " + candidate
			continue
		last_error = ""
		return true
	if last_error.is_empty():
		last_error = "No save file exists."
	return false

func _is_integer_number(value: Variant) -> bool:
	if typeof(value) != TYPE_INT and typeof(value) != TYPE_FLOAT:
		return false
	var number := float(value)
	return is_finite(number) and number == floorf(number)

func _read_payload(path: String) -> Dictionary:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		last_error = "Cannot read save file: " + path
		return {}
	var contents := file.get_as_text()
	file.close()
	var parsed: Variant = JSON.parse_string(contents)
	if typeof(parsed) != TYPE_DICTIONARY:
		last_error = "Save file contains invalid JSON: " + path
		return {}
	return parsed

func _rename_file(from_path: String, to_path: String) -> bool:
	return DirAccess.rename_absolute(ProjectSettings.globalize_path(from_path), ProjectSettings.globalize_path(to_path)) == OK

func _remove_file(path: String) -> bool:
	if not FileAccess.file_exists(path):
		return true
	return DirAccess.remove_absolute(ProjectSettings.globalize_path(path)) == OK
