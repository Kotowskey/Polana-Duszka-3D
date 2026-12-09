extends CharacterBody3D
class_name EnemyBase

const EssenceOrbScript = preload("res://scripts/combat/essence_orb.gd")

signal defeated(enemy: EnemyBase, is_boss: bool)
signal boss_hp_changed(boss_name: String, hp: float, max_hp: float)

const GRAVITY := 22.0

var enemy_name: String = "Stworek"
var max_hp: float = 40.0
var hp: float = 40.0
var move_speed: float = 4.0
var contact_damage: float = 12.0
var contact_radius: float = 1.05
var essence_drop: int = 8
var is_boss: bool = false
var knockback_resist: float = 1.0

var visual_root: Node3D
var body_materials: Array[StandardMaterial3D] = []
var base_colors: Array[Color] = []

var _knockback_vel: Vector3 = Vector3.ZERO
var _flash_timer: float = 0.0
var _spawn_grace: float = 0.55
var _contact_cooldown: float = 0.0
var _hp_bar_root: Node3D
var _hp_bar_fill: MeshInstance3D
var _is_dead: bool = false


func _ready() -> void:
	add_to_group("enemies")
	collision_layer = 4
	collision_mask = 1 | 4
	hp = max_hp

	visual_root = Node3D.new()
	visual_root.name = "VisualRoot"
	add_child(visual_root)

	_setup_collision_and_visuals()
	if not is_boss:
		_build_floating_hp_bar()

	visual_root.scale = Vector3.ONE * 0.1
	var tw := create_tween()
	tw.tween_property(visual_root, "scale", Vector3.ONE, 0.38).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)

	if is_boss:
		boss_hp_changed.emit(enemy_name, hp, max_hp)


func _setup_collision_and_visuals() -> void:
	pass


func _register_colored_mesh(mesh_inst: MeshInstance3D, color: Color, emission_color: Color = Color.BLACK, emission_energy: float = 0.0) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.6
	if emission_energy > 0.0:
		mat.emission_enabled = true
		mat.emission = emission_color
		mat.emission_energy_multiplier = emission_energy
	mesh_inst.material_override = mat
	body_materials.append(mat)
	base_colors.append(color)
	return mat


func _build_floating_hp_bar() -> void:
	_hp_bar_root = Node3D.new()
	_hp_bar_root.position = Vector3(0.0, 1.85, 0.0)
	_hp_bar_root.visible = false
	add_child(_hp_bar_root)

	var bg := MeshInstance3D.new()
	var bg_box := BoxMesh.new()
	bg_box.size = Vector3(1.1, 0.12, 0.04)
	bg.mesh = bg_box
	var bg_mat := StandardMaterial3D.new()
	bg_mat.albedo_color = Color(0.12, 0.15, 0.13, 0.85)
	bg_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bg.material_override = bg_mat
	_hp_bar_root.add_child(bg)

	_hp_bar_fill = MeshInstance3D.new()
	var fill_box := BoxMesh.new()
	fill_box.size = Vector3(1.02, 0.08, 0.06)
	_hp_bar_fill.mesh = fill_box
	var fill_mat := StandardMaterial3D.new()
	fill_mat.albedo_color = Color(0.95, 0.45, 0.48)
	fill_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_hp_bar_fill.material_override = fill_mat
	_hp_bar_root.add_child(_hp_bar_fill)


func _physics_process(delta: float) -> void:
	if _is_dead:
		return
	if not GameState.is_run_active:
		return

	_spawn_grace = maxf(0.0, _spawn_grace - delta)
	_contact_cooldown = maxf(0.0, _contact_cooldown - delta)

	if _flash_timer > 0.0:
		_flash_timer -= delta
		if _flash_timer <= 0.0:
			for i in body_materials.size():
				body_materials[i].albedo_color = base_colors[i]

	visual_root.scale = visual_root.scale.lerp(Vector3.ONE, delta * 10.0)

	if not is_on_floor():
		velocity.y -= GRAVITY * delta

	var player := _get_player()
	if _spawn_grace <= 0.0 and player:
		_update_ai(delta, player)
		_check_contact_damage(player)
	else:
		velocity.x = lerpf(velocity.x, 0.0, delta * 8.0)
		velocity.z = lerpf(velocity.z, 0.0, delta * 8.0)

	velocity.x += _knockback_vel.x * delta * 6.0
	velocity.z += _knockback_vel.z * delta * 6.0
	_knockback_vel = _knockback_vel.lerp(Vector3.ZERO, delta * 9.0)

	move_and_slide()
	_update_hp_bar_orientation()


