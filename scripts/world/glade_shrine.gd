extends Node3D
class_name GladeShrine

signal activated

var _crystal: MeshInstance3D
var _used: bool = false
var _time: float = 0.0


func _ready() -> void:
	add_to_group("interactable")
	_build_visual()


func _build_visual() -> void:
	var base := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 1.15
	cyl.bottom_radius = 1.45
	cyl.height = 0.75
	base.mesh = cyl
	base.position.y = 0.375
	var stone_mat := StandardMaterial3D.new()
	stone_mat.albedo_color = Color(0.55, 0.60, 0.54)
	stone_mat.roughness = 0.9
	base.material_override = stone_mat
	add_child(base)

	_crystal = MeshInstance3D.new()
	var oct := SphereMesh.new()
	oct.radius = 0.45
	oct.height = 1.05
	oct.radial_segments = 6
	oct.rings = 2
	_crystal.mesh = oct
	_crystal.position.y = 1.55
	var cry_mat := StandardMaterial3D.new()
	cry_mat.albedo_color = Color(0.68, 0.98, 0.72)
	cry_mat.emission_enabled = true
	cry_mat.emission = Color(0.58, 0.96, 0.68)
	cry_mat.emission_energy_multiplier = 2.0
	_crystal.material_override = cry_mat
	add_child(_crystal)

	var label := Label3D.new()
	label.text = "Kapliczka Błogosławieństw\n[E] Odbierz dar"
	label.position = Vector3(0.0, 2.75, 0.0)
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.font_size = 38
	label.outline_size = 8
	label.modulate = Color(0.95, 1.0, 0.88)
	add_child(label)


func _process(delta: float) -> void:
	_time += delta
	if _crystal and not _used:
		_crystal.rotation.y += delta * 1.4
		_crystal.position.y = 1.55 + sin(_time * 2.6) * 0.14


func get_interact_prompt() -> String:
	return "" if _used else "[E] Otwórz Kapliczkę Błogosławieństw"


func interact(_player: Node3D) -> void:
	if _used:
		return
	_used = true
	remove_from_group("interactable")
	AudioManager.play_sfx("upgrade", 0.03)
	activated.emit()
	queue_free()
