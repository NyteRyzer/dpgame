extends Node3D
## The hero as a fully animated character (Quaternius Universal Base
## Characters + Universal Animation Library). Same interface as the
## procedural character_model.gd, which remains as a fallback.
## Faces -Z. Human outfit: Danny's white tee with the red oval, jeans and red
## sneakers. Ghost outfit: Ghost Form Studio colours.

const B := preload("res://scripts/util/builder.gd")
const Actor := preload("res://scripts/util/actor.gd")
const AimModifier := preload("res://scripts/player/aim_modifier.gd")

const WAIST := 0.98
const SHIRT := Color(0.95, 0.95, 0.93)
const JEANS := Color(0.18, 0.28, 0.55)
const RED := Color(0.82, 0.1, 0.1)

var ghost := false
var anim_state := "idle"
var speed_ratio := 0.0
var aim_arm := 0.0
var aim_pitch := 0.0
var charge := 0.0
var drive_flight := false
var fly_lean := 0.0
var fly_bank := 0.0
var boosting := false
var tail_mode := false
var transforming := false

var rig: Node3D
var body: Node3D
var actor: Node3D
var aura: CPUParticles3D
var aura_light: OmniLight3D
var mouth_glow: MeshInstance3D
var tail: MeshInstance3D
var _emblem: Label3D
var _spikes: Node3D
var _charge_orb: MeshInstance3D
var _aim: SkeletonModifier3D
var _look: Dictionary = {}
var _body_type := ""
var _t := 0.0
var _spin := 0.0
var _spin_dir := 1.0
var _squash := 0.0
var _shiver := 0.0
var _oneshot := 0.0
var _flash := 0.0
var _dead := false
var _spike_mat: StandardMaterial3D
var _transform_tween: Tween
var _skip := false


static func available() -> bool:
	return Actor.available()


func _ready() -> void:
	_look = GameState.look.duplicate()
	rig = Node3D.new()
	rig.position = Vector3(0, 1.0, 0)
	add_child(rig)
	body = Node3D.new()
	body.position = Vector3(0, -1.0, 0)
	rig.add_child(body)
	_build_actor()
	aura = B.particles(rig, Color(0.3, 1.0, 0.5), 16, 1.2, false, 0.7, 0.04)
	aura.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	aura.emission_sphere_radius = 0.75
	aura.gravity = Vector3(0, 0.6, 0)
	aura_light = OmniLight3D.new()
	aura_light.omni_range = 3.5
	aura_light.light_energy = 0.7
	aura_light.position = Vector3(0, 0.3, 0)
	rig.add_child(aura_light)
	mouth_glow = B.sphere(self, 0.05, Vector3.ZERO, B.glow(Color(0.5, 1.0, 0.7), 4.0), 0, 8) as MeshInstance3D
	mouth_glow.top_level = true
	mouth_glow.visible = false
	var tm := CylinderMesh.new()
	tm.top_radius = 0.24
	tm.bottom_radius = 0.0
	tm.height = 1.1
	_spike_mat = B.toon_unique(Color.WHITE, 0.35, 0.0)
	tail = B.mesh_instance(body, tm, Vector3(0, 0.45, 0.1), B.toon_unique(Color(0.07, 0.07, 0.09), 0.0, 0.014))
	tail.rotation.x = 0.35
	tail.visible = false
	_apply_all()


func _build_actor() -> void:
	if actor:
		actor.queue_free()
	_body_type = _look.get("body", "Male")
	actor = Actor.new()
	body.add_child(actor)
	actor.build(_body_type, {}, "", Color.BLACK)
	_aim = AimModifier.new()
	actor.skeleton.add_child(_aim)
	_emblem = Label3D.new()
	_emblem.font_size = 56
	_emblem.pixel_size = 0.0021
	_emblem.outline_size = 0
	_emblem.top_level = true
	add_child(_emblem)
	if _spikes:
		_spikes.queue_free()
	_spikes = Node3D.new()
	_spikes.top_level = true
	add_child(_spikes)


# --- Appearance ----------------------------------------------------------
func apply_look(look: Dictionary) -> void:
	_look = look.duplicate()
	if actor == null:
		return
	if _look.get("body", "Male") != _body_type:
		_build_actor()
	_apply_all()


