extends CharacterBody3D
class_name PlayerController

const GameProjectileScript = preload("res://scripts/combat/projectile.gd")
const AoePulseScript = preload("res://scripts/combat/aoe_pulse.gd")

signal died
signal interact_target_changed(prompt_text: String)
signal cooldowns_updated(dash_ratio: float, special_ratio: float)

const GRAVITY := 22.0
const JUMP_VELOCITY := 8.6
const DASH_SPEED := 19.0
const DASH_DURATION := 0.20

@export var mouse_sensitivity: float = 0.0028

@onready var camera_pivot: Node3D = $CameraPivot
@onready var pitch_pivot: Node3D = $CameraPivot/PitchPivot
@onready var spring_arm: SpringArm3D = $CameraPivot/PitchPivot/SpringArm3D
@onready var camera: Camera3D = $CameraPivot/PitchPivot/SpringArm3D/Camera3D
@onready var visual_root: Node3D = $VisualRoot
@onready var muzzle: Marker3D = $VisualRoot/Muzzle

var _fire_timer: float = 0.0
var _special_timer: float = 0.0
var _dash_timer: float = 0.0
var _dash_cooldown_timer: float = 0.0
var _invuln_timer: float = 0.0
var _coyote_timer: float = 0.0
var _hurt_flash_timer: float = 0.0
var _dash_dir: Vector3 = Vector3.FORWARD
var _knockback_vel: Vector3 = Vector3.ZERO
var _aim_face_timer: float = 0.0
var _walk_bob_time: float = 0.0

var _leaf_node: Node3D
var _wand_tip_mat: StandardMaterial3D
var _body_mat: StandardMaterial3D
var _wisps: Array[MeshInstance3D] = []
var _wisp_angle: float = 0.0
var _wisp_fire_timer: float = 0.0
var _current_interactable: Node = null
var _is_dead: bool = false


func _ready() -> void:
	add_to_group("player")
	collision_layer = 2
	collision_mask = 1 | 4
	_build_spirit_visual()
	GameState.stats_changed.connect(_on_stats_changed)
	_on_stats_changed()


func reset_for_clearing(spawn_pos: Vector3) -> void:
	global_position = spawn_pos
	velocity = Vector3.ZERO
	_knockback_vel = Vector3.ZERO
	_dash_timer = 0.0
	_invuln_timer = 0.5
	_is_dead = false
	collision_mask = 1 | 4
	_on_stats_changed()


