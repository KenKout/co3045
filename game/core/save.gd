extends Node
## Persistent progress and settings in user://save.json.

const PATH := "user://save.json"

var data := {
	"stars": {},
	"settings": {"master": 0.8, "music": 0.6, "sfx": 0.9, "shake": true},
	"name": "",
	"last_ip": "127.0.0.1",
	# Host-owned world: in co-op the room plays in the host's world (wallet, upgrades, calendar).
	"world": new_world(),
}


static func new_world() -> Dictionary:
	return {"day": 1, "wallet": 0, "earned_total": 0, "upgrades": {}, "challenges": {}}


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


# ---------------------------------------------------------------- world (wallet, upgrades, days)
func world() -> Dictionary:
	return data["world"]


func wallet() -> int:
	return int(world()["wallet"])


func day() -> int:
	return int(world()["day"])


func upgrade_tiers() -> Dictionary:
	return world()["upgrades"]


func upgrade_tier(id: String) -> int:
	return int(upgrade_tiers().get(id, 0))


func challenges_done(level_id: int) -> Array:
	return world()["challenges"].get(str(level_id), [])


## Returns false if the upgrade is maxed or the wallet is short.
func buy_upgrade(id: String) -> bool:
	if not try_buy(world(), id):
		return false
	save_data()
	return true


static func try_buy(w: Dictionary, id: String) -> bool:
	if not Balance.UPGRADES.has(id):
		return false
	var tier := int(w["upgrades"].get(id, 0))
	var cost := Balance.upgrade_cost(id, tier)
	if cost < 0 or int(w["wallet"]) < cost:
		return false
	w["wallet"] = int(w["wallet"]) - cost
	w["upgrades"][id] = tier + 1
	return true


## Challenges in `met` not yet recorded for this level.
static func new_challenges(w: Dictionary, level_id: int, met: Array) -> Array:
	var done: Array = w["challenges"].get(str(level_id), [])
	var fresh := []
	for id in met:
		if not done.has(id):
			fresh.append(id)
	return fresh


## End of a shift in this world: bank the profit and challenge bonuses, record challenges,
## and move the calendar to the next day.
static func close_day(w: Dictionary, level_id: int, wallet_gain: int, fresh: Array) -> void:
	w["wallet"] = int(w["wallet"]) + wallet_gain
	w["earned_total"] = int(w["earned_total"]) + wallet_gain
	var key := str(level_id)
	var done: Array = w["challenges"].get(key, []).duplicate()
	for id in fresh:
		if not done.has(id):
			done.append(id)
	w["challenges"][key] = done
	w["day"] = int(w["day"]) + 1


func record_shift(level_id: int, wallet_gain: int, fresh: Array) -> void:
	close_day(world(), level_id, wallet_gain, fresh)
	save_data()


func setting(key: String):
	return data["settings"][key]


func set_setting(key: String, value) -> void:
	data["settings"][key] = value
	save_data()
