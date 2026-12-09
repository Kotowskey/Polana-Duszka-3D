extends Node3D
class_name GladeGenerator

const THEMES := [
	{
		"name": "Złoty Poranek",
		"grass": Color(0.36, 0.64, 0.35),
		"inner_grass": Color(0.45, 0.72, 0.38),
		"sky_top": Color(0.45, 0.76, 0.96),
		"sky_horizon": Color(0.95, 0.90, 0.76),
		"light_color": Color(1.0, 0.94, 0.80),
		"fog_color": Color(0.86, 0.91, 0.82),
		"canopy": Color(0.28, 0.58, 0.32)
	},
	{
		"name": "Słoneczne Popołudnie",
		"grass": Color(0.32, 0.60, 0.40),
		"inner_grass": Color(0.42, 0.68, 0.46),
		"sky_top": Color(0.38, 0.70, 0.92),
		"sky_horizon": Color(0.84, 0.94, 0.88),
		"light_color": Color(1.0, 0.97, 0.90),
		"fog_color": Color(0.80, 0.90, 0.86),
		"canopy": Color(0.25, 0.56, 0.38)
	},
	{
		"name": "Miodowy Zmierzch",
		"grass": Color(0.42, 0.56, 0.32),
		"inner_grass": Color(0.52, 0.64, 0.36),
		"sky_top": Color(0.42, 0.46, 0.72),
		"sky_horizon": Color(0.98, 0.74, 0.56),
		"light_color": Color(1.0, 0.82, 0.62),
		"fog_color": Color(0.86, 0.76, 0.68),
		"canopy": Color(0.46, 0.54, 0.26)
	},
	{
		"name": "Zaczarowany Świt",
		"grass": Color(0.30, 0.54, 0.45),
		"inner_grass": Color(0.38, 0.64, 0.52),
		"sky_top": Color(0.34, 0.42, 0.68),
		"sky_horizon": Color(0.88, 0.72, 0.86),
		"light_color": Color(0.96, 0.88, 1.0),
		"fog_color": Color(0.76, 0.76, 0.86),
		"canopy": Color(0.26, 0.52, 0.46)
	}
]

var arena_radius: float = 21.0
var player_spawn: Vector3 = Vector3(0.0, 0.2, 13.0)
var current_theme_name: String = ""


func generate_glade(clearing_num: int, sun_light: DirectionalLight3D, world_env: WorldEnvironment) -> Dictionary:
	for child in get_children():
		child.queue_free()

	var is_boss := clearing_num >= GameState.MAX_CLEARINGS
	arena_radius = 24.0 if is_boss else randf_range(19.5, 22.5)
	player_spawn = Vector3(0.0, 0.2, arena_radius - 5.5)

	var theme: Dictionary = THEMES[(clearing_num - 1) % THEMES.size()]
	if clearing_num > 1 and not is_boss:
		theme = THEMES[randi() % THEMES.size()]
	current_theme_name = theme["name"]

	_apply_atmosphere(theme, sun_light, world_env)
	_build_ground(theme)
	var occupied: Array[Vector3] = [player_spawn, Vector3.ZERO, Vector3(0.0, 0.0, -arena_radius + 5.0)]
	_build_boundary_forest(theme)
	_build_cover_obstacles(theme, occupied, 5 if is_boss else randi_range(6, 9))
	_build_decorative_flowers(occupied, 22)
	_build_fireflies()

	return {
		"arena_radius": arena_radius,
		"player_spawn": player_spawn,
		"theme_name": current_theme_name,
		"is_boss": is_boss
	}


func get_enemy_spawn_points(count: int) -> Array[Vector3]:
	var points: Array[Vector3] = []
	var attempts := 0
	while points.size() < count and attempts < 80:
		attempts += 1
		var ang := randf_range(-PI * 0.88, -PI * 0.12) if randf() < 0.65 else randf() * TAU
		var dist := randf_range(4.0, arena_radius - 4.5)
		var candidate := Vector3(cos(ang) * dist, 0.25, sin(ang) * dist)
		if candidate.distance_to(player_spawn) < 9.5:
			continue
		var too_close := false
		for p in points:
			if p.distance_to(candidate) < 2.8:
				too_close = true
				break
		if not too_close:
			points.append(candidate)
	while points.size() < count:
		var fallback_ang := randf() * TAU
		points.append(Vector3(cos(fallback_ang) * 7.0, 0.25, -4.0 + sin(fallback_ang) * 4.0))
	return points


func _apply_atmosphere(theme: Dictionary, sun_light: DirectionalLight3D, world_env: WorldEnvironment) -> void:
	if sun_light:
		sun_light.light_color = theme["light_color"]
		sun_light.light_energy = 1.25
	if world_env and world_env.environment:
		var env := world_env.environment
		if env.sky and env.sky.sky_material is ProceduralSkyMaterial:
			var sky_mat := env.sky.sky_material as ProceduralSkyMaterial
			sky_mat.sky_top_color = theme["sky_top"]
			sky_mat.sky_horizon_color = theme["sky_horizon"]
			sky_mat.ground_horizon_color = theme["sky_horizon"]
			sky_mat.ground_bottom_color = theme["grass"]
		env.ambient_light_color = theme["light_color"]
		env.fog_enabled = true
		env.fog_light_color = theme["fog_color"]
		env.fog_density = 0.0085


