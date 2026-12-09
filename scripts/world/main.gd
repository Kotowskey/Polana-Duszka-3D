extends Node3D

const GladeGeneratorScript = preload("res://scripts/world/glade_generator.gd")
const PlayerControllerScript = preload("res://scripts/player/player.gd")
const GameHUDScript = preload("res://scripts/ui/hud.gd")
const GameMenusScript = preload("res://scripts/ui/menus.gd")
const EnemyBaseScript = preload("res://scripts/enemies/enemy_base.gd")
const EnemySlimeScript = preload("res://scripts/enemies/enemy_slime.gd")
const EnemyShroomScript = preload("res://scripts/enemies/enemy_shroom.gd")
const EnemyBeetleScript = preload("res://scripts/enemies/enemy_beetle.gd")
const EnemyBossScript = preload("res://scripts/enemies/enemy_boss.gd")
const GladeShrineScript = preload("res://scripts/world/glade_shrine.gd")
const GladePortalScript = preload("res://scripts/world/glade_portal.gd")

@onready var sun_light: DirectionalLight3D = $DirectionalLight3D
@onready var world_env: WorldEnvironment = $WorldEnvironment
@onready var glade_gen: GladeGeneratorScript = $GladeGenerator
@onready var entities: Node3D = $Entities
@onready var player: PlayerControllerScript = $Player
@onready var menu_camera: Camera3D = $MenuCamera
@onready var hud: GameHUDScript = $HUD
@onready var menus: GameMenusScript = $Menus

var _active_enemies: Array[EnemyBaseScript] = []
var _current_theme_name: String = ""
var _arena_radius: float = 21.0
var _is_choosing_blessing: bool = false
var _menu_orbit_angle: float = 0.0
var _run_ending: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	menus.start_run_requested.connect(_on_start_run_requested)
	menus.blessing_selected.connect(_on_blessing_selected)
	menus.resume_requested.connect(_on_resume_requested)
	menus.return_to_sanctuary_requested.connect(_on_return_to_sanctuary_requested)

	player.died.connect(_on_player_died)
	player.interact_target_changed.connect(hud.set_interact_prompt)
	player.cooldowns_updated.connect(hud.update_cooldowns)

	_enter_sanctuary_backdrop()


func _process(delta: float) -> void:
	if GameState.is_run_active and not get_tree().paused:
		GameState.run_elapsed += delta
	elif not GameState.is_run_active:
		_menu_orbit_angle += delta * 0.16
		menu_camera.position = Vector3(cos(_menu_orbit_angle) * 18.0, 8.5, sin(_menu_orbit_angle) * 18.0)
		menu_camera.look_at(Vector3(0.0, 1.5, 0.0), Vector3.UP)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause") and GameState.is_run_active and not _is_choosing_blessing and not _run_ending:
		if get_tree().paused:
			_on_resume_requested()
		else:
			_pause_game()


func _enter_sanctuary_backdrop() -> void:
	GameState.is_run_active = false
	get_tree().paused = false
	_run_ending = false
	_is_choosing_blessing = false
	_clear_entities()
	glade_gen.generate_glade(1, sun_light, world_env)
	player.visible = false
	player.reset_for_clearing(Vector3(0.0, 0.2, 0.0))
	menu_camera.current = true
	hud.set_hud_visible(false)
	menus.show_main_menu()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _on_start_run_requested() -> void:
	get_tree().paused = false
	_run_ending = false
	_is_choosing_blessing = false
	GameState.start_new_run()
	menus.hide_all()
	hud.set_hud_visible(true)
	player.visible = true
	player.camera.current = true
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_load_clearing(1)


func _load_clearing(clearing_num: int) -> void:
	_clear_entities()
	_active_enemies.clear()
	hud.update_boss_hp("", 0.0, 1.0)
	hud.set_interact_prompt("")

	var info := glade_gen.generate_glade(clearing_num, sun_light, world_env)
	_arena_radius = float(info["arena_radius"])
	_current_theme_name = str(info["theme_name"])

	player.reset_for_clearing(info["player_spawn"])
	player.camera_pivot.rotation.y = 0.0
	player.pitch_pivot.rotation.x = -0.22

	if clearing_num >= GameState.MAX_CLEARINGS:
		_spawn_boss()
		hud.show_banner("Polana Finałowa: Starszy Borowik!")
	else:
		_spawn_clearing_wave(clearing_num)
		hud.show_banner("Polana %d / %d — %s" % [clearing_num, GameState.MAX_CLEARINGS, _current_theme_name])

	_refresh_clearing_hud()


func _spawn_clearing_wave(clearing_num: int) -> void:
	var roster: Array[String] = []
	match clearing_num:
		1:
			roster = ["slime", "slime", "slime", "shroom"]
		2:
			roster = ["slime", "slime", "slime", "shroom", "shroom", "beetle"]
		3:
			roster = ["slime", "slime", "slime", "shroom", "shroom", "beetle", "beetle"]
		_:
			roster = ["slime", "slime", "slime", "slime", "shroom", "shroom", "shroom", "beetle", "beetle"]

	var spawn_points := glade_gen.get_enemy_spawn_points(roster.size())
	var hp_scale := 1.0 + 0.14 * float(clearing_num - 1)
	for i in roster.size():
		_spawn_enemy_by_type(roster[i], spawn_points[i], hp_scale)


