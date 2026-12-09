extends Node

signal stats_changed
signal run_state_changed

const SAVE_PATH := "user://polana_duszka_save.json"
const MAX_CLEARINGS := 5

const WEAPONS := {
	"firefly_wand": {
		"id": "firefly_wand",
		"name": "Gałązka Świetlika",
		"subtitle": "Zrównoważona • Szybkie iskry",
		"description": "Szybkie, celne pociski świetlne oraz rozbłysk obszarowy pod PPM.",
		"damage": 14.0,
		"fire_interval": 0.20,
		"projectile_speed": 34.0,
		"projectile_count": 1,
		"spread_angle": 0.015,
		"aoe_radius": 0.0,
		"special_name": "Świetlisty Rozbłysk",
		"special_cooldown": 3.5,
		"color": Color(0.68, 0.96, 0.58)
	},
	"sunflower_staff": {
		"id": "sunflower_staff",
		"name": "Słonecznikowy Kostur",
		"subtitle": "Ciężka • Eksplodujące kule",
		"description": "Mocniejsze kule słońca z wybuchem obszarowym i silnym odrzutem.",
		"damage": 26.0,
		"fire_interval": 0.42,
		"projectile_speed": 26.0,
		"projectile_count": 1,
		"spread_angle": 0.01,
		"aoe_radius": 2.6,
		"special_name": "Słoneczna Fala",
		"special_cooldown": 4.0,
		"color": Color(1.0, 0.82, 0.35)
	},
	"willow_bow": {
		"id": "willow_bow",
		"name": "Wierzbowy Łuk",
		"subtitle": "Wachlarz • 3 strzały naraz",
		"description": "Wystrzeliwuje jednocześnie 3 magiczne strzały w zgrabnym wachlarzu.",
		"damage": 9.5,
		"fire_interval": 0.36,
		"projectile_speed": 38.0,
		"projectile_count": 3,
		"spread_angle": 0.14,
		"aoe_radius": 0.0,
		"special_name": "Deszcz Płatków",
		"special_cooldown": 3.2,
		"color": Color(0.55, 0.92, 0.88)
	}
}

const SANCTUARY_UPGRADES := {
	"vitality": {
		"id": "vitality",
		"name": "Żywotność Korzeni",
		"description": "+15 maksymalnego zdrowia na poziom.",
		"max_level": 5,
		"base_cost": 25,
		"cost_step": 20
	},
	"power": {
		"id": "power",
		"name": "Blask Polany",
		"description": "+10% obrażeń wszystkich ataków na poziom.",
		"max_level": 5,
		"base_cost": 30,
		"cost_step": 25
	},
	"agility": {
		"id": "agility",
		"name": "Zwinność Wiatru",
		"description": "+5% szybkości ruchu i -8% odnowienia uniku na poziom.",
		"max_level": 4,
		"base_cost": 25,
		"cost_step": 25
	},
	"harmony": {
		"id": "harmony",
		"name": "Błogosławiona Rosa",
		"description": "+25% zbieranej Esencji i leczenie między polanami.",
		"max_level": 4,
		"base_cost": 20,
		"cost_step": 20
	}
}

const BLESSINGS := [
	{
		"id": "twin_sprout",
		"name": "Podwójny Kiełek",
		"category": "offense",
		"description": "+1 dodatkowy pocisk przy każdym strzale głównym.",
		"color": Color(0.95, 0.65, 0.38)
	},
	{
		"id": "swift_seeds",
		"name": "Szybkie Ziarna",
		"category": "offense",
		"description": "+25% szybkostrzelności i +20% prędkości pocisków.",
		"color": Color(0.98, 0.85, 0.42)
	},
	{
		"id": "solar_bloom",
		"name": "Słoneczna Moc",
		"category": "offense",
		"description": "+35% obrażeń zadawanych przez Twoje pociski.",
		"color": Color(1.0, 0.56, 0.40)
	},
	{
		"id": "bouncing_dew",
		"name": "Odbijająca Rosa",
		"category": "offense",
		"description": "Pociski odbijają się od wrogów lub przeszkód (+1 odbicie).",
		"color": Color(0.45, 0.88, 0.96)
	},
	{
		"id": "wisp_companions",
		"name": "Ogniki Opiekuńcze",
		"category": "offense",
		"description": "Przywołuje 2 magiczne ogniki krążące wokół Ciebie i raniące bliskich wrogów.",
		"color": Color(0.75, 0.98, 0.55)
	},
	{
		"id": "forest_wind",
		"name": "Leśny Wiatr",
		"category": "utility",
		"description": "+15% szybkości biegu oraz -25% czasu odnowienia Uniku.",
		"color": Color(0.55, 0.92, 0.78)
	},
	{
		"id": "nature_magnet",
		"name": "Magnes Natury",
		"category": "utility",
		"description": "Znacznie większy zasięg przyciągania i +30% więcej Esencji.",
		"color": Color(0.66, 0.84, 1.0)
	},
	{
		"id": "golden_nova",
		"name": "Złoty Rozbłysk",
		"category": "utility",
		"description": "+45% zasięgu i obrażeń umiejętności specjalnej (PPM) oraz -20% odnowienia.",
		"color": Color(0.96, 0.80, 0.36)
	},
	{
		"id": "emerald_cloak",
		"name": "Szmaragdowy Płaszcz",
		"category": "vitality",
		"description": "Unik uwalnia chmurkę kojących zarodników raniących wrogów w pobliżu.",
		"color": Color(0.42, 0.88, 0.52)
	},
	{
		"id": "root_shield",
		"name": "Korzenna Tarcza",
		"category": "vitality",
		"description": "+25 maksymalnego zdrowia i natychmiastowe leczenie o 35 HP.",
		"color": Color(0.95, 0.55, 0.65)
	}
]