func _build_ground(theme: Dictionary) -> void:
	var ground_body := StaticBody3D.new()
	ground_body.collision_layer = 1
	ground_body.collision_mask = 0
	add_child(ground_body)

	var col := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = arena_radius + 8.0
	cyl.height = 1.0
	col.shape = cyl
	col.position.y = -0.5
	ground_body.add_child(col)

	var outer := MeshInstance3D.new()
	var om := CylinderMesh.new()
	om.top_radius = arena_radius + 14.0
	om.bottom_radius = arena_radius + 14.0
	om.height = 0.5
	om.radial_segments = 36
	outer.mesh = om
	outer.position.y = -0.25
	var outer_mat := StandardMaterial3D.new()
	outer_mat.albedo_color = theme["grass"]
	outer_mat.roughness = 0.95
	outer.material_override = outer_mat
	add_child(outer)

	var inner := MeshInstance3D.new()
	var im := CylinderMesh.new()
	im.top_radius = arena_radius * 0.72
	im.bottom_radius = arena_radius * 0.72
	im.height = 0.52
	im.radial_segments = 32
	inner.mesh = im
	inner.position.y = -0.24
	var inner_mat := StandardMaterial3D.new()
	inner_mat.albedo_color = theme["inner_grass"]
	inner_mat.roughness = 0.92
	inner.material_override = inner_mat
	add_child(inner)


func _build_boundary_forest(theme: Dictionary) -> void:
	var segments := 28
	var wall_body := StaticBody3D.new()
	wall_body.collision_layer = 1
	wall_body.collision_mask = 0
	add_child(wall_body)

	var trunk_mat := StandardMaterial3D.new()
	trunk_mat.albedo_color = Color(0.45, 0.31, 0.22)
	trunk_mat.roughness = 0.9

	var canopy_mat := StandardMaterial3D.new()
	canopy_mat.albedo_color = theme["canopy"]
	canopy_mat.roughness = 0.82

	var seg_len := (TAU * arena_radius) / float(segments) + 0.8
	for i in segments:
		var ang := (TAU / float(segments)) * float(i)
		var pos := Vector3(cos(ang) * arena_radius, 0.0, sin(ang) * arena_radius)

		var col := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(seg_len, 6.0, 1.4)
		col.shape = box
		col.position = Vector3(pos.x, 2.5, pos.z)
		col.rotation.y = -ang + PI * 0.5
		wall_body.add_child(col)

		var tree_dist := arena_radius + randf_range(1.1, 3.2)
		var tree_pos := Vector3(cos(ang) * tree_dist, 0.0, sin(ang) * tree_dist)
		_create_cozy_tree(tree_pos, randf_range(0.85, 1.35), trunk_mat, canopy_mat)

		if i % 2 == 0:
			var back_dist := arena_radius + randf_range(5.0, 8.5)
			var back_pos := Vector3(cos(ang + 0.1) * back_dist, 0.0, sin(ang + 0.1) * back_dist)
			_create_cozy_tree(back_pos, randf_range(1.15, 1.65), trunk_mat, canopy_mat)


func _create_cozy_tree(pos: Vector3, scale_val: float, trunk_mat: StandardMaterial3D, canopy_mat: StandardMaterial3D) -> void:
	var tree := Node3D.new()
	tree.position = pos
	tree.scale = Vector3.ONE * scale_val
	add_child(tree)

	var trunk := MeshInstance3D.new()
	var tm := CylinderMesh.new()
	tm.top_radius = 0.35
	tm.bottom_radius = 0.55
	tm.height = 3.2
	trunk.mesh = tm
	trunk.position.y = 1.6
	trunk.material_override = trunk_mat
	tree.add_child(trunk)

	var crown := MeshInstance3D.new()
	var cm := SphereMesh.new()
	cm.radius = 2.0
	cm.height = 3.0
	cm.radial_segments = 12
	cm.rings = 6
	crown.mesh = cm
	crown.position.y = 3.9
	crown.material_override = canopy_mat
	tree.add_child(crown)

	var top_puff := MeshInstance3D.new()
	var pm := SphereMesh.new()
	pm.radius = 1.35
	pm.height = 2.0
	pm.radial_segments = 10
	pm.rings = 5
	top_puff.mesh = pm
	top_puff.position = Vector3(0.45, 5.1, -0.3)
	top_puff.material_override = canopy_mat
	tree.add_child(top_puff)


