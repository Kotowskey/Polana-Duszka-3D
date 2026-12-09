extends CanvasLayer
class_name GameMenus

signal start_run_requested
signal blessing_selected(blessing_id: String)
signal resume_requested
signal return_to_sanctuary_requested

var _main_menu: Control
var _blessing_modal: Control
var _pause_menu: Control
var _summary_menu: Control

var _essence_header: Label
var _stats_header: Label
var _weapon_buttons: Dictionary = {}
var _upgrade_rows: Dictionary = {}
var _blessing_cards_box: HBoxContainer
var _summary_title: Label
var _summary_body: Label
var _music_btns: Array[Button] = []
var _sfx_btns: Array[Button] = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_all_menus()
	GameState.stats_changed.connect(_refresh_sanctuary)
	GameState.run_state_changed.connect(_refresh_sanctuary)
	show_main_menu()


func _make_panel_style(bg: Color = Color(0.11, 0.18, 0.14, 0.94), border: Color = Color(0.42, 0.68, 0.48, 0.65)) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(14)
	sb.set_content_margin_all(20)
	return sb


func _make_button_style(bg: Color) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.set_corner_radius_all(10)
	sb.set_content_margin_all(12)
	return sb


func _style_button(btn: Button, normal_col: Color = Color(0.24, 0.48, 0.34)) -> void:
	btn.add_theme_stylebox_override("normal", _make_button_style(normal_col))
	btn.add_theme_stylebox_override("hover", _make_button_style(normal_col.lightened(0.14)))
	btn.add_theme_stylebox_override("pressed", _make_button_style(normal_col.darkened(0.15)))
	btn.add_theme_color_override("font_color", Color(0.97, 0.98, 0.92))


func _build_all_menus() -> void:
	_build_main_menu()
	_build_blessing_modal()
	_build_pause_menu()
	_build_summary_menu()
	_sync_audio_buttons()


