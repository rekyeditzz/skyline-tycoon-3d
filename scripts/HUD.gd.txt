extends CanvasLayer

# RichLife Empire - Luxury Fintech Business Simulator UI (Godot 4.3)
# Custom vector-drawn glossy bank card, live animated stock/crypto sparkline charts,
# 5-tab mobile navigation, business milestones, real estate, luxury showroom & offline modal.

const BG_DARK := Color(0.043, 0.059, 0.110)
const CARD_BG := Color(0.082, 0.114, 0.192)
const CARD_ALT := Color(0.110, 0.149, 0.243)
const BORDER_SOFT := Color(1.0, 1.0, 1.0, 0.09)
const ACCENT_GREEN := Color(0.133, 0.773, 0.369)
const ACCENT_GOLD := Color(0.961, 0.725, 0.259)
const ACCENT_BLUE := Color(0.231, 0.510, 0.965)
const ACCENT_RED := Color(0.937, 0.267, 0.267)
const TEXT_MAIN := Color(0.965, 0.976, 1.0)
const TEXT_MUTED := Color(0.580, 0.639, 0.722)

const CARD_SKINS := [
	{"name": "Obsidian", "c1": Color(0.11, 0.13, 0.19), "c2": Color(0.05, 0.06, 0.10), "accent": Color(0.96, 0.73, 0.26)},
	{"name": "Emerald", "c1": Color(0.07, 0.36, 0.24), "c2": Color(0.04, 0.16, 0.12), "accent": Color(0.45, 0.96, 0.68)},
	{"name": "Sapphire", "c1": Color(0.10, 0.24, 0.56), "c2": Color(0.05, 0.10, 0.26), "accent": Color(0.52, 0.78, 1.0)},
	{"name": "24K Gold", "c1": Color(0.76, 0.56, 0.14), "c2": Color(0.42, 0.28, 0.05), "accent": Color(1.0, 0.94, 0.68)},
	{"name": "Diamond", "c1": Color(0.28, 0.18, 0.48), "c2": Color(0.09, 0.08, 0.18), "accent": Color(0.84, 0.70, 1.0)},
]

var _active_tab: String = "earnings"
var _invest_sub: String = "stocks"

var _balance_lbl: Label
var _iph_lbl: Label
var _rank_lbl: Label
var _toast_lbl: Label
var _content_box: VBoxContainer
var _tab_buttons: Dictionary = {}
var _offline_panel: PanelContainer
var _offline_text: Label
var _toast_tween: Tween
var _card_node: Control
var _card_balance_lbl: Label
var _chart_nodes: Array[Control] = []


class SparklineChart extends Control:
	var values: Array = []
	var line_color: Color = Color(0.13, 0.77, 0.37)

	func _draw() -> void:
		if values.size() < 2:
			return
		var min_v := float(values[0])
		var max_v := float(values[0])
		for v in values:
			var fv := float(v)
			if fv < min_v: min_v = fv
			if fv > max_v: max_v = fv
		var span := maxf(max_v - min_v, 0.001)
		var w := size.x
		var h := size.y
		var pts := PackedVector2Array()
		for i in range(values.size()):
			var x := (float(i) / float(values.size() - 1)) * w
			var norm := (float(values[i]) - min_v) / span
			var y := h - 4.0 - norm * (h - 8.0)
			pts.append(Vector2(x, y))

		# Subtle grid line
		draw_line(Vector2(0, h * 0.5), Vector2(w, h * 0.5), Color(1, 1, 1, 0.06), 1.0)
		# Glow stroke
		draw_polyline(pts, Color(line_color.r, line_color.g, line_color.b, 0.25), 5.0, true)
		# Main crisp line
		draw_polyline(pts, line_color, 2.4, true)
		# Last price dot
		var last := pts[pts.size() - 1]
		draw_circle(last, 4.0, line_color)