var essence_bank: int = 40
var best_clearing: int = 0
var victories: int = 0
var selected_weapon_id: String = "firefly_wand"
var permanent_levels: Dictionary = {
	"vitality": 0,
	"power": 0,
	"agility": 0,
	"harmony": 0
}

var is_run_active: bool = false
var current_clearing: int = 1
var next_reward_category: String = "offense"
var active_blessings: Dictionary = {}
var current_hp: float = 100.0
var run_essence: int = 0
var enemies_defeated: int = 0
var damage_dealt: float = 0.0
var run_elapsed: float = 0.0


func _ready() -> void:
	_ensure_input_map()
	load_save_data()


func _ensure_input_map() -> void:
	var key_bindings := {
		"move_forward": [KEY_W, KEY_UP],
		"move_back": [KEY_S, KEY_DOWN],
		"move_left": [KEY_A, KEY_LEFT],
		"move_right": [KEY_D, KEY_RIGHT],
		"jump": [KEY_SPACE],
		"dash": [KEY_SHIFT],
		"interact": [KEY_E],
		"pause": [KEY_ESCAPE]
	}
	for action_name in key_bindings:
		if not InputMap.has_action(action_name):
			InputMap.add_action(action_name)
		if InputMap.action_get_events(action_name).is_empty():
			for keycode in key_bindings[action_name]:
				var ev := InputEventKey.new()
				ev.physical_keycode = keycode
				InputMap.action_add_event(action_name, ev)

	var mouse_bindings := {
		"shoot": MOUSE_BUTTON_LEFT,
		"special": MOUSE_BUTTON_RIGHT
	}
	for action_name in mouse_bindings:
		if not InputMap.has_action(action_name):
			InputMap.add_action(action_name)
		if InputMap.action_get_events(action_name).is_empty():
			var ev := InputEventMouseButton.new()
			ev.button_index = mouse_bindings[action_name]
			InputMap.action_add_event(action_name, ev)


func start_new_run() -> void:
	is_run_active = true
	current_clearing = 1
	next_reward_category = "offense"
	active_blessings.clear()
	run_essence = 0
	enemies_defeated = 0
	damage_dealt = 0.0
	run_elapsed = 0.0
	current_hp = get_player_stats()["max_hp"]
	run_state_changed.emit()
	stats_changed.emit()


func finish_run(victory: bool) -> void:
	is_run_active = false
	best_clearing = maxi(best_clearing, current_clearing)
	if victory:
		victories += 1
	save_data()
	run_state_changed.emit()


func add_essence(raw_amount: int) -> int:
	var stats := get_player_stats()
	var gained := int(round(float(raw_amount) * stats["essence_mult"]))
	run_essence += gained
	essence_bank += gained
	run_state_changed.emit()
	return gained


func heal_player(amount: float) -> void:
	var max_hp: float = get_player_stats()["max_hp"]
	current_hp = minf(max_hp, current_hp + amount)
	stats_changed.emit()


func apply_blessing(blessing_id: String) -> void:
	active_blessings[blessing_id] = int(active_blessings.get(blessing_id, 0)) + 1
	if blessing_id == "root_shield":
		heal_player(35.0)
	stats_changed.emit()


func get_blessing_stacks(blessing_id: String) -> int:
	return int(active_blessings.get(blessing_id, 0))


func get_blessing_choices(preferred_category: String, count: int = 3) -> Array[Dictionary]:
	var preferred: Array[Dictionary] = []
	var others: Array[Dictionary] = []
	for item in BLESSINGS:
		if item["category"] == preferred_category:
			preferred.append(item)
		else:
			others.append(item)

	preferred.shuffle()
	others.shuffle()

	var result: Array[Dictionary] = []
	for item in preferred:
		if result.size() < count:
			result.append(item)
	for item in others:
		if result.size() < count:
			result.append(item)
	return result