func _spawn_enemy_by_type(kind: String, pos: Vector3, hp_scale: float = 1.0) -> EnemyBaseScript:
	var enemy: EnemyBaseScript
	match kind:
		"shroom":
			enemy = EnemyShroomScript.new()
		"beetle":
			enemy = EnemyBeetleScript.new()
		_:
			enemy = EnemySlimeScript.new()
	enemy.max_hp *= hp_scale
	enemy.defeated.connect(_on_enemy_defeated)
	entities.add_child(enemy)
	enemy.global_position = pos
	_active_enemies.append(enemy)
	return enemy


func _spawn_boss() -> void:
	var boss := EnemyBossScript.new()
	boss.defeated.connect(_on_enemy_defeated)
	boss.boss_hp_changed.connect(hud.update_boss_hp)
	boss.minion_spawn_requested.connect(_on_boss_spawn_minion)
	entities.add_child(boss)
	boss.global_position = Vector3(0.0, 0.25, -4.5)
	_active_enemies.append(boss)


func _on_boss_spawn_minion(pos: Vector3) -> void:
	if not GameState.is_run_active or _run_ending:
		return
	var clamped := pos
	var flat_len := Vector2(clamped.x, clamped.z).length()
	if flat_len > _arena_radius - 3.0:
		var scale_back := (_arena_radius - 3.0) / flat_len
		clamped.x *= scale_back
		clamped.z *= scale_back
	clamped.y = 0.25
	_spawn_enemy_by_type("slime", clamped, 0.75)
	_refresh_clearing_hud()


func _on_enemy_defeated(enemy: EnemyBaseScript, is_boss: bool) -> void:
	_active_enemies.erase(enemy)
	_refresh_clearing_hud()

	if _active_enemies.is_empty() and GameState.is_run_active and not _run_ending:
		if is_boss or GameState.current_clearing >= GameState.MAX_CLEARINGS:
			_run_ending = true
			hud.show_banner("Starszy Borowik uspokojony!")
			await get_tree().create_timer(1.8).timeout
			if GameState.is_run_active:
				_end_run(true)
		else:
			_spawn_shrine()


func _refresh_clearing_hud() -> void:
	hud.update_clearing_info(
		GameState.current_clearing,
		_current_theme_name,
		_active_enemies.size(),
		_active_enemies.is_empty()
	)


func _spawn_shrine() -> void:
	var shrine := GladeShrineScript.new()
	shrine.activated.connect(_on_shrine_activated)
	entities.add_child(shrine)
	shrine.global_position = Vector3.ZERO
	hud.show_banner("Polana oczyszczona! Otwórz Kapliczkę na środku.")


func _on_shrine_activated() -> void:
	_is_choosing_blessing = true
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var choices := GameState.get_blessing_choices(GameState.next_reward_category, 3)
	menus.show_blessing_choices(choices)


func _on_blessing_selected(blessing_id: String) -> void:
	GameState.apply_blessing(blessing_id)
	AudioManager.play_sfx("upgrade", 0.03)
	_is_choosing_blessing = false
	menus.hide_all()
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_spawn_next_portals()
	hud.show_banner("Otwarto portale do kolejnej polany!")


func _spawn_next_portals() -> void:
	var next_clearing := GameState.current_clearing + 1
	var z_pos := -_arena_radius + 5.2
	if next_clearing >= GameState.MAX_CLEARINGS:
		var boss_portal := GladePortalScript.new()
		boss_portal.setup("offense", "Polana Bossa: Starszy Borowik", Color(0.95, 0.45, 0.72))
		boss_portal.entered.connect(_on_portal_entered)
		entities.add_child(boss_portal)
		boss_portal.global_position = Vector3(0.0, 0.0, z_pos)
		return

	var options := [
		{"cat": "offense", "title": "Dar Walki", "color": Color(0.98, 0.64, 0.36)},
		{"cat": "utility", "title": "Dar Zwinności", "color": Color(0.45, 0.90, 0.96)},
		{"cat": "vitality", "title": "Dar Witalności", "color": Color(0.55, 0.96, 0.62)}
	]
	options.shuffle()

	var x_offsets := [-5.2, 5.2]
	for i in 2:
		var opt: Dictionary = options[i]
		var portal := GladePortalScript.new()
		portal.setup(opt["cat"], opt["title"], opt["color"])
		portal.entered.connect(_on_portal_entered)
		entities.add_child(portal)
		portal.global_position = Vector3(x_offsets[i], 0.0, z_pos)


func _on_portal_entered(next_category: String) -> void:
	GameState.next_reward_category = next_category
	GameState.current_clearing += 1
	var heal_between := float(GameState.get_player_stats()["clearing_heal"])
	if heal_between > 0.0:
		GameState.heal_player(heal_between)
	_load_clearing(GameState.current_clearing)


func _pause_game() -> void:
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	menus.show_pause_menu()


func _on_resume_requested() -> void:
	menus.hide_all()
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _on_return_to_sanctuary_requested() -> void:
	if GameState.is_run_active:
		GameState.finish_run(false)
	_enter_sanctuary_backdrop()


func _on_player_died() -> void:
	if _run_ending:
		return
	_run_ending = true
	await get_tree().create_timer(1.0).timeout
	_end_run(false)


func _end_run(victory: bool) -> void:
	GameState.finish_run(victory)
	get_tree().paused = false
	hud.set_hud_visible(false)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	menus.show_summary(victory)


func _clear_entities() -> void:
	for child in entities.get_children():
		child.queue_free()
