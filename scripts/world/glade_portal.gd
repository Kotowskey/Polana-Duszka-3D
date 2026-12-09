extends Node3D
class_name GladePortal

signal entered(reward_category: String)

var reward_category: String = "offense"
var portal_title: String = "Kolejna Polana"
var portal_color: Color = Color(0.55, 0.95, 0.72)

var _disc: MeshInstance3D
var _time: float = 0.0
var _used: bool = false


func setup(category: String, title: String, color: Color) -> void:
	reward_category = category
	portal_title = title
	portal_color = color


func _ready() -> void:
	add_to_group("interactable")
	_build_visual()


func _build_visual() -> void:
	var stone_mat := StandardMaterial3D.new()
	stone_mat.albedo_color = Color(0.46, 0.50, 0.46)
	stone_mat.roughness = 0.88

	for side in [-1.0, 1.0]:
		var pillar := MeshInstance3D.new()
		var pm := CylinderMesh.new()
		pm.top_radius = 0.28
		pm.bottom_radius = 0.36
		pm.height = 3.2
		pillar.mesh = pm
		pillar.position = Vector3(side * 1.35, 1.6, 0.0)
		pillar.material_override = stone_mat
		add_child(pillar)

	var arch := MeshInstance3D.new()
	var am := BoxMesh.new()
	am.size = Vector3(3.4, 0.45, 0.7)
	arch.mesh = am
	arch.position = Vector3(0.0, 3.3, 0.0)
	arch.material_override = stone_mat
	add_child(arch)

	_disc = MeshInstance3D.new()
	var dm := CylinderMesh.new()
	dm.top_radius = 1.08
	dm.bottom_radius = 1.08
	dm.height = 0.14
	_disc.mesh = dm
	_disc.rotation_degrees.x = 90.0
	_disc.position = Vector3(0.0, 1.65, 0.0)
	var disc_mat := StandardMaterial3D.new()
	disc_mat.albedo_color = Color(portal_color.r, portal_color.g, portal_color.b, 0.78)
	disc_mat.emission_enabled = true
	disc_mat.emission = portal_color
	disc_mat.emission_energy_multiplier = 2.0
	disc_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_disc.material_override = disc_mat
	add_child(_disc)

	var label := Label3D.new()
	label.text = "%s\n[E] Przejdź dalej" % portal_title
	label.position = Vector3(0.0, 4.15, 0.0)
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.font_size = 38
	label.outline_size = 8
	label.modulate = portal_color.lerp(Color.WHITE, 0.45)
	add_child(label)


func _process(delta: float) -> void:
	_time += delta
	if _disc:
		_disc.scale = Vector3(1.0 + sin(_time * 3.0) * 0.05, 1.0, 1.0 + cos(_time * 3.0) * 0.05)


func get_interact_prompt() -> String:
	return "" if _used else "[E] Wejdź: %s" % portal_title


func interact(_player: Node3D) -> void:
	if _used:
		return
	_used = true
	AudioManager.play_sfx("portal", 0.03)
	entered.emit(reward_category)
