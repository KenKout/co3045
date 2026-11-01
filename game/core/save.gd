extends Node
## Persistent progress and settings in user://save.json.

const PATH := "user://save.json"

## Save file in use; automated tests pass --save=<path> so they never touch the real save.
var path := PATH

var data := {
	"stars": {},
	"settings": {"master": 0.8, "music": 0.6, "sfx": 0.9, "shake": true, "guide_arrow": true},
	"name": "",
	"last_ip": "127.0.0.1",
	# Host-owned world: in co-op the room plays in the host's world (wallet, upgrades, calendar).
	"world": new_world(),
	# Personal: look, lifetime stats, badges. Never shared with the room.
	"profile": Profile.new_profile(),
}


static func new_world() -> Dictionary:
	# phase: "morning" (a shift can start) or "evening" (sold today; sleep to start the next day)
	return {"day": 1, "phase": "morning", "seed": randi() % 1000000, "friends": {}, "wallet": 0, "earned_total": 0, "upgrades": {}, "challenges": {}}


func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--save="):
			path = arg.trim_prefix("--save=")
	load_data()


func load_data() -> void:
	if not FileAccess.file_exists(path):
		return
	var f := FileAccess.open(path, FileAccess.READ)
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
	var f := FileAccess.open(path, FileAccess.WRITE)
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


## End of a shift in this world: bank the profit and challenge bonuses, record challenges.
## The day ends in the evening; sleeping (next_day) starts the next one.
static func close_day(w: Dictionary, level_id: int, wallet_gain: int, fresh: Array) -> void:
	w["wallet"] = int(w["wallet"]) + wallet_gain
	w["earned_total"] = int(w["earned_total"]) + wallet_gain
	var key := str(level_id)
	var done: Array = w["challenges"].get(key, []).duplicate()
	for id in fresh:
		if not done.has(id):
			done.append(id)
	w["challenges"][key] = done
	w["phase"] = "evening"


static func next_day(w: Dictionary) -> void:
	w["day"] = int(w["day"]) + 1
	w["phase"] = "morning"


func record_shift(level_id: int, wallet_gain: int, fresh: Array) -> void:
	close_day(world(), level_id, wallet_gain, fresh)
	save_data()


func sleep() -> void:
	next_day(world())
	save_data()


func phase() -> String:
	return String(world().get("phase", "morning"))


# ---------------------------------------------------------------- personal profile
func profile() -> Dictionary:
	return data["profile"]


func record_profile_shift(entry: Dictionary) -> void:
	Profile.record_shift(profile(), entry)
	save_data()


func add_play_time(seconds: float) -> void:
	profile()["play_time"] = float(profile().get("play_time", 0.0)) + seconds


## The local vendor's look (PlayerLook), migrated from the old {"char", "hat"} fields.
func look() -> Dictionary:
	var p := profile()
	if not p.has("look"):
		p["look"] = PlayerLook.sanitize(p)
		p.erase("char")
		p.erase("hat")
	return PlayerLook.sanitize(p["look"])


func set_look(v: Dictionary) -> void:
	profile()["look"] = PlayerLook.sanitize(v)
	save_data()


func setting(key: String):
	return data["settings"][key]


func set_setting(key: String, value) -> void:
	data["settings"][key] = value
	save_data()
