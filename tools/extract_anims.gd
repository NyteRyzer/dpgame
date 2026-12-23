extends SceneTree
## Build-time tool: pulls the animations the game uses out of Quaternius'
## Universal Animation Library glbs into one compact AnimationLibrary.
## Put UAL1_Standard.glb and UAL2_Standard.glb in res://assets/anims_src/,
## import the project, then run:
##   godot --headless --path . -s res://tools/extract_anims.gd

const WANTED := [
	"Idle_Loop", "Walk_Loop", "Jog_Fwd_Loop", "Sprint_Loop", "Jump_Start", "Jump_Loop", "Jump_Land",
	"Roll", "Hit_Chest", "Death01", "Interact", "Punch_Cross", "Spell_Simple_Enter", "Spell_Simple_Idle_Loop",
	"Spell_Simple_Shoot", "Swim_Fwd_Loop", "Swim_Idle_Loop", "Idle_Talking_Loop", "Dance_Loop", "Walk_Formal_Loop",
	"Sitting_Idle_Loop", "Crouch_Idle_Loop", "Pistol_Idle_Loop", "Pistol_Shoot", "Pistol_Aim_Neutral",
	"NinjaJump_Idle_Loop", "NinjaJump_Start", "NinjaJump_Land", "Zombie_Walk_Fwd_Loop", "Zombie_Idle_Loop",
	"Idle_FoldArms_Loop", "Idle_No_Loop", "Idle_Rail_Call", "Idle_TalkingPhone_Loop", "Hit_Knockback",
	"Idle_Shield_Loop", "Shield_OneShot", "OverhandThrow", "Yes", "Consume",
]


func _init() -> void:
	var lib := AnimationLibrary.new()
	for path in ["res://assets/anims_src/UAL1_Standard.glb", "res://assets/anims_src/UAL2_Standard.glb"]:
		var scene: PackedScene = load(path)
		var root := scene.instantiate()
		var ap: AnimationPlayer = root.find_child("AnimationPlayer", true, false)
		print(path, " player root ", ap.root_node, " anims ", ap.get_animation_list().size())
		# Godot's importer strips a "_Loop" suffix and marks the clip looping.
		for n in ap.get_animation_list():
			var wanted: bool = n in WANTED or (n + "_Loop") in WANTED
			if wanted and not lib.has_animation(n):
				var a: Animation = ap.get_animation(n).duplicate(true)
				if (n + "_Loop") in WANTED:
					a.loop_mode = Animation.LOOP_LINEAR
				lib.add_animation(n, a)
		if root.get_child_count() > 0:
			print("  sample track: ", ap.get_animation(ap.get_animation_list()[1]).track_get_path(0))
		root.free()
	for n in WANTED:
		if not lib.has_animation(n) and not lib.has_animation(n.trim_suffix("_Loop")):
			print("MISSING ", n)
	var err := ResourceSaver.save(lib, "res://assets/anims/ual_anims.res", ResourceSaver.FLAG_COMPRESS)
	print("saved ", lib.get_animation_list().size(), " animations, err=", err)
	quit()