class BankCardGraphic extends Control:
	var skin_idx: int = 0
	var tap_flash: float = 0.0

	func _draw() -> void:
		var skin: Dictionary = CARD_SKINS[clampi(skin_idx, 0, CARD_SKINS.size() - 1)]
		var r := Rect2(Vector2.ZERO, size)
		var sb := StyleBoxFlat.new()
		sb.bg_color = skin["c1"]
		sb.set_corner_radius_all(26)
		sb.border_width_left = 2
		sb.border_width_top = 2
		sb.border_width_right = 2
		sb.border_width_bottom = 2
		sb.border_color = Color(skin["accent"].r, skin["accent"].g, skin["accent"].b, 0.55)
		sb.shadow_color = Color(0, 0, 0, 0.45)
		sb.shadow_size = 18
		sb.shadow_offset = Vector2(0, 10)
		draw_style_box(sb, r)

		# Diagonal luxury sheen
		var poly := PackedVector2Array([
			Vector2(size.x * 0.45, 0),
			Vector2(size.x, 0),
			Vector2(size.x, size.y * 0.65),
			Vector2(size.x * 0.15, size.y),
		])
		draw_colored_polygon(poly, Color(1, 1, 1, 0.045 + tap_flash * 0.12))

		# Accent geometric rings (subtle fintech motif)
		draw_arc(Vector2(size.x - 58, 52), 20.0, 0, TAU, 32, Color(skin["accent"].r, skin["accent"].g, skin["accent"].b, 0.8), 3.0)
		draw_arc(Vector2(size.x - 36, 52), 20.0, 0, TAU, 32, Color(1, 1, 1, 0.35), 2.5)

		# EMV gold chip
		var chip := Rect2(Vector2(30, 88), Vector2(54, 40))
		var chip_sb := StyleBoxFlat.new()
		chip_sb.bg_color = skin["accent"]
		chip_sb.set_corner_radius_all(8)
		draw_style_box(chip_sb, chip)
		draw_line(Vector2(30, 108), Vector2(84, 108), Color(0, 0, 0, 0.28), 1.5)
		draw_line(Vector2(57, 88), Vector2(57, 128), Color(0, 0, 0, 0.28), 1.5)

		# Contactless waves
		for k in range(3):
			draw_arc(Vector2(98, 108), 8.0 + float(k) * 7.0, -0.7, 0.7, 16, Color(1, 1, 1, 0.55), 2.0)

		if tap_flash > 0.01:
			var glow := StyleBoxFlat.new()
			glow.bg_color = Color(1, 1, 1, tap_flash * 0.14)
			glow.set_corner_radius_all(26)
			draw_style_box(glow, r)


func _ready() -> void:
	_build_shell()
	_switch_tab("earnings")

	GameManager.cash_changed.connect(_on_cash_changed)
	GameManager.state_updated.connect(_on_state_updated)
	GameManager.market_ticked.connect(_on_market_ticked)
	GameManager.toast_requested.connect(_show_toast)
	GameManager.offline_earnings_ready.connect(_on_offline_earnings)

	_on_cash_changed(GameManager.cash, GameManager.get_income_per_hour())