func _build_main_menu() -> void:
	_main_menu = Control.new()
	_main_menu.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_main_menu)

	var backdrop := ColorRect.new()
	backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	backdrop.color = Color(0.06, 0.11, 0.08, 0.56)
	_main_menu.add_child(backdrop)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_main_menu.add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(980, 610)
	panel.add_theme_stylebox_override("panel", _make_panel_style())
	center.add_child(panel)

	var root_vbox := VBoxContainer.new()
	root_vbox.add_theme_constant_override("separation", 14)
	panel.add_child(root_vbox)

	var title := Label.new()
	title.text = "POLANA DUSZKA"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 36)
	title.add_theme_color_override("font_color", Color(0.96, 0.96, 0.82))
	root_vbox.add_child(title)

	var subtitle := Label.new()
	subtitle.text = "Przytulny roguelike 3D • Broń zaczarowanego ogrodu i uspokój Starszego Borowika"
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.add_theme_color_override("font_color", Color(0.75, 0.92, 0.78))
	root_vbox.add_child(subtitle)

	var stats_row := HBoxContainer.new()
	stats_row.alignment = BoxContainer.ALIGNMENT_CENTER
	stats_row.add_theme_constant_override("separation", 28)
	root_vbox.add_child(stats_row)

	_essence_header = Label.new()
	_essence_header.add_theme_font_size_override("font_size", 18)
	_essence_header.add_theme_color_override("font_color", Color(0.62, 0.98, 0.78))
	stats_row.add_child(_essence_header)

	_stats_header = Label.new()
	_stats_header.add_theme_font_size_override("font_size", 16)
	_stats_header.add_theme_color_override("font_color", Color(0.95, 0.88, 0.68))
	stats_row.add_child(_stats_header)

	var cols := HBoxContainer.new()
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cols.add_theme_constant_override("separation", 18)
	root_vbox.add_child(cols)

	var left_panel := PanelContainer.new()
	left_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_panel.add_theme_stylebox_override("panel", _make_panel_style(Color(0.14, 0.22, 0.18, 0.85)))
	cols.add_child(left_panel)

	var left_vbox := VBoxContainer.new()
	left_vbox.add_theme_constant_override("separation", 10)
	left_panel.add_child(left_vbox)

	var w_title := Label.new()
	w_title.text = "Wybierz Różdżkę Strażnika"
	w_title.add_theme_font_size_override("font_size", 20)
	left_vbox.add_child(w_title)

	for w_id in ["firefly_wand", "sunflower_staff", "willow_bow"]:
		var w: Dictionary = GameState.WEAPONS[w_id]
		var btn := Button.new()
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.custom_minimum_size = Vector2(0, 92)
		btn.text = "%s (%s)\n%s" % [w["name"], w["subtitle"], w["description"]]
		btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		btn.pressed.connect(_on_select_weapon.bind(w_id))
		left_vbox.add_child(btn)
		_weapon_buttons[w_id] = btn

	var right_panel := PanelContainer.new()
	right_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_panel.add_theme_stylebox_override("panel", _make_panel_style(Color(0.14, 0.22, 0.18, 0.85)))
	cols.add_child(right_panel)

	var right_vbox := VBoxContainer.new()
	right_vbox.add_theme_constant_override("separation", 10)
	right_panel.add_child(right_vbox)

	var u_title := Label.new()
	u_title.text = "Sanktuarium (Stałe Błogosławieństwa)"
	u_title.add_theme_font_size_override("font_size", 20)
	right_vbox.add_child(u_title)

	for up_id in ["vitality", "power", "agility", "harmony"]:
		var cfg: Dictionary = GameState.SANCTUARY_UPGRADES[up_id]
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		right_vbox.add_child(row)

		var info := Label.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		row.add_child(info)

		var buy_btn := Button.new()
		buy_btn.custom_minimum_size = Vector2(130, 56)
		buy_btn.pressed.connect(_on_buy_sanctuary.bind(up_id))
		_style_button(buy_btn, Color(0.28, 0.52, 0.36))
		row.add_child(buy_btn)

		_upgrade_rows[up_id] = { "label": info, "button": buy_btn, "cfg": cfg }

	var footer := HBoxContainer.new()
	footer.alignment = BoxContainer.ALIGNMENT_CENTER
	footer.add_theme_constant_override("separation", 16)
	root_vbox.add_child(footer)

	var music_btn := Button.new()
	music_btn.custom_minimum_size = Vector2(150, 46)
	music_btn.pressed.connect(_toggle_music)
	_style_button(music_btn, Color(0.22, 0.34, 0.28))
	footer.add_child(music_btn)
	_music_btns.append(music_btn)

	var sfx_btn := Button.new()
	sfx_btn.custom_minimum_size = Vector2(150, 46)
	sfx_btn.pressed.connect(_toggle_sfx)
	_style_button(sfx_btn, Color(0.22, 0.34, 0.28))
	footer.add_child(sfx_btn)
	_sfx_btns.append(sfx_btn)

	var start_btn := Button.new()
	start_btn.text = "Wyrusz na Polany"
	start_btn.custom_minimum_size = Vector2(260, 52)
	start_btn.add_theme_font_size_override("font_size", 20)
	_style_button(start_btn, Color(0.26, 0.62, 0.38))
	start_btn.pressed.connect(func() -> void: start_run_requested.emit())
	footer.add_child(start_btn)

	var quit_btn := Button.new()
	quit_btn.text = "Wyjdź"
	quit_btn.custom_minimum_size = Vector2(110, 46)
	_style_button(quit_btn, Color(0.45, 0.24, 0.26))
	quit_btn.pressed.connect(func() -> void: get_tree().quit())
	footer.add_child(quit_btn)


func _build_blessing_modal() -> void:
	_blessing_modal = Control.new()
	_blessing_modal.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_blessing_modal)

	var backdrop := ColorRect.new()
	backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	backdrop.color = Color(0.05, 0.09, 0.07, 0.68)
	_blessing_modal.add_child(backdrop)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_blessing_modal.add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(880, 410)
	panel.add_theme_stylebox_override("panel", _make_panel_style())
	center.add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 18)
	panel.add_child(vbox)

	var header := Label.new()
	header.text = "Wybierz Błogosławieństwo Polany"
	header.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	header.add_theme_font_size_override("font_size", 28)
	header.add_theme_color_override("font_color", Color(0.98, 0.94, 0.76))
	vbox.add_child(header)

	_blessing_cards_box = HBoxContainer.new()
	_blessing_cards_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_blessing_cards_box.add_theme_constant_override("separation", 16)
	vbox.add_child(_blessing_cards_box)


