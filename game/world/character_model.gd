class_name CharacterModel
extends Node3D
## Animated Kenney "Mini Characters" model with simple locomotion blending.
## The models face +Z; this wrapper turns them to face -Z (the game's forward axis).

const BLEND := 0.15
const LOOPING := ["idle", "walk", "sprint", "sit", "drive", "holding-both", "crouch"]

var model_name := "character-male-b"
var height := 1.5
var anim: AnimationPlayer
var _current := ""
var _oneshot := 0.0


func _init(character: String = "character-male-b", height_m: float = 1.5) -> void:
	model_name = character
	height = height_m


func _ready() -> void:
	var inst := Models.fitted("mini-characters", model_name, height, true)
	inst.rotation.y = PI
	add_child(inst)
	anim = inst.find_child("AnimationPlayer", true, false)
	if anim:
		for n in LOOPING:
			if anim.has_animation(n):
				anim.get_animation(n).loop_mode = Animation.LOOP_LINEAR
		play("idle")


func play(name_: String, speed := 1.0) -> void:
	if anim == null or not anim.has_animation(name_):
		return
	anim.speed_scale = speed
	if name_ == _current:
		return
	_current = name_
	anim.play(name_, BLEND)


## Picks idle / walk / sprint from planar speed (m/s); playback speed follows ground speed.
func locomote(speed: float, dt: float) -> void:
	if _oneshot > 0.0:
		_oneshot -= dt
		return
	if speed < 0.25:
		play("idle")
	elif speed < 4.2:
		play("walk", clampf(speed / 2.4, 0.6, 1.6))
	else:
		play("sprint", clampf(speed / 5.0, 0.8, 1.4))


## Plays a non-looping animation (e.g. "emote-yes", "pick-up") then returns to locomotion.
func emote(name_: String, duration := 0.9) -> void:
	if anim and anim.has_animation(name_):
		_current = ""
		play(name_)
		_oneshot = duration
