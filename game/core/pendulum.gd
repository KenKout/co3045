class_name SwingPendulum
extends RefCounted
## Spherical pendulum hanging from an accelerating pivot, small-coupling approximation:
## the swing is split into two independent planar pendulums along world X and world Z.
##
##   theta'' = -(g / L) * sin(theta) - (a / L) * cos(theta) - c * theta'
##
## theta: swing angle from vertical (rad), a: pivot acceleration along that axis (m/s^2),
## L: rope length (m), c: linear damping (1/s). Integrated with semi-implicit Euler
## using fixed sub-steps so the result does not depend on frame rate.

const G := 9.81
const SUBSTEPS := 4

var theta := Vector2.ZERO  # x = world X axis, y = world Z axis
var omega := Vector2.ZERO
var length := 0.6
var damping := 1.3


func _init(rope_length: float = 0.6, damping_coef: float = 1.3) -> void:
	length = rope_length
	damping = damping_coef


## pivot_accel: horizontal pivot acceleration in world space (x, z).
func step(pivot_accel: Vector2, dt: float, damping_override: float = -1.0) -> void:
	var c := damping if damping_override < 0.0 else damping_override
	var h := dt / SUBSTEPS
	var k := G / length
	for _i in SUBSTEPS:
		var alpha := Vector2(
			-k * sin(theta.x) - (pivot_accel.x / length) * cos(theta.x) - c * omega.x,
			-k * sin(theta.y) - (pivot_accel.y / length) * cos(theta.y) - c * omega.y
		)
		omega += alpha * h
		theta += omega * h


## Instant change of pivot velocity (e.g. being hit by a motorbike), in m/s.
func apply_velocity_kick(dv: Vector2) -> void:
	omega.x -= dv.x / length * cos(theta.x)
	omega.y -= dv.y / length * cos(theta.y)


func angle_deg() -> float:
	return rad_to_deg(theta.length())


func reset() -> void:
	theta = Vector2.ZERO
	omega = Vector2.ZERO


## Natural period of small oscillations: T = 2*pi*sqrt(L/g).
func period() -> float:
	return TAU * sqrt(length / G)
