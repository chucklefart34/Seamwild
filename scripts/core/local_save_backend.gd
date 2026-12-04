class_name LocalSaveBackend
extends SaveBackend
## Stores each key as user://saves/<key>.json.
## Writes are crash-safe: write .tmp -> copy old file to .bak -> replace primary with .tmp.

const ROOT: String = "user://saves/"


func _init() -> void:
	var err: Error = DirAccess.make_dir_recursive_absolute(ROOT)
	if err != OK and err != ERR_ALREADY_EXISTS:
		push_error("LocalSaveBackend: cannot create %s (error %d)" % [ROOT, err])


func _path(key: String) -> String:
	return ROOT + key + ".json"


func exists(key: String) -> bool:
	return FileAccess.file_exists(_path(key))


func read_text(key: String, from_backup: bool = false) -> String:
	var path: String = _path(key) + (".bak" if from_backup else "")
	if not FileAccess.file_exists(path):
		return ""
	var file: FileAccess = FileAccess.open(path, FileAccess.READ)
	if file == null:
		push_warning("LocalSaveBackend: cannot open %s (error %d)" % [path, FileAccess.get_open_error()])
		return ""
	var text: String = file.get_as_text()
	file.close()
	return text


func write_text(key: String, text: String) -> bool:
	var path: String = _path(key)
	var tmp_path: String = path + ".tmp"
	var bak_path: String = path + ".bak"

	var file: FileAccess = FileAccess.open(tmp_path, FileAccess.WRITE)
	if file == null:
		push_error("LocalSaveBackend: cannot write %s (error %d)" % [tmp_path, FileAccess.get_open_error()])
		return false
	file.store_string(text)
	file.flush()
	file.close()

	if FileAccess.file_exists(path):
		DirAccess.copy_absolute(path, bak_path)
		DirAccess.remove_absolute(path)

	var err: Error = DirAccess.rename_absolute(tmp_path, path)
	if err != OK:
		push_error("LocalSaveBackend: cannot finalize %s (error %d)" % [path, err])
		return false
	return true


func remove(key: String) -> void:
	# Removes primary, backup and temp so a deleted save (e.g. an ended run) can't be restored.
	var path: String = _path(key)
	for p: String in [path, path + ".bak", path + ".tmp"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(p)


func quarantine(key: String) -> void:
	var path: String = _path(key)
	if not FileAccess.file_exists(path):
		return
	var stamp: int = int(Time.get_unix_time_from_system())
	var target: String = "%s.%d.corrupt" % [path, stamp]
	DirAccess.rename_absolute(path, target)
	push_warning("LocalSaveBackend: quarantined unreadable save to %s" % target)
