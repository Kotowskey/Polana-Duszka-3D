extends "res://scripts/enemies/enemy_base.gd"
class_name EnemyBoss

const GameProjectileScript = preload("res://scripts/combat/projectile.gd")
const AoePulseScript = preload("res://scripts/combat/aoe_pulse.gd")

signal minion_spawn_requested(pos: Vector3)

enum BossAction { IDLE, RING_WINDUP, LEAP_WINDUP, LEAPING, SUMMON_WINDUP }

var _action: BossAction = BossAction.IDLE
var _action_timer: float = 1.4
var _pattern_index: int = 0
var _leap_target: Vector3 = Vector3.ZERO
var _shockwave_spawned: bool = false


func _init() -> void:
	enemy_name = "Starszy Borowik"
	max_hp = 460.0
	move_speed = 3.2
	contact_damage = 16.0
	contact_radius = 1.95
	essence_drop = 60
	is_boss = true
	knockback_resist = 4.5


func _setup_collision_and_visuals() -> void:
	var col := CollisionShape3D.new()
	var shape := CapsuleShape3D.new()
	shape.radius = 1.25
	shape.height = 3.1
	col.shape = shape
	col.position.y = 1.55
	add_child(col)

	var stalk := MeshInstance3D.new()
	var sc := CylinderMesh.new()
	sc.top_radius = 0.78
	sc.bottom_radius = 1.05
	sc.height = 1.85
	stalk.mesh = sc
	stalk.position.y = 0.95
	_register_colored_mesh(stalk, Color(0.95, 0.90, 0.80))
	visual_root.add_child(stalk)

	var cap := MeshInstance3D.new()
	var cs := SphereMesh.new()
	cs.radius = 1.75
	cs.height = 1.45
	cap.mesh = cs
	cap.position.y = 2.25
	_register_colored_mesh(cap, Color(0.56, 0.36, 0.68), Color(0.45, 0.25, 0.62), 0.35)
	visual_root.add_child(cap)

	var spot_mat := StandardMaterial3D.new()
	spot_mat.albedo_color = Color(1.0, 0.86, 0.45)
	spot_mat.emission_enabled = true
	spot_mat.emission = Color(1.0, 0.82, 0.36)
	spot_mat.emission_energy_multiplier = 1.3
	for i in 6:
		var ang := (TAU / 6.0) * float(i)
		var spot := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.22
		sm.height = 0.26
		spot.mesh = sm
		spot.material_override = spot_mat
		spot.position = Vector3(cos(ang) * 1.15, 2.45, sin(ang) * 1.15)
		visual_root.add_child(spot)

	var eye_mat := StandardMaterial3D.new()
	eye_mat.albedo_color = Color(1.0, 0.88, 0.42)
	eye_mat.emission_enabled = true
	eye_mat.emission = Color(1.0, 0.82, 0.32)
	eye_mat.emission_energy_multiplier = 1.6
	for side in [-1.0, 1.0]:
		var eye := MeshInstance3D.new()
		var es := SphereMesh.new()
		es.radius = 0.14
		es.height = 0.24
		eye.mesh = es
		eye.material_override = eye_mat
		eye.position = Vector3(side * 0.38, 1.25, -0.82)
		visual_root.add_child(eye)


