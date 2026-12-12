class_name FamilySave
extends RefCounted
## Saves and loads a FamilyState as one JSON file in the app's private storage (user://). Nothing is sent anywhere.
## A save is written to a temporary file first and the previous save is kept as ".bak", so a crash while saving
## cannot destroy the family.

const DEFAULT_PATH := "user://family_save.json"

static var last_error: String = ""


## Returns OK (0) on success, otherwise a Godot Error code; last_error then says what went wrong.
static func save(family: FamilyState, path: String = DEFAULT_PATH) -> int:
	last_error = ""
	if family == null:
		last_error = "no family to save"
		return ERR_INVALID_PARAMETER
	var text: String = JSON.stringify(family.to_dict(), "\t", true, true)
	var tmp_path: String = path + ".tmp"
	var out_file: FileAccess = FileAccess.open(tmp_path, FileAccess.WRITE)
	if out_file == null:
		var open_error: int = FileAccess.get_open_error()
		last_error = "cannot write %s (error %d)" % [tmp_path, open_error]
		return open_error
	out_file.store_string(text)
	out_file.close()
	if FileAccess.file_exists(path):
		DirAccess.copy_absolute(path, path + ".bak")
		DirAccess.remove_absolute(path)
	var rename_error: int = DirAccess.rename_absolute(tmp_path, path)
	if rename_error != OK:
		last_error = "cannot move the new save into place (error %d)" % rename_error
		return rename_error
	return OK


## Returns the family, or null (last_error says why). Does not fall back to the backup; see load_with_backup().
static func load_family(path: String = DEFAULT_PATH) -> FamilyState:
	last_error = ""
	if not FileAccess.file_exists(path):
		last_error = "no save file at %s" % path
		return null
	var in_file: FileAccess = FileAccess.open(path, FileAccess.READ)
	if in_file == null:
		last_error = "cannot read %s (error %d)" % [path, FileAccess.get_open_error()]
		return null
	var text: String = in_file.get_as_text()
	in_file.close()
	var json := JSON.new()
	var parse_error: int = json.parse(text)
	if parse_error != OK:
		last_error = "the save is not valid JSON (line %d: %s)" % [json.get_error_line(), json.get_error_message()]
		return null
	if not (json.data is Dictionary):
		last_error = "the save does not contain a family"
		return null
	var data: Dictionary = json.data
	var family: FamilyState = FamilyState.from_dict(data)
	if family == null:
		last_error = FamilyState.last_error
	return family


## Tries the main save, then the backup written by the previous save().
static func load_with_backup(path: String = DEFAULT_PATH) -> FamilyState:
	var family: FamilyState = load_family(path)
	if family != null:
		return family
	var main_error: String = last_error
	family = load_family(path + ".bak")
	if family == null:
		last_error = "main save: %s; backup: %s" % [main_error, last_error]
	return family


static func exists(path: String = DEFAULT_PATH) -> bool:
	return FileAccess.file_exists(path)


static func delete_save(path: String = DEFAULT_PATH) -> void:
	for p in [path, path + ".bak", path + ".tmp"]:
		if FileAccess.file_exists(str(p)):
			DirAccess.remove_absolute(str(p))
