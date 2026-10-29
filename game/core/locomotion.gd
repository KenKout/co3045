class_name Locomotion
extends RefCounted
## Carrier movement rules shared by the player node and the headless balance simulation.


static func target_speed(running: bool, bracing: bool) -> float:
	if bracing:
		return Balance.BRACE_SPEED
	return Balance.RUN_SPEED if running else Balance.WALK_SPEED


## Moves velocity (x, z) toward the input direction with a capped acceleration.
static func step_velocity(v: Vector2, input_dir: Vector2, running: bool, bracing: bool, dt: float) -> Vector2:
	var target := input_dir.limit_length(1.0) * target_speed(running, bracing)
	var accel := Balance.RUN_ACCEL if running and not bracing else Balance.WALK_ACCEL
	if target.length() < v.length() - 0.01:
		# Stopping from a run is harder on the baskets than stopping from a walk.
		accel = Balance.RUN_DECEL if v.length() > Balance.WALK_SPEED + 0.2 else Balance.DECEL
	return v + (target - v).limit_length(accel * dt)


static func yaw_of(dir: Vector2) -> float:
	return atan2(-dir.x, -dir.y)


## Turns the body toward its velocity at a capped rate (rad/s).
static func step_yaw(yaw: float, v: Vector2, dt: float, bracing: bool = false) -> float:
	if v.length() < 0.3:
		return yaw
	var diff := wrapf(yaw_of(v) - yaw, -PI, PI)
	var rate := Balance.BRACE_TURN_RATE if bracing else Balance.TURN_RATE
	return yaw + clampf(diff, -rate * dt, rate * dt)