func _build_spirit_visual() -> void:
	var body_mesh := MeshInstance3D.new()
	var cap := CapsuleMesh.new()
	cap.radius = 0.42
	cap.height = 1.25
	cap.radial_segments = 16
	cap.rings = 8
	body_mesh.mesh = cap
	body_mesh.position.y = 0.72
	_body_mat = StandardMaterial3D.new()
	_body_mat.albedo_color = Color(0.95, 0.96, 0.88)
	_body_mat.emission_enabled = true
	_body_mat.emission = Color(0.65, 0.95, 0.72)
	_body_mat.emission_energy_multiplier = 0.22
	_body_mat.roughness = 0.55
	body_mesh.material_override = _body_mat
	visual_root.add_child(body_mesh)

	var cloak := MeshInstance3D.new()
	var cone := CylinderMesh.new()
	cone.top_radius = 0.34
	cone.bottom_radius = 0.54
	cone.height = 0.52
	cone.radial_segments = 14
	cloak.mesh = cone
	cloak.position.y = 0.48
	var cloak_mat := StandardMaterial3D.new()
	cloak_mat.albedo_color = Color(0.32, 0.68, 0.45)
	cloak_mat.roughness = 0.75
	cloak.material_override = cloak_mat
	visual_root.add_child(cloak)

	var eye_mat := StandardMaterial3D.new()
	eye_mat.albedo_color = Color(0.11, 0.16, 0.14)
	eye_mat.roughness = 0.2
	for side in [-1.0, 1.0]:
		var eye := MeshInstance3D.new()
		var s := SphereMesh.new()
		s.radius = 0.065
		s.height = 0.13
		eye.mesh = s
		eye.material_override = eye_mat
		eye.position = Vector3(side * 0.15, 0.96, -0.37)
		visual_root.add_child(eye)

	_leaf_node = Node3D.new()
	_leaf_node.position = Vector3(0.0, 1.34, 0.0)
	visual_root.add_child(_leaf_node)

	var leaf_mat := StandardMaterial3D.new()
	leaf_mat.albedo_color = Color(0.55, 0.90, 0.45)
	leaf_mat.roughness = 0.6

	var stem := MeshInstance3D.new()
	var stem_cyl := CylinderMesh.new()
	stem_cyl.top_radius = 0.03
	stem_cyl.bottom_radius = 0.04
	stem_cyl.height = 0.18
	stem.mesh = stem_cyl
	stem.position.y = 0.08
	stem.material_override = leaf_mat
	_leaf_node.add_child(stem)

	for side in [-1.0, 1.0]:
		var leaf := MeshInstance3D.new()
		var lm := SphereMesh.new()
		lm.radius = 0.14
		lm.height = 0.28
		leaf.mesh = lm
		leaf.scale = Vector3(0.85, 0.32, 1.55)
		leaf.position = Vector3(side * 0.12, 0.18, 0.0)
		leaf.rotation_degrees = Vector3(0.0, side * -25.0, side * -24.0)
		leaf.material_override = leaf_mat
		_leaf_node.add_child(leaf)

	var wand := Node3D.new()
	wand.position = Vector3(0.54, 0.85, -0.25)
	visual_root.add_child(wand)

	var staff_mesh := MeshInstance3D.new()
	var staff_cyl := CylinderMesh.new()
	staff_cyl.top_radius = 0.035
	staff_cyl.bottom_radius = 0.045
	staff_cyl.height = 0.85
	staff_mesh.mesh = staff_cyl
	staff_mesh.rotation_degrees.x = 65.0
	var wood_mat := StandardMaterial3D.new()
	wood_mat.albedo_color = Color(0.48, 0.33, 0.22)
	wood_mat.roughness = 0.85
	staff_mesh.material_override = wood_mat
	wand.add_child(staff_mesh)

	var tip := MeshInstance3D.new()
	var tip_sphere := SphereMesh.new()
	tip_sphere.radius = 0.12
	tip_sphere.height = 0.24
	tip.mesh = tip_sphere
	tip.position = Vector3(0.0, 0.18, -0.38)
	_wand_tip_mat = StandardMaterial3D.new()
	_wand_tip_mat.albedo_color = Color(0.7, 0.96, 0.6)
	_wand_tip_mat.emission_enabled = true
	_wand_tip_mat.emission = Color(0.7, 0.96, 0.6)
	_wand_tip_mat.emission_energy_multiplier = 2.0
	tip.material_override = _wand_tip_mat
	wand.add_child(tip)


func _on_stats_changed() -> void:
	var stats := GameState.get_player_stats()
	var weapon: Dictionary = stats["weapon"]
	if _wand_tip_mat:
		var c: Color = weapon["color"]
		_wand_tip_mat.albedo_color = c
		_wand_tip_mat.emission = c
	_sync_wisps(int(stats["wisp_count"]))


func _sync_wisps(target_count: int) -> void:
	while _wisps.size() < target_count:
		var wisp := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.14
		sm.height = 0.28
		wisp.mesh = sm
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.8, 1.0, 0.6)
		mat.emission_enabled = true
		mat.emission = Color(0.75, 1.0, 0.55)
		mat.emission_energy_multiplier = 2.2
		wisp.material_override = mat
		add_child(wisp)
		_wisps.append(wisp)

	while _wisps.size() > target_count:
		var removed: MeshInstance3D = _wisps.pop_back()
		removed.queue_free()


func _unhandled_input(event: InputEvent) -> void:
	if _is_dead or not GameState.is_run_active:
		return
	if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		return
	if event is InputEventMouseMotion:
		var motion := event as InputEventMouseMotion
		camera_pivot.rotate_y(-motion.relative.x * mouse_sensitivity)
		pitch_pivot.rotation.x = clampf(
			pitch_pivot.rotation.x - motion.relative.y * mouse_sensitivity,
			-0.72,
			0.52
		)


func _physics_process(delta: float) -> void:
	if _is_dead:
		return
	if not GameState.is_run_active:
		velocity = Vector3.ZERO
		return

	var stats := GameState.get_player_stats()
	_update_timers(delta, stats)
	_update_wisps(delta, stats)
	_update_interactable()

	if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_handle_movement(delta, stats)
		_handle_combat(stats)
	else:
		velocity.x = lerpf(velocity.x, 0.0, delta * 10.0)
		velocity.z = lerpf(velocity.z, 0.0, delta * 10.0)
		if not is_on_floor():
			velocity.y -= GRAVITY * delta
		move_and_slide()

	_update_visual_animation(delta)