func _build_shell() -> void:
	# Full-screen deep luxury background
	var bg := ColorRect.new()
	bg.color = BG_DARK
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var root := VBoxContainer.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_theme_constant_override("separation", 0)
	add_child(root)

	# Top Header Bar
	var header := PanelContainer.new()
	header.add_theme_stylebox_override("panel", _panel_style(Color(0.055, 0.075, 0.135, 0.98), 0, Color(1, 1, 1, 0.06)))
	root.add_child(header)

	var h_pad := MarginContainer.new()
	h_pad.add_theme_constant_override("margin_left", 24)
	h_pad.add_theme_constant_override("margin_right", 24)
	h_pad.add_theme_constant_override("margin_top", 26)
	h_pad.add_theme_constant_override("margin_bottom", 18)
	header.add_child(h_pad)

	var h_row := HBoxContainer.new()
	h_pad.add_child(h_row)

	var left_col := VBoxContainer.new()
	left_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_rank_lbl = _lbl("RISING STARTER", 14, ACCENT_GOLD)
	_balance_lbl = _lbl("$250.00", 36, TEXT_MAIN)
	left_col.add_child(_rank_lbl)
	left_col.add_child(_balance_lbl)
	h_row.add_child(left_col)

	var right_col := VBoxContainer.new()
	right_col.alignment = BoxContainer.ALIGNMENT_CENTER
	var pill := PanelContainer.new()
	pill.add_theme_stylebox_override("panel", _panel_style(Color(0.133, 0.773, 0.369, 0.16), 14, Color(0.133, 0.773, 0.369, 0.45)))
	_iph_lbl = _lbl("+$0/hr", 17, ACCENT_GREEN)
	pill.add_child(_iph_lbl)
	right_col.add_child(pill)
	h_row.add_child(right_col)

	# Scrollable Main Body
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root.add_child(scroll)

	var body_margin := MarginContainer.new()
	body_margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body_margin.add_theme_constant_override("margin_left", 20)
	body_margin.add_theme_constant_override("margin_right", 20)
	body_margin.add_theme_constant_override("margin_top", 18)
	body_margin.add_theme_constant_override("margin_bottom", 24)
	scroll.add_child(body_margin)

	_content_box = VBoxContainer.new()
	_content_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_content_box.add_theme_constant_override("separation", 14)
	body_margin.add_child(_content_box)

	# Bottom 5-Tab Navigation Bar
	var nav := PanelContainer.new()
	nav.add_theme_stylebox_override("panel", _panel_style(Color(0.055, 0.075, 0.135, 0.98), 0, Color(1, 1, 1, 0.08)))
	root.add_child(nav)

	var nav_margin := MarginContainer.new()
	nav_margin.add_theme_constant_override("margin_left", 10)
	nav_margin.add_theme_constant_override("margin_right", 10)
	nav_margin.add_theme_constant_override("margin_top", 10)
	nav_margin.add_theme_constant_override("margin_bottom", 18)
	nav.add_child(nav_margin)

	var nav_row := HBoxContainer.new()
	nav_row.add_theme_constant_override("separation", 6)
	nav_margin.add_child(nav_row)

	var tabs := [
		["investing", "Invest"],
		["businesses", "Business"],
		["earnings", "Card"],
		["items", "Luxury"],
		["profile", "Profile"],
	]
	for t in tabs:
		var btn := Button.new()
		btn.text = t[1]
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.custom_minimum_size = Vector2(0, 62)
		btn.add_theme_font_size_override("font_size", 18)
		var key: String = t[0]
		btn.pressed.connect(func(): _switch_tab(key))
		nav_row.add_child(btn)
		_tab_buttons[key] = btn

	# Toast Notification
	_toast_lbl = _lbl("", 20, TEXT_MAIN)
	_toast_lbl.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_toast_lbl.offset_top = 128
	_toast_lbl.offset_left = -280
	_toast_lbl.offset_right = 280
	_toast_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast_lbl.modulate.a = 0.0
	add_child(_toast_lbl)

	# Offline Modal
	_offline_panel = PanelContainer.new()
	_offline_panel.visible = false
	_offline_panel.set_anchors_preset(Control.PRESET_CENTER)
	_offline_panel.offset_left = -250
	_offline_panel.offset_right = 250
	_offline_panel.offset_top = -140
	_offline_panel.offset_bottom = 140
	_offline_panel.add_theme_stylebox_override("panel", _panel_style(Color(0.08, 0.12, 0.22, 0.98), 24, ACCENT_GOLD))
	add_child(_offline_panel)

	var off_v := VBoxContainer.new()
	off_v.alignment = BoxContainer.ALIGNMENT_CENTER
	off_v.add_theme_constant_override("separation", 16)
	_offline_panel.add_child(off_v)
	var ot := _lbl("Welcome Back!", 28, ACCENT_GOLD)
	ot.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	off_v.add_child(ot)
	_offline_text = _lbl("", 20, TEXT_MAIN)
	_offline_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_offline_text.autowrap_mode = TextServer.AUTOWRAP_WORD
	off_v.add_child(_offline_text)
	var collect := Button.new()
	collect.text = "Collect Earnings"
	collect.custom_minimum_size = Vector2(220, 56)
	collect.add_theme_font_size_override("font_size", 20)
	collect.add_theme_stylebox_override("normal", _panel_style(ACCENT_GREEN, 16, ACCENT_GREEN))
	collect.pressed.connect(func(): _offline_panel.visible = false)
	off_v.add_child(collect)


