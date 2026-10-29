extends Node3D
## Dev tool: renders every model of one asset folder in a grid and prints its bounds.
## godot --path game res://tools/gallery.tscn -- --dir=res://assets/kenney/food-kit --shot=/tmp/x.png

func _ready() -> void:
	var args := {}
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else "1"
	var dir: String = args.get("dir", "res://assets/kenney/food-kit")
	var files := []
	for f in DirAccess.get_files_at(dir):
		if f.ends_with(".glb"):
			files.append(f)
	files.sort()
	var cols := int(ceil(sqrt(files.size())))
	var spacing := float(args.get("spacing", "3"))
	var i := 0
	for f in files:
		var inst: Node3D = load(dir + "/" + f).instantiate()
		add_child(inst)
		var aabb := _aabb(inst)
		inst.position = Vector3((i % cols) * spacing, 0, (i / cols) * spacing)
		print("%s size=%s min=%s" % [f, aabb.size.snappedf(0.01), aabb.position.snappedf(0.01)])
		var l := Label3D.new()
		l.text = f.get_basename()
		l.font_size = 48
		l.pixel_size = 0.004 * spacing
		l.position = inst.position + Vector3(0, -0.05, spacing * 0.4)
		l.rotation_degrees.x = -60
		l.modulate = Color.BLACK
		add_child(l)
		i += 1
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
	var w := cols * spacing
	cam.position = Vector3(w / 2.0 - spacing / 2.0, w * 0.75, w * 1.05)
	add_child(cam)
	cam.look_at(Vector3(w / 2.0 - spacing / 2.0, 0, w / 2.0 - spacing / 2.0))
	await get_tree().create_timer(1.5).timeout
	if args.has("shot"):
		get_viewport().get_texture().get_image().save_png(args["shot"])
	get_tree().quit()


func _aabb(n: Node) -> AABB:
	var out := AABB()
	var first := true
	for c in n.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = c
		var b: AABB = mi.global_transform * mi.get_aabb() if mi.is_inside_tree() else mi.get_aabb()
		if first:
			out = b
			first = false
		else:
			out = out.merge(b)
	return out
