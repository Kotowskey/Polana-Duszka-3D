extends "res://scripts/enemies/enemy_base.gd"
class_name EnemyBeetle

enum State { ORBIT, TELEGRAPH, CHARGE, RECOVER }

var _state: State = State.ORBIT
var _state_timer: float = 1.6
var _charge_dir: Vector3 = Vector3.FORWARD
var _orbit_sign: float = 1.0


func _init() -> void:
	enemy_name = "Cierniowy Żuk"
	max_hp = 56.0
	move_speed = 4.6
	contact_damage = 14.0
	contact_radius = 1.15
	essence_drop = 12
	knockback_resist = 1.3
	_orbit_sign = -1.0 if randf() < 0.5 else 1.0


func _setup_collision_and_visuals() -> void:
	var col := CollisionShape3D.new()
	var shape := SphereShape3D.new()
	shape.radius = 0.62
	col.shape = shape
	col.position.y = 0.58
	add_child(col)

	var shell := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.62
	sm.height = 0.90
	shell.mesh = sm
	shell.scale = Vector3(1.0, 0.82, 1.25)
	shell.position.y = 0.50
	_register_colored_mesh(shell, Color(0.32, 0.62, 0.72), Color(0.20, 0.50, 0.62), 0.18)
	visual_root.add_child(shell)

	var horn_mat := StandardMaterial3D.new()
	horn_mat.albedo_color = Color(0.96, 0.80, 0.36)
	horn_mat.emission_enabled = true
	horn_mat.emission = Color(0.95, 0.75, 0.28)
	horn_mat.emission_energy_multiplier = 0.8
	for side in [-1.0, 1.0]:
		var horn := MeshInstance3D.new()
		var hc := CylinderMesh.new()
		hc.top_radius = 0.02
		hc.bottom_radius = 0.09
		hc.height = 0.40
		horn.mesh = hc
		horn.material_override = horn_mat
		horn.position = Vector3(side * 0.22, 0.62, -0.68)
		horn.rotation_degrees = Vector3(-55.0, side * -12.0, 0.0)
		visual_root.add_child(horn)


func _update_ai(delta: float, player: Node3D) -> void:
	var to_player := player.global_position - global_position
	to_player.y = 0.0
	var dist := to_player.length()
	var dir := to_player.normalized() if dist > 0.01 else Vector3.FORWARD

	_state_timer -= delta
	match _state:
		State.ORBIT:
			var yaw := atan2(-dir.x, -dir.z)
			visual_root.rotation.y = lerp_angle(visual_root.rotation.y, yaw, delta * 9.0)
			var tangent := Vector3(-dir.z, 0.0, dir.x) * _orbit_sign
			var approach := dir * (0.7 if dist > 7.5 else 0.1)
			var desired := (tangent + approach).normalized() * move_speed
			velocity.x = lerpf(velocity.x, desired.x, delta * 6.0)
			velocity.z = lerpf(velocity.z, desired.z, delta * 6.0)
			if _state_timer <= 0.0 and dist < 15.0:
				_state = State.TELEGRAPH
				_state_timer = 0.60
				_charge_dir = dir
		State.TELEGRAPH:
			velocity.x = lerpf(velocity.x, 0.0, delta * 12.0)
			velocity.z = lerpf(velocity.z, 0.0, delta * 12.0)
			_charge_dir = dir
			var yaw := atan2(-_charge_dir.x, -_charge_dir.z)
			visual_root.rotation.y = lerp_angle(visual_root.rotation.y, yaw, delta * 14.0)
			visual_root.scale = Vector3(1.18, 0.78, 0.85)
			if not body_materials.is_empty():
				body_materials[0].albedo_color = Color(0.98, 0.78, 0.34)
			if _state_timer <= 0.0:
				_state = State.CHARGE
				_state_timer = 0.48
				if not body_materials.is_empty():
					body_materials[0].albedo_color = base_colors[0]
		State.CHARGE:
			velocity.x = _charge_dir.x * 15.5
			velocity.z = _charge_dir.z * 15.5
			if _state_timer <= 0.0:
				_state = State.RECOVER
				_state_timer = 0.70
		State.RECOVER:
			velocity.x = lerpf(velocity.x, 0.0, delta * 8.0)
			velocity.z = lerpf(velocity.z, 0.0, delta * 8.0)
			if _state_timer <= 0.0:
				_state = State.ORBIT
				_state_timer = randf_range(1.4, 2.2)