func _switch_tab(tab: String) -> void:
	_active_tab = tab
	for key in _tab_buttons.keys():
		var b: Button = _tab_buttons[key]
		if key == tab:
			b.add_theme_stylebox_override("normal", _panel_style(Color(0.231, 0.510, 0.965, 0.28), 16, ACCENT_BLUE))
			b.add_theme_color_override("font_color", TEXT_MAIN)
		else:
			b.add_theme_stylebox_override("normal", _panel_style(Color(0, 0, 0, 0), 16, Color(0, 0, 0, 0)))
			b.add_theme_color_override("font_color", TEXT_MUTED)
	_render_active_tab()


func _render_active_tab() -> void:
	_card_node = null
	_card_balance_lbl = null
	_chart_nodes.clear()
	for c in _content_box.get_children():
		c.queue_free()

	match _active_tab:
		"earnings": _render_earnings()
		"businesses": _render_businesses()
		"investing": _render_investing()
		"items": _render_luxury()
		"profile": _render_profile()


func _render_earnings() -> void:
	# Glossy Interactive Bank Card
	var card_holder := Control.new()
	card_holder.custom_minimum_size = Vector2(0, 290)
	_content_box.add_child(card_holder)

	var card := BankCardGraphic.new()
	card.skin_idx = GameManager.card_skin
	card.set_anchors_preset(Control.PRESET_FULL_RECT)
	card_holder.add_child(card)
	_card_node = card

	var brand := _lbl("RICHLIFE EMPIRE  BLACK", 18, Color(1, 1, 1, 0.85))
	brand.position = Vector2(30, 26)
	card.add_child(brand)

	var bal_title := _lbl("AVAILABLE BALANCE", 14, Color(1, 1, 1, 0.65))
	bal_title.position = Vector2(30, 148)
	card.add_child(bal_title)

	_card_balance_lbl = _lbl(GameManager.format_money(GameManager.cash), 38, TEXT_MAIN)
	_card_balance_lbl.position = Vector2(30, 170)
	card.add_child(_card_balance_lbl)

	var num := _lbl("••••   ••••   ••••   8842", 18, Color(1, 1, 1, 0.72))
	num.position = Vector2(30, 236)
	card.add_child(num)

	var tap_hint := _lbl("TAP CARD  +%s" % GameManager.format_money(GameManager.get_tap_value()), 16, ACCENT_GOLD)
	tap_hint.position = Vector2(0, 238)
	tap_hint.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	tap_hint.offset_left = -220
	tap_hint.offset_right = -24
	tap_hint.offset_top = -48
	tap_hint.offset_bottom = -20
	tap_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	card.add_child(tap_hint)

	# Full-card invisible button for crisp tap response
	var tap_btn := Button.new()
	tap_btn.flat = true
	tap_btn.set_anchors_preset(Control.PRESET_FULL_RECT)
	tap_btn.pressed.connect(func():
		var gain := GameManager.tap_card()
		_animate_card_tap(card)
		_spawn_floating_gain(card.global_position + Vector2(randf_range(120.0, 380.0), randf_range(60.0, 170.0)), "+%s" % GameManager.format_money(gain))
	)
	card.add_child(tap_btn)

	# Tap Upgrade Card
	var up_card := PanelContainer.new()
	up_card.add_theme_stylebox_override("panel", _panel_style(CARD_BG, 20, BORDER_SOFT))
	_content_box.add_child(up_card)

	var up_row := HBoxContainer.new()
	up_row.add_theme_constant_override("separation", 14)
	up_card.add_child(up_row)

	var up_info := VBoxContainer.new()
	up_info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	up_info.add_child(_lbl("Tap Level %d" % GameManager.tap_level, 22, TEXT_MAIN))
	up_info.add_child(_lbl("Current: +%s per tap" % GameManager.format_money(GameManager.get_tap_value()), 16, TEXT_MUTED))
	up_row.add_child(up_info)

	var up_btn := _action_btn("Upgrade %s" % GameManager.format_money(GameManager.get_tap_upgrade_cost()), ACCENT_BLUE)
	up_btn.pressed.connect(func(): GameManager.upgrade_tap())
	up_row.add_child(up_btn)

	# Card Skins selector
	_content_box.add_child(_lbl("CARD FINISH", 15, TEXT_MUTED))
	var skin_row := HBoxContainer.new()
	skin_row.add_theme_constant_override("separation", 8)
	_content_box.add_child(skin_row)
	for i in range(CARD_SKINS.size()):
		var sk: Dictionary = CARD_SKINS[i]
		var sb_btn := Button.new()
		sb_btn.text = sk["name"]
		sb_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sb_btn.custom_minimum_size = Vector2(0, 48)
		sb_btn.add_theme_font_size_override("font_size", 14)
		var border_col: Color = sk["accent"] if GameManager.card_skin == i else BORDER_SOFT
		sb_btn.add_theme_stylebox_override("normal", _panel_style(sk["c1"], 12, border_col))
		var idx := i
		sb_btn.pressed.connect(func():
			GameManager.card_skin = idx
			GameManager.save_game()
			_render_active_tab()
		)
		skin_row.add_child(sb_btn)

	# Quick Wealth Snapshot Grid
	var snap := HBoxContainer.new()
	snap.add_theme_constant_override("separation", 12)
	_content_box.add_child(snap)
	snap.add_child(_stat_tile("NET WORTH", GameManager.format_money(GameManager.get_net_worth()), ACCENT_GOLD))
	snap.add_child(_stat_tile("PORTFOLIO", GameManager.format_money(GameManager.get_portfolio_value()), ACCENT_GREEN))


