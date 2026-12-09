extends Area3D
class_name GameProjectile

var direction: Vector3 = Vector3.FORWARD
var speed: float = 28.0
var damage: float = 10.0
var aoe_radius: float = 0.0
var bounces_left: int = 0
var is_player_projectile: bool = true
var lifetime: float = 3.2
var knockback: float = 4.0
var color: Color = Color(0.7, 0.95, 0.6)

var _hit_bodies: Array[int] = []
var _mesh_instance: MeshInstance3D
var _material: StandardMaterial3D


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	area_entered.connect(_on_area_entered)
	_build_visual()


func setup(params: Dictionary) -> void:
	direction = params.get("direction", Vector3.FORWARD).normalized()
	speed = float(params.get("speed", 28.0))
	damage = float(params.get("damage", 10.0))
	aoe_radius = float(params.get("aoe_radius", 0.0))
	bounces_left = int(params.get("bounces", 0))
	is_player_projectile = bool(params.get("is_player", true))
	lifetime = float(params.get("lifetime", 3.2))
	knockback = float(params.get("knockback", 4.0))
	color = params.get("color", Color(0.7, 0.95, 0.6))
	var radius: float = float(params.get("radius", 0.22 if is_player_projectile else 0.28))

	if is_player_projectile:
		collision_layer = 8
		collision_mask = 1 | 4
	else:
		collision_layer = 16
		collision_mask = 1 | 2

	var shape_node := get_node_or_null("CollisionShape3D") as CollisionShape3D
	if shape_node == null:
		shape_node = CollisionShape3D.new()
		shape_node.name = "CollisionShape3D"
		add_child(shape_node)
	var sphere := SphereShape3D.new()
	sphere.radius = radius
	shape_node.shape = sphere

	if is_inside_tree():
		_apply_visual_style(radius)


func _build_visual() -> void:
	if _mesh_instance == null:
		_mesh_instance = MeshInstance3D.new()
		_mesh_instance.name = "Mesh"
		add_child(_mesh_instance)
	var radius := 0.22 if is_player_projectile else 0.28
	var col := get_node_or_null("CollisionShape3D") as CollisionShape3D
	if col and col.shape is SphereShape3D:
		radius = (col.shape as SphereShape3D).radius
	_apply_visual_style(radius)


func _apply_visual_style(radius: float) -> void:
	if _mesh_instance == null:
		return
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh.radial_segments = 12
	mesh.rings = 6
	_mesh_instance.mesh = mesh

	_material = StandardMaterial3D.new()
	_material.albedo_color = color
	_material.emission_enabled = true
	_material.emission = color
	_material.emission_energy_multiplier = 2.0 if is_player_projectile else 1.7
	_material.roughness = 0.25
	_mesh_instance.material_override = _material


func _physics_process(delta: float) -> void:
	lifetime -= delta
	if lifetime <= 0.0:
		queue_free()
		return
	global_position += direction * speed * delta
	if _mesh_instance:
		_mesh_instance.rotation.y += delta * 6.0


func _on_body_entered(body: Node3D) -> void:
	if body == null or not is_instance_valid(body):
		return
	var bid := body.get_instance_id()
	if _hit_bodies.has(bid):
		return

	if is_player_projectile:
		if body.is_in_group("enemies") and body.has_method("take_damage"):
			_hit_bodies.append(bid)
			_trigger_hit_effect(global_position)
			if aoe_radius > 0.0:
				_deal_aoe_damage(global_position)
			else:
				body.take_damage(damage, direction * knockback)
			_notify_hitmarker()
			if bounces_left > 0 and _try_bounce_to_enemy(body):
				return
			queue_free()
			return
		if bounces_left > 0 and _try_wall_bounce():
			return
		if aoe_radius > 0.0:
			_deal_aoe_damage(global_position)
		_trigger_hit_effect(global_position)
		queue_free()
	else:
		if body.is_in_group("player") and body.has_method("take_damage"):
			body.take_damage(damage, direction * knockback)
			_trigger_hit_effect(global_position)
			queue_free()
			return
		if not body.is_in_group("enemies"):
			_trigger_hit_effect(global_position)
			queue_free()


func _on_area_entered(_area: Area3D) -> void:
	pass


func _deal_aoe_damage(center: Vector3) -> void:
	for enemy_node in get_tree().get_nodes_in_group("enemies"):
		var enemy := enemy_node as Node3D
		if enemy == null or not is_instance_valid(enemy) or not enemy.has_method("take_damage"):
			continue
		var dist: float = enemy.global_position.distance_to(center)
		if dist <= aoe_radius:
			var push_dir: Vector3 = enemy.global_position - center
			push_dir.y = 0.0
			if push_dir.length_squared() < 0.01:
				push_dir = direction
			enemy.take_damage(damage, push_dir.normalized() * knockback)


func _try_bounce_to_enemy(last_enemy: Node3D) -> bool:
	var nearest: Node3D = null
	var nearest_dist := 11.0
	for enemy_node in get_tree().get_nodes_in_group("enemies"):
		var enemy := enemy_node as Node3D
		if enemy == null or not is_instance_valid(enemy) or enemy == last_enemy:
			continue
		if _hit_bodies.has(enemy.get_instance_id()):
			continue
		var d: float = enemy.global_position.distance_to(global_position)
		if d < nearest_dist:
			nearest_dist = d
			nearest = enemy
	if nearest == null:
		return false
	bounces_left -= 1
	var target_pos := nearest.global_position + Vector3(0.0, 0.8, 0.0)
	direction = (target_pos - global_position).normalized()
	damage *= 0.85
	return true


func _try_wall_bounce() -> bool:
	var space := get_world_3d().direct_space_state
	var query := PhysicsRayQueryParameters3D.create(
		global_position - direction * 0.6,
		global_position + direction * 0.8,
		1
	)
	var hit := space.intersect_ray(query)
	if hit.is_empty():
		return false
	var normal: Vector3 = hit["normal"]
	normal.y = 0.0
	if normal.length_squared() < 0.01:
		return false
	bounces_left -= 1
	direction = direction.bounce(normal.normalized()).normalized()
	global_position = hit["position"] + normal.normalized() * 0.25
	return true


func _trigger_hit_effect(pos: Vector3) -> void:
	var parent := get_parent()
	if parent == null:
		return
	var ring := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	var vis_radius := maxf(0.45, aoe_radius * 0.65)
	sphere.radius = vis_radius
	sphere.height = vis_radius * 2.0
	sphere.radial_segments = 10
	sphere.rings = 5
	ring.mesh = sphere

	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(color.r, color.g, color.b, 0.55)
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = 1.6
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ring.material_override = mat
	parent.add_child(ring)
	ring.global_position = pos
	ring.scale = Vector3.ONE * 0.35

	var tween := ring.create_tween()
	tween.set_parallel(true)
	tween.tween_property(ring, "scale", Vector3.ONE * 1.4, 0.22).set_ease(Tween.EASE_OUT)
	tween.tween_property(mat, "albedo_color:a", 0.0, 0.22)
	tween.chain().tween_callback(ring.queue_free)


func _notify_hitmarker() -> void:
	get_tree().call_group("hud", "show_hitmarker")
