extends Area3D
## Health pack (Sci-Fi Essentials Kit) that restores health and respawns.

const B := preload("res://scripts/util/builder.gd")
const Props := preload("res://scripts/util/props.gd")

var heal := 40.0
var respawn := 45.0
var _model: Node3D
var _t := 0.0
var _away := 0.0


func _ready() -> void:
	add_to_group("pickups")
	collision_layer = B.L_TRIGGER
	collision_mask = B.L_PLAYER
	monitorable = false
	var cs := CollisionShape3D.new()
	var s := SphereShape3D.new()
	s.radius = 1.3
	cs.shape = s
	cs.position.y = 0.8
	add_child(cs)
	_model = Node3D.new()
	add_child(_model)
	if Props.place(_model, "Prop_HealthPack", Vector3.ZERO, 0.0, 1.6, 0) == null:
		B.box(_model, Vector3(0.5, 0.5, 0.2), Vector3(0, 0.3, 0), B.toon(Color(0.9, 0.9, 0.9), 0.2, 0.02), 0)
	var light := OmniLight3D.new()
	light.light_color = Color(0.4, 1.0, 0.5)
	light.omni_range = 3.0
	light.light_energy = 1.2
	light.position.y = 0.6
	_model.add_child(light)
	body_entered.connect(_on_body)


func _on_body(body: Node) -> void:
	if _away > 0.0 or not body.is_in_group("player") or body.dead:
		return
	if body.health >= body.MAX_HEALTH - 0.5:
		return
	body.heal(heal)
	GameState.notify.emit("+%d health" % int(heal), Color(0.5, 1.0, 0.6))
	B.burst(get_parent(), global_position + Vector3(0, 0.8, 0), Color(0.5, 1.0, 0.6), 24, 4.0, 0.2)
	_away = respawn
	_model.visible = false


func _process(delta: float) -> void:
	_t += delta
	if _away > 0.0:
		_away -= delta
		if _away <= 0.0:
			_model.visible = true
		return
	_model.rotation.y = _t * 1.2
	_model.position.y = 0.3 + sin(_t * 2.0) * 0.12
