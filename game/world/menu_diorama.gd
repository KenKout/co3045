extends Node3D
## Live 3D backdrop for menus: the Chợ Sáng map with stalls and idle characters,
## seen through a slowly drifting camera.

var _cam: Camera3D
var _t := 0.0
var _walker: CharacterModel
var _walk_from := Vector3.ZERO
var _walk_to := Vector3.ZERO


func _ready() -> void:
	var cfg := Levels.get_level(1)
	var map: Array = cfg["map"]
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("f6d8a8")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("c9d6ec")
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-38, -55, 0)
	sun.light_color = Color("ffd9a8")
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 40.0
	if RenderingServer.get_current_rendering_method() != "gl_compatibility":
		env.ambient_light_energy = 0.32
		sun.light_energy = 1.1
		env.ssao_enabled = true
		env.ssao_intensity = 1.6
		env.glow_enabled = true
		env.glow_intensity = 0.25
		env.adjustment_enabled = true
		env.adjustment_saturation = 1.12
	else:
		env.ambient_light_energy = 0.12
		sun.light_energy = 0.4
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	add_child(sun)
	MapBuilder.build(self, map, false, rng, true)
	var stall_items := {"a": "banh_mi", "b": "trung", "c": "che"}
	var n := 0
	for y in map.size():
		for x in map[y].length():
			var ch: String = map[y][x]
			var p := Levels.tile_to_world(x, y)
			if stall_items.has(ch):
				var s := Stall.new()
				s.setup(n, stall_items[ch], p, false)
				add_child(s)
				n += 1
			elif ch == "C":
				var c := CharacterModel.new(Models.CHARACTERS[(x + y) % Models.CHARACTERS.size()], 1.35)
				c.position = p
				c.rotation.y = PI + rng.randf_range(-0.6, 0.6)
				add_child(c)
	# a vendor strolling with a shoulder pole along the middle avenue
	_walk_from = Levels.tile_to_world(2, 7)
	_walk_to = Levels.tile_to_world(21, 7)
	_walker = CharacterModel.new("character-female-c", 1.45)
	add_child(_walker)
	var hat := Mat.cyl(0.0, 0.5, 0.3, Color("ecd9a0"), Vector3(0, 1.5, 0.02), 12)
	_walker.add_child(hat)
	var pole := Mat.cyl(0.035, 0.035, 1.86, Color("c8a165"), Vector3(0.24, 0.92, 0), 6)
	pole.rotation.x = PI / 2
	_walker.add_child(pole)
	for z in [-0.85, 0.85]:
		var b := Models.fitted("food-kit", "steamer", 0.46)
		b.position = Vector3(0.24, 0.2, z)
		_walker.add_child(b)
	_cam = Camera3D.new()
	_cam.fov = 45.0
	add_child(_cam)
	_process(0.0)


func _process(dt: float) -> void:
	_t += dt
	var k := fmod(_t / 14.0, 2.0)
	var f := k if k < 1.0 else 2.0 - k
	_walker.position = _walk_from.lerp(_walk_to, f)
	_walker.rotation.y = -PI / 2 if k < 1.0 else PI / 2
	_walker.locomote(1.6, dt)
	var focus := Vector3(30.0 + sin(_t * 0.05) * 8.0, 0.0, 14.0)
	_cam.position = focus + Vector3(-9.0, 9.5, 13.0)
	_cam.look_at(focus + Vector3(-4.0, 0, 0), Vector3.UP)
