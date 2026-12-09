extends Node3D
class_name AoePulse

var max_radius: float = 4.0
var duration: float = 0.35
var damage: float = 20.0
var targets_enemies: bool = true
var color: Color = Color(0.75, 0.98, 0.58)
var knockback: float = 7.0
var damage_interval: float = 0.0
var delay_before_hit: float = 0.0

var _elapsed: float = 0.0
var _hit_done: bool = false
var _tick_timer: float = 0.0
var _ring_mesh: MeshInstance3D
var _material: StandardMaterial3D


func setup(params: Dictionary) -> void:
	max_radius = float(params.get("radius", 4.0))
	duration = float(params.get("duration", 0.35))
	damage = float(params.get("damage", 20.0))
	targets_enemies = bool(params.get("targets_enemies", true))
	color = params.get("color", Color(0.75, 0.98, 0.58))
	knockback = float(params.get("knockback", 7.0))
	damage_interval = float(params.get("damage_interval", 0.0))
	delay_before_hit = float(params.get("delay_before_hit", 0.0))


func _ready() -> void:
	_ring_mesh = MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = max_radius
	cyl.bottom_radius = max_radius
	cyl.height = 0.14 if damage_interval <= 0.0 else 0.7
	cyl.radial_segments = 24
	_ring_mesh.mesh = cyl

	_material = StandardMaterial3D.new()
	_material.albedo_color = Color(color.r, color.g, color.b, 0.42)
	_material.emission_enabled = true
	_material.emission = color
	_material.emission_energy_multiplier = 1.6
	_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_ring_mesh.material_override = _material
	_ring_mesh.position.y = 0.12
	add_child(_ring_mesh)

	if delay_before_hit > 0.0:
		_ring_mesh.scale = Vector3(0.25, 1.0, 0.25)
	elif damage_interval <= 0.0:
		_ring_mesh.scale = Vector3(0.15, 1.0, 0.15)
		_apply_radial_damage()
		_hit_done = true


func _process(delta: float) -> void:
	_elapsed += delta
	if delay_before_hit > 0.0:
		if _elapsed < delay_before_hit:
			var p := _elapsed / delay_before_hit
			_ring_mesh.scale = Vector3(lerpf(0.2, 1.0, p), 1.0, lerpf(0.2, 1.0, p))
			_material.albedo_color.a = lerpf(0.18, 0.55, p)
			return
		elif not _hit_done:
			_hit_done = true
			_apply_radial_damage()
			AudioManager.play_sfx("hit", 0.08, 2.0)

	if damage_interval > 0.0:
		_tick_timer -= delta
		if _tick_timer <= 0.0:
			_tick_timer = damage_interval
			_apply_radial_damage()
		var fade := clampf(1.0 - (_elapsed / duration), 0.0, 1.0)
		_material.albedo_color.a = 0.32 * fade
	else:
		var t := clampf((_elapsed - delay_before_hit) / maxf(0.05, duration), 0.0, 1.0)
		var s := lerpf(0.2, 1.05, t)
		_ring_mesh.scale = Vector3(s, 1.0, s)
		_material.albedo_color.a = 0.5 * (1.0 - t)

	if _elapsed >= duration + delay_before_hit:
		queue_free()


func _apply_radial_damage() -> void:
	var group_name := "enemies" if targets_enemies else "player"
	for target_node in get_tree().get_nodes_in_group(group_name):
		var target := target_node as Node3D
		if target == null or not is_instance_valid(target) or not target.has_method("take_damage"):
			continue
		var flat_self := Vector3(global_position.x, 0.0, global_position.z)
		var flat_target := Vector3(target.global_position.x, 0.0, target.global_position.z)
		var dist := flat_self.distance_to(flat_target)
		if dist <= max_radius:
			if not targets_enemies and target.global_position.y > 0.85:
				continue
			var push := (flat_target - flat_self)
			if push.length_squared() < 0.01:
				push = Vector3.FORWARD
			target.take_damage(damage, push.normalized() * knockback)
			if targets_enemies:
				get_tree().call_group("hud", "show_hitmarker")