func _update_timers(delta: float, stats: Dictionary) -> void:
	_fire_timer = maxf(0.0, _fire_timer - delta)
	_special_timer = maxf(0.0, _special_timer - delta)
	_dash_cooldown_timer = maxf(0.0, _dash_cooldown_timer - delta)
	_invuln_timer = maxf(0.0, _invuln_timer - delta)
	_aim_face_timer = maxf(0.0, _aim_face_timer - delta)

	if _hurt_flash_timer > 0.0:
		_hurt_flash_timer -= delta
		if _hurt_flash_timer <= 0.0 and _body_mat:
			_body_mat.albedo_color = Color(0.95, 0.96, 0.88)
			_body_mat.emission = Color(0.65, 0.95, 0.72)

	var dash_cd: float = float(stats["dash_cooldown"])
	var special_cd: float = float(stats["special_cooldown"])
	var dash_ratio := 1.0 - clampf(_dash_cooldown_timer / maxf(0.01, dash_cd), 0.0, 1.0)
	var special_ratio := 1.0 - clampf(_special_timer / maxf(0.01, special_cd), 0.0, 1.0)
	cooldowns_updated.emit(dash_ratio, special_ratio)


func _handle_movement(delta: float, stats: Dictionary) -> void:
	if is_on_floor():
		_coyote_timer = 0.12
	else:
		_coyote_timer = maxf(0.0, _coyote_timer - delta)
		velocity.y -= GRAVITY * delta

	var input_vec := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var cam_basis := camera_pivot.global_transform.basis
	var cam_forward := -cam_basis.z
	cam_forward.y = 0.0
	cam_forward = cam_forward.normalized()
	var cam_right := cam_basis.x
	cam_right.y = 0.0
	cam_right = cam_right.normalized()

	var move_dir := (cam_right * input_vec.x - cam_forward * input_vec.y)
	if move_dir.length_squared() > 0.001:
		move_dir = move_dir.normalized()

	if Input.is_action_just_pressed("jump") and _coyote_timer > 0.0:
		velocity.y = JUMP_VELOCITY
		_coyote_timer = 0.0
		AudioManager.play_sfx("jump", 0.06)
		visual_root.scale = Vector3(0.84, 1.22, 0.84)

	if Input.is_action_just_pressed("dash") and _dash_cooldown_timer <= 0.0:
		_start_dash(move_dir if move_dir.length_squared() > 0.01 else cam_forward, stats)

	if _dash_timer > 0.0:
		_dash_timer -= delta
		velocity.x = _dash_dir.x * DASH_SPEED
		velocity.z = _dash_dir.z * DASH_SPEED
		if _dash_timer <= 0.0:
			collision_mask = 1 | 4
	else:
		var target_speed: float = float(stats["move_speed"])
		var target_vx := move_dir.x * target_speed + _knockback_vel.x
		var target_vz := move_dir.z * target_speed + _knockback_vel.z
		var accel := 14.0 if is_on_floor() else 7.0
		velocity.x = lerpf(velocity.x, target_vx, delta * accel)
		velocity.z = lerpf(velocity.z, target_vz, delta * accel)
		_knockback_vel = _knockback_vel.lerp(Vector3.ZERO, delta * 9.0)

	if _aim_face_timer > 0.0:
		var target_yaw := atan2(-cam_forward.x, -cam_forward.z)
		visual_root.rotation.y = lerp_angle(visual_root.rotation.y, target_yaw, delta * 18.0)
	elif move_dir.length_squared() > 0.01:
		var move_yaw := atan2(-move_dir.x, -move_dir.z)
		visual_root.rotation.y = lerp_angle(visual_root.rotation.y, move_yaw, delta * 12.0)

	move_and_slide()


func _start_dash(dir: Vector3, stats: Dictionary) -> void:
	_dash_dir = dir.normalized()
	_dash_timer = DASH_DURATION
	_dash_cooldown_timer = float(stats["dash_cooldown"])
	_invuln_timer = maxf(_invuln_timer, 0.30)
	collision_mask = 1
	AudioManager.play_sfx("dash", 0.08)
	visual_root.scale = Vector3(1.22, 0.78, 1.22)

	var cloak_lvl := int(stats["cloak_level"])
	if cloak_lvl > 0:
		var pulse := AoePulseScript.new()
		pulse.setup({
			"radius": 2.6 + cloak_lvl * 0.4,
			"duration": 1.6,
			"damage": 7.0 * cloak_lvl,
			"targets_enemies": true,
			"color": Color(0.45, 0.92, 0.56),
			"knockback": 1.5,
			"damage_interval": 0.45
		})
		_get_entity_container().add_child(pulse)
		pulse.global_position = global_position


