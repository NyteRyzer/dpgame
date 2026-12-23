extends Node3D
## An animated character built from Quaternius' Universal Base Characters and
## driven by the Universal Animation Library. Outfits are painted per body
## region by shaders/actor.gdshader. Faces -Z like the rest of the game.

const SHADER := preload("res://shaders/actor.gdshader")
const GARMENT_SHADER := preload("res://shaders/garment.gdshader")
const LIB_PATH := "res://assets/anims/ual_anims.res"
const BODIES := {
	"Male": "res://assets/characters/Superhero_Male_FullBody.gltf",
	"Female": "res://assets/characters/Superhero_Female_FullBody.gltf",
}
const HAIRS := {
	"Parted": "res://assets/characters/Hair_SimpleParted.gltf",
	"Buzzed": "res://assets/characters/Hair_Buzzed.gltf",
	"BuzzedFemale": "res://assets/characters/Hair_BuzzedFemale.gltf",
	"Long": "res://assets/characters/Hair_Long.gltf",
	"Buns": "res://assets/characters/Hair_Buns.gltf",
	"Beard": "res://assets/characters/Hair_Beard.gltf",
}
## Body regions baked into the mesh (see tools/asset_pipeline/).
const REGIONS := ["head", "collar", "torso", "upperarm", "forearm", "hands", "belt", "hips", "thigh", "calf", "boots"]
## Clothing meshes generated into the character files: fabric and the body
## regions each one fully covers (skin there is not drawn).
const GARMENTS := {
	"Tee": [0, ["torso"]],
	"TeeCollar": [0, []],
	"LongSleeve": [0, ["torso", "upperarm"]],
	"Jeans": [1, ["belt", "hips", "thigh", "calf"]],
	"Sneakers": [2, []],
	"Suit": [3, ["collar", "torso", "upperarm", "belt", "hips", "thigh", "calf"]],
	"SuitCollar": [4, []],
	"Gloves": [4, ["hands"]],
	"Boots": [4, ["boots"]],
	"Belt": [4, []],
}

static var _lib: AnimationLibrary
static var _scenes := {}

var gender := "Male"
var skeleton: Skeleton3D
var anim: AnimationPlayer
var body_mat: ShaderMaterial
var mats: Array[ShaderMaterial] = []
var hair_nodes := {}
var garments := {}   # name -> MeshInstance3D
var current := ""
var _root: Node3D


static func available() -> bool:
	return ResourceLoader.exists(LIB_PATH) and ResourceLoader.exists(BODIES["Male"])


static func _scene(path: String) -> PackedScene:
	if not _scenes.has(path):
		_scenes[path] = load(path)
	return _scenes[path]


static func library() -> AnimationLibrary:
	if _lib == null:
		_lib = load(LIB_PATH)
	return _lib


## Builds the body. `clothes` maps garment names (see GARMENTS) to a Color,
## or to [Color, Color] for a second colour (sneaker soles), worn always.
func build(p_gender := "Male", clothes := {}, hair := "Parted", hair_color := Color(0.1, 0.08, 0.06), skin_tint := Color.WHITE) -> void:
	gender = p_gender if BODIES.has(p_gender) else "Male"
	_root = _scene(BODIES[gender]).instantiate()
	_root.rotation.y = PI  # the glTF faces +Z
	add_child(_root)
	skeleton = _root.find_child("Skeleton3D", true, false)
	for mi in skeleton.get_children():
		if mi is MeshInstance3D:
			if String(mi.name).begins_with("Garment_"):
				_garment(mi)
			else:
				_skin_material(mi)
	set_outfit({}, true)
	set_ghost_outfit({})
	set_clothes(clothes, {}, true)
	set_skin_tint(skin_tint)
	set_hair(hair, hair_color)
	anim = AnimationPlayer.new()
	_root.add_child(anim)
	anim.root_node = NodePath("..")
	anim.add_animation_library("", library())
	play("Idle", 0.0)


func _skin_material(mi: MeshInstance3D) -> ShaderMaterial:
	var src: Material = mi.get_active_material(0)
	var m := ShaderMaterial.new()
	m.shader = SHADER
	var part := 0
	var n := String(mi.name).to_lower()
	if n.contains("eyebrow") or (mi.mesh and String(mi.mesh.resource_name).ends_with("_Face") and gender == "Male"):
		part = 3
	elif n.contains("eyes") or (mi.mesh and String(mi.mesh.resource_name).ends_with("_Face_001")):
		part = 2
	elif n.contains("hair"):
		part = 1
	m.set_shader_parameter("part", part)
	if src is BaseMaterial3D:
		m.set_shader_parameter("albedo_tex", src.albedo_texture)
		if src.normal_enabled and src.normal_texture:
			m.set_shader_parameter("normal_tex", src.normal_texture)
			m.set_shader_parameter("use_normal", true)
	mi.material_override = m
	mats.append(m)
	if part == 0:
		body_mat = m
	return m


func _garment(mi: MeshInstance3D) -> void:
	var gname := String(mi.name).trim_prefix("Garment_")
	var m := ShaderMaterial.new()
	m.shader = GARMENT_SHADER
	m.set_shader_parameter("fabric", GARMENTS.get(gname, [0])[0])
	m.set_shader_parameter("chest_y", 1.36 if gender == "Male" else 1.30)
	mi.material_override = m
	mi.visible = false
	mats.append(m)
	garments[gname] = mi