func _build_pause_menu() -> void:
	_pause_menu = Control.new()
	_pause_menu.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_pause_menu)

	var backdrop := ColorRect.new()
	backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	backdrop.color = Color(0.05, 0.08, 0.06, 0.65)
	_pause_menu.add_child(backdrop)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_pause_menu.add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(380, 340)
	panel.add_theme_stylebox_override("panel", _make_panel_style())
	center.add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 12)
	panel.add_child(vbox)

	var title := Label.new()
	title.text = "Pauza"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 28)
	vbox.add_child(title)

	var resume_btn := Button.new()
	resume_btn.text = "Wznów grę"
	_style_button(resume_btn, Color(0.26, 0.60, 0.38))
	resume_btn.pressed.connect(func() -> void: resume_requested.emit())
	vbox.add_child(resume_btn)

	var music_btn := Button.new()
	music_btn.pressed.connect(_toggle_music)
	_style_button(music_btn, Color(0.22, 0.34, 0.28))
	vbox.add_child(music_btn)
	_music_btns.append(music_btn)

	var sfx_btn := Button.new()
	sfx_btn.pressed.connect(_toggle_sfx)
	_style_button(sfx_btn, Color(0.22, 0.34, 0.28))
	vbox.add_child(sfx_btn)
	_sfx_btns.append(sfx_btn)

	var back_btn := Button.new()
	back_btn.text = "Wróć do Sanktuarium"
	_style_button(back_btn, Color(0.46, 0.36, 0.22))
	back_btn.pressed.connect(func() -> void: return_to_sanctuary_requested.emit())
	vbox.add_child(back_btn)


func _build_summary_menu() -> void:
	_summary_menu = Control.new()
	_summary_menu.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_summary_menu)

	var backdrop := ColorRect.new()
	backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	backdrop.color = Color(0.05, 0.09, 0.07, 0.72)
	_summary_menu.add_child(backdrop)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_summary_menu.add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(520, 380)
	panel.add_theme_stylebox_override("panel", _make_panel_style())
	center.add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 14)
	panel.add_child(vbox)

	_summary_title = Label.new()
	_summary_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_summary_title.add_theme_font_size_override("font_size", 30)
	vbox.add_child(_summary_title)

	_summary_body = Label.new()
	_summary_body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_summary_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_summary_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_summary_body.add_theme_font_size_override("font_size", 17)
	vbox.add_child(_summary_body)

	var btns := HBoxContainer.new()
	btns.alignment = BoxContainer.ALIGNMENT_CENTER
	btns.add_theme_constant_override("separation", 14)
	vbox.add_child(btns)

	var retry_btn := Button.new()
	retry_btn.text = "Nowa Wyprawa"
	retry_btn.custom_minimum_size = Vector2(180, 48)
	_style_button(retry_btn, Color(0.26, 0.60, 0.38))
	retry_btn.pressed.connect(func() -> void: start_run_requested.emit())
	btns.add_child(retry_btn)

	var sanc_btn := Button.new()
	sanc_btn.text = "Sanktuarium"
	sanc_btn.custom_minimum_size = Vector2(180, 48)
	_style_button(sanc_btn, Color(0.28, 0.42, 0.36))
	sanc_btn.pressed.connect(func() -> void: return_to_sanctuary_requested.emit())
	btns.add_child(sanc_btn)


func _refresh_sanctuary() -> void:
	if _essence_header == null:
		return
	_essence_header.text = "Bank Esencji: %d" % GameState.essence_bank
	_stats_header.text = "Najdalsza polana: %d / %d  •  Zwycięstwa: %d" % [
		GameState.best_clearing, GameState.MAX_CLEARINGS, GameState.victories
	]

	for w_id_var in _weapon_buttons:
		var w_id := str(w_id_var)
		var btn: Button = _weapon_buttons[w_id]
		var selected: bool = (w_id == GameState.selected_weapon_id)
		_style_button(btn, Color(0.28, 0.62, 0.40) if selected else Color(0.18, 0.28, 0.23))

	for up_id in _upgrade_rows:
		var row: Dictionary = _upgrade_rows[up_id]
		var cfg: Dictionary = row["cfg"]
		var info: Label = row["label"]
		var btn: Button = row["button"]
		var lvl := int(GameState.permanent_levels.get(up_id, 0))
		var max_lvl := int(cfg["max_level"])
		info.text = "%s (Poz. %d/%d)\n%s" % [cfg["name"], lvl, max_lvl, cfg["description"]]
		if lvl >= max_lvl:
			btn.text = "MAKS"
			btn.disabled = true
		else:
			var cost := GameState.get_sanctuary_upgrade_cost(up_id)
			btn.text = "Ulepsz\n(%d Esencji)" % cost
			btn.disabled = GameState.essence_bank < cost