func _handle_combat(stats: Dictionary) -> void:
	if Input.is_action_pressed("shoot") and _fire_timer <= 0.0:
		_fire_primary(stats)
	if Input.is_action_just_pressed("special") and _special_timer <= 0.0:
		_fire_special(stats)
	if Input.is_action_just_pressed("interact") and _current_interactable and is_instance_valid(_current_interactable):
		if _current_interactable.has_method("interact"):
			_current_interactable.interact(self)


func _fire_primary(stats: Dictionary) -> void:
	_fire_timer = float(stats["fire_interval"])
	_aim_face_timer = 0.32

	var weapon: Dictionary = stats["weapon"]
	var aim_point := _get_aim_point()
	var origin := muzzle.global_position
	var base_dir := (aim_point - origin).normalized()
	var count := int(stats["projectile_count"])
	var spread := float(stats["spread_angle"])

	for i in count:
		var offset_angle := 0.0
		if count > 1:
			offset_angle = (float(i) - float(count - 1) * 0.5) * spread
		else:
			offset_angle = randf_range(-spread, spread)
		var shot_dir := base_dir.rotated(Vector3.UP, offset_angle).normalized()
		_spawn_projectile({
			"direction": shot_dir,
			"speed": float(stats["projectile_speed"]),
			"damage": float(stats["damage"]),
			"aoe_radius": float(stats["aoe_radius"]),
			"bounces": int(stats["bounces"]),
			"is_player": true,
			"color": weapon["color"],
			"knockback": 4.2 if float(stats["aoe_radius"]) <= 0.0 else 7.0,
			"radius": 0.22 if float(stats["aoe_radius"]) <= 0.0 else 0.30
		}, origin)

	if weapon["id"] == "sunflower_staff":
		AudioManager.play_sfx("shoot_heavy", 0.07)
	else:
		AudioManager.play_sfx("shoot", 0.09)
	visual_root.scale = Vector3(1.10, 0.92, 1.10)


func _fire_special(stats: Dictionary) -> void:
	_special_timer = float(stats["special_cooldown"])
	_aim_face_timer = 0.45

	var weapon: Dictionary = stats["weapon"]
	var power_mult := float(stats["special_power_mult"])
	var aim_point := _get_aim_point()
	var origin := muzzle.global_position
	var base_dir := (aim_point - origin).normalized()
	AudioManager.play_sfx("special", 0.04)

	match weapon["id"]:
		"willow_bow":
			var bolts := 7
			for i in bolts:
				var ang := (float(i) - float(bolts - 1) * 0.5) * 0.11
				_spawn_projectile({
					"direction": base_dir.rotated(Vector3.UP, ang).normalized(),
					"speed": float(stats["projectile_speed"]) * 1.15,
					"damage": float(stats["damage"]) * 1.35 * power_mult,
					"bounces": int(stats["bounces"]) + 1,
					"is_player": true,
					"color": Color(0.55, 1.0, 0.92),
					"knockback": 5.5,
					"radius": 0.25
				}, origin)
		"sunflower_staff":
			_spawn_projectile({
				"direction": base_dir,
				"speed": 22.0,
				"damage": float(stats["damage"]) * 2.1 * power_mult,
				"aoe_radius": 5.2 * power_mult,
				"bounces": 0,
				"is_player": true,
				"color": Color(1.0, 0.88, 0.32),
				"knockback": 11.0,
				"radius": 0.46
			}, origin)
		_:
			_spawn_projectile({
				"direction": base_dir,
				"speed": 30.0,
				"damage": float(stats["damage"]) * 2.2 * power_mult,
				"aoe_radius": 4.4 * power_mult,
				"bounces": int(stats["bounces"]),
				"is_player": true,
				"color": Color(0.84, 1.0, 0.56),
				"knockback": 9.5,
				"radius": 0.40
			}, origin)

	if GameState.get_blessing_stacks("golden_nova") > 0:
		GameState.heal_player(4.0)


func _spawn_projectile(params: Dictionary, origin: Vector3) -> void:
	var proj := GameProjectileScript.new()
	proj.setup(params)
	_get_entity_container().add_child(proj)
	proj.global_position = origin


