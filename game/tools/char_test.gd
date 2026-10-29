extends Node3D
## Dev tool: close-up of animated characters and props.

func _ready() -> void:
	var anims := ["idle", "walk", "sit", "sprint", "emote-yes", "holding-both"]
	for i in anims.size():
		var c := CharacterModel.new(Models.CHARACTERS[i], 1.45)
		c.position = Vector3(i * 1.4, 0, 0)
		add_child(c)
		c.play(anims[i])
		var l := Label3D.new()
		l.text = anims[i]
		l.position = c.position + Vector3(0, -0.2, 0.6)
		l.modulate = Color.BLACK
		add_child(l)
	var rng := RandomNumberGenerator.new()
	for k in 3:
		var cu := Customer.new()
		cu.setup(k, Vector3(k * 1.6, 0, 2.0), rng)
		add_child(cu)
	var s := Models.fitted_path("res://assets/polypizza/scooter_blue.glb", 1.9)
	s.position = Vector3(2, 0, -2.5)
	add_child(s)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color("e8e0d0")
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color.WHITE
	env.environment.ambient_light_energy = 0.5
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, -30, 0)
	add_child(sun)
	var cam := Camera3D.new()
	cam.position = Vector3(3.5, 6.0, 7.5)
	add_child(cam)
	cam.look_at(Vector3(2.5, 0.6, 1.5))
	await get_tree().create_timer(1.2).timeout
	for cu in get_children():
		if cu is Customer:
			var ch: CharacterModel = cu._character
			print(cu.name, ' meta=', cu.get_meta('character'), ' rot=', cu.rotation, ' anim=', ch.anim.current_animation if ch.anim else 'none', ' basis=', ch.global_basis.get_euler())
	get_viewport().get_texture().get_image().save_png("/tmp/opencode/chars.png")
	get_tree().quit()
