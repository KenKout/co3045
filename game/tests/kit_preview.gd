extends Node3D
## Renders a row of custom vendor looks next to a plain Kenney model, for checking the look by eye.
## xvfb-run godot --path game res://tests/kit_preview.tscn -- --shot=/tmp/x.png

func _ready() -> void:
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color("f6d8a8")
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color("c9d6ec")
	env.environment.ambient_light_energy = 0.5
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, -30, 0)
	add_child(sun)
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var looks: Array = [PlayerLook.DEFAULT, {"head": 6, "body": 8, "skin": 1, "hair": 0, "top": 3, "bottom": 1, "shoes": 1},
		{"head": 0, "body": 5, "skin": 4, "hair": 3, "top": 5, "bottom": 2, "shoes": 2},
		{"head": 9, "body": 0, "skin": 0, "hair": 4, "top": 4, "bottom": 9, "shoes": 1},
		{"head": 3, "body": 10, "skin": 3, "hair": 7, "top": 6, "bottom": 3, "shoes": 0}]
	for i in looks.size():
		var c := CharacterModel.from_look(looks[i], 1.45)
		c.position = Vector3(-3.0 + i * 1.2, 0, 0)
		c.rotation.y = PI
		add_child(c)
		c.play("idle")
	var k := CharacterModel.new("character-female-c", 1.45)
	k.position = Vector3(3.0, 0, 0)
	k.rotation.y = PI
	add_child(k)
	var cam := Camera3D.new()
	cam.position = Vector3(0, 1.3, 3.6) if not Game.cli.has("top") else Vector3(0, 9.0, 7.5)
	add_child(cam)
	cam.look_at(Vector3(0, 0.8, 0))
	cam.make_current()
	await get_tree().create_timer(1.0).timeout
	var shot: String = Game.cli.get("shot", "/tmp/opencode/kit.png")
	get_viewport().get_texture().get_image().save_png(shot)
	get_tree().quit()
