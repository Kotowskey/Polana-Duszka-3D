extends Node3D
class_name EssenceOrb

@export var kind: String = "essence"
@export var amount: int = 8

var _velocity: Vector3 = Vector3.ZERO
var _age: float = 0.0
var _mesh: MeshInstance3D


func _ready() -> void:
	_build_visual()
	_velocity = Vector3(randf_range(-3.5, 3.5), randf_range(4.2, 6.2), randf_range(-3.5, 3.5))


func setup(orb_kind: String, value: int) -> void:
	kind = orb_kind
	amount = value
	if is_inside_tree():
		_apply_style()


func _build_visual() -> void:
	_mesh = MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.24 if kind == "essence" else 0.30
	sphere.height = sphere.radius * 2.0
	sphere.radial_segments = 10
	sphere.rings = 5
	_mesh.mesh = sphere
	add_child(_mesh)
	_apply_style()


func _apply_style() -> void:
	if _mesh == null:
		return
	var mat := StandardMaterial3D.new()
	if kind == "heal":
		mat.albedo_color = Color(1.0, 0.48, 0.62)
		mat.emission = Color(1.0, 0.42, 0.58)
	else:
		mat.albedo_color = Color(0.58, 0.98, 0.78)
		mat.emission = Color(0.45, 0.95, 0.72)
	mat.emission_enabled = true
	mat.emission_energy_multiplier = 2.0
	mat.roughness = 0.2
	_mesh.material_override = mat


func _physics_process(delta: float) -> void:
	_age += delta
	var players := get_tree().get_nodes_in_group("player")
	if not players.is_empty():
		var player := players[0] as Node3D
		if is_instance_valid(player):
			var target := player.global_position + Vector3(0.0, 0.9, 0.0)
			var dist := global_position.distance_to(target)
			var magnet_r: float = float(GameState.get_player_stats()["magnet_radius"])
			if _age > 0.28 and dist <= magnet_r:
				var pull_dir := (target - global_position).normalized()
				global_position += pull_dir * (14.5 + (magnet_r - dist) * 2.2) * delta
				if dist < 1.05:
					_collect()
					return

	if global_position.y > 0.45 or _velocity.y > 0.0:
		_velocity.y -= 16.0 * delta
		global_position += _velocity * delta
		_velocity.x = lerpf(_velocity.x, 0.0, delta * 3.5)
		_velocity.z = lerpf(_velocity.z, 0.0, delta * 3.5)
		if global_position.y < 0.45:
			global_position.y = 0.45
			_velocity = Vector3.ZERO
	else:
		if _mesh:
			_mesh.position.y = sin(_age * 4.2) * 0.12
			_mesh.rotation.y += delta * 2.2


func _collect() -> void:
	if kind == "heal":
		GameState.heal_player(float(amount))
		AudioManager.play_sfx("heal", 0.05)
	else:
		GameState.add_essence(amount)
		AudioManager.play_sfx("pickup", 0.12)
	queue_free()
