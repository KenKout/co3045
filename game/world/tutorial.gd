extends RefCounted
## Step-by-step coaching for the tutorial level. Each step completes on an observable
## player action, so the player learns by doing rather than by reading.

var level: Node
var step := 0
var _flags := {}
var _start_pos := Vector3.ZERO
var _done_timer := 0.0

const STEPS := [
	{"text": "Dùng W A S D (hoặc phím mũi tên) để đi.", "key": "move"},
	{"text": "Tới sạp Bánh mì: E bỏ vào thúng trước, R bỏ vào thúng sau. Mỗi thúng một ổ.", "key": "load2"},
	{"text": "Khách có dấu vàng đang chờ. Đứng cạnh họ và bấm E để giao.", "key": "delivered"},
	{"text": "Giữ Shift để chạy. Xem thanh lắc: vạch đỏ là ngưỡng đổ hàng.", "key": "ran"},
	{"text": "Giữ Space để giữ thăng bằng: đi chậm, thúng hết lắc.", "key": "braced"},
	{"text": "Hai thúng lệch thì thúng nhẹ dễ đổ. Đứng yên, bấm Q để chuyển một món sang thúng kia.", "key": "shifted"},
	{"text": "Bạn đã biết gánh! Kiếm đủ chỉ tiêu trước khi hết ca.", "key": "end"},
]


func _init(owner_level: Node) -> void:
	level = owner_level
	var p: Player = level.local_player()
	if p:
		_start_pos = p.global_position


func note(event: String) -> void:
	_flags[event] = true


func text() -> String:
	return STEPS[step]["text"]


func progress() -> String:
	return "%d/%d" % [mini(step + 1, STEPS.size()), STEPS.size()]


func is_last() -> bool:
	return step == STEPS.size() - 1


func update(dt: float) -> void:
	var p: Player = level.local_player()
	if p == null or is_last():
		_done_timer += dt
		return
	var ok := false
	match STEPS[step]["key"]:
		"move":
			ok = p.distance > 4.0
		"load2":
			ok = not p.carrier.baskets[0].is_empty() and not p.carrier.baskets[1].is_empty()
		"delivered":
			ok = _flags.has("delivered")
		"ran":
			ok = p.run_time > 1.5 or _flags.has("spill")
		"braced":
			ok = p.brace_time > 1.5
		"shifted":
			ok = _flags.has("shifted")
	if ok:
		step += 1
		Audio.play("order", 0.0, -4.0)


func visible() -> bool:
	return not is_last() or _done_timer < 6.0