## Dresses the character. `human` garments show in human form, `ghost`
## garments in ghost form; with `always` the human set shows in both.
## Values are a Color, or [Color, Color, fabric] for a second colour and a
## fabric override (0 cotton, 1 denim, 2 sneaker, 3 satin, 4 glossy).
func set_clothes(human: Dictionary, ghost := {}, always := false) -> void:
	var hc := PackedFloat32Array()
	var gc := PackedFloat32Array()
	hc.resize(REGIONS.size())
	gc.resize(REGIONS.size())
	for gname in garments:
		var mi: MeshInstance3D = garments[gname]
		var m: ShaderMaterial = mi.material_override
		var src := {}
		var form := 2
		if human.has(gname):
			src = human
			form = 2 if always else 0
		elif ghost.has(gname):
			src = ghost
			form = 1
		mi.visible = not src.is_empty()
		if src.is_empty():
			continue
		var v = src[gname]
		var c1: Color = v[0] if typeof(v) == TYPE_ARRAY else v
		var c2: Color = v[1] if typeof(v) == TYPE_ARRAY and v.size() > 1 else Color(0.95, 0.95, 0.95)
		m.set_shader_parameter("color", c1)
		m.set_shader_parameter("color2", c2)
		m.set_shader_parameter("fabric", v[2] if typeof(v) == TYPE_ARRAY and v.size() > 2 else GARMENTS[gname][0])
		m.set_shader_parameter("form", form)
		for r in GARMENTS[gname][1]:
			var i: int = REGIONS.find(r)
			if form != 1:
				hc[i] = 1.0
			if form != 0:
				gc[i] = 1.0
	body_mat.set_shader_parameter("human_cover", hc)
	body_mat.set_shader_parameter("ghost_cover", gc)


func garment_param(gname: String, p: String, v) -> void:
	if garments.has(gname):
		garments[gname].material_override.set_shader_parameter(p, v)


func _arrays(outfit: Dictionary) -> Array:
	var cols := PackedColorArray()
	var skin := PackedFloat32Array()
	for r in REGIONS:
		var v = outfit.get(r, "skin")
		if typeof(v) == TYPE_COLOR:
			cols.append(v)
			skin.append(0.0)
		else:
			cols.append(Color.WHITE)
			skin.append(1.0)
	return [cols, skin]


func set_outfit(outfit: Dictionary, _initial := false) -> void:
	var a := _arrays(outfit)
	body_mat.set_shader_parameter("human_colors", a[0])
	body_mat.set_shader_parameter("human_skin", a[1])


func set_ghost_outfit(outfit: Dictionary) -> void:
	var a := _arrays(outfit)
	body_mat.set_shader_parameter("ghost_colors", a[0])
	body_mat.set_shader_parameter("ghost_skin", a[1])


func set_skin_tint(c: Color) -> void:
	body_mat.set_shader_parameter("skin_tint", c)


func set_param(p: String, v) -> void:
	for m in mats:
		m.set_shader_parameter(p, v)


func set_hair(style: String, human_color: Color, ghost_style := "") -> void:
	# Human hair and (optionally) a different ghost hairstyle, shown by form.
	for k in hair_nodes:
		hair_nodes[k].queue_free()
	hair_nodes.clear()
	if style != "" and HAIRS.has(style):
		hair_nodes["human"] = _add_hair(style)
	if ghost_style != "" and HAIRS.has(ghost_style):
		hair_nodes["ghost"] = _add_hair(ghost_style)
	set_param("hair_human", human_color)


func _add_hair(style: String) -> MeshInstance3D:
	var inst: Node = _scene(HAIRS[style]).instantiate()
	var src: MeshInstance3D = null
	for n in inst.find_children("*", "MeshInstance3D", true, false):
		src = n
		break
	var mi := MeshInstance3D.new()
	mi.mesh = src.mesh
	mi.skin = src.skin
	mi.name = "Hair_" + style
	skeleton.add_child(mi)
	mi.skeleton = NodePath("..")
	var m := _skin_material_from(src, mi)
	m.set_shader_parameter("part", 1)
	inst.free()
	return mi


func _skin_material_from(src: MeshInstance3D, dst: MeshInstance3D) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = SHADER
	var sm: Material = src.get_active_material(0)
	if sm is BaseMaterial3D:
		m.set_shader_parameter("albedo_tex", sm.albedo_texture)
	dst.material_override = m
	mats.append(m)
	# Copy shared look parameters from the body material.
	if body_mat:
		for p in ["hair_human", "hair_ghost", "new_ghost", "band_top", "band_bottom", "aura", "alpha"]:
			var v = body_mat.get_shader_parameter(p)
			if v != null:
				m.set_shader_parameter(p, v)
	return m


## Shows only the hair mesh for the current form (when ghost hair differs).
func show_hair_for(ghost: bool) -> void:
	if hair_nodes.has("ghost") and hair_nodes.has("human"):
		hair_nodes["human"].visible = not ghost
		hair_nodes["ghost"].visible = ghost


func play(name: String, blend := 0.2, speed := 1.0) -> void:
	if anim == null or not anim.has_animation(name):
		return
	if current == name and anim.is_playing():
		anim.speed_scale = speed
		return
	current = name
	anim.play(name, blend)
	anim.speed_scale = speed


## Plays a one-shot clip, then returns to `then`.
func play_once(name: String, then := "Idle", blend := 0.12, speed := 1.0) -> void:
	if anim == null or not anim.has_animation(name):
		return
	current = name
	anim.play(name, blend)
	anim.speed_scale = speed
	anim.queue(then)
	current = name


func set_visibility_range(end: float) -> void:
	for n in find_children("*", "GeometryInstance3D", true, false):
		n.visibility_range_end = end
		n.visibility_range_end_margin = 10.0


func bone_position(bone: String) -> Vector3:
	var i := skeleton.find_bone(bone)
	if i < 0:
		return global_position
	return skeleton.global_transform * skeleton.get_bone_global_pose(i).origin


func attach(bone: String) -> BoneAttachment3D:
	var a := BoneAttachment3D.new()
	a.bone_name = bone
	skeleton.add_child(a)
	return a
