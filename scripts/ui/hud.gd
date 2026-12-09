extends CanvasLayer
class_name GameHUD

@onready var root_control: Control = $Root
@onready var hp_bar: ProgressBar = $Root/TopLeft/VBox/HpBar
@onready var hp_label: Label = $Root/TopLeft/VBox/HpLabel
@onready var essence_label: Label = $Root/TopLeft/VBox/EssenceLabel
@onready var blessings_label: Label = $Root/TopLeft/VBox/BlessingsLabel

@onready var clearing_label: Label = $Root/TopCenter/VBox/ClearingLabel
@onready var enemies_label: Label = $Root/TopCenter/VBox/EnemiesLabel
@onready var boss_box: VBoxContainer = $Root/TopCenter/VBox/BossBox
@onready var boss_name_label: Label = $Root/TopCenter/VBox/BossBox/BossName
@onready var boss_hp_bar: ProgressBar = $Root/TopCenter/VBox/BossBox/BossHpBar

@onready var banner_label: Label = $Root/BannerLabel
@onready var interact_label: Label = $Root/InteractLabel
@onready var crosshair_dot: ColorRect = $Root/Crosshair/Dot
@onready var hitmarker: Control = $Root/Crosshair/Hitmarker

@onready var dash_bar: ProgressBar = $Root/BottomLeft/VBox/DashRow/DashBar
@onready var special_bar: ProgressBar = $Root/BottomLeft/VBox/SpecialRow/SpecialBar
@onready var special_name_label: Label = $Root/BottomLeft/VBox/SpecialRow/SpecialLabel

var _hitmarker_timer: float = 0.0
var _banner_timer: float = 0.0


func _ready() -> void:
	add_to_group("hud")
	GameState.stats_changed.connect(refresh_stats)
	GameState.run_state_changed.connect(refresh_stats)
	hitmarker.modulate.a = 0.0
	banner_label.modulate.a = 0.0
	boss_box.visible = false
	interact_label.visible = false
	refresh_stats()


func set_hud_visible(is_visible: bool) -> void:
	root_control.visible = is_visible


func refresh_stats() -> void:
	var stats := GameState.get_player_stats()
	var max_hp := float(stats["max_hp"])
	hp_bar.max_value = max_hp
	hp_bar.value = GameState.current_hp
	hp_label.text = "Zdrowie: %d / %d" % [int(ceilf(GameState.current_hp)), int(round(max_hp))]
	essence_label.text = "Esencja Rosy: %d  (Bank: %d)" % [GameState.run_essence, GameState.essence_bank]

	var weapon: Dictionary = stats["weapon"]
	special_name_label.text = "[PPM] %s" % weapon["special_name"]

	if GameState.active_blessings.is_empty():
		blessings_label.text = "Dary: brak"
	else:
		var names: Array[String] = []
		for b in GameState.BLESSINGS:
			var count := int(GameState.active_blessings.get(b["id"], 0))
			if count > 0:
				names.append("%s x%d" % [b["name"], count] if count > 1 else str(b["name"]))
		blessings_label.text = "Dary: " + ", ".join(names)


func update_clearing_info(clearing_num: int, theme_name: String, enemies_left: int, is_cleared: bool) -> void:
	clearing_label.text = "Polana %d / %d • %s" % [clearing_num, GameState.MAX_CLEARINGS, theme_name]
	if is_cleared:
		enemies_label.text = "Polana oczyszczona!"
		enemies_label.modulate = Color(0.68, 0.98, 0.65)
	else:
		enemies_label.text = "Pozostało stworzeń: %d" % enemies_left
		enemies_label.modulate = Color(1.0, 0.92, 0.78)


func update_cooldowns(dash_ratio: float, special_ratio: float) -> void:
	dash_bar.value = dash_ratio * 100.0
	special_bar.value = special_ratio * 100.0


func set_interact_prompt(text: String) -> void:
	interact_label.visible = not text.is_empty()
	interact_label.text = text


func update_boss_hp(boss_name: String, hp: float, max_hp: float) -> void:
	boss_box.visible = hp > 0.0
	boss_name_label.text = boss_name
	boss_hp_bar.max_value = max_hp
	boss_hp_bar.value = hp


func show_banner(text: String) -> void:
	banner_label.text = text
	_banner_timer = 2.6


func show_hitmarker() -> void:
	_hitmarker_timer = 0.14


func _process(delta: float) -> void:
	if _hitmarker_timer > 0.0:
		_hitmarker_timer -= delta
		hitmarker.modulate.a = clampf(_hitmarker_timer / 0.14, 0.0, 1.0)
		crosshair_dot.color = Color(1.0, 0.85, 0.45)
	else:
		hitmarker.modulate.a = 0.0
		crosshair_dot.color = Color(0.95, 0.98, 0.90)

	if _banner_timer > 0.0:
		_banner_timer -= delta
		banner_label.modulate.a = clampf(_banner_timer, 0.0, 1.0)
	else:
		banner_label.modulate.a = 0.0
