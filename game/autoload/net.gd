extends Node
## Session networking over ENet (host-client). The host is peer 1 and is authoritative for
## the shift (timer, money, orders, AI agents, inventories). Each peer is authoritative for
## its own character's movement and basket swing, which keeps controls latency-free.
## Solo play uses OfflineMultiplayerPeer, so gameplay code runs the same path in both modes.

signal roster_changed
signal join_succeeded
signal join_failed(reason: String)
signal session_ended(reason: String)

const PORT := 7777
const MAX_PLAYERS := 4
const PROTOCOL := "ganh-0.2"

var roster := {}  # peer_id -> {"name": String, "slot": int, "char": String, "hat": int}
var online := false
var accepting := true


func _ready() -> void:
	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	multiplayer.connected_to_server.connect(_on_connected)
	multiplayer.connection_failed.connect(_on_connection_failed)
	multiplayer.server_disconnected.connect(_on_server_disconnected)
	start_solo(Save.data["name"])


func local_id() -> int:
	return multiplayer.get_unique_id()


func is_host() -> bool:
	return multiplayer.is_server()


func player_count() -> int:
	return roster.size()


func sorted_ids() -> Array:
	var ids := roster.keys()
	ids.sort()
	return ids


func start_solo(player_name: String) -> void:
	_close()
	roster = {1: _entry(player_name, 0, _my_char(), _my_hat())}
	roster_changed.emit()


func _my_char() -> String:
	return String(Save.profile().get("char", "character-female-c"))


func _my_hat() -> int:
	return int(Save.profile().get("hat", 0))


func _entry(player_name: String, slot: int, character: String, hat: int) -> Dictionary:
	if not Models.CHARACTERS.has(character):
		character = Models.CHARACTERS[slot % Models.CHARACTERS.size()]
	return {"name": _clean_name(player_name), "slot": slot, "char": character, "hat": clampi(hat, 0, Profile.HAT_COLORS.size() - 1)}


## Re-sends the local look after the profile changes (solo: applied directly).
func update_look() -> void:
	var id := local_id()
	if not roster.has(id):
		return
	if is_host():
		roster[id] = _entry(Save.data["name"], int(roster[id]["slot"]), _my_char(), _my_hat())
		if online:
			_set_roster.rpc(roster)
		roster_changed.emit()
	else:
		_update_look.rpc_id(1, Save.data["name"], _my_char(), _my_hat())


@rpc("any_peer", "reliable")
func _update_look(player_name: String, character: String, hat: int) -> void:
	var id := multiplayer.get_remote_sender_id()
	if not is_host() or not roster.has(id):
		return
	roster[id] = _entry(player_name, int(roster[id]["slot"]), character, hat)
	_set_roster.rpc(roster)
	roster_changed.emit()


func host(player_name: String, port: int = PORT) -> Error:
	_close()
	var peer := ENetMultiplayerPeer.new()
	var err := peer.create_server(port, MAX_PLAYERS - 1)
	if err != OK:
		return err
	multiplayer.multiplayer_peer = peer
	online = true
	accepting = true
	roster = {1: _entry(player_name, 0, _my_char(), _my_hat())}
	roster_changed.emit()
	return OK


func join(address: String, player_name: String, port: int = PORT) -> Error:
	_close()
	var peer := ENetMultiplayerPeer.new()
	var err := peer.create_client(address.strip_edges(), port)
	if err != OK:
		return err
	multiplayer.multiplayer_peer = peer
	online = true
	set_meta("pending_name", _clean_name(player_name))
	return OK


func leave() -> void:
	start_solo(Save.data["name"])


func _close() -> void:
	if multiplayer.multiplayer_peer and not (multiplayer.multiplayer_peer is OfflineMultiplayerPeer):
		multiplayer.multiplayer_peer.close()
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	online = false
	roster = {}


func _clean_name(n: String) -> String:
	n = n.strip_edges().left(14)
	return n if n != "" else "Người bán"


func _free_slot() -> int:
	var used := []
	for id in roster:
		used.append(roster[id]["slot"])
	for s in MAX_PLAYERS:
		if not used.has(s):
			return s
	return -1


# ---------------------------------------------------------------- callbacks
func _on_peer_connected(_id: int) -> void:
	pass


func _on_peer_disconnected(id: int) -> void:
	if is_host() and roster.has(id):
		roster.erase(id)
		_set_roster.rpc(roster)
		roster_changed.emit()


func _on_connected() -> void:
	_register.rpc_id(1, get_meta("pending_name", "Người bán"), PROTOCOL, _my_char(), _my_hat())


func _on_connection_failed() -> void:
	_close()
	start_solo(Save.data["name"])
	join_failed.emit("Không kết nối được tới phòng. Kiểm tra IP và chắc rằng chủ phòng đã mở phòng.")


func _on_server_disconnected() -> void:
	start_solo(Save.data["name"])
	session_ended.emit("Chủ phòng đã rời đi. Phiên chơi kết thúc.")


# ---------------------------------------------------------------- RPCs
@rpc("any_peer", "reliable")
func _register(player_name: String, protocol: String, character: String, hat: int) -> void:
	if not is_host():
		return
	var id := multiplayer.get_remote_sender_id()
	var reason := ""
	if protocol != PROTOCOL:
		reason = "Phiên bản game khác với chủ phòng."
	elif not accepting:
		reason = "Phòng đang trong ca bán, hãy thử lại sau."
	elif _free_slot() < 0:
		reason = "Phòng đã đủ %d người." % MAX_PLAYERS
	if reason != "":
		_rejected.rpc_id(id, reason)
		get_tree().create_timer(0.3).timeout.connect(func(): _kick(id))
		return
	roster[id] = _entry(player_name, _free_slot(), character, hat)
	_set_roster.rpc(roster)
	roster_changed.emit()


func _kick(id: int) -> void:
	if multiplayer.multiplayer_peer is ENetMultiplayerPeer:
		(multiplayer.multiplayer_peer as ENetMultiplayerPeer).disconnect_peer(id)


@rpc("authority", "reliable")
func _rejected(reason: String) -> void:
	_close()
	start_solo(Save.data["name"])
	join_failed.emit(reason)


@rpc("authority", "reliable")
func _set_roster(r: Dictionary) -> void:
	var first := not roster.has(local_id())
	roster = r
	roster_changed.emit()
	if first and roster.has(local_id()):
		join_succeeded.emit()
