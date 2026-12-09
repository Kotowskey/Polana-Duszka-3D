extends "res://scripts/enemies/enemy_base.gd"
class_name EnemyShroom

const GameProjectileScript = preload("res://scripts/combat/projectile.gd")

var _shoot_timer: float = 1.4
var _telegraph_timer: float = 0.0
var _strafe_sign: float = 1.0


func _init() -> void:
	enemy_name = "Grzybek Zarodnikowy"
	max_hp = 46.0
	move_speed = 3.5
	contact_damage = 8.0
	contact_radius = 0.95
	essence_drop = 11
	_strafe_sign = -1.0 if randf() < 0.5 else 1.0


func _setup_collision_and_visuals() -> void:
	var col := CollisionShape3D.new()
	var shape := CapsuleShape3D.new()
	shape.radius = 0.48
	shape.height = 1.35
	col.shape = shape
	col.position.y = 0.7
	add_child(col)

	var stalk := MeshInstance3D.new()
	var sc := CylinderMesh.new()
	sc.top_radius = 0.30
	sc.bottom_radius = 0.38
	sc.height = 0.78
	stalk.mesh = sc
	stalk.position.y = 0.40
	_register_colored_mesh(stalk, Color(0.95, 0.91, 0.82))
	visual_root.add_child(stalk)

	var cap := MeshInstance3D.new()
	var cs := SphereMesh.new()
	cs.radius = 0.68
	cs.height = 0.72
	cap.mesh = cs
	cap.position.y = 0.96
	_register_colored_mesh(cap, Color(0.86, 0.44, 0.62), Color(0.75, 0.35, 0.65), 0.20)
	visual_root.add_child(cap)

	var spot_mat := StandardMaterial3D.new()
	spot_mat.albedo_color = Color(0.98, 0.92, 0.85)
	for offset in [Vector3(0.36, 1.12, 0.15), Vector3(-0.34, 1.10, -0.20), Vector3(0.05, 1.24, -0.35)]:
		var spot := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.11
		sm.height = 0.16
		spot.mesh = sm
		spot.material_override = spot_mat
		spot.position = offset
		visual_root.add_child(spot)

	var eye_mat := StandardMaterial3D.new()
	eye_mat.albedo_color = Color(0.14, 0.12, 0.18)
	for side in [-1.0, 1.0]:
		var eye := MeshInstance3D.new()
		var es := SphereMesh.new()
		es.radius = 0.06
		es.height = 0.12
		eye.mesh = es
		eye.material_override = eye_mat
		eye.position = Vector3(side * 0.14, 0.56, -0.33)
		visual_root.add_child(eye)


func _update_ai(delta: float, player: Node3D) -> void:
	var to_player := player.global_position - global_position
	to_player.y = 0.0
	var dist := to_player.length()
	var dir := to_player.normalized() if dist > 0.01 else Vector3.FORWARD

	var yaw := atan2(-dir.x, -dir.z)
	visual_root.rotation.y = lerp_angle(visual_root.rotation.y, yaw, delta * 9.0)

	var desired_vel := Vector3.ZERO
	if dist < 6.5:
		desired_vel = -dir * move_speed
	elif dist > 12.5:
		desired_vel = dir * move_speed
	else:
		var tangent := Vector3(-dir.z, 0.0, dir.x) * _strafe_sign
		desired_vel = tangent * (move_speed * 0.65)

	velocity.x = lerpf(velocity.x, desired_vel.x, delta * 6.0)
	velocity.z = lerpf(velocity.z, desired_vel.z, delta * 6.0)

	if _telegraph_timer > 0.0:
		_telegraph_timer -= delta
		visual_root.scale = Vector3(1.18, 0.85, 1.18)
		if _telegraph_timer <= 0.0:
			_fire_spore(player)
			_shoot_timer = randf_range(1.75, 2.35)
	else:
		_shoot_timer -= delta
		if _shoot_timer <= 0.0 and dist < 24.0:
			_telegraph_timer = 0.35


func _fire_spore(player: Node3D) -> void:
	var parent := get_parent()
	if parent == null:
		return
	var origin := global_position + Vector3(0.0, 0.95, 0.0)
	var target := player.global_position + Vector3(0.0, 0.8, 0.0)
	var shot_dir := (target - origin).normalized()
	var proj := GameProjectileScript.new()
	proj.setup({
		"direction": shot_dir,
		"speed": 13.5,
		"damage": 12.0,
		"is_player": false,
		"color": Color(0.88, 0.45, 0.96),
		"radius": 0.28,
		"lifetime": 4.0
	})
	parent.add_child(proj)
	proj.global_position = origin
	visual_root.scale = Vector3(0.88, 1.20, 0.88)
