extends CanvasLayer

var _cash_label: Label
var _ips_label: Label
var _gems_label: Label
var _mult_label: Label
var _combo_label: Label
var _toast_label: Label
var _list_container: VBoxContainer
var _active_tab: String = "build"
var _offline_panel: PanelContainer
var _offline_text: Label
var _toast_tween: Tween


func _ready() -> void:
	_build_ui()
	_refresh_cards()

	GameManager.cash_changed.connect(_on_cash_changed)
	GameManager.gems_changed.connect(_on_gems_changed)
	GameManager.building_updated.connect(_on_building_updated)
	GameManager.prestige_completed.connect(_on_prestige_completed)
	GameManager.toast_requested.connect(_show_toast)
	GameManager.combo_changed.connect(_on_combo_changed)
	GameManager.offline_earnings_ready.connect(_on_offline_earnings)

	_on_cash_changed(GameManager.cash, GameManager.get_total_income_per_sec())
	_on_gems_changed(GameManager.gems)


func _build_ui() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	# Top glass HUD bar
	var top_bar := PanelContainer.new()
	top_bar.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top_bar.offset_left = 18
	top_bar.offset_right = -18
	top_bar.offset_top = 24
	top_bar.offset_bottom = 116
	top_bar.add_theme_stylebox_override("panel", _make_panel_style(Color(0.06, 0.09, 0.16, 0.84), 20))
	root.add_child(top_bar)

	var top_hbox := HBoxContainer.new()
	top_hbox.add_theme_constant_override("separation", 18)
	top_hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	top_bar.add_child(top_hbox)

	var cash_box := VBoxContainer.new()
	cash_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_cash_label = _make_label("$150", 30, Color(0.98, 0.99, 1.0))
	_ips_label = _make_label("$4/sec", 16, Color(0.45, 0.92, 0.68))
	cash_box.add_child(_cash_label)
	cash_box.add_child(_ips_label)
	top_hbox.add_child(cash_box)

	var right_box := VBoxContainer.new()
	right_box.alignment = BoxContainer.ALIGNMENT_END
	_gems_label = _make_label("Gems: 10", 18, Color(0.48, 0.78, 1.0))
	_mult_label = _make_label("Mult: 1.0x", 15, Color(0.98, 0.82, 0.35))
	right_box.add_child(_gems_label)
	right_box.add_child(_mult_label)
	top_hbox.add_child(right_box)

	# Combo badge
	_combo_label = _make_label("", 22, Color(1.0, 0.78, 0.2))
	_combo_label.position = Vector2(28, 130)
	_combo_label.visible = false
	root.add_child(_combo_label)

	# Toast banner
	_toast_label = _make_label("", 18, Color(1.0, 1.0, 1.0))
	_toast_label.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_toast_label.offset_top = 132
	_toast_label.offset_left = -220
	_toast_label.offset_right = 220
	_toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast_label.modulate.a = 0.0
	root.add_child(_toast_label)

	# Bottom drawer
	var drawer := PanelContainer.new()
	drawer.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	drawer.offset_left = 14
	drawer.offset_right = -14
	drawer.offset_top = -360
	drawer.offset_bottom = -16
	drawer.add_theme_stylebox_override("panel", _make_panel_style(Color(0.05, 0.08, 0.14, 0.9), 22))
	root.add_child(drawer)

	var drawer_vbox := VBoxContainer.new()
	drawer_vbox.add_theme_constant_override("separation", 10)
	drawer.add_child(drawer_vbox)

	# Tabs
	var tab_bar := HBoxContainer.new()
	tab_bar.add_theme_constant_override("separation", 10)
	drawer_vbox.add_child(tab_bar)

	for tab_info in [["build", "Build"], ["managers", "Managers"], ["prestige", "Prestige"]]:
		var btn := Button.new()
		btn.text = tab_info[1]
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.custom_minimum_size = Vector2(0, 44)
		var t_key: String = tab_info[0]
		btn.pressed.connect(func():
			_active_tab = t_key
			_refresh_cards()
		)
		tab_bar.add_child(btn)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	drawer_vbox.add_child(scroll)

	_list_container = VBoxContainer.new()
	_list_container.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list_container.add_theme_constant_override("separation", 8)
	scroll.add_child(_list_container)

	# Offline earnings modal
	_offline_panel = PanelContainer.new()
	_offline_panel.visible = false
	_offline_panel.set_anchors_preset(Control.PRESET_CENTER)
	_offline_panel.offset_left = -190
	_offline_panel.offset_right = 190
	_offline_panel.offset_top = -110
	_offline_panel.offset_bottom = 110
	_offline_panel.add_theme_stylebox_override("panel", _make_panel_style(Color(0.08, 0.12, 0.22, 0.96), 22))
	root.add_child(_offline_panel)

	var off_vbox := VBoxContainer.new()
	off_vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	off_vbox.add_theme_constant_override("separation", 14)
	_offline_panel.add_child(off_vbox)

	var off_title := _make_label("Welcome Back!", 24, Color(1.0, 0.85, 0.3))
	off_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	off_vbox.add_child(off_title)

	_offline_text = _make_label("", 18, Color(0.95, 0.97, 1.0))
	_offline_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_offline_text.autowrap_mode = TextServer.AUTOWRAP_WORD
	off_vbox.add_child(_offline_text)

	var claim_btn := Button.new()
	claim_btn.text = "Collect"
	claim_btn.custom_minimum_size = Vector2(160, 44)
	claim_btn.pressed.connect(func(): _offline_panel.visible = false)
	off_vbox.add_child(claim_btn)


