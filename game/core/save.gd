extends Node
## Persistent progress and settings in user://save.json.

const PATH := "user://save.json"

var data := {
	"stars": {},
	"settings": {"master": 0.8, "music": 0.6, "sfx": 0.9, "shake": true},
	"name": "",
	"last_ip": "127.0.0.1",
}


func _ready() -> void:
	load_data()


func load_data() -> void:
	if not FileAccess.file_exists(PATH):
		return
	var f := FileAccess.open(PATH, FileAccess.READ)
	if f == null:
		return
	var parsed = JSON.parse_string(f.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY:
		push_warning("save.json is corrupt; using defaults")
		return
	for k in parsed:
		if data.has(k) and typeof(parsed[k]) == typeof(data[k]):
			if typeof(data[k]) == TYPE_DICTIONARY:
				data[k].merge(parsed[k], true)
			else:
				data[k] = parsed[k]


func save_data() -> void:
	var f := FileAccess.open(PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(data, "  "))


func stars(level_id: int) -> int:
	return int(data["stars"].get(str(level_id), 0))


func record_stars(level_id: int, n: int) -> void:
	if n > stars(level_id):
		data["stars"][str(level_id)] = n
		save_data()


func is_unlocked(level_id: int) -> bool:
	return level_id == 0 or stars(level_id - 1) > 0


func setting(key: String):
	return data["settings"][key]


func set_setting(key: String, value) -> void:
	data["settings"][key] = value
	save_data()