func get_player_stats() -> Dictionary:
	var weapon: Dictionary = WEAPONS.get(selected_weapon_id, WEAPONS["firefly_wand"])
	var vit_lvl := int(permanent_levels.get("vitality", 0))
	var pow_lvl := int(permanent_levels.get("power", 0))
	var agi_lvl := int(permanent_levels.get("agility", 0))
	var har_lvl := int(permanent_levels.get("harmony", 0))

	var max_hp := 100.0 + vit_lvl * 15.0 + get_blessing_stacks("root_shield") * 25.0
	var dmg_mult := (1.0 + pow_lvl * 0.10) * (1.0 + get_blessing_stacks("solar_bloom") * 0.35)
	var fire_rate_mult := 1.0 + get_blessing_stacks("swift_seeds") * 0.25
	var proj_speed_mult := 1.0 + get_blessing_stacks("swift_seeds") * 0.20
	var move_speed := 7.8 * (1.0 + agi_lvl * 0.05 + get_blessing_stacks("forest_wind") * 0.15)
	var dash_cooldown := 1.15 * pow(0.92, agi_lvl) * pow(0.75, get_blessing_stacks("forest_wind"))
	var special_cd_mult := pow(0.80, get_blessing_stacks("golden_nova"))
	var special_power_mult := 1.0 + get_blessing_stacks("golden_nova") * 0.45
	var essence_mult := 1.0 + har_lvl * 0.25 + get_blessing_stacks("nature_magnet") * 0.30
	var magnet_radius := 4.2 + get_blessing_stacks("nature_magnet") * 3.8

	return {
		"weapon": weapon,
		"max_hp": max_hp,
		"damage": float(weapon["damage"]) * dmg_mult,
		"fire_interval": float(weapon["fire_interval"]) / fire_rate_mult,
		"projectile_speed": float(weapon["projectile_speed"]) * proj_speed_mult,
		"projectile_count": int(weapon["projectile_count"]) + get_blessing_stacks("twin_sprout"),
		"spread_angle": float(weapon["spread_angle"]),
		"aoe_radius": float(weapon["aoe_radius"]),
		"bounces": get_blessing_stacks("bouncing_dew"),
		"wisp_count": get_blessing_stacks("wisp_companions") * 2,
		"cloak_level": get_blessing_stacks("emerald_cloak"),
		"move_speed": move_speed,
		"dash_cooldown": maxf(0.35, dash_cooldown),
		"special_cooldown": float(weapon["special_cooldown"]) * special_cd_mult,
		"special_power_mult": special_power_mult,
		"essence_mult": essence_mult,
		"magnet_radius": magnet_radius,
		"clearing_heal": 5.0 * har_lvl
	}


func get_sanctuary_upgrade_cost(upgrade_id: String) -> int:
	var cfg: Dictionary = SANCTUARY_UPGRADES[upgrade_id]
	var lvl := int(permanent_levels.get(upgrade_id, 0))
	return int(cfg["base_cost"]) + lvl * int(cfg["cost_step"])


func buy_sanctuary_upgrade(upgrade_id: String) -> bool:
	var cfg: Dictionary = SANCTUARY_UPGRADES[upgrade_id]
	var lvl := int(permanent_levels.get(upgrade_id, 0))
	if lvl >= int(cfg["max_level"]):
		return false
	var cost := get_sanctuary_upgrade_cost(upgrade_id)
	if essence_bank < cost:
		return false
	essence_bank -= cost
	permanent_levels[upgrade_id] = lvl + 1
	save_data()
	stats_changed.emit()
	return true


func save_data() -> void:
	var payload := {
		"essence_bank": essence_bank,
		"best_clearing": best_clearing,
		"victories": victories,
		"selected_weapon_id": selected_weapon_id,
		"permanent_levels": permanent_levels
	}
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(payload, "\t"))


func load_save_data() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if not file:
		return
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY:
		return
	var data: Dictionary = parsed
	essence_bank = int(data.get("essence_bank", essence_bank))
	best_clearing = int(data.get("best_clearing", best_clearing))
	victories = int(data.get("victories", victories))
	var w_id := str(data.get("selected_weapon_id", selected_weapon_id))
	if WEAPONS.has(w_id):
		selected_weapon_id = w_id
	var lvls: Variant = data.get("permanent_levels", {})
	if typeof(lvls) == TYPE_DICTIONARY:
		for key in permanent_levels.keys():
			permanent_levels[key] = int(lvls.get(key, 0))