func _refresh_cards() -> void:
	for child in _list_container.get_children():
		child.queue_free()

	if _active_tab == "prestige":
		var pending := GameManager.get_pending_prestige_points()
		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", _make_panel_style(Color(0.11, 0.15, 0.26, 0.92), 14))
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 8)
		card.add_child(v)
		v.add_child(_make_label("City Prestige", 22, Color(0.92, 0.62, 1.0)))
		v.add_child(_make_label("Current multiplier: %.1fx  |  Pending: +%d pts" % [GameManager.get_prestige_multiplier(), pending], 16, Color(0.84, 0.88, 0.95)))
		var p_btn := Button.new()
		p_btn.text = "Prestige (+15 Gems)" if pending > 0 else "Earn $150K total to unlock"
		p_btn.disabled = pending <= 0
		p_btn.custom_minimum_size = Vector2(0, 46)
		p_btn.pressed.connect(func(): GameManager.do_prestige())
		v.add_child(p_btn)
		_list_container.add_child(card)
		return

	for b in GameManager.buildings:
		var id: String = b["id"]
		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", _make_panel_style(Color(0.1, 0.14, 0.22, 0.92), 14))
		var hbox := HBoxContainer.new()
		hbox.add_theme_constant_override("separation", 12)
		card.add_child(hbox)

		var info := VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var title := "%s  Lv.%d" % [b["name"], b["level"]] if b["unlocked"] else "%s  (Locked)" % b["name"]
		info.add_child(_make_label(title, 18, Color(0.96, 0.98, 1.0)))
		var sub := ""
		if _active_tab == "build":
			var inc := GameManager.get_building_income(b)
			sub = "%s/sec" % GameManager.format_cash(inc) if b["unlocked"] else "Tap Build to unlock"
		else:
			sub = "Auto +25% active" if b["has_manager"] else "Boosts income +25%"
		info.add_child(_make_label(sub, 14, Color(0.62, 0.82, 0.96)))
		hbox.add_child(info)

		var action_btn := Button.new()
		action_btn.custom_minimum_size = Vector2(148, 46)
		if _active_tab == "build":
			var cost := GameManager.get_upgrade_cost(b)
			action_btn.text = ("Build %s" if not b["unlocked"] else "Up %s") % GameManager.format_cash(cost)
			action_btn.pressed.connect(func():
				if not GameManager.buy_or_upgrade(id):
					_show_toast("Not enough cash yet!")
			)
		else:
			if not b["unlocked"]:
				action_btn.text = "Locked"
				action_btn.disabled = true
			elif b["has_manager"]:
				action_btn.text = "Hired"
				action_btn.disabled = true
			else:
				action_btn.text = "Hire %s" % GameManager.format_cash(b["manager_cost"])
				action_btn.pressed.connect(func(): GameManager.hire_manager(id))
		hbox.add_child(action_btn)

		_list_container.add_child(card)


func spawn_floating_text(screen_pos: Vector2, text_value: String) -> void:
	var lbl := _make_label(text_value, 24, Color(1.0, 0.9, 0.3))
	lbl.position = screen_pos - Vector2(45, 20)
	add_child(lbl)
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(lbl, "position:y", lbl.position.y - 68.0, 0.75)
	tw.tween_property(lbl, "modulate:a", 0.0, 0.75)
	tw.chain().tween_callback(lbl.queue_free)


func _on_cash_changed(new_cash: float, ips: float) -> void:
	_cash_label.text = GameManager.format_cash(new_cash)
	_ips_label.text = "%s/sec" % GameManager.format_cash(ips)


func _on_gems_changed(new_gems: int) -> void:
	_gems_label.text = "Gems: %d" % new_gems


func _on_building_updated(_id: String, _level: int, _unlocked: bool) -> void:
	_refresh_cards()


func _on_prestige_completed(_level: int, mult: float) -> void:
	_mult_label.text = "Mult: %.1fx" % mult
	_refresh_cards()


func _on_combo_changed(mult: float) -> void:
	if mult > 1.05:
		_combo_label.visible = true
		_combo_label.text = "TAP COMBO %.1fx!" % mult
	else:
		_combo_label.visible = false


func _on_offline_earnings(seconds_away: int, amount: float) -> void:
	var mins := maxi(1, floori(float(seconds_away) / 60.0))
	_offline_text.text = "While you were away for %d min,\nyour city earned %s!" % [mins, GameManager.format_cash(amount)]
	_offline_panel.visible = true


func _show_toast(msg: String) -> void:
	_toast_label.text = msg
	if _toast_tween and _toast_tween.is_valid():
		_toast_tween.kill()
	_toast_label.modulate.a = 1.0
	_toast_tween = create_tween()
	_toast_tween.tween_interval(1.5)
	_toast_tween.tween_property(_toast_label, "modulate:a", 0.0, 0.45)


func _make_label(txt: String, size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = txt
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	return l


func _make_panel_style(bg: Color, radius: int) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.corner_radius_top_left = radius
	s.corner_radius_top_right = radius
	s.corner_radius_bottom_left = radius
	s.corner_radius_bottom_right = radius
	s.content_margin_left = 14
	s.content_margin_right = 14
	s.content_margin_top = 10
	s.content_margin_bottom = 10
	s.border_width_left = 1
	s.border_width_top = 1
	s.border_width_right = 1
	s.border_width_bottom = 1
	s.border_color = Color(1.0, 1.0, 1.0, 0.14)
	return s
