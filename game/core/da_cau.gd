class_name DaCau
extends RefCounted
## Đá cầu (shuttlecock kicking), the Xóm trọ mini-game. The cầu flies up after each kick and
## falls back; kick (Space / E) while it is low, in the foot zone, to keep it in the air. Each
## kick makes it fall faster. Kicking too early, or letting it land, ends the round.
## Pure simulation so it can be unit-tested; ui/da_cau_screen.gd draws it.

## Height is 0 (ground) .. 1 (top of the screen).
const ZONE := 0.2
const LAUNCH := Vector2(1.9, 2.25)  # upward speed range after a kick (height units / s)
const GRAVITY := 3.0
const SPEEDUP := 0.06  # gravity grows by this fraction per kick
## Reward: k per kick, once per day for the host's wallet, capped.
const REWARD_PER_KICK := 2
const REWARD_CAP := 60

var height := 0.0
var velocity := 0.0
var kicks := 0
var over := false
var reason := ""
var _rng := RandomNumberGenerator.new()


func _init(seed_value: int = 0) -> void:
	_rng.seed = seed_value
	height = ZONE * 0.6
	velocity = LAUNCH.x  # the first toss


func gravity() -> float:
	return GRAVITY * (1.0 + SPEEDUP * kicks)


func step(dt: float) -> void:
	if over:
		return
	velocity -= gravity() * dt
	height = minf(1.0, height + velocity * dt)
	if height <= 0.0:
		height = 0.0
		over = true
		reason = "Cầu rơi xuống đất!"


## The player kicks. Returns true if it was a good kick.
func kick() -> bool:
	if over:
		return false
	if height > ZONE or velocity > 0.0:
		over = true
		reason = "Đá hụt, cầu còn ở trên cao!" if height > ZONE else "Đá hụt rồi!"
		return false
	kicks += 1
	velocity = _rng.randf_range(LAUNCH.x, LAUNCH.y)
	return true


static func reward(n: int) -> int:
	return mini(REWARD_CAP, n * REWARD_PER_KICK)
