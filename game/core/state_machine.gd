class_name StateMachine
extends RefCounted
## Minimal finite-state machine. States are names; behaviour lives on the owner as
## methods named _enter_<state>, _update_<state>(dt) and _exit_<state>.

signal changed(from: StringName, to: StringName)

var owner: Object
var current: StringName = &""
var time_in_state := 0.0


func _init(state_owner: Object) -> void:
	owner = state_owner


func start(state: StringName) -> void:
	current = state
	time_in_state = 0.0
	_call("_enter_", state)


func go(state: StringName) -> void:
	if state == current:
		return
	var prev := current
	_call("_exit_", prev)
	current = state
	time_in_state = 0.0
	_call("_enter_", state)
	changed.emit(prev, state)


func update(dt: float) -> void:
	time_in_state += dt
	var m := "_update_" + String(current)
	if owner.has_method(m):
		owner.call(m, dt)


func is_in(state: StringName) -> bool:
	return current == state


func _call(prefix: String, state: StringName) -> void:
	var m := prefix + String(state)
	if owner.has_method(m):
		owner.call(m)