func _update_ai(_delta: float, _player: Node3D) -> void:
	pass


func _get_player() -> Node3D:
	var players := get_tree().get_nodes_in_group("player")
	if players.is_empty():
		return null
	return players[0] as Node3D


func _check_contact_damage(player: Node3D) -> void:
	if _contact_cooldown > 0.0 or contact_damage <= 0.0:
		return
	var flat_dist := Vector2(global_position.x - player.global_position.x, global_position.z - player.global_position.z).length()
	if flat_dist <= contact_radius and absf(global_position.y - player.global_position.y) < 1.5:
		if player.has_method("take_damage"):
			var push := (player.global_position - global_position)
			push.y = 0.0
			if push.length_squared() < 0.01:
				push = Vector3.FORWARD
			player.take_damage(contact_damage, push.normalized() * 6.5)
			_contact_cooldown = 0.75


func _update_hp_bar_orientation() -> void:
	if _hp_bar_root == null or not _hp_bar_root.visible:
		return
	var cam := get_viewport().get_camera_3d()
	if cam:
		_hp_bar_root.look_at(cam.global_position, Vector3.UP)


func take_damage(amount: float, knockback: Vector3 = Vector3.ZERO) -> void:
	if _is_dead:
		return
	hp = maxf(0.0, hp - amount)
	GameState.damage_dealt += amount
	_knockback_vel += Vector3(knockback.x, 0.0, knockback.z) / maxf(1.0, knockback_resist)
	_flash_timer = 0.12
	for mat in body_materials:
		mat.albedo_color = Color(1.0, 0.92, 0.85)
	visual_root.scale = Vector3(1.18, 0.82, 1.18)
	AudioManager.play_sfx("hit", 0.08)

	if is_boss:
		boss_hp_changed.emit(enemy_name, hp, max_hp)
	elif _hp_bar_root and _hp_bar_fill:
		_hp_bar_root.visible = true
		var ratio := clampf(hp / maxf(1.0, max_hp), 0.0, 1.0)
		_hp_bar_fill.scale.x = maxf(0.02, ratio)
		_hp_bar_fill.position.x = -(1.0 - ratio) * 0.51

	if hp <= 0.0:
		_die()


func _die() -> void:
	_is_dead = true
	GameState.enemies_defeated += 1
	AudioManager.play_sfx("enemy_defeat", 0.1)
	_spawn_loot()
	_spawn_pop_vfx()
	if is_boss:
		boss_hp_changed.emit(enemy_name, 0.0, max_hp)
	defeated.emit(self, is_boss)
	queue_free()


func _spawn_loot() -> void:
	var parent := get_parent()
	if parent == null:
		return
	var orb_count := 3 if is_boss else 1
	var per_orb := maxi(4, int(round(float(essence_drop) / float(orb_count))))
	for i in orb_count:
		var orb := EssenceOrbScript.new()
		orb.setup("essence", per_orb)
		parent.add_child(orb)
		orb.global_position = global_position + Vector3(0.0, 0.6, 0.0)

	if is_boss or randf() < 0.24:
		var heal_orb := EssenceOrbScript.new()
		heal_orb.setup("heal", 25 if is_boss else 14)
		parent.add_child(heal_orb)
		heal_orb.global_position = global_position + Vector3(0.0, 0.8, 0.0)


func _spawn_pop_vfx() -> void:
	var parent := get_parent()
	if parent == null:
		return
	var burst := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = 1.2 if is_boss else 0.65
	s.height = s.radius * 2.0
	burst.mesh = s
	var mat := StandardMaterial3D.new()
	var col := base_colors[0] if not base_colors.is_empty() else Color(0.7, 0.95, 0.65)
	mat.albedo_color = Color(col.r, col.g, col.b, 0.55)
	mat.emission_enabled = true
	mat.emission = col
	mat.emission_energy_multiplier = 1.4
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	burst.material_override = mat
	parent.add_child(burst)
	burst.global_position = global_position + Vector3(0.0, 0.6, 0.0)
	burst.scale = Vector3.ONE * 0.4

	var tw := burst.create_tween()
	tw.set_parallel(true)
	tw.tween_property(burst, "scale", Vector3.ONE * 1.5, 0.26)
	tw.tween_property(mat, "albedo_color:a", 0.0, 0.26)
	tw.chain().tween_callback(burst.queue_free)