func _render_businesses() -> void:
	_content_box.add_child(_lbl("YOUR COMPANIES", 16, TEXT_MUTED))
	for b in GameManager.businesses:
		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", _panel_style(CARD_BG, 20, BORDER_SOFT))
		_content_box.add_child(card)

		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 14)
		card.add_child(row)

		# Colored category badge icon
		var badge := PanelContainer.new()
		badge.custom_minimum_size = Vector2(64, 64)
		badge.add_theme_stylebox_override("panel", _panel_style(Color(b["color"].r, b["color"].g, b["color"].b, 0.2), 18, b["color"]))
		var b_lbl := _lbl(b["cat"].substr(0, 2).to_upper(), 22, b["color"])
		b_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		badge.add_child(b_lbl)
		row.add_child(badge)

		var info := VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var lvl: int = int(b["level"])
		var title := "%s  •  Lv.%d" % [b["name"], lvl] if lvl > 0 else "%s" % b["name"]
		info.add_child(_lbl(title, 20, TEXT_MAIN))
		var inc_txt := "+%s/hr" % GameManager.format_money(GameManager.get_business_income_hr(b)) if lvl > 0 else "Est. +%s/hr" % GameManager.format_money(b["income_hr"])
		info.add_child(_lbl(inc_txt, 16, ACCENT_GREEN if lvl > 0 else TEXT_MUTED))
		row.add_child(info)

		var cost := GameManager.get_business_upgrade_cost(b)
		var btn_txt := ("Open\n%s" if lvl == 0 else "Up\n%s") % GameManager.format_money(cost)
		var btn := _action_btn(btn_txt, ACCENT_GREEN if lvl == 0 else ACCENT_BLUE)
		var bid: String = b["id"]
		btn.pressed.connect(func(): GameManager.upgrade_business(bid))
		row.add_child(btn)