func _apply_all() -> void:
	var suit: Color = GameState.SUIT_COLORS.get(_look.get("suit"), Color(0.07, 0.07, 0.09))
	var accent: Color = GameState.ACCENT_COLORS.get(_look.get("accent"), Color.WHITE)
	var hair: Color = GameState.HAIR_COLORS.get(_look.get("hair"), Color.WHITE)
	var eyes: Color = GameState.EYE_COLORS.get(_look.get("eyes"), Color.GREEN)
	var aura_c: Color = GameState.AURA_COLORS.get(_look.get("aura"), Color.GREEN)
	var female: bool = _body_type == "Female"
	# Real clothing meshes: Danny's tee (red collar + oval), jeans and red
	# sneakers; the ghost jumpsuit with gloves, boots, belt and high collar.
	actor.set_clothes(
		{"Tee": SHIRT, "TeeCollar": RED, "Jeans": JEANS, "Sneakers": [RED, Color(0.95, 0.95, 0.95)]},
		{"Suit": suit, "SuitCollar": accent, "Gloves": accent, "Boots": accent, "Belt": accent})
	actor.garment_param("Tee", "logo_on", 1.0)
	actor.garment_param("Tee", "logo_color", RED)
	var emblem: String = _look.get("emblem", "Initials")
	actor.garment_param("Suit", "logo_on", 0.0 if emblem == "None" else 1.0)
	actor.garment_param("Suit", "logo_color", accent)
	_emblem.visible = emblem == "Initials"
	_emblem.text = _initials()
	_emblem.modulate = suit
	# Hair: Danny's dark human hair, plus the chosen ghost hairstyle.
	var style: String = _look.get("hairstyle", "Spiky")
	var ghost_hair: String = {"Spiky": "Parted", "Swept": "Parted", "Mohawk": "Buzzed", "Long": "Long", "Buns": "Buns"}.get(style, "Parted")
	if female and ghost_hair == "Buzzed":
		ghost_hair = "BuzzedFemale"
	actor.set_hair("Long" if female else "Parted", Color(0.07, 0.06, 0.08), ghost_hair)
	actor.set_param("hair_ghost", hair)
	actor.set_param("eye_ghost", eyes)
	actor.set_param("aura", aura_c)
	_spike_mat.albedo_color = hair
	_spike_mat.emission = hair
	_build_spikes(style)
	aura.color_ramp.set_color(0, Color(aura_c, 0.9))
	aura.color_ramp.set_color(1, Color(aura_c, 0.0))
	aura_light.light_color = aura_c
	tail.material_override.albedo_color = suit
	set_form(ghost, true)


func _initials() -> String:
	var out := ""
	for w in String(_look.get("name", "DP")).strip_edges().split(" ", false):
		out += w.substr(0, 1).to_upper()
	return out.substr(0, 2) if out != "" else "?"


func _build_spikes(style: String) -> void:
	for c in _spikes.get_children():
		c.queue_free()
	var defs := []
	match style:
		"Mohawk":
			for i in 5:
				var z := 0.12 - i * 0.065
				defs.append([Vector3(0, 0.21, z), Vector3(-z * 2.2, 0, 0)])
	for d in defs:
		var m := CylinderMesh.new()
		m.top_radius = 0.0
		m.bottom_radius = 0.042 if style == "Spiky" else 0.06
		m.height = 0.14 if style == "Spiky" else 0.26
		m.radial_segments = 8
		m.rings = 1
		var mi := B.mesh_instance(_spikes, m, d[0], _spike_mat)
		mi.rotation = d[1]


## Instantly switch to a form.
func set_form(to_ghost: bool, force := false) -> void:
	if ghost == to_ghost and not force:
		return
	ghost = to_ghost
	actor.set_param("new_ghost", 1.0 if to_ghost else 0.0)
	actor.set_param("band_top", 100.0)
	actor.set_param("band_bottom", -100.0)
	actor.show_hair_for(to_ghost)
	_spikes.visible = to_ghost
	aura.emitting = to_ghost
	aura_light.visible = to_ghost
	_emblem.visible = to_ghost and _look.get("emblem", "Initials") == "Initials"
	if not to_ghost:
		set_tail(false)


func set_tail(on: bool) -> void:
	tail_mode = on and ghost
	tail.visible = tail_mode
	actor.set_param("hide_legs", 1.0 if tail_mode else 0.0)