func _on_select_weapon(w_id: String) -> void:
	GameState.selected_weapon_id = w_id
	GameState.save_data()
	AudioManager.play_sfx("pickup", 0.04)
	_refresh_sanctuary()


func _on_buy_sanctuary(up_id: String) -> void:
	if GameState.buy_sanctuary_upgrade(up_id):
		AudioManager.play_sfx("upgrade", 0.04)
	_refresh_sanctuary()


func _toggle_music() -> void:
	AudioManager.set_music_enabled(not AudioManager.music_enabled)
	_sync_audio_buttons()


func _toggle_sfx() -> void:
	AudioManager.set_sfx_enabled(not AudioManager.sfx_enabled)
	_sync_audio_buttons()


func _sync_audio_buttons() -> void:
	for b in _music_btns:
		b.text = "Muzyka: Wł." if AudioManager.music_enabled else "Muzyka: Wył."
	for b in _sfx_btns:
		b.text = "Dźwięki: Wł." if AudioManager.sfx_enabled else "Dźwięki: Wył."


func hide_all() -> void:
	_main_menu.visible = false
	_blessing_modal.visible = false
	_pause_menu.visible = false
	_summary_menu.visible = false


func show_main_menu() -> void:
	hide_all()
	_refresh_sanctuary()
	_main_menu.visible = true


func show_pause_menu() -> void:
	hide_all()
	_pause_menu.visible = true


func show_blessing_choices(choices: Array[Dictionary]) -> void:
	hide_all()
	for child in _blessing_cards_box.get_children():
		child.queue_free()

	for item in choices:
		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var accent: Color = item["color"]
		card.add_theme_stylebox_override("panel", _make_panel_style(Color(0.14, 0.22, 0.17, 0.95), accent))
		_blessing_cards_box.add_child(card)

		var cvbox := VBoxContainer.new()
		cvbox.add_theme_constant_override("separation", 12)
		card.add_child(cvbox)

		var cat_map := {"offense": "Walka", "utility": "Zwinność", "vitality": "Witalność"}
		var cat_lbl := Label.new()
		cat_lbl.text = str(cat_map.get(item["category"], "Dar"))
		cat_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cat_lbl.add_theme_color_override("font_color", accent)
		cvbox.add_child(cat_lbl)

		var name_lbl := Label.new()
		name_lbl.text = str(item["name"])
		name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		name_lbl.add_theme_font_size_override("font_size", 22)
		cvbox.add_child(name_lbl)

		var desc_lbl := Label.new()
		desc_lbl.text = str(item["description"])
		desc_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		desc_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
		cvbox.add_child(desc_lbl)

		var pick_btn := Button.new()
		pick_btn.text = "Wybierz Dar"
		pick_btn.custom_minimum_size = Vector2(0, 46)
		_style_button(pick_btn, accent.darkened(0.45))
		var b_id := str(item["id"])
		pick_btn.pressed.connect(func() -> void: blessing_selected.emit(b_id))
		cvbox.add_child(pick_btn)

	_blessing_modal.visible = true


func show_summary(victory: bool) -> void:
	hide_all()
	if victory:
		_summary_title.text = "Polany Uspokojone! Zwycięstwo!"
		_summary_title.add_theme_color_override("font_color", Color(0.68, 0.98, 0.65))
	else:
		_summary_title.text = "Duszek Odpoczywa w Sanktuarium"
		_summary_title.add_theme_color_override("font_color", Color(1.0, 0.82, 0.56))

	var mins := int(GameState.run_elapsed) / 60
	var secs := int(GameState.run_elapsed) % 60
	_summary_body.text = (
		"Dotarto do Polany: %d / %d\n" % [GameState.current_clearing, GameState.MAX_CLEARINGS]
		+ "Uspokojone stworki: %d\n" % GameState.enemies_defeated
		+ "Zadane obrażenia: %d\n" % int(round(GameState.damage_dealt))
		+ "Zebrana Esencja Rosy: +%d (łącznie w Banku: %d)\n" % [GameState.run_essence, GameState.essence_bank]
		+ "Czas wyprawy: %02d:%02d" % [mins, secs]
	)
	_summary_menu.visible = true
