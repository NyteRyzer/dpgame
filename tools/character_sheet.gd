extends SceneTree
const Actor := preload("res://scripts/util/actor.gd")
func _init() -> void:
	_go.call_deferred()
func _go() -> void:
	var w := Node3D.new()
	root.add_child(w)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.25, 0.3, 0.35)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.6, 0.6, 0.65)
	env.environment = e
	w.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40, 20, 0)
	w.add_child(sun)
	var lib: AnimationLibrary = Actor.library()
	var names := ["Idle", "Idle", "Walk", "Swim_Idle", "Swim_Fwd", "Spell_Simple_Idle", "Sprint", "Idle", "Jump", "Swim_Fwd", "Swim_Idle", "Spell_Simple_Idle", "Spell_Simple_Shoot", "NinjaJump_Idle", "Idle_Shield", "Jump", "Sprint", "Zombie_Walk_Fwd", "Idle_Rail_Call"]
	var ghost := {"Suit": Color(0.07,0.07,0.09), "SuitCollar": Color.WHITE, "Gloves": Color.WHITE, "Boots": Color.WHITE, "Belt": Color.WHITE}
	var human := {"Tee": Color(0.95,0.95,0.93), "TeeCollar": Color(0.85,0.12,0.12), "Jeans": Color(0.18,0.28,0.55), "Sneakers": [Color(0.82,0.1,0.1), Color(0.95,0.95,0.95)]}
	var cols := 6
	for i in names.size():
		var a: Node3D = Actor.new()
		w.add_child(a)
		a.build("Male" if i != 1 else "Female", human if i % 2 == 0 else ghost, "Parted" if i % 2 == 0 else "Buzzed", Color(0.08, 0.06, 0.05) if i % 2 == 0 else Color(0.97, 0.97, 1.0))
		a.garment_param("Tee", "logo_on", 1.0)
		a.garment_param("Suit", "logo_on", 1.0)
		a.garment_param("Suit", "logo_color", Color.WHITE)
		a.position = Vector3((i % cols) * 2.2, 0, -(i / cols) * 3.0)
		a.rotation.y = PI + 0.5
		a.play(names[i], 0.0)
		a.anim.seek(a.anim.current_animation_length * 0.45, true)
		a.anim.pause()
		var l := Label3D.new()
		l.text = names[i]
		l.font_size = 48
		l.pixel_size = 0.006
		l.position = Vector3(0, 2.1, 0)
		l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		a.add_child(l)
	var cam := Camera3D.new()
	w.add_child(cam)
	cam.position = Vector3(3.3, 1.9, 4.0)
	cam.look_at(Vector3(3.3, 0.9, -0.5))
	cam.fov = 55
	for i in 20:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_viewport().get_texture().get_image().save_png("user://character_sheet.png")
	quit()