func _build_cover_obstacles(theme: Dictionary, occupied: Array[Vector3], count: int) -> void:
	var rock_mat := StandardMaterial3D.new()
	rock_mat.albedo_color = Color(0.56, 0.58, 0.56)
	rock_mat.roughness = 0.9

	var moss_mat := StandardMaterial3D.new()
	moss_mat.albedo_color = theme["inner_grass"]
	moss_mat.roughness = 0.85

	var stump_mat := StandardMaterial3D.new()
	stump_mat.albedo_color = Color(0.48, 0.34, 0.23)
	stump_mat.roughness = 0.88

	var placed := 0
	var attempts := 0
	while placed < count and attempts < 90:
		attempts += 1
		var ang := randf() * TAU
		var dist := randf_range(4.2, arena_radius - 5.2)
		var pos := Vector3(cos(ang) * dist, 0.0, sin(ang) * dist)
		var blocked := false
		for occ in occupied:
			if Vector2(occ.x - pos.x, occ.z - pos.z).length() < 4.0:
				blocked = true
				break
		if blocked:
			continue

		occupied.append(pos)
		placed += 1

		var obs := StaticBody3D.new()
		obs.collision_layer = 1
		obs.collision_mask = 0
		obs.position = pos
		add_child(obs)

		if randf() < 0.55:
			var r := randf_range(1.0, 1.55)
			var col := CollisionShape3D.new()
			var shape := SphereShape3D.new()
			shape.radius = r
			col.shape = shape
			col.position.y = r * 0.55
			obs.add_child(col)

			var rock := MeshInstance3D.new()
			var rm := SphereMesh.new()
			rm.radius = r
			rm.height = r * 1.35
			rm.radial_segments = 10
			rm.rings = 5
			rock.mesh = rm
			rock.position.y = r * 0.48
			rock.material_override = rock_mat
			obs.add_child(rock)

			var moss := MeshInstance3D.new()
			var mm := SphereMesh.new()
			mm.radius = r * 0.78
			mm.height = r * 0.65
			moss.mesh = mm
			moss.position = Vector3(0.1, r * 0.86, 0.0)
			moss.material_override = moss_mat
			obs.add_child(moss)
		else:
			var col := CollisionShape3D.new()
			var shape := CylinderShape3D.new()
			shape.radius = 0.95
			shape.height = 1.4
			col.shape = shape
			col.position.y = 0.7
			obs.add_child(col)

			var stump := MeshInstance3D.new()
			var sm := CylinderMesh.new()
			sm.top_radius = 0.85
			sm.bottom_radius = 1.05
			sm.height = 1.25
			stump.mesh = sm
			stump.position.y = 0.62
			stump.material_override = stump_mat
			obs.add_child(stump)


func _build_decorative_flowers(occupied: Array[Vector3], count: int) -> void:
	var colors := [
		Color(1.0, 0.86, 0.42),
		Color(0.98, 0.62, 0.72),
		Color(0.68, 0.88, 1.0),
		Color(0.96, 0.96, 0.88)
	]
	for i in count:
		var ang := randf() * TAU
		var dist := randf_range(1.5, arena_radius - 2.0)
		var pos := Vector3(cos(ang) * dist, 0.0, sin(ang) * dist)
		var skip := false
		for occ in occupied:
			if Vector2(occ.x - pos.x, occ.z - pos.z).length() < 1.8:
				skip = true
				break
		if skip:
			continue

		var flower := MeshInstance3D.new()
		var fm := SphereMesh.new()
		fm.radius = randf_range(0.14, 0.22)
		fm.height = fm.radius * 1.4
		flower.mesh = fm
		flower.position = Vector3(pos.x, 0.14, pos.z)
		var mat := StandardMaterial3D.new()
		var c: Color = colors[i % colors.size()]
		mat.albedo_color = c
		mat.emission_enabled = true
		mat.emission = c
		mat.emission_energy_multiplier = 0.45
		flower.material_override = mat
		add_child(flower)


func _build_fireflies() -> void:
	var particles := CPUParticles3D.new()
	particles.amount = 36
	particles.lifetime = 4.5
	particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	particles.emission_box_extents = Vector3(arena_radius * 0.75, 2.5, arena_radius * 0.75)
	particles.position = Vector3(0.0, 2.2, 0.0)
	particles.gravity = Vector3(0.0, 0.12, 0.0)
	particles.initial_velocity_min = 0.2
	particles.initial_velocity_max = 0.6
	particles.direction = Vector3(0.0, 1.0, 0.0)
	particles.spread = 180.0
	particles.scale_amount_min = 0.08
	particles.scale_amount_max = 0.16

	var mesh := SphereMesh.new()
	mesh.radius = 0.5
	mesh.height = 1.0
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(1.0, 0.94, 0.55)
	mat.emission_enabled = true
	mat.emission = Color(1.0, 0.92, 0.48)
	mat.emission_energy_multiplier = 2.4
	mesh.material = mat
	particles.mesh = mesh
	add_child(particles)