func _update_ai(delta: float, player: Node3D) -> void:
	var phase2 := hp <= max_hp * 0.5
	var speed_factor := 1.32 if phase2 else 1.0

	var to_player := player.global_position - global_position
	to_player.y = 0.0
	var dir := to_player.normalized() if to_player.length_squared() > 0.01 else Vector3.FORWARD
	var yaw := atan2(-dir.x, -dir.z)
	visual_root.rotation.y = lerp_angle(visual_root.rotation.y, yaw, delta * 6.0)

	_action_timer -= delta
	match _action:
		BossAction.IDLE:
			velocity.x = lerpf(velocity.x, dir.x * move_speed * speed_factor, delta * 4.0)
			velocity.z = lerpf(velocity.z, dir.z * move_speed * speed_factor, delta * 4.0)
			if _action_timer <= 0.0:
				_choose_next_action(player, phase2)
		BossAction.RING_WINDUP:
			velocity.x = lerpf(velocity.x, 0.0, delta * 8.0)
			velocity.z = lerpf(velocity.z, 0.0, delta * 8.0)
			visual_root.scale = Vector3(1.16, 0.84, 1.16)
			if _action_timer <= 0.0:
				_fire_spore_ring(14 if phase2 else 10)
				if phase2:
					_fire_aimed_fan(player)
				_action = BossAction.IDLE
				_action_timer = 1.35 / speed_factor
		BossAction.LEAP_WINDUP:
			velocity.x = lerpf(velocity.x, 0.0, delta * 10.0)
			velocity.z = lerpf(velocity.z, 0.0, delta * 10.0)
			visual_root.scale = Vector3(1.24, 0.72, 1.24)
			if _action_timer <= 0.0:
				_leap_target = player.global_position
				var jump_dir := (_leap_target - global_position)
				jump_dir.y = 0.0
				var dist := minf(11.0, jump_dir.length())
				var norm := jump_dir.normalized() if jump_dir.length_squared() > 0.01 else dir
				velocity.x = norm.x * dist * 1.1
				velocity.z = norm.z * dist * 1.1
				velocity.y = 11.5
				_shockwave_spawned = false
				_action = BossAction.LEAPING
				_action_timer = 0.25
		BossAction.LEAPING:
			if _action_timer <= 0.0 and is_on_floor():
				velocity.x = 0.0
				velocity.z = 0.0
				if not _shockwave_spawned:
					_shockwave_spawned = true
					_spawn_shockwave()
				_action = BossAction.IDLE
				_action_timer = 1.55 / speed_factor
		BossAction.SUMMON_WINDUP:
			velocity.x = 0.0
			velocity.z = 0.0
			visual_root.scale = Vector3(0.9, 1.22, 0.9)
			if _action_timer <= 0.0:
				_summon_minions()
				_action = BossAction.IDLE
				_action_timer = 1.5 / speed_factor


func _choose_next_action(_player: Node3D, _phase2: bool) -> void:
	_pattern_index = (_pattern_index + 1) % 3
	match _pattern_index:
		0:
			_action = BossAction.RING_WINDUP
			_action_timer = 0.55
		1:
			_action = BossAction.LEAP_WINDUP
			_action_timer = 0.55
			AudioManager.play_sfx("boss_roar", 0.04)
		2:
			var active_enemies := get_tree().get_nodes_in_group("enemies").size()
			if active_enemies <= 3:
				_action = BossAction.SUMMON_WINDUP
				_action_timer = 0.65
			else:
				_action = BossAction.RING_WINDUP
				_action_timer = 0.55


func _fire_spore_ring(count: int) -> void:
	var parent := get_parent()
	if parent == null:
		return
	AudioManager.play_sfx("shoot_heavy", 0.05)
	var origin := global_position + Vector3(0.0, 1.4, 0.0)
	var offset := randf() * TAU
	for i in count:
		var ang := offset + (TAU / float(count)) * float(i)
		var dir := Vector3(cos(ang), -0.05, sin(ang)).normalized()
		var proj := GameProjectileScript.new()
		proj.setup({
			"direction": dir,
			"speed": 11.5,
			"damage": 14.0,
			"is_player": false,
			"color": Color(0.95, 0.48, 0.85),
			"radius": 0.34,
			"lifetime": 4.2
		})
		parent.add_child(proj)
		proj.global_position = origin


func _fire_aimed_fan(player: Node3D) -> void:
	var parent := get_parent()
	if parent == null:
		return
	var origin := global_position + Vector3(0.0, 1.5, 0.0)
	var base := (player.global_position + Vector3(0.0, 0.8, 0.0) - origin).normalized()
	for i in 3:
		var ang := (float(i) - 1.0) * 0.22
		var proj := GameProjectileScript.new()
		proj.setup({
			"direction": base.rotated(Vector3.UP, ang),
			"speed": 14.5,
			"damage": 15.0,
			"is_player": false,
			"color": Color(1.0, 0.72, 0.38),
			"radius": 0.32,
			"lifetime": 4.0
		})
		parent.add_child(proj)
		proj.global_position = origin


func _spawn_shockwave() -> void:
	var parent := get_parent()
	if parent == null:
		return
	var pulse := AoePulseScript.new()
	pulse.setup({
		"radius": 6.8,
		"duration": 0.45,
		"damage": 18.0,
		"targets_enemies": false,
		"color": Color(0.96, 0.62, 0.38),
		"knockback": 10.0,
		"delay_before_hit": 0.55
	})
	parent.add_child(pulse)
	pulse.global_position = Vector3(global_position.x, 0.05, global_position.z)


func _summon_minions() -> void:
	for i in 2:
		var ang := randf() * TAU
		var spawn_pos := global_position + Vector3(cos(ang) * 4.5, 0.2, sin(ang) * 4.5)
		minion_spawn_requested.emit(spawn_pos)
