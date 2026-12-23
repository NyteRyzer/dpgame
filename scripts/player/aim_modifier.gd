extends SkeletonModifier3D
## Points the right arm along an aim direction after the animation has been
## applied, blended by `weight`. Used for firing ecto blasts while moving.

var aim_dir := Vector3.FORWARD   # in skeleton space
var weight := 0.0
var _upper := -1
var _lower := -1
var _hand := -1


func _process_modification() -> void:
	var sk := get_skeleton()
	if sk == null or weight <= 0.001:
		return
	if _upper < 0:
		_upper = sk.find_bone("upperarm_r")
		_lower = sk.find_bone("lowerarm_r")
		_hand = sk.find_bone("hand_r")
		if _upper < 0 or _lower < 0 or _hand < 0:
			return
	var dir := aim_dir.normalized()
	_align(sk, _upper, _lower, dir)
	_align(sk, _lower, _hand, dir)


## Rotates `bone` so the segment to `child` points along `dir`.
func _align(sk: Skeleton3D, bone: int, child: int, dir: Vector3) -> void:
	var g := sk.get_bone_global_pose(bone)
	var c := sk.get_bone_global_pose(child)
	var cur := (c.origin - g.origin).normalized()
	if cur.length() < 0.001:
		return
	var target := cur.slerp(dir, weight).normalized()
	var q := Quaternion(cur, target)
	g.basis = Basis(q) * g.basis
	sk.set_bone_global_pose(bone, g)