func _render_investing() -> void:
	# Sub-tabs: Stocks | Crypto | Real Estate
	var sub_row := HBoxContainer.new()
	sub_row.add_theme_constant_override("separation", 10)
	_content_box.add_child(sub_row)
	for s in [["stocks", "Stocks"], ["crypto", "Crypto"], ["realestate", "Real Estate"]]:
		var btn := Button.new()
		btn.text = s[1]
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.custom_minimum_size = Vector2(0, 50)
		btn.add_theme_font_size_override("font_size", 17)
		var k: String = s[0]
		if _invest_sub == k:
			btn.add_theme_stylebox_override("normal", _panel_style(ACCENT_BLUE, 14, ACCENT_BLUE))
		else:
			btn.add_theme_stylebox_override("normal", _panel_style(CARD_BG, 14, BORDER_SOFT))
		btn.pressed.connect(func():
			_invest_sub = k
			_render_active_tab()
		)
		sub_row.add_child(btn)

	if _invest_sub == "realestate":
		for p in GameManager.properties:
			var card := PanelContainer.new()
			card.add_theme_stylebox_override("panel", _panel_style(CARD_BG, 20, BORDER_SOFT))
			_content_box.add_child(card)
			var row := HBoxContainer.new()
			row.add_theme_constant_override("separation", 12)
			card.add_child(row)
			var info := VBoxContainer.new()
			info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			info.add_child(_lbl("%s (%d)" % [p["name"], p["owned"]], 20, TEXT_MAIN))
			info.add_child(_lbl("%s  •  +%s/hr rent" % [p["city"], GameManager.format_money(p["rent_hr"])], 15, ACCENT_GREEN))
			row.add_child(info)
			var btn := _action_btn("Buy\n%s" % GameManager.format_money(p["price"]), ACCENT_GOLD)
			var pid: String = p["id"]
			btn.pressed.connect(func(): GameManager.buy_property(pid))
			row.add_child(btn)
		return

	var is_crypto := (_invest_sub == "crypto")
	var list := GameManager.cryptos if is_crypto else GameManager.stocks
	for a in list:
		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", _panel_style(CARD_BG, 20, BORDER_SOFT))
		_content_box.add_child(card)

		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 10)
		card.add_child(v)

		var top := HBoxContainer.new()
		v.add_child(top)
		var left := VBoxContainer.new()
		left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		left.add_child(_lbl("%s  (%s)" % [a["name"], a["id"]], 20, TEXT_MAIN))
		var owned_str := "Owned: %d" % int(a["owned"])
		if not is_crypto:
			owned_str += "  •  Div +%s/hr ea" % GameManager.format_money(a["div_hr"])
		left.add_child(_lbl(owned_str, 14, TEXT_MUTED))
		top.add_child(left)

		var hist: Array = a["history"]
		var first_p := float(hist[0]) if hist.size() > 0 else float(a["price"])
		var cur_p := float(a["price"])
		var pct := ((cur_p - first_p) / maxf(first_p, 0.01)) * 100.0
		var up := pct >= 0.0
		var p_col := ACCENT_GREEN if up else ACCENT_RED

		var right := VBoxContainer.new()
		right.add_child(_lbl(GameManager.format_money(cur_p), 22, TEXT_MAIN))
		right.add_child(_lbl("%s%.1f%%" % [("+" if up else ""), pct], 15, p_col))
		top.add_child(right)

		var chart := SparklineChart.new()
		chart.custom_minimum_size = Vector2(0, 62)
		chart.values = hist.duplicate()
		chart.line_color = p_col
		chart.set_meta("asset_id", a["id"])
		chart.set_meta("is_crypto", is_crypto)
		v.add_child(chart)
		_chart_nodes.append(chart)

		var btn_row := HBoxContainer.new()
		btn_row.add_theme_constant_override("separation", 10)
		v.add_child(btn_row)
		var aid: String = a["id"]
		var buy_b := _action_btn("Buy 1", ACCENT_GREEN)
		buy_b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		buy_b.pressed.connect(func(): GameManager.buy_asset(is_crypto, aid, 1))
		var sell_b := _action_btn("Sell 1", ACCENT_RED)
		sell_b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sell_b.disabled = int(a["owned"]) <= 0
		sell_b.pressed.connect(func(): GameManager.sell_asset(is_crypto, aid, 1))
		btn_row.add_child(buy_b)
		btn_row.add_child(sell_b)