## Two glowing rings burst from the waist with a flash and sweep to the head
## and feet, trailing sparks; a glowing seam ripples across the body and
## clothing as each part changes form. `cinematic` slows it down and ends
## with flaring eyes and an energy burst.
func play_transform(to_ghost: bool, duration: float, cinematic := false) -> void:
	transforming = true
	_skip = false
	actor.play("Idle_Shield", 0.15)
	var white := Color(0.92, 1.0, 0.95)
	var ring_col: Color = GameState.AURA_COLORS.get(_look.get("aura"), Color(0.3, 1.0, 0.5)) if to_ghost else Color(0.85, 0.95, 1.0)
	var ring_mat := B.glow_unique(white, 6.0, 0.95)
	var halo_mat := B.glow_unique(ring_col, 3.0, 0.45)
	var rings: Array[Node3D] = []
	for i in 2:
		var r := Node3D.new()
		body.add_child(r)
		r.position = Vector3(0, WAIST, 0)
		B.torus(r, 0.38, 0.47, Vector3.ZERO, ring_mat)
		var halo := B.torus(r, 0.33, 0.56, Vector3.ZERO, halo_mat)
		halo.scale = Vector3(1, 2.2, 1)
		var sparks := B.particles(r, ring_col.lerp(white, 0.6), 70 if cinematic else 40, 0.45, false, 1.4, 0.03)
		sparks.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
		sparks.emission_ring_axis = Vector3.UP
		sparks.emission_ring_radius = 0.44
		sparks.emission_ring_inner_radius = 0.4
		sparks.emission_ring_height = 0.02
		sparks.local_coords = false
		sparks.direction = Vector3(0, -1 if i == 0 else 1, 0)
		sparks.spread = 40.0
		var light := OmniLight3D.new()
		light.light_color = ring_col
		light.light_energy = 1.0
		light.omni_range = 3.0
		r.add_child(light)
		r.scale = Vector3(0.2, 1, 0.2)
		rings.append(r)
	actor.set_param("new_ghost", 1.0 if to_ghost else 0.0)
	actor.set_param("band_color", ring_col.lerp(white, 0.3))
	actor.set_param("band_glow", 1.0)
	# Opening flash where the rings appear.
	var flash_light := OmniLight3D.new()
	flash_light.light_color = ring_col
	flash_light.omni_range = 7.0
	flash_light.light_energy = 2.5
	flash_light.position = Vector3(0, WAIST, 0)
	body.add_child(flash_light)
	var root_world: Node = get_parent().get_parent() if get_parent() and get_parent().get_parent() else self
	_ring_wave(root_world, body.global_position + Vector3(0, WAIST, 0), ring_col, 2.4, 0.45)
	B.burst(root_world, body.global_position + Vector3(0, WAIST, 0), white, 30, 5.0, 0.045)
	var swirl := B.particles(rig, ring_col, 40 if cinematic else 24, 0.8, false, 1.0, 0.035)
	swirl.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	swirl.emission_sphere_radius = 0.6
	swirl.tangential_accel_min = 4.0
	swirl.tangential_accel_max = 6.0
	var hair_swapped := false
	_transform_tween = create_tween()
	var tw := _transform_tween
	tw.tween_property(flash_light, "light_energy", 0.0, 0.5)
	tw.parallel().tween_method(func(p: float) -> void:
		for r in rings:
			r.scale = Vector3.ONE * lerpf(0.2, 1.0, p)
	, 0.0, 1.0, 0.18 if not cinematic else 0.5)
	tw.tween_method(func(p: float) -> void:
		var top := lerpf(WAIST, 2.0, p)
		var bottom := lerpf(WAIST, -0.05, p)
		rings[0].position.y = top
		rings[1].position.y = bottom
		var s := 1.0 + sin(p * PI) * 0.18
		rings[0].scale = Vector3(s, 1, s)
		rings[1].scale = Vector3(s, 1, s)
		rings[0].rotation.y += 0.15
		rings[1].rotation.y -= 0.15
		actor.set_param("band_top", top)
		actor.set_param("band_bottom", bottom)
		if not hair_swapped and top > 1.62:
			hair_swapped = true
			actor.show_hair_for(to_ghost)
			_spikes.visible = to_ghost
	, 0.0, 1.0, duration).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(ring_mat, "albedo_color:a", 0.0, 0.2)
	tw.parallel().tween_property(halo_mat, "albedo_color:a", 0.0, 0.2)
	await tw.finished
	_transform_tween = null
	for r in rings:
		r.queue_free()
	flash_light.queue_free()
	swirl.emitting = false
	get_tree().create_timer(1.0).timeout.connect(swirl.queue_free)
	actor.set_param("band_glow", 0.0)
	set_form(to_ghost, true)
	var burst := B.particles(rig, ring_col if to_ghost else white, 80 if cinematic else 50, 0.8, true, 7.0, 0.05)
	burst.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	burst.emission_sphere_radius = 0.3
	if to_ghost and not _skip:
		_flash = 0.22
		_ring_wave(root_world, rig.global_position, ring_col, 4.0 if cinematic else 2.6, 0.5)
		if cinematic:
			_oneshot = 1.2
			actor.play("Shield_OneShot", 0.1)
	transforming = false


