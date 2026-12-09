extends "res://scripts/enemies/enemy_base.gd"
class_name EnemySlime

var _hop_timer: float = 0.8
var _hop_dir: Vector3 = Vector3.ZERO
var _is_charging_hop: bool = false


func _init() -> void:
	enemy_name = "Glutek Mchu"
	max_hp = 36.0
	move_speed = 6.2
	contact_damage = 10.0
	contact_radius = 1.05
	essence_drop = 8


func _setup_collision_and_visuals() -> void:
	var col := CollisionShape3D.new()
	var shape := SphereShape3D.new()
	shape.radius = 0.58
	col.shape = shape
	col.position.y = 0.55
	add_child(col)

	var body := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = 0.58
	s.height = 0.98
	s.radial_segments = 16
	s.rings = 8
	body.mesh = s
	body.position.y = 0.50
	_register_colored_mesh(body, Color(0.50, 0.88, 0.56), Color(0.35, 0.78, 0.45), 0.25)
	visual_root.add_child(body)

	var sprout := MeshInstance3D.new()
	var leaf := SphereMesh.new()
	leaf.radius = 0.16
	leaf.height = 0.30
	sprout.mesh = leaf
	sprout.scale = Vector3(0.9, 0.35, 1.4)
	sprout.position = Vector3(0.0, 1.03, 0.0)
	sprout.rotation_degrees.x = -18.0
	_register_colored_mesh(sprout, Color(0.68, 0.95, 0.48))
	visual_root.add_child(sprout)

	var eye_mat := StandardMaterial3D.new()
	eye_mat.albedo_color = Color(0.12, 0.18, 0.14)
	for side in [-1.0, 1.0]:
		var eye := MeshInstance3D.new()
		var es := SphereMesh.new()
		es.radius = 0.075
		es.height = 0.15
		eye.mesh = es
		eye.material_override = eye_mat
		eye.position = Vector3(side * 0.19, 0.60, -0.49)
		visual_root.add_child(eye)


func _update_ai(delta: float, player: Node3D) -> void:
	var to_player := player.global_position - global_position
	to_player.y = 0.0
	if to_player.length_squared() > 0.01:
		var target_yaw := atan2(-to_player.x, -to_player.z)
		visual_root.rotation.y = lerp_angle(visual_root.rotation.y, target_yaw, delta * 8.0)

	if is_on_floor():
		velocity.x = lerpf(velocity.x, 0.0, delta * 9.0)
		velocity.z = lerpf(velocity.z, 0.0, delta * 9.0)
		_hop_timer -= delta
		if _hop_timer <= 0.32 and not _is_charging_hop:
			_is_charging_hop = true
			visual_root.scale = Vector3(1.25, 0.68, 1.25)
		if _hop_timer <= 0.0:
			_is_charging_hop = false
			_hop_timer = randf_range(0.85, 1.35)
			_hop_dir = to_player.normalized() if to_player.length_squared() > 0.01 else Vector3.FORWARD
			velocity.x = _hop_dir.x * move_speed
			velocity.z = _hop_dir.z * move_speed
			velocity.y = 6.8
			visual_root.scale = Vector3(0.80, 1.28, 0.80)
	else:
		velocity.x = _hop_dir.x * move_speed
		velocity.z = _hop_dir.z * move_speed
