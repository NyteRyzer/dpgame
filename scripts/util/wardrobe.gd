extends RefCounted
## Outfits for the cast and the crowd, built from the generated clothing
## meshes (see Actor.GARMENTS), plus small accessories attached to bones.

const B := preload("res://scripts/util/builder.gd")
const Actor := preload("res://scripts/util/actor.gd")

const SKIN_TONES := [Color(1.0, 0.98, 0.96), Color(0.92, 0.82, 0.74), Color(0.74, 0.58, 0.46), Color(0.55, 0.4, 0.3), Color(0.4, 0.29, 0.22)]
const HAIR_COLORS := [Color(0.06, 0.05, 0.05), Color(0.3, 0.18, 0.1), Color(0.75, 0.58, 0.3), Color(0.55, 0.22, 0.1), Color(0.55, 0.55, 0.58)]
const TOPS := [Color(0.85, 0.2, 0.2), Color(0.2, 0.45, 0.85), Color(0.95, 0.8, 0.2), Color(0.3, 0.7, 0.35), Color(0.6, 0.3, 0.7), Color(0.95, 0.55, 0.2), Color(0.92, 0.92, 0.9), Color(0.15, 0.15, 0.18), Color(0.9, 0.5, 0.6)]
const BOTTOMS := [Color(0.18, 0.28, 0.55), Color(0.12, 0.12, 0.14), Color(0.55, 0.45, 0.32), Color(0.35, 0.38, 0.42), Color(0.25, 0.35, 0.6)]
const SHOES := [Color(0.95, 0.95, 0.95), Color(0.1, 0.1, 0.12), Color(0.45, 0.28, 0.15), Color(0.8, 0.15, 0.15), Color(0.2, 0.35, 0.8)]

## Show-accurate looks for the story characters:
## [gender, clothes, hair, hair colour, skin tint, scale, accessories]
const CAST := {
	"jack": ["Male", {"LongSleeve": Color(0.95, 0.48, 0.1), "Jeans": [Color(0.95, 0.48, 0.1), Color(0.95, 0.48, 0.1), 0], "Gloves": Color(0.1, 0.1, 0.12), "Boots": Color(0.1, 0.1, 0.12), "Belt": Color(0.1, 0.1, 0.12)}, "Buzzed", Color(0.14, 0.12, 0.11), Color(1.0, 0.95, 0.9), 1.12, ["goggles_dark"]],
	"maddie": ["Female", {"LongSleeve": Color(0.16, 0.36, 0.62), "Jeans": [Color(0.16, 0.36, 0.62), Color(0.16, 0.36, 0.62), 0], "Gloves": Color(0.1, 0.1, 0.12), "Boots": Color(0.1, 0.1, 0.12), "Belt": Color(0.1, 0.1, 0.12)}, "BuzzedFemale", Color(0.42, 0.2, 0.1), Color(1.0, 0.97, 0.94), 1.0, ["goggles"]],
	"jazz": ["Female", {"LongSleeve": Color(0.1, 0.1, 0.12), "Jeans": Color(0.2, 0.55, 0.6), "Sneakers": [Color(0.1, 0.1, 0.12), Color(0.9, 0.9, 0.9)]}, "Long", Color(0.85, 0.35, 0.12), Color(1.0, 0.97, 0.94), 0.98, ["headband"]],
	"sam": ["Female", {"Tee": Color(0.08, 0.08, 0.1), "Jeans": [Color(0.4, 0.18, 0.5), Color(0.4, 0.18, 0.5), 3], "Boots": Color(0.06, 0.06, 0.08), "Belt": Color(0.06, 0.06, 0.08)}, "Buns", Color(0.05, 0.05, 0.07), Color(1.0, 0.98, 0.97), 0.95, ["choker"]],
	"tucker": ["Male", {"LongSleeve": Color(0.95, 0.82, 0.25), "Jeans": [Color(0.3, 0.42, 0.28), Color(0.3, 0.42, 0.28), 0], "Sneakers": [Color(0.45, 0.3, 0.18), Color(0.85, 0.85, 0.82)]}, "Buzzed", Color(0.05, 0.04, 0.04), Color(0.55, 0.4, 0.3), 0.94, ["beret", "glasses"]],
	"lancer": ["Male", {"LongSleeve": Color(0.95, 0.95, 0.93), "Jeans": [Color(0.32, 0.32, 0.36), Color(0.32, 0.32, 0.36), 0], "Sneakers": [Color(0.35, 0.22, 0.12), Color(0.3, 0.2, 0.12)], "Belt": Color(0.3, 0.2, 0.12)}, "", Color.BLACK, Color(0.98, 0.9, 0.84), 1.05, ["tie"]],
	"frostbite": ["Male", {"LongSleeve": Color(0.92, 0.96, 1.0), "Jeans": [Color(0.86, 0.92, 1.0), Color(0.86, 0.92, 1.0), 0], "Gloves": Color(0.55, 0.8, 1.0), "Belt": Color(0.2, 0.35, 0.6)}, "Beard", Color(0.95, 0.97, 1.0), Color(0.78, 0.88, 1.0), 2.0, ["horns"]],
	"giw": ["Male", {"LongSleeve": [Color(0.96, 0.96, 0.97), Color(0.96, 0.96, 0.97), 3], "Jeans": [Color(0.96, 0.96, 0.97), Color(0.96, 0.96, 0.97), 3], "Gloves": Color(0.96, 0.96, 0.97), "Sneakers": [Color(0.95, 0.95, 0.96), Color(0.8, 0.8, 0.82)], "Belt": Color(0.12, 0.12, 0.14)}, "Buzzed", Color(0.08, 0.07, 0.06), Color(0.95, 0.88, 0.82), 1.02, ["shades"]],
}


