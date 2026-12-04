class_name SaveBackend
extends RefCounted
## Abstract key/value text storage used by SaveManager.
## Implement a subclass (e.g. an iCloud key-value or CloudKit backend) to add cloud saves
## without touching any gameplay code. All methods must be synchronous-safe; a cloud
## backend should mirror to local storage and sync in the background.


## Returns the stored text, or "" if missing/unreadable. `from_backup` reads the previous good copy.
func read_text(_key: String, _from_backup: bool = false) -> String:
	return ""


## Atomically writes text. Returns true on success.
func write_text(_key: String, _text: String) -> bool:
	return false


func exists(_key: String) -> bool:
	return false


## Deletes the key completely, including any backup.
func remove(_key: String) -> void:
	pass


## Moves an unreadable primary file aside so it is never loaded again but can be inspected.
func quarantine(_key: String) -> void:
	pass