## A flat ring of energy expanding outwards (doesn't swallow the camera
## like a sphere would).
func _ring_wave(world: Node, pos: Vector3, c: Color, radius: float, time: float) -> void:
	var m := B.glow_unique(c, 3.5, 0.8)
	var r := B.torus(world, 0.9, 1.0, Vector3.ZERO, m)
	r.global_position = pos
	r.scale = Vector3(0.3, 1.0, 0.3)
	var tw := r.create_tween()
	tw.set_parallel(true)
	tw.tween_property(r, "scale", Vector3(radius, 1.0, radius), time).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.tween_property(m, "albedo_color:a", 0.0, time)
	tw.chain().tween_callback(r.queue_free)


## Finishes a running transformation immediately (skipping the cutscene).
func skip_transform() -> void:
	if _transform_tween and _transform_tween.is_valid():
		_skip = true
		_transform_tween.custom_step(100.0)


func set_alpha(a: float, _phase_tint := false) -> void:
	actor.set_param("alpha", a)
	_emblem.modulate.a = a
	_spike_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA if a < 0.99 else BaseMaterial3D.TRANSPARENCY_DISABLED
	_spike_mat.albedo_color.a = a
	aura.visible = a > 0.3


# --- One-shot reactions ------------------------------------------------------
func barrel_roll(direction := 1.0) -> void:
	_spin = 1.0
	_spin_dir = signf(direction) if direction != 0.0 else 1.0


func land_impact(strength := 1.0) -> void:
	_squash = 0.18 * clampf(strength, 0.2, 1.5)


func takeoff() -> void:
	_squash = -0.15
	_oneshot = 0.35
	actor.play("NinjaJump_Start", 0.08, 1.4)


func sense_reaction() -> void:
	_shiver = 1.1
	var head := _bone_frame("Head")
	for i in 2:
		var wisp := B.particles(get_parent() if get_parent() else self, Color(0.62, 0.86, 1.0), 26, 1.5, true, 0.9 + i * 0.4, 0.13 - i * 0.03)
		wisp.explosiveness = 0.15
		wisp.global_position = head.origin + head.basis * Vector3(0, -0.04, 0.14)
		wisp.direction = head.basis * Vector3(0.15 * (i * 2 - 1), 0.45, 1)
		wisp.spread = 14.0
		wisp.gravity = Vector3(0, 1.1, 0)
		wisp.damping_min = 0.6
		wisp.damping_max = 1.2
		wisp.local_coords = false


func fire_pose() -> void:
	if not drive_flight and anim_state in ["idle", "hover"]:
		_oneshot = 0.3
		actor.play("Spell_Simple_Shoot", 0.05, 1.6)


func hit_react() -> void:
	if _oneshot <= 0.0:
		_oneshot = 0.3
		actor.play("Hit_Chest", 0.05)
	_flash = 0.5


func die() -> void:
	_dead = true
	actor.play("Death01", 0.1)


func revive() -> void:
	_dead = false


## A transform for a bone whose axes match the character's rest pose
## (+Y up, +Z out of the chest), in world space.
func _bone_frame(bone: String) -> Transform3D:
	var sk: Skeleton3D = actor.skeleton
	var i := sk.find_bone(bone)
	var pose := sk.get_bone_global_pose(i)
	var rest := sk.get_bone_global_rest(i)
	var t := Transform3D(pose.basis * rest.basis.inverse(), pose.origin)
	return sk.global_transform * t


func hand_position() -> Vector3:
	if charge > 0.01 and _charge_orb:
		return _charge_orb.global_position
	return actor.bone_position("hand_r")


# --- Animation -----------------------------------------------------------
func _process(delta: float) -> void:
	_t += delta
	if actor == null or actor.skeleton == null:
		return
	if _look.get("aura") == "Prismatic" and aura.emitting:
		var c := Color.from_hsv(fmod(_t * 0.25, 1.0), 0.7, 1.0)
		aura.color_ramp.set_color(0, Color(c, 0.9))
		aura_light.light_color = c
	_oneshot = maxf(0.0, _oneshot - delta)
	_flash = maxf(0.0, _flash - delta * 3.0)
	actor.set_param("flash", _flash)
	_choose_animation(delta)
	_update_fx(delta)
	_update_attachments()