static func cast_actor(parent: Node3D, id: String) -> Node3D:
	var c: Array = CAST[id]
	var a: Node3D = Actor.new()
	parent.add_child(a)
	a.build(c[0], c[1], c[2], c[3], c[4])
	a.scale = Vector3.ONE * c[5]
	for acc in c[6]:
		accessory(a, acc)
	return a


## A random civilian outfit.
static func civilian(parent: Node3D, rng: RandomNumberGenerator) -> Node3D:
	var female := rng.randf() < 0.5
	var clothes := {}
	clothes["Tee" if rng.randf() < 0.6 else "LongSleeve"] = TOPS[rng.randi() % TOPS.size()]
	clothes["Jeans"] = BOTTOMS[rng.randi() % BOTTOMS.size()]
	clothes["Sneakers"] = [SHOES[rng.randi() % SHOES.size()], Color(0.92, 0.92, 0.9)]
	if rng.randf() < 0.3:
		clothes["Belt"] = Color(0.25, 0.16, 0.1)
	var hairs := ["Long", "Buns", "BuzzedFemale"] if female else ["Parted", "Buzzed", "Parted", "Beard"]
	var a: Node3D = Actor.new()
	parent.add_child(a)
	a.build("Female" if female else "Male", clothes, hairs[rng.randi() % hairs.size()], HAIR_COLORS[rng.randi() % HAIR_COLORS.size()], SKIN_TONES[rng.randi() % SKIN_TONES.size()])
	a.scale = Vector3.ONE * rng.randf_range(0.92, 1.03)
	return a


## Small props that follow a bone, kept upright in the bone's rest frame.
static func accessory(a: Node3D, kind: String) -> void:
	var bone := "Head"
	var root := Node3D.new()
	match kind:
		"beret":
			var m := B.cylinder(root, 0.13, 0.06, Vector3(0.02, 0.17, -0.01), B.toon(Color(0.85, 0.12, 0.12), 0.0, 0.01), 0, 0.15)
			m.rotation.z = -0.25
			B.sphere(root, 0.02, Vector3(0.0, 0.205, -0.01), B.toon(Color(0.85, 0.12, 0.12)), 0, 8)
		"glasses":
			for s in [-1.0, 1.0]:
				var r := B.torus(root, 0.024, 0.032, Vector3(0.037 * s, 0.035, 0.105), B.toon(Color(0.08, 0.08, 0.1)))
				r.rotation.x = PI / 2
			B.box(root, Vector3(0.03, 0.006, 0.006), Vector3(0, 0.04, 0.108), B.toon(Color(0.08, 0.08, 0.1)), 0)
		"shades":
			B.box(root, Vector3(0.15, 0.035, 0.02), Vector3(0, 0.035, 0.105), B.toon(Color(0.02, 0.02, 0.03), 0.1), 0)
		"goggles", "goggles_dark":
			var band := B.torus(root, 0.1, 0.112, Vector3(0, 0.1, 0.0), B.toon(Color(0.12, 0.12, 0.14)))
			band.rotation.x = 0.15
			for s in [-1.0, 1.0]:
				var lens := B.cylinder(root, 0.03, 0.03, Vector3(0.04 * s, 0.13, 0.085), B.glow(Color(1.0, 0.55, 0.15) if kind == "goggles" else Color(0.3, 0.3, 0.35), 1.0), 0)
				lens.rotation.x = PI / 2 - 0.5
		"headband":
			var hb := B.torus(root, 0.1, 0.115, Vector3(0, 0.12, -0.005), B.toon(Color(0.15, 0.3, 0.75)))
			hb.rotation.x = 0.25
		"choker":
			bone = "neck_01"
			B.torus(root, 0.055, 0.065, Vector3(0, 0.02, 0.0), B.toon(Color(0.05, 0.05, 0.06)))
		"tie":
			bone = "spine_03"
			B.box(root, Vector3(0.045, 0.22, 0.012), Vector3(0, 0.02, 0.15), B.toon(Color(0.2, 0.25, 0.55)), 0)
		"horns":
			for s in [-1.0, 1.0]:
				var h := B.cylinder(root, 0.035, 0.16, Vector3(0.08 * s, 0.17, 0.0), B.toon(Color(0.4, 0.7, 1.0), 0.4, 0.01), 0, 0.0)
				h.rotation.z = -0.5 * s
	var follower := BoneFollower.new()
	follower.actor = a
	follower.bone = bone
	follower.add_child(root)
	a.add_child(follower)


## Keeps its children aligned with a bone's current pose (rest-frame axes:
## +Y up, +Z out of the chest).
class BoneFollower extends Node3D:
	var actor: Node3D
	var bone := "Head"
	var _i := -1

	func _ready() -> void:
		top_level = true

	func _process(_delta: float) -> void:
		var sk: Skeleton3D = actor.skeleton
		if sk == null or not is_visible_in_tree():
			return
		if _i < 0:
			_i = sk.find_bone(bone)
		var pose := sk.get_bone_global_pose(_i)
		var rest := sk.get_bone_global_rest(_i)
		global_transform = sk.global_transform * Transform3D(pose.basis * rest.basis.inverse(), pose.origin)
