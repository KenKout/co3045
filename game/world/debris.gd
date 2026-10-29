class_name Debris
extends RigidBody3D
## A spilled item: simulated by the physics engine (Jolt), visual only, removed after a while.

const LIFETIME := 4.0

var _age := 0.0


static func spawn(parent: Node, item_id: String, pos: Vector3, launch: Vector3) -> Debris:
	var d := Debris.new()
	d.collision_layer = MapBuilder.LAYER_DEBRIS
	d.collision_mask = MapBuilder.LAYER_WORLD | MapBuilder.LAYER_DEBRIS
	d.mass = maxf(0.1, Balance.ITEMS[item_id]["mass"])
	var pm := PhysicsMaterial.new()
	pm.bounce = 0.35
	pm.friction = 0.8
	d.physics_material_override = pm
	var cs := CollisionShape3D.new()
	var sh := SphereShape3D.new()
	sh.radius = 0.09
	cs.shape = sh
	d.add_child(cs)
	d.add_child(ItemMesh.make(item_id))
	parent.add_child(d)
	d.global_position = pos
	d.linear_velocity = launch
	d.angular_velocity = Vector3(randf_range(-8, 8), randf_range(-8, 8), randf_range(-8, 8))
	return d


func _physics_process(dt: float) -> void:
	_age += dt
	if _age > LIFETIME - 0.6:
		scale = Vector3.ONE * maxf(0.01, (LIFETIME - _age) / 0.6)
	if _age > LIFETIME:
		queue_free()