func _choose_animation(delta: float) -> void:
	if _dead or transforming:
		_rig_toward(Vector3.ZERO, delta * 6.0)
		return
	var lean_target := Vector3.ZERO
	var clip := "Idle"
	var speed := 1.0
	match anim_state:
		"walk":
			clip = "Walk"
			speed = clampf(0.6 + speed_ratio * 1.6, 0.7, 1.4)
		"run":
			clip = "Sprint" if speed_ratio > 0.85 else "Jog_Fwd"
			speed = clampf(0.8 + speed_ratio * 0.4, 0.8, 1.3)
		"fall":
			clip = "Jump"
		"fly":
			var lean := fly_lean if drive_flight else 1.2 * speed_ratio
			if speed_ratio > 0.35 or lean > 1.0:
				# The dive clip is already horizontal; lean the remainder.
				clip = "Swim_Fwd"
				speed = 0.55 if boosting else 0.75
				lean_target = Vector3(-(lean - PI / 2.0), 0, fly_bank if drive_flight else 0.0)
			else:
				clip = "Swim_Idle"
				lean_target = Vector3(-lean, 0, fly_bank if drive_flight else 0.0)
		"hover":
			clip = "Swim_Idle"
			lean_target = Vector3(-(fly_lean if drive_flight else 0.05), 0, fly_bank if drive_flight else 0.0)
	if charge > 0.01 or (aim_arm > 0.6 and anim_state in ["idle", "hover"]):
		clip = "Spell_Simple_Idle"
		lean_target = Vector3.ZERO
	if _oneshot <= 0.0:
		actor.play(clip, 0.22, speed)
	_rig_toward(lean_target, delta * 6.0)
	# Point the shooting arm at the target when firing on the move.
	_aim.weight = aim_arm if clip != "Spell_Simple_Idle" and not anim_state in ["fly"] else 0.0
	var fwd := Vector3(0, sin(aim_pitch), cos(aim_pitch))  # skeleton space: +Z is forward
	_aim.aim_dir = fwd


func _rig_toward(target: Vector3, w: float) -> void:
	var r := rig.rotation.lerp(target, clampf(w, 0.0, 1.0))
	if _shiver > 0.0:
		r += Vector3(randf_range(-1, 1) * 0.02, 0, randf_range(-1, 1) * 0.05) * _shiver
	rig.rotation = r


func _update_fx(delta: float) -> void:
	if _spin > 0.0:
		_spin = maxf(0.0, _spin - delta / 0.38)
		body.rotation.y = (1.0 - _spin) * TAU * _spin_dir
	else:
		body.rotation.y = 0.0
	if absf(_squash) > 0.001:
		_squash = lerpf(_squash, 0.0, clampf(delta * 9.0, 0.0, 1.0))
		rig.scale = Vector3(1.0 + _squash * 0.5, 1.0 - _squash, 1.0 + _squash * 0.5)
	else:
		rig.scale = Vector3.ONE
	_shiver = maxf(0.0, _shiver - delta)
	if charge > 0.01:
		if _charge_orb == null:
			_charge_orb = B.sphere(self, 0.5, Vector3.ZERO, B.glow(Color(0.4, 1.0, 0.6), 4.0, 0.85), 0, 14) as MeshInstance3D
			_charge_orb.top_level = true
		_charge_orb.visible = true
		var s := 0.15 + charge * 0.6 + sin(_t * 30.0) * 0.04 * charge
		_charge_orb.scale = Vector3.ONE * s
		var hl: Vector3 = actor.bone_position("hand_l")
		var hr: Vector3 = actor.bone_position("hand_r")
		_charge_orb.global_position = (hl + hr) * 0.5 + (-global_basis.z) * 0.15
	elif _charge_orb:
		_charge_orb.visible = false


func _update_attachments() -> void:
	var chest := _bone_frame("spine_03")
	if _emblem.visible:
		_emblem.global_transform = Transform3D(chest.basis, chest.origin + chest.basis * Vector3(0, 0.04, 0.165))
	var head := _bone_frame("Head")
	if _spikes.visible:
		_spikes.global_transform = head
	if mouth_glow.visible:
		mouth_glow.global_position = head.origin + head.basis * Vector3(0, -0.02, 0.13)
