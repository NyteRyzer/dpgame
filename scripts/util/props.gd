extends RefCounted
## Places glTF models from the asset packs (Downtown City MegaKit, Sci-Fi
## Essentials Kit), with optional box collision fitted to the model bounds.

const B := preload("res://scripts/util/builder.gd")

static var _scenes := {}
static var _aabbs := {}


static func available(name: String) -> bool:
	return ResourceLoader.exists(path_of(name))


static func path_of(name: String) -> String:
	for dir: String in ["res://assets/city/", "res://assets/scifi/"]:
		var p := dir + name + ".gltf"
		if ResourceLoader.exists(p):
			return p
	return ""


static func _scene(name: String) -> PackedScene:
	if not _scenes.has(name):
		var p := path_of(name)
		_scenes[name] = load(p) if p != "" else null
	return _scenes[name]


## Model-space bounds of every mesh in the model.
static func bounds(name: String) -> AABB:
	if _aabbs.has(name):
		return _aabbs[name]
	var inst: Node3D = _scene(name).instantiate()
	var box := AABB()
	var first := true
	for mi in inst.find_children("*", "MeshInstance3D", true, false):
		var t: Transform3D = Transform3D.IDENTITY
		var n: Node = mi
		while n != inst and n is Node3D:
			t = (n as Node3D).transform * t
			n = n.get_parent()
		var b: AABB = t * (mi as MeshInstance3D).get_aabb()
		box = b if first else box.merge(b)
		first = false
	inst.free()
	_aabbs[name] = box
	return box


## Places a model. With `layer` > 0 a StaticBody3D with a fitted box is added.
## Returns the model root, or null when the asset is missing.
static func place(parent: Node, name: String, pos: Vector3, rot_y := 0.0, scale := 1.0, layer := B.L_WORLD, vis_range := 0.0) -> Node3D:
	var sc := _scene(name)
	if sc == null:
		return null
	var root := Node3D.new()
	root.position = pos
	root.rotation.y = rot_y
	root.scale = Vector3.ONE * scale
	parent.add_child(root)
	var inst: Node3D = sc.instantiate()
	root.add_child(inst)
	if vis_range > 0.0:
		for g in inst.find_children("*", "GeometryInstance3D", true, false):
			g.visibility_range_end = vis_range
			g.visibility_range_end_margin = 20.0
	if layer > 0:
		var b := bounds(name)
		var body := StaticBody3D.new()
		body.collision_layer = layer
		body.collision_mask = 0
		var cs := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = b.size
		cs.shape = shape
		cs.position = b.get_center()
		body.add_child(cs)
		root.add_child(body)
	return root