func _get_entity_container() -> Node:
	var parent := get_parent()
	if parent == null:
		return self
	var entities_node := parent.get_node_or_null("Entities")
	return entities_node if entities_node else parent


func _get_aim_point() -> Vector3:
	var viewport_size := get_viewport().get_visible_rect().size
	var center := viewport_size * 0.5
	var ray_origin := camera.project_ray_origin(center)
	var ray_dir := camera.project_ray_normal(center)
	var ray_end := ray_origin + ray_dir * 85.0

	var space := get_world_3d().direct_space_state
	var query := PhysicsRayQueryParameters3D.create(ray_origin, ray_end, 1 | 4)
	query.exclude = [get_rid()]
	var hit := space.intersect_ray(query)
	if not hit.is_empty():
		var cam_to_hit := ray_origin.distance_to(hit["position"])
		var cam_to_player := ray_origin.distance_to(global_position + Vector3(0.0, 1.0, 0.0))
		if cam_to_hit > cam_to_player - 0.3:
			return hit["position"]
	return ray_end


func _update_wisps(delta: float, stats: Dictionary) -> void:
	if _wisps.is_empty():
		return
	_wisp_angle += delta * 2.6
	for i in _wisps.size():
		var ang := _wisp_angle + (TAU / float(_wisps.size())) * float(i)
		_wisps[i].position = Vector3(cos(ang) * 1.45, 1.05 + sin(_wisp_angle * 2.0 + i) * 0.18, sin(ang) * 1.45)

	_wisp_fire_timer -= delta
	if _wisp_fire_timer <= 0.0:
		_wisp_fire_timer = 0.85
		var nearest := _find_nearest_enemy(12.5)
		if nearest:
			var origin := _wisps[0].global_position
			var dir := ((nearest.global_position + Vector3(0.0, 0.7, 0.0)) - origin).normalized()
			_spawn_projectile({
				"direction": dir,
				"speed": 26.0,
				"damage": float(stats["damage"]) * 0.55,
				"is_player": true,
				"color": Color(0.82, 1.0, 0.55),
				"knockback": 2.0,
				"radius": 0.16
			}, origin)


func _find_nearest_enemy(max_dist: float) -> Node3D:
	var best: Node3D = null
	var best_d := max_dist
	for enemy_node in get_tree().get_nodes_in_group("enemies"):
		var enemy := enemy_node as Node3D
		if enemy == null or not is_instance_valid(enemy):
			continue
		var d: float = global_position.distance_to(enemy.global_position)
		if d < best_d:
			best_d = d
			best = enemy
	return best


func _update_interactable() -> void:
	var best: Node3D = null
	var best_dist := 3.4
	for node_raw in get_tree().get_nodes_in_group("interactable"):
		var node := node_raw as Node3D
		if node == null or not is_instance_valid(node):
			continue
		var d: float = global_position.distance_to(node.global_position)
		if d < best_dist:
			best_dist = d
			best = node
	if best != _current_interactable:
		_current_interactable = best
		if best and best.has_method("get_interact_prompt"):
			interact_target_changed.emit(best.get_interact_prompt())
		else:
			interact_target_changed.emit("")


func _update_visual_animation(delta: float) -> void:
	visual_root.scale = visual_root.scale.lerp(Vector3.ONE, delta * 12.0)
	var horiz_speed := Vector2(velocity.x, velocity.z).length()
	if horiz_speed > 0.6 and is_on_floor():
		_walk_bob_time += delta * 11.0
		visual_root.position.y = absf(sin(_walk_bob_time)) * 0.08
	else:
		visual_root.position.y = lerpf(visual_root.position.y, 0.0, delta * 10.0)
	if _leaf_node:
		_leaf_node.rotation.z = sin(_walk_bob_time * 0.6) * 0.10


func take_damage(amount: float, knockback: Vector3 = Vector3.ZERO) -> void:
	if _is_dead or _invuln_timer > 0.0 or not GameState.is_run_active:
		return
	GameState.current_hp = maxf(0.0, GameState.current_hp - amount)
	GameState.stats_changed.emit()
	_invuln_timer = 0.65
	_hurt_flash_timer = 0.20
	_knockback_vel = Vector3(knockback.x, 0.0, knockback.z)
	if _body_mat:
		_body_mat.albedo_color = Color(1.0, 0.52, 0.52)
		_body_mat.emission = Color(1.0, 0.35, 0.35)
	AudioManager.play_sfx("player_hurt", 0.05)

	if GameState.current_hp <= 0.0:
		_is_dead = true
		died.emit()