func _render_luxury() -> void:
	_content_box.add_child(_lbl("LUXURY SHOWROOM", 16, TEXT_MUTED))
	for item in GameManager.luxury_items:
		var owned := bool(item["owned"])
		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", _panel_style(CARD_BG, 20, ACCENT_GOLD if owned else BORDER_SOFT))
		_content_box.add_child(card)

		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 14)
		card.add_child(row)

		var icon := PanelContainer.new()
		icon.custom_minimum_size = Vector2(64, 64)
		icon.add_theme_stylebox_override("panel", _panel_style(Color(item["color"].r, item["color"].g, item["color"].b, 0.22), 18, item["color"]))
		var il := _lbl(item["cat"].substr(0, 3).to_upper(), 16, item["color"])
		il.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		il.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		icon.add_child(il)
		row.add_child(icon)

		var info := VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info.add_child(_lbl(item["name"], 20, TEXT_MAIN))
		info.add_child(_lbl("%s  •  Net Worth +" % item["cat"] + GameManager.format_money(item["price"]), 15, ACCENT_GOLD if owned else TEXT_MUTED))
		row.add_child(info)

		var btn := _action_btn("OWNED" if owned else "Buy\n%s" % GameManager.format_money(item["price"]), ACCENT_GOLD if not owned else CARD_ALT)
		btn.disabled = owned
		var iid: String = item["id"]
		btn.pressed.connect(func(): GameManager.buy_luxury(iid))
		row.add_child(btn)


func _render_profile() -> void:
	var header_card := PanelContainer.new()
	header_card.add_theme_stylebox_override("panel", _panel_style(CARD_ALT, 24, ACCENT_GOLD))
	_content_box.add_child(header_card)
	var hv := VBoxContainer.new()
	hv.add_theme_constant_override("separation", 6)
	header_card.add_child(hv)
	hv.add_child(_lbl("WEALTH RANK", 14, ACCENT_GOLD))
	hv.add_child(_lbl(GameManager.get_rank_title(), 32, TEXT_MAIN))
	hv.add_child(_lbl("Total Net Worth: %s" % GameManager.format_money(GameManager.get_net_worth()), 18, ACCENT_GREEN))

	var rows := [
		["Cash Balance", GameManager.format_money(GameManager.cash)],
		["Business Value", GameManager.format_money(GameManager.get_business_value())],
		["Stocks & Crypto", GameManager.format_money(GameManager.get_portfolio_value())],
		["Real Estate", GameManager.format_money(GameManager.get_real_estate_value())],
		["Luxury Collection", GameManager.format_money(GameManager.get_luxury_value())],
		["Passive Income / hr", GameManager.format_money(GameManager.get_income_per_hour())],
		["Total Card Taps", str(GameManager.total_taps)],
	]
	for r in rows:
		var c := PanelContainer.new()
		c.add_theme_stylebox_override("panel", _panel_style(CARD_BG, 16, BORDER_SOFT))
		_content_box.add_child(c)
		var h := HBoxContainer.new()
		c.add_child(h)
		var l := _lbl(r[0], 18, TEXT_MUTED)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(l)
		h.add_child(_lbl(r[1], 19, TEXT_MAIN))

	var reset_btn := _action_btn("Reset Empire Save", ACCENT_RED)
	reset_btn.custom_minimum_size = Vector2(0, 56)
	reset_btn.pressed.connect(func(): GameManager.reset_save())
	_content_box.add_child(reset_btn)


func _animate_card_tap(card: Control) -> void:
	if card is BankCardGraphic:
		card.tap_flash = 1.0
		var tw := create_tween()
		tw.tween_method(func(v: float):
			if is_instance_valid(card):
				card.tap_flash = v
				card.queue_redraw()
		, 1.0, 0.0, 0.28)
		card.scale = Vector2(0.97, 0.97)
		var stw := create_tween()
		stw.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		stw.tween_property(card, "scale", Vector2.ONE, 0.22)


func _spawn_floating_gain(pos: Vector2, txt: String) -> void:
	var lbl := _lbl(txt, 26, ACCENT_GOLD)
	lbl.position = pos
	lbl.z_index = 20
	add_child(lbl)
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(lbl, "position:y", pos.y - 75.0, 0.7)
	tw.tween_property(lbl, "modulate:a", 0.0, 0.7)
	tw.chain().tween_callback(lbl.queue_free)


func _on_cash_changed(new_cash: float, iph: float) -> void:
	if _balance_lbl:
		_balance_lbl.text = GameManager.format_money(new_cash)
	if _iph_lbl:
		_iph_lbl.text = "+%s/hr" % GameManager.format_money(iph)
	if _rank_lbl:
		_rank_lbl.text = GameManager.get_rank_title().to_upper()
	if _card_balance_lbl and is_instance_valid(_card_balance_lbl):
		_card_balance_lbl.text = GameManager.format_money(new_cash)


func _on_state_updated() -> void:
	_render_active_tab()


func _on_market_ticked() -> void:
	if _active_tab == "investing" and _invest_sub != "realestate":
		_render_active_tab()


func _on_offline_earnings(seconds_away: int, amount: float) -> void:
	var mins := maxi(1, floori(float(seconds_away) / 60.0))
	_offline_text.text = "Your empire worked for %d min\nand earned %s!" % [mins, GameManager.format_money(amount)]
	_offline_panel.visible = true


func _show_toast(msg: String) -> void:
	_toast_lbl.text = msg
	if _toast_tween and _toast_tween.is_valid():
		_toast_tween.kill()
	_toast_lbl.modulate.a = 1.0
	_toast_tween = create_tween()
	_toast_tween.tween_interval(1.6)
	_toast_tween.tween_property(_toast_lbl, "modulate:a", 0.0, 0.45)


func _stat_tile(title: String, value: String, color: Color) -> PanelContainer:
	var p := PanelContainer.new()
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p.add_theme_stylebox_override("panel", _panel_style(CARD_BG, 18, BORDER_SOFT))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	p.add_child(v)
	v.add_child(_lbl(title, 13, TEXT_MUTED))
	v.add_child(_lbl(value, 22, color))
	return p


func _action_btn(txt: String, bg_col: Color) -> Button:
	var b := Button.new()
	b.text = txt
	b.custom_minimum_size = Vector2(138, 60)
	b.add_theme_font_size_override("font_size", 16)
	b.add_theme_stylebox_override("normal", _panel_style(bg_col, 14, Color(1, 1, 1, 0.14)))
	b.add_theme_color_override("font_color", TEXT_MAIN)
	return b


func _lbl(txt: String, size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = txt
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	return l


func _panel_style(bg: Color, radius: int, border: Color) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.set_corner_radius_all(radius)
	s.content_margin_left = 14
	s.content_margin_right = 14
	s.content_margin_top = 12
	s.content_margin_bottom = 12
	s.border_width_left = 1
	s.border_width_top = 1
	s.border_width_right = 1
	s.border_width_bottom = 1
	s.border_color = border
	return s
