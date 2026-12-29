extends CanvasLayer

# RichLife Empire - HD Animated Portrait + Loading Screen + Multi-Voice Hinglish (Godot 4.3)
# Strict typing & zero inner-class outer-const refs for 100% Android stability.

const BG_DARK: Color = Color(0.043, 0.059, 0.110)
const CARD_BG: Color = Color(0.082, 0.114, 0.192)
const CARD_ALT: Color = Color(0.110, 0.149, 0.243)
const BORDER_SOFT: Color = Color(1.0, 1.0, 1.0, 0.10)
const ACCENT_GREEN: Color = Color(0.133, 0.773, 0.369)
const ACCENT_GOLD: Color = Color(0.961, 0.725, 0.259)
const ACCENT_BLUE: Color = Color(0.231, 0.510, 0.965)
const ACCENT_RED: Color = Color(0.937, 0.267, 0.267)
const TEXT_MAIN: Color = Color(0.965, 0.976, 1.0)
const TEXT_MUTED: Color = Color(0.580, 0.639, 0.722)

const CARD_SKINS: Array = [
	{"name": "Obsidian", "c1": Color(0.11, 0.13, 0.19), "c2": Color(0.05, 0.06, 0.10), "accent": Color(0.96, 0.73, 0.26)},
	{"name": "Emerald", "c1": Color(0.07, 0.36, 0.24), "c2": Color(0.04, 0.16, 0.12), "accent": Color(0.45, 0.96, 0.68)},
	{"name": "Sapphire", "c1": Color(0.10, 0.24, 0.56), "c2": Color(0.05, 0.10, 0.26), "accent": Color(0.52, 0.78, 1.0)},
	{"name": "24K Gold", "c1": Color(0.76, 0.56, 0.14), "c2": Color(0.42, 0.28, 0.05), "accent": Color(1.0, 0.94, 0.68)},
	{"name": "Diamond", "c1": Color(0.28, 0.18, 0.48), "c2": Color(0.09, 0.08, 0.18), "accent": Color(0.84, 0.70, 1.0)},
]

var _portrait_cache: Dictionary = {}
var _active_tab: String = "earnings"
var _invest_sub: String = "stocks"

var _balance_lbl: Label
var _iph_lbl: Label
var _rank_lbl: Label
var _toast_lbl: Label
var _scroll: ScrollContainer
var _content_box: VBoxContainer
var _tab_buttons: Dictionary = {}
var _offline_panel: PanelContainer
var _offline_text: Label
var _toast_tween: Tween
var _card_node: Control
var _card_balance_lbl: Label
var _market_widgets: Array = []

var _dialogue_lbl: Label
var _dialogue_full: String = ""
var _dialogue_progress: float = 0.0
var _talking: bool = false
var _hero_avatar: Control

# Loading screen state
var _loading_layer: Control
var _loading_bar: ColorRect
var _loading_bar_bg: ColorRect
var _loading_status: Label
var _loading_pct: Label
var _loading_progress: float = 0.0
var _loading_active: bool = true


class PortraitFrame extends Control:
	var portrait_tex: Texture2D = null
	var rim_color: Color = Color(0.961, 0.725, 0.259)
	var bg_color: Color = Color(0.09, 0.13, 0.24)
	var label_initial: String = "R"
	var is_talking: bool = false
	var _t: float = 0.0
	var _bounce: float = 0.0

	func trigger_bounce() -> void:
		_bounce = 1.0

	func _process(delta: float) -> void:
		_t += delta
		if _bounce > 0.0:
			_bounce = maxf(0.0, _bounce - delta * 4.5)
		queue_redraw()

	func _draw() -> void:
		var w: float = size.x
		var h: float = size.y
		if w < 10.0 or h < 10.0:
			return

		var pulse: float = 0.0
		if is_talking:
			pulse = absf(sin(_t * 14.0)) * 0.55

		var jump: float = sin(_bounce * PI) * 5.0
		var r_rect: Rect2 = Rect2(Vector2(0.0, -jump * 0.35), Vector2(w, h))

		var sb: StyleBoxFlat = StyleBoxFlat.new()
		sb.bg_color = bg_color
		sb.set_corner_radius_all(18)
		sb.border_width_left = 2 + int(pulse * 2.0)
		sb.border_width_top = 2 + int(pulse * 2.0)
		sb.border_width_right = 2 + int(pulse * 2.0)
		sb.border_width_bottom = 2 + int(pulse * 2.0)
		sb.border_color = rim_color.lightened(pulse * 0.35)
		draw_style_box(sb, r_rect)

		if portrait_tex != null:
			var pad: float = 4.0
			var breathe: float = sin(_t * 2.6) * 2.0
			var draw_w: float = maxf(8.0, w - pad * 2.0)
			var draw_h: float = maxf(8.0, h - pad * 2.0)
			var img_rect: Rect2 = Rect2(
				Vector2(pad, pad + breathe * 0.5 - jump * 0.35),
				Vector2(draw_w, draw_h)
			)
			draw_texture_rect(portrait_tex, img_rect, false)
		else:
			var cx: float = w * 0.5
			var cy: float = h * 0.52 + sin(_t * 2.6) * 2.0 - jump
			draw_circle(Vector2(cx, cy), minf(w, h) * 0.28, rim_color)


class VectorIcon2D extends Control:
	var kind: String = "retail"
	var accent: Color = Color(0.22, 0.74, 0.97)
	var dark_col: Color = Color(0.043, 0.059, 0.110)
	var _t: float = 0.0

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	func _draw() -> void:
		var c: Vector2 = size * 0.5
		var bob: float = sin(_t * 2.8) * 2.0
		var sb: StyleBoxFlat = StyleBoxFlat.new()
		sb.bg_color = Color(accent.r, accent.g, accent.b, 0.20)
		sb.set_corner_radius_all(18)
		sb.border_width_left = 2
		sb.border_width_top = 2
		sb.border_width_right = 2
		sb.border_width_bottom = 2
		sb.border_color = accent
		draw_style_box(sb, Rect2(Vector2.ZERO, size))

		match kind:
			"retail":
				draw_rect(Rect2(c + Vector2(-18, -2 + bob), Vector2(36, 20)), accent)
				draw_rect(Rect2(c + Vector2(-20, -14 + bob), Vector2(40, 12)), Color.WHITE)
				draw_rect(Rect2(c + Vector2(-6, 4 + bob), Vector2(12, 14)), dark_col)
			"cafe":
				draw_rect(Rect2(c + Vector2(-12, -4 + bob), Vector2(24, 20)), accent)
				draw_arc(c + Vector2(12, 6 + bob), 6.0, -1.2, 1.2, 12, accent, 3.0)
				var s_off: float = sin(_t * 4.0) * 3.0
				draw_line(c + Vector2(-4 + s_off, -10), c + Vector2(-4 - s_off, -20), Color(1, 1, 1, 0.7), 2.5)
				draw_line(c + Vector2(5 - s_off, -10), c + Vector2(5 + s_off, -20), Color(1, 1, 1, 0.7), 2.5)
			"taxi", "sedan", "sport":
				var x_bob: float = sin(_t * 3.5) * 2.0
				draw_rect(Rect2(c + Vector2(-20 + x_bob, -2), Vector2(40, 14)), accent)
				draw_rect(Rect2(c + Vector2(-12 + x_bob, -12), Vector2(24, 12)), accent.lightened(0.25))
				draw_circle(c + Vector2(-11 + x_bob, 14), 6.0, Color(0.1, 0.1, 0.12))
				draw_circle(c + Vector2(11 + x_bob, 14), 6.0, Color(0.1, 0.1, 0.12))
			"construction", "realestate", "penthouse":
				draw_rect(Rect2(c + Vector2(-15, -18 + bob * 0.5), Vector2(30, 36)), accent)
				for r in range(3):
					for cl in range(2):
						draw_rect(Rect2(c + Vector2(-9 + cl * 11, -12 + r * 10 + bob * 0.5), Vector2(7, 6)), Color(1, 1, 1, 0.85))
			"it":
				draw_rect(Rect2(c + Vector2(-18, -12 + bob), Vector2(36, 22)), accent)
				draw_rect(Rect2(c + Vector2(-14, -8 + bob), Vector2(28, 14)), dark_col)
				draw_rect(Rect2(c + Vector2(-22, 12 + bob), Vector2(44, 5)), Color.WHITE)
			"bank":
				var roof: PackedVector2Array = PackedVector2Array([c + Vector2(-20, -6), c + Vector2(0, -20 + bob), c + Vector2(20, -6)])
				draw_colored_polygon(roof, accent)
				for px in [-14.0, -4.0, 6.0, 14.0]:
					draw_rect(Rect2(c + Vector2(px - 2.0, -4), Vector2(4, 18)), Color.WHITE)
				draw_rect(Rect2(c + Vector2(-20, 14), Vector2(40, 5)), accent)
			"airline", "jet":
				var j_bob: float = sin(_t * 4.2) * 3.5
				var plane: PackedVector2Array = PackedVector2Array([c + Vector2(-20, 2 + j_bob), c + Vector2(20, -4 + j_bob), c + Vector2(-4, 14 + j_bob), c + Vector2(-6, 4 + j_bob), c + Vector2(-18, -12 + j_bob)])
				draw_colored_polygon(plane, accent)
			"yacht":
				var hull: PackedVector2Array = PackedVector2Array([c + Vector2(-22, 4 + bob), c + Vector2(22, 4 + bob), c + Vector2(14, 16 + bob), c + Vector2(-18, 16 + bob)])
				draw_colored_polygon(hull, accent)
				draw_rect(Rect2(c + Vector2(-8, -8 + bob), Vector2(20, 12)), Color.WHITE)
			"island":
				draw_arc(c + Vector2(0, 18), 20.0, PI, TAU, 16, accent, 10.0)
				draw_line(c + Vector2(0, 10), c + Vector2(4, -14 + bob), Color(0.55, 0.35, 0.18), 4.0)
				draw_circle(c + Vector2(4, -14 + bob), 9.0, Color(0.18, 0.78, 0.42))
			_:
				draw_circle(c + Vector2(0, bob), 14.0, accent)


class SparklineChart extends Control:
	var values: Array = []
	var line_color: Color = Color(0.13, 0.77, 0.37)

	func _draw() -> void:
		if values.size() < 2 or size.x < 10.0 or size.y < 10.0:
			return
		var min_v: float = float(values[0])
		var max_v: float = float(values[0])
		for v in values:
			var fv: float = float(v)
			if fv < min_v:
				min_v = fv
			if fv > max_v:
				max_v = fv
		var span: float = maxf(max_v - min_v, 0.001)
		var w: float = size.x
		var h: float = size.y
		var pts: PackedVector2Array = PackedVector2Array()
		for i in range(values.size()):
			var x: float = (float(i) / float(values.size() - 1)) * w
			var norm: float = (float(values[i]) - min_v) / span
			var y: float = h - 6.0 - norm * (h - 12.0)
			pts.append(Vector2(x, y))
		draw_line(Vector2(0, h * 0.5), Vector2(w, h * 0.5), Color(1, 1, 1, 0.07), 1.0)
		draw_polyline(pts, Color(line_color.r, line_color.g, line_color.b, 0.25), 5.0, true)
		draw_polyline(pts, line_color, 2.5, true)
		draw_circle(pts[pts.size() - 1], 4.5, line_color)


class BankCardGraphic extends Control:
	var c1: Color = Color(0.11, 0.13, 0.19)
	var accent: Color = Color(0.96, 0.73, 0.26)
	var tap_flash: float = 0.0

	func _draw() -> void:
		var r: Rect2 = Rect2(Vector2.ZERO, size)
		var sb: StyleBoxFlat = StyleBoxFlat.new()
		sb.bg_color = c1
		sb.set_corner_radius_all(26)
		sb.border_width_left = 2
		sb.border_width_top = 2
		sb.border_width_right = 2
		sb.border_width_bottom = 2
		sb.border_color = Color(accent.r, accent.g, accent.b, 0.65)
		sb.shadow_color = Color(0, 0, 0, 0.45)
		sb.shadow_size = 16
		sb.shadow_offset = Vector2(0, 8)
		draw_style_box(sb, r)

		var poly: PackedVector2Array = PackedVector2Array([Vector2(size.x * 0.42, 0), Vector2(size.x, 0), Vector2(size.x, size.y * 0.68), Vector2(size.x * 0.14, size.y)])
		draw_colored_polygon(poly, Color(1, 1, 1, 0.05 + tap_flash * 0.12))
		draw_arc(Vector2(size.x - 62, 48), 18.0, 0, TAU, 32, Color(accent.r, accent.g, accent.b, 0.85), 3.0)
		draw_arc(Vector2(size.x - 40, 48), 18.0, 0, TAU, 32, Color(1, 1, 1, 0.38), 2.5)
		var chip: Rect2 = Rect2(Vector2(28, 82), Vector2(52, 38))
		var chip_sb: StyleBoxFlat = StyleBoxFlat.new()
		chip_sb.bg_color = accent
		chip_sb.set_corner_radius_all(8)
		draw_style_box(chip_sb, chip)
		draw_line(Vector2(28, 101), Vector2(80, 101), Color(0, 0, 0, 0.28), 1.5)
		draw_line(Vector2(54, 82), Vector2(54, 120), Color(0, 0, 0, 0.28), 1.5)
		for k in range(3):
			draw_arc(Vector2(94, 101), 7.0 + float(k) * 6.5, -0.7, 0.7, 16, Color(1, 1, 1, 0.58), 2.0)
		if tap_flash > 0.01:
			var glow: StyleBoxFlat = StyleBoxFlat.new()
			glow.bg_color = Color(1, 1, 1, tap_flash * 0.15)
			glow.set_corner_radius_all(26)
			draw_style_box(glow, r)


func _load_portrait(cid: String) -> Texture2D:
	if _portrait_cache.has(cid):
		return _portrait_cache[cid]
	var path: String = "res://assets/characters/%s.png" % cid
	var tex: Texture2D = null
	if ResourceLoader.exists(path):
		var res = load(path)
		if res is Texture2D:
			tex = res
	_portrait_cache[cid] = tex
	return tex


func _ready() -> void:
	layer = 10
	for cid in GameManager.character_order:
		_load_portrait(String(cid))
	_build_shell()
	_build_loading_screen()
	GameManager.cash_changed.connect(_on_cash_changed)
	GameManager.state_updated.connect(_on_state_updated)
	GameManager.market_ticked.connect(_on_market_ticked)
	GameManager.toast_requested.connect(_show_toast)
	GameManager.offline_earnings_ready.connect(_on_offline_earnings)
	GameManager.story_unlocked.connect(_on_story_unlocked)
	_on_cash_changed(GameManager.cash, GameManager.get_income_per_hour())
	call_deferred("_switch_tab", "earnings")


func _process(delta: float) -> void:
	if _loading_active and _loading_layer != null and is_instance_valid(_loading_layer):
		_loading_progress = minf(1.0, _loading_progress + delta * 0.52)
		if _loading_bar_bg != null and _loading_bar != null:
			_loading_bar.size.x = _loading_bar_bg.size.x * _loading_progress
		if _loading_pct != null:
			_loading_pct.text = "%d%%" % int(roundf(_loading_progress * 100.0))
		if _loading_status != null:
			if _loading_progress < 0.35:
				_loading_status.text = "Loading HD Cast Portraits..."
			elif _loading_progress < 0.68:
				_loading_status.text = "Syncing Live Markets..."
			elif _loading_progress < 0.96:
				_loading_status.text = "Tuning Hinglish Voices..."
			else:
				_loading_status.text = "Welcome, Mr. Reky!"
		if _loading_progress >= 1.0:
			_finish_loading()

	if _talking and _dialogue_lbl != null and is_instance_valid(_dialogue_lbl):
		_dialogue_progress += delta * 42.0
		var chars: int = int(_dialogue_progress)
		if chars >= _dialogue_full.length():
			_dialogue_lbl.text = _dialogue_full
			_talking = false
			if _hero_avatar != null and _hero_avatar is PortraitFrame:
				(_hero_avatar as PortraitFrame).is_talking = false
		else:
			_dialogue_lbl.text = _dialogue_full.substr(0, chars)


func _build_loading_screen() -> void:
	_loading_layer = Control.new()
	_loading_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	_loading_layer.z_index = 100
	add_child(_loading_layer)

	var bg: ColorRect = ColorRect.new()
	bg.color = Color(0.032, 0.044, 0.088, 1.0)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	_loading_layer.add_child(bg)

	var center: VBoxContainer = VBoxContainer.new()
	center.set_anchors_preset(Control.PRESET_CENTER)
	center.offset_left = -300
	center.offset_right = 300
	center.offset_top = -320
	center.offset_bottom = 320
	center.alignment = BoxContainer.ALIGNMENT_CENTER
	center.add_theme_constant_override("separation", 20)
	_loading_layer.add_child(center)

	var badge: Label = _lbl("ULTRA LUXURY TYCOON", 15, ACCENT_GOLD)
	badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	center.add_child(badge)

	var title: Label = _lbl("RICHLIFE\nEMPIRE", 54, TEXT_MAIN)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	center.add_child(title)

	var sub: Label = _lbl("Broke se Ultra Trillionaire • Reky Edition", 18, TEXT_MUTED)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	center.add_child(sub)

	# Cast preview strip on loading screen
	var cast_row: HBoxContainer = HBoxContainer.new()
	cast_row.alignment = BoxContainer.ALIGNMENT_CENTER
	cast_row.add_theme_constant_override("separation", 8)
	center.add_child(cast_row)

	for cid in GameManager.character_order:
		var ch_id: String = String(cid)
		var ch_info: Dictionary = GameManager.characters.get(ch_id, {})
		var av: PortraitFrame = PortraitFrame.new()
		av.portrait_tex = _load_portrait(ch_id)
		av.rim_color = ch_info.get("color", ACCENT_GOLD)
		av.custom_minimum_size = Vector2(72, 72)
		cast_row.add_child(av)

	var bar_wrap: VBoxContainer = VBoxContainer.new()
	bar_wrap.add_theme_constant_override("separation", 8)
	center.add_child(bar_wrap)

	_loading_bar_bg = ColorRect.new()
	_loading_bar_bg.color = Color(0.14, 0.18, 0.28, 1.0)
	_loading_bar_bg.custom_minimum_size = Vector2(460, 14)
	_loading_bar_bg.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	bar_wrap.add_child(_loading_bar_bg)

	_loading_bar = ColorRect.new()
	_loading_bar.color = ACCENT_GOLD
	_loading_bar.position = Vector2.ZERO
	_loading_bar.size = Vector2(4.0, 14.0)
	_loading_bar_bg.add_child(_loading_bar)

	var stat_row: HBoxContainer = HBoxContainer.new()
	stat_row.custom_minimum_size = Vector2(460, 28)
	stat_row.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	bar_wrap.add_child(stat_row)

	_loading_status = _lbl("Loading HD Cast Portraits...", 16, TEXT_MUTED)
	_loading_status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stat_row.add_child(_loading_status)

	_loading_pct = _lbl("0%", 16, ACCENT_GOLD)
	stat_row.add_child(_loading_pct)

	var skip_btn: Button = Button.new()
	skip_btn.text = "PLAY NOW"
	skip_btn.custom_minimum_size = Vector2(220, 54)
	skip_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	skip_btn.add_theme_font_size_override("font_size", 18)
	skip_btn.add_theme_stylebox_override("normal", _panel_style(ACCENT_GREEN, 16, Color(1, 1, 1, 0.2)))
	skip_btn.add_theme_color_override("font_color", TEXT_MAIN)
	skip_btn.pressed.connect(func(): _finish_loading())
	center.add_child(skip_btn)


func _finish_loading() -> void:
	if not _loading_active:
		return
	_loading_active = false
	if _loading_layer != null and is_instance_valid(_loading_layer):
		var tw: Tween = create_tween()
		tw.tween_property(_loading_layer, "modulate:a", 0.0, 0.35)
		tw.tween_callback(_loading_layer.queue_free)
		_loading_layer = null


func _start_dialogue(speaker_id: String, txt: String, speak: bool = true) -> void:
	_dialogue_full = txt
	_dialogue_progress = 0.0
	_talking = true
	if _hero_avatar != null and _hero_avatar is PortraitFrame:
		var pf: PortraitFrame = _hero_avatar as PortraitFrame
		pf.is_talking = true
		pf.trigger_bounce()
	if speak:
		GameManager.speak_line(speaker_id, txt)


func _build_shell() -> void:
	var bg: ColorRect = ColorRect.new()
	bg.color = BG_DARK
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var root: VBoxContainer = VBoxContainer.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_theme_constant_override("separation", 0)
	add_child(root)

	var header: PanelContainer = PanelContainer.new()
	header.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_theme_stylebox_override("panel", _panel_style(Color(0.055, 0.075, 0.135, 0.98), 0, Color(1, 1, 1, 0.06)))
	root.add_child(header)

	var h_pad: MarginContainer = MarginContainer.new()
	h_pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h_pad.add_theme_constant_override("margin_left", 22)
	h_pad.add_theme_constant_override("margin_right", 22)
	h_pad.add_theme_constant_override("margin_top", 26)
	h_pad.add_theme_constant_override("margin_bottom", 14)
	header.add_child(h_pad)

	var h_row: HBoxContainer = HBoxContainer.new()
	h_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h_pad.add_child(h_row)

	var left_col: VBoxContainer = VBoxContainer.new()
	left_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_rank_lbl = _lbl("BROKE STARTER", 14, ACCENT_GOLD)
	_balance_lbl = _lbl("$250.00", 36, TEXT_MAIN)
	left_col.add_child(_rank_lbl)
	left_col.add_child(_balance_lbl)
	h_row.add_child(left_col)

	var pill: PanelContainer = PanelContainer.new()
	pill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	pill.add_theme_stylebox_override("panel", _panel_style(Color(0.133, 0.773, 0.369, 0.18), 14, Color(0.133, 0.773, 0.369, 0.50)))
	_iph_lbl = _lbl("+$0/hr", 17, ACCENT_GREEN)
	pill.add_child(_iph_lbl)
	h_row.add_child(pill)

	_scroll = ScrollContainer.new()
	_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	root.add_child(_scroll)

	var body_margin: MarginContainer = MarginContainer.new()
	body_margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body_margin.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body_margin.add_theme_constant_override("margin_left", 18)
	body_margin.add_theme_constant_override("margin_right", 18)
	body_margin.add_theme_constant_override("margin_top", 16)
	body_margin.add_theme_constant_override("margin_bottom", 24)
	_scroll.add_child(body_margin)

	_content_box = VBoxContainer.new()
	_content_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_content_box.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	_content_box.add_theme_constant_override("separation", 14)
	body_margin.add_child(_content_box)

	var nav: PanelContainer = PanelContainer.new()
	nav.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nav.add_theme_stylebox_override("panel", _panel_style(Color(0.055, 0.075, 0.135, 0.98), 0, Color(1, 1, 1, 0.08)))
	root.add_child(nav)

	var nav_margin: MarginContainer = MarginContainer.new()
	nav_margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nav_margin.add_theme_constant_override("margin_left", 10)
	nav_margin.add_theme_constant_override("margin_right", 10)
	nav_margin.add_theme_constant_override("margin_top", 10)
	nav_margin.add_theme_constant_override("margin_bottom", 22)
	nav.add_child(nav_margin)

	var nav_row: HBoxContainer = HBoxContainer.new()
	nav_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nav_row.add_theme_constant_override("separation", 6)
	nav_margin.add_child(nav_row)

	var tabs: Array = [
		["investing", "Invest"],
		["businesses", "Business"],
		["earnings", "Card"],
		["items", "Luxury"],
		["profile", "Story"],
	]
	for t in tabs:
		var btn: Button = Button.new()
		btn.text = String(t[1])
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.custom_minimum_size = Vector2(0, 68)
		btn.add_theme_font_size_override("font_size", 19)
		var key: String = String(t[0])
		btn.pressed.connect(func(): _switch_tab(key))
		nav_row.add_child(btn)
		_tab_buttons[key] = btn

	_toast_lbl = _lbl("", 21, TEXT_MAIN)
	_toast_lbl.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_toast_lbl.offset_top = 132
	_toast_lbl.offset_left = -300
	_toast_lbl.offset_right = 300
	_toast_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast_lbl.modulate.a = 0.0
	add_child(_toast_lbl)

	_offline_panel = PanelContainer.new()
	_offline_panel.visible = false
	_offline_panel.set_anchors_preset(Control.PRESET_CENTER)
	_offline_panel.offset_left = -260
	_offline_panel.offset_right = 260
	_offline_panel.offset_top = -150
	_offline_panel.offset_bottom = 150
	_offline_panel.add_theme_stylebox_override("panel", _panel_style(Color(0.08, 0.12, 0.22, 0.98), 24, ACCENT_GOLD))
	add_child(_offline_panel)

	var off_v: VBoxContainer = VBoxContainer.new()
	off_v.alignment = BoxContainer.ALIGNMENT_CENTER
	off_v.add_theme_constant_override("separation", 16)
	_offline_panel.add_child(off_v)
	var ot: Label = _lbl("Wapas Aagaya Reky!", 28, ACCENT_GOLD)
	ot.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	off_v.add_child(ot)
	_offline_text = _lbl("", 21, TEXT_MAIN)
	_offline_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_offline_text.autowrap_mode = TextServer.AUTOWRAP_WORD
	off_v.add_child(_offline_text)
	var collect: Button = _action_btn("Paise Lo!", ACCENT_GREEN)
	collect.custom_minimum_size = Vector2(240, 60)
	collect.pressed.connect(func(): _offline_panel.visible = false)
	off_v.add_child(collect)


func _switch_tab(tab: String) -> void:
	_active_tab = tab
	for key in _tab_buttons.keys():
		var b: Button = _tab_buttons[key]
		if String(key) == tab:
			b.add_theme_stylebox_override("normal", _panel_style(Color(0.231, 0.510, 0.965, 0.30), 16, ACCENT_BLUE))
			b.add_theme_color_override("font_color", TEXT_MAIN)
		else:
			b.add_theme_stylebox_override("normal", _panel_style(Color(0, 0, 0, 0), 16, Color(0, 0, 0, 0)))
			b.add_theme_color_override("font_color", TEXT_MUTED)
	if _scroll != null:
		_scroll.scroll_vertical = 0
		_scroll.scroll_horizontal = 0
	_render_active_tab()


func _render_active_tab() -> void:
	_card_node = null
	_card_balance_lbl = null
	_dialogue_lbl = null
	_hero_avatar = null
	_market_widgets.clear()
	if _content_box == null:
		return
	for c in _content_box.get_children():
		_content_box.remove_child(c)
		c.queue_free()

	match _active_tab:
		"earnings": _render_earnings()
		"businesses": _render_businesses()
		"investing": _render_investing()
		"items": _render_luxury()
		"profile": _render_story_profile()


func _make_card(border: Color = BORDER_SOFT, bg: Color = CARD_BG, min_h: float = 0.0) -> PanelContainer:
	var card: PanelContainer = PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if min_h > 0.0:
		card.custom_minimum_size = Vector2(0, min_h)
	card.add_theme_stylebox_override("panel", _panel_style(bg, 20, border))
	_content_box.add_child(card)
	return card


func _render_character_banner(ch_idx: int, auto_speak: bool = true) -> void:
	var safe_idx: int = clampi(ch_idx, 0, GameManager.story_chapters.size() - 1)
	var ch: Dictionary = GameManager.story_chapters[safe_idx]
	var spk_id: String = String(ch["speaker"])
	var spk: Dictionary = GameManager.characters.get(spk_id, GameManager.characters["reky"])

	var story_card: PanelContainer = _make_card(spk.get("color", ACCENT_GOLD), Color(0.09, 0.12, 0.21), 168.0)
	var row: HBoxContainer = HBoxContainer.new()
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 14)
	story_card.add_child(row)

	var avatar: PortraitFrame = PortraitFrame.new()
	avatar.portrait_tex = _load_portrait(spk_id)
	avatar.rim_color = spk.get("color", ACCENT_GOLD)
	avatar.custom_minimum_size = Vector2(130, 130)
	row.add_child(avatar)
	_hero_avatar = avatar

	var col: VBoxContainer = VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 6)
	row.add_child(col)

	var top_r: HBoxContainer = HBoxContainer.new()
	top_r.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_child(top_r)

	var who_lbl: Label = _lbl("%s (%s)" % [String(spk["name"]), String(spk["role"])], 15, spk.get("color", ACCENT_GOLD))
	who_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_r.add_child(who_lbl)

	var voice_btn: Button = Button.new()
	voice_btn.text = "Voice ON" if GameManager.voice_enabled else "Muted"
	voice_btn.custom_minimum_size = Vector2(92, 34)
	voice_btn.add_theme_font_size_override("font_size", 13)
	voice_btn.add_theme_stylebox_override("normal", _panel_style(ACCENT_GREEN if GameManager.voice_enabled else CARD_ALT, 10, BORDER_SOFT))
	voice_btn.pressed.connect(func():
		GameManager.voice_enabled = not GameManager.voice_enabled
		GameManager.save_game()
		if not GameManager.voice_enabled:
			GameManager.stop_tts()
		_render_active_tab()
	)
	top_r.add_child(voice_btn)

	_dialogue_lbl = _lbl("", 17, TEXT_MAIN)
	_dialogue_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD
	_dialogue_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(_dialogue_lbl)

	var replay_btn: Button = Button.new()
	replay_btn.text = "Replay Voice"
	replay_btn.custom_minimum_size = Vector2(130, 36)
	replay_btn.add_theme_font_size_override("font_size", 14)
	replay_btn.add_theme_stylebox_override("normal", _panel_style(ACCENT_BLUE, 10, BORDER_SOFT))
	var line_txt: String = String(ch["line"])
	replay_btn.pressed.connect(func(): _start_dialogue(spk_id, line_txt, true))
	col.add_child(replay_btn)

	_start_dialogue(spk_id, line_txt, auto_speak)


func _render_earnings() -> void:
	_render_character_banner(GameManager.active_story_idx, false)

	var card_holder: Control = Control.new()
	card_holder.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card_holder.custom_minimum_size = Vector2(0, 260)
	_content_box.add_child(card_holder)

	var skin: Dictionary = CARD_SKINS[clampi(GameManager.card_skin, 0, CARD_SKINS.size() - 1)]
	var card: BankCardGraphic = BankCardGraphic.new()
	card.c1 = skin["c1"]
	card.accent = skin["accent"]
	card.set_anchors_preset(Control.PRESET_FULL_RECT)
	card.custom_minimum_size = Vector2(0, 260)
	card_holder.add_child(card)
	_card_node = card

	var brand: Label = _lbl("RICHLIFE EMPIRE  BLACK", 19, Color(1, 1, 1, 0.88))
	brand.position = Vector2(28, 22)
	card.add_child(brand)

	var bal_title: Label = _lbl("AVAILABLE BALANCE", 14, Color(1, 1, 1, 0.68))
	bal_title.position = Vector2(28, 130)
	card.add_child(bal_title)

	_card_balance_lbl = _lbl(GameManager.format_money(GameManager.cash), 38, TEXT_MAIN)
	_card_balance_lbl.position = Vector2(28, 152)
	card.add_child(_card_balance_lbl)

	var num: Label = _lbl("••••   ••••   ••••   8842", 18, Color(1, 1, 1, 0.72))
	num.position = Vector2(28, 212)
	card.add_child(num)

	var tap_hint: Label = _lbl("TAP  +%s" % GameManager.format_money(GameManager.get_tap_value()), 18, ACCENT_GOLD)
	tap_hint.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	tap_hint.offset_left = -220
	tap_hint.offset_right = -24
	tap_hint.offset_top = -48
	tap_hint.offset_bottom = -18
	tap_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	card.add_child(tap_hint)

	var tap_btn: Button = Button.new()
	tap_btn.flat = true
	tap_btn.set_anchors_preset(Control.PRESET_FULL_RECT)
	tap_btn.pressed.connect(func():
		var gain: float = GameManager.tap_card()
		_animate_card_tap(card)
		if _hero_avatar != null and _hero_avatar is PortraitFrame:
			(_hero_avatar as PortraitFrame).trigger_bounce()
		_spawn_floating_gain(card.global_position + Vector2(randf_range(120.0, 360.0), randf_range(50.0, 150.0)), "+%s" % GameManager.format_money(gain))
	)
	card.add_child(tap_btn)

	var up_card: PanelContainer = _make_card(BORDER_SOFT, CARD_BG, 92.0)
	var up_row: HBoxContainer = HBoxContainer.new()
	up_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	up_row.add_theme_constant_override("separation", 14)
	up_card.add_child(up_row)

	var up_info: VBoxContainer = VBoxContainer.new()
	up_info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	up_info.add_child(_lbl("Tap Level %d" % GameManager.tap_level, 22, TEXT_MAIN))
	up_info.add_child(_lbl("+%s per card tap" % GameManager.format_money(GameManager.get_tap_value()), 16, TEXT_MUTED))
	up_row.add_child(up_info)

	var up_btn: Button = _action_btn("Upgrade\n%s" % GameManager.format_money(GameManager.get_tap_upgrade_cost()), ACCENT_BLUE)
	up_btn.pressed.connect(func(): GameManager.upgrade_tap())
	up_row.add_child(up_btn)

	_content_box.add_child(_lbl("CARD FINISH", 15, TEXT_MUTED))
	var skin_row: HBoxContainer = HBoxContainer.new()
	skin_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	skin_row.add_theme_constant_override("separation", 8)
	_content_box.add_child(skin_row)
	for i in range(CARD_SKINS.size()):
		var sk: Dictionary = CARD_SKINS[i]
		var sb_btn: Button = Button.new()
		sb_btn.text = String(sk["name"])
		sb_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sb_btn.custom_minimum_size = Vector2(0, 50)
		sb_btn.add_theme_font_size_override("font_size", 15)
		var border_col: Color = sk["accent"] if GameManager.card_skin == i else BORDER_SOFT
		sb_btn.add_theme_stylebox_override("normal", _panel_style(sk["c1"], 12, border_col))
		var idx: int = i
		sb_btn.pressed.connect(func():
			GameManager.card_skin = idx
			GameManager.save_game()
			_render_active_tab()
		)
		skin_row.add_child(sb_btn)

	var snap: HBoxContainer = HBoxContainer.new()
	snap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	snap.add_theme_constant_override("separation", 12)
	_content_box.add_child(snap)
	snap.add_child(_stat_tile("NET WORTH", GameManager.format_money(GameManager.get_net_worth()), ACCENT_GOLD))
	snap.add_child(_stat_tile("PORTFOLIO", GameManager.format_money(GameManager.get_portfolio_value()), ACCENT_GREEN))


func _render_businesses() -> void:
	_content_box.add_child(_lbl("YOUR COMPANIES", 16, TEXT_MUTED))
	for b in GameManager.businesses:
		var card: PanelContainer = _make_card(BORDER_SOFT, CARD_BG, 98.0)
		var row: HBoxContainer = HBoxContainer.new()
		row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_theme_constant_override("separation", 14)
		card.add_child(row)

		var icon: VectorIcon2D = VectorIcon2D.new()
		icon.kind = String(b["id"])
		icon.accent = b["color"]
		icon.custom_minimum_size = Vector2(68, 68)
		row.add_child(icon)

		var info: VBoxContainer = VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var lvl: int = int(b["level"])
		var title: String = "%s • Lv.%d" % [String(b["name"]), lvl] if lvl > 0 else String(b["name"])
		info.add_child(_lbl(title, 21, TEXT_MAIN))
		var inc_txt: String = "+%s/hr" % GameManager.format_money(GameManager.get_business_income_hr(b)) if lvl > 0 else "Est. +%s/hr" % GameManager.format_money(float(b["income_hr"]))
		info.add_child(_lbl(inc_txt, 17, ACCENT_GREEN if lvl > 0 else TEXT_MUTED))
		row.add_child(info)

		var cost: float = GameManager.get_business_upgrade_cost(b)
		var btn_txt: String = ("Open\n%s" if lvl == 0 else "Up\n%s") % GameManager.format_money(cost)
		var btn: Button = _action_btn(btn_txt, ACCENT_GREEN if lvl == 0 else ACCENT_BLUE)
		var bid: String = String(b["id"])
		btn.pressed.connect(func(): GameManager.upgrade_business(bid))
		row.add_child(btn)


func _render_investing() -> void:
	var sub_row: HBoxContainer = HBoxContainer.new()
	sub_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sub_row.add_theme_constant_override("separation", 10)
	_content_box.add_child(sub_row)
	var subs: Array = [["stocks", "Stocks"], ["crypto", "Crypto"], ["realestate", "Real Estate"]]
	for s in subs:
		var btn: Button = Button.new()
		btn.text = String(s[1])
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.custom_minimum_size = Vector2(0, 56)
		btn.add_theme_font_size_override("font_size", 18)
		var k: String = String(s[0])
		if _invest_sub == k:
			btn.add_theme_stylebox_override("normal", _panel_style(ACCENT_BLUE, 14, ACCENT_BLUE))
			btn.add_theme_color_override("font_color", TEXT_MAIN)
		else:
			btn.add_theme_stylebox_override("normal", _panel_style(CARD_BG, 14, BORDER_SOFT))
			btn.add_theme_color_override("font_color", TEXT_MUTED)
		btn.pressed.connect(func():
			_invest_sub = k
			_render_active_tab()
		)
		sub_row.add_child(btn)

	if _invest_sub == "realestate":
		_content_box.add_child(_lbl("PROPERTY MARKET", 16, TEXT_MUTED))
		for p in GameManager.properties:
			var card: PanelContainer = _make_card(BORDER_SOFT, CARD_BG, 98.0)
			var row: HBoxContainer = HBoxContainer.new()
			row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			row.add_theme_constant_override("separation", 12)
			card.add_child(row)

			var icon: VectorIcon2D = VectorIcon2D.new()
			icon.kind = "realestate"
			icon.accent = ACCENT_GOLD
			icon.custom_minimum_size = Vector2(64, 64)
			row.add_child(icon)

			var info: VBoxContainer = VBoxContainer.new()
			info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			info.add_child(_lbl("%s (%d)" % [String(p["name"]), int(p["owned"])], 21, TEXT_MAIN))
			info.add_child(_lbl("%s • +%s/hr rent" % [String(p["city"]), GameManager.format_money(float(p["rent_hr"]))], 16, ACCENT_GREEN))
			row.add_child(info)

			var btn: Button = _action_btn("Buy\n%s" % GameManager.format_money(float(p["price"])), ACCENT_GOLD)
			var pid: String = String(p["id"])
			btn.pressed.connect(func(): GameManager.buy_property(pid))
			row.add_child(btn)
		return

	var is_crypto: bool = (_invest_sub == "crypto")
	var list: Array = GameManager.cryptos if is_crypto else GameManager.stocks
	_content_box.add_child(_lbl("LIVE CRYPTO" if is_crypto else "STOCK EXCHANGE", 16, TEXT_MUTED))
	for a in list:
		var card: PanelContainer = _make_card(BORDER_SOFT, CARD_BG, 180.0)
		var v: VBoxContainer = VBoxContainer.new()
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		v.add_theme_constant_override("separation", 10)
		card.add_child(v)

		var top: HBoxContainer = HBoxContainer.new()
		top.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		v.add_child(top)
		var left: VBoxContainer = VBoxContainer.new()
		left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		left.add_child(_lbl("%s (%s)" % [String(a["name"]), String(a["id"])], 21, TEXT_MAIN))
		var owned_str: String = "Owned: %d" % int(a["owned"])
		if not is_crypto:
			owned_str += " • Div +%s/hr" % GameManager.format_money(float(a["div_hr"]))
		left.add_child(_lbl(owned_str, 15, TEXT_MUTED))
		top.add_child(left)

		var hist: Array = a["history"]
		var first_p: float = float(hist[0]) if hist.size() > 0 else float(a["price"])
		var cur_p: float = float(a["price"])
		var pct: float = ((cur_p - first_p) / maxf(first_p, 0.01)) * 100.0
		var up: bool = pct >= 0.0
		var p_col: Color = ACCENT_GREEN if up else ACCENT_RED

		var right: VBoxContainer = VBoxContainer.new()
		var price_lbl: Label = _lbl(GameManager.format_money(cur_p), 22, TEXT_MAIN)
		price_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		var pct_lbl: Label = _lbl("%s%.1f%%" % [("+" if up else ""), pct], 16, p_col)
		pct_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		right.add_child(price_lbl)
		right.add_child(pct_lbl)
		top.add_child(right)

		var chart: SparklineChart = SparklineChart.new()
		chart.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		chart.custom_minimum_size = Vector2(0, 68)
		chart.values = hist.duplicate()
		chart.line_color = p_col
		v.add_child(chart)

		_market_widgets.append({"id": String(a["id"]), "is_crypto": is_crypto, "price_lbl": price_lbl, "pct_lbl": pct_lbl, "chart": chart})

		var btn_row: HBoxContainer = HBoxContainer.new()
		btn_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn_row.add_theme_constant_override("separation", 10)
		v.add_child(btn_row)
		var aid: String = String(a["id"])
		var buy_b: Button = _action_btn("Buy 1", ACCENT_GREEN)
		buy_b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		buy_b.pressed.connect(func(): GameManager.buy_asset(is_crypto, aid, 1))
		var sell_b: Button = _action_btn("Sell 1", ACCENT_RED)
		sell_b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sell_b.disabled = int(a["owned"]) <= 0
		sell_b.pressed.connect(func(): GameManager.sell_asset(is_crypto, aid, 1))
		btn_row.add_child(buy_b)
		btn_row.add_child(sell_b)


func _render_luxury() -> void:
	_content_box.add_child(_lbl("LUXURY SHOWROOM", 16, TEXT_MUTED))
	for item in GameManager.luxury_items:
		var owned: bool = bool(item["owned"])
		var card: PanelContainer = _make_card(ACCENT_GOLD if owned else BORDER_SOFT, CARD_BG, 98.0)
		var row: HBoxContainer = HBoxContainer.new()
		row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_theme_constant_override("separation", 14)
		card.add_child(row)

		var icon: VectorIcon2D = VectorIcon2D.new()
		icon.kind = String(item["id"])
		icon.accent = item["color"]
		icon.custom_minimum_size = Vector2(68, 68)
		row.add_child(icon)

		var info: VBoxContainer = VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info.add_child(_lbl(String(item["name"]), 21, TEXT_MAIN))
		info.add_child(_lbl("%s • Net Worth +%s" % [String(item["cat"]), GameManager.format_money(float(item["price"]))], 16, ACCENT_GOLD if owned else TEXT_MUTED))
		row.add_child(info)

		var btn: Button = _action_btn("OWNED" if owned else "Buy\n%s" % GameManager.format_money(float(item["price"])), ACCENT_GOLD if not owned else CARD_ALT)
		btn.disabled = owned
		var iid: String = String(item["id"])
		btn.pressed.connect(func(): GameManager.buy_luxury(iid))
		row.add_child(btn)


func _render_story_profile() -> void:
	_render_character_banner(GameManager.active_story_idx, false)

	_content_box.add_child(_lbl("CAST & VOICES (REKY + 6 LADIES • TAP TO HEAR)", 15, ACCENT_GOLD))
	for cid in GameManager.character_order:
		var id_str: String = String(cid)
		var ch_info: Dictionary = GameManager.characters[id_str]
		var c: PanelContainer = _make_card(ch_info.get("color", BORDER_SOFT), CARD_BG, 96.0)
		var row: HBoxContainer = HBoxContainer.new()
		row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_theme_constant_override("separation", 12)
		c.add_child(row)

		var av: PortraitFrame = PortraitFrame.new()
		av.portrait_tex = _load_portrait(id_str)
		av.rim_color = ch_info.get("color", ACCENT_GOLD)
		av.custom_minimum_size = Vector2(78, 78)
		row.add_child(av)

		var info: VBoxContainer = VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info.add_child(_lbl("%s • %s" % [String(ch_info["name"]), String(ch_info["role"])], 19, TEXT_MAIN))
		info.add_child(_lbl("Pitch %.2fx • Speed %.2fx" % [float(ch_info["pitch"]), float(ch_info["rate"])], 14, TEXT_MUTED))
		row.add_child(info)

		var sb_b: Button = _action_btn("Speak", ACCENT_BLUE)
		sb_b.custom_minimum_size = Vector2(104, 54)
		var line_txt: String = String(GameManager.sample_lines.get(id_str, ""))
		sb_b.pressed.connect(func():
			av.trigger_bounce()
			GameManager.speak_line(id_str, line_txt)
		)
		row.add_child(sb_b)

	_content_box.add_child(_lbl("STORY CHAPTERS (BROKE -> TRILLIONAIRE)", 15, ACCENT_GOLD))
	for i in range(GameManager.story_chapters.size()):
		var ch: Dictionary = GameManager.story_chapters[i]
		var unlocked: bool = (i <= GameManager.unlocked_chapter)
		var c: PanelContainer = _make_card(ACCENT_GOLD if unlocked else BORDER_SOFT, CARD_BG if unlocked else CARD_ALT, 74.0)
		var row: HBoxContainer = HBoxContainer.new()
		row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_theme_constant_override("separation", 12)
		c.add_child(row)

		var info: VBoxContainer = VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info.add_child(_lbl(String(ch["title"]), 19, TEXT_MAIN if unlocked else TEXT_MUTED))
		var sub: String = String(ch["line"]) if unlocked else "Unlock at %s Net Worth" % GameManager.format_money(float(ch["req_nw"]))
		var sub_l: Label = _lbl(sub, 14, TEXT_MUTED)
		sub_l.autowrap_mode = TextServer.AUTOWRAP_WORD
		info.add_child(sub_l)
		row.add_child(info)

		if unlocked:
			var play_b: Button = _action_btn("Play", ACCENT_GREEN)
			play_b.custom_minimum_size = Vector2(96, 52)
			var idx: int = i
			var spk_c: String = String(ch["speaker"])
			var ln_c: String = String(ch["line"])
			play_b.pressed.connect(func():
				GameManager.active_story_idx = idx
				_render_active_tab()
				GameManager.speak_line(spk_c, ln_c)
			)
			row.add_child(play_b)

	_content_box.add_child(_lbl("EMPIRE STATS", 15, TEXT_MUTED))
	var stats: Array = [
		["Total Net Worth", GameManager.format_money(GameManager.get_net_worth())],
		["Cash Balance", GameManager.format_money(GameManager.cash)],
		["Business Value", GameManager.format_money(GameManager.get_business_value())],
		["Stocks & Crypto", GameManager.format_money(GameManager.get_portfolio_value())],
		["Real Estate", GameManager.format_money(GameManager.get_real_estate_value())],
		["Luxury Collection", GameManager.format_money(GameManager.get_luxury_value())],
		["Passive Income / hr", GameManager.format_money(GameManager.get_income_per_hour())],
	]
	for r in stats:
		var sc: PanelContainer = _make_card(BORDER_SOFT, CARD_BG, 54.0)
		var h: HBoxContainer = HBoxContainer.new()
		h.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sc.add_child(h)
		var l: Label = _lbl(String(r[0]), 18, TEXT_MUTED)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(l)
		h.add_child(_lbl(String(r[1]), 19, TEXT_MAIN))

	var reset_btn: Button = _action_btn("Reset Empire Save", ACCENT_RED)
	reset_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	reset_btn.custom_minimum_size = Vector2(0, 62)
	reset_btn.pressed.connect(func(): GameManager.reset_save())
	_content_box.add_child(reset_btn)


func _on_story_unlocked(ch_idx: int) -> void:
	if ch_idx >= 0 and ch_idx < GameManager.story_chapters.size():
		var ch: Dictionary = GameManager.story_chapters[ch_idx]
		GameManager.speak_line(String(ch["speaker"]), String(ch["line"]))
		if _active_tab == "earnings" or _active_tab == "profile":
			_render_active_tab()


func _animate_card_tap(card: Control) -> void:
	if card is BankCardGraphic:
		var bc: BankCardGraphic = card as BankCardGraphic
		bc.tap_flash = 1.0
		var tw: Tween = create_tween()
		tw.tween_method(func(v: float):
			if is_instance_valid(bc):
				bc.tap_flash = v
				bc.queue_redraw()
		, 1.0, 0.0, 0.25)
		bc.scale = Vector2(0.97, 0.97)
		var stw: Tween = create_tween()
		stw.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		stw.tween_property(bc, "scale", Vector2.ONE, 0.22)


func _spawn_floating_gain(pos: Vector2, txt: String) -> void:
	var lbl: Label = _lbl(txt, 28, ACCENT_GOLD)
	lbl.position = pos
	lbl.z_index = 20
	add_child(lbl)
	var tw: Tween = create_tween()
	tw.set_parallel(true)
	tw.tween_property(lbl, "position:y", pos.y - 78.0, 0.7)
	tw.tween_property(lbl, "modulate:a", 0.0, 0.7)
	tw.chain().tween_callback(lbl.queue_free)


func _on_cash_changed(new_cash: float, iph: float) -> void:
	if _balance_lbl != null:
		_balance_lbl.text = GameManager.format_money(new_cash)
	if _iph_lbl != null:
		_iph_lbl.text = "+%s/hr" % GameManager.format_money(iph)
	if _rank_lbl != null:
		_rank_lbl.text = GameManager.get_rank_title().to_upper()
	if _card_balance_lbl != null and is_instance_valid(_card_balance_lbl):
		_card_balance_lbl.text = GameManager.format_money(new_cash)


func _on_state_updated() -> void:
	_render_active_tab()


func _on_market_ticked() -> void:
	for w in _market_widgets:
		var chart: SparklineChart = w["chart"]
		if not is_instance_valid(chart):
			continue
		var list: Array = GameManager.cryptos if bool(w["is_crypto"]) else GameManager.stocks
		for a in list:
			if String(a["id"]) == String(w["id"]):
				var hist: Array = a["history"]
				var first_p: float = float(hist[0]) if hist.size() > 0 else float(a["price"])
				var cur_p: float = float(a["price"])
				var pct: float = ((cur_p - first_p) / maxf(first_p, 0.01)) * 100.0
				var up: bool = pct >= 0.0
				var p_col: Color = ACCENT_GREEN if up else ACCENT_RED
				var p_lbl: Label = w["price_lbl"]
				var pct_lbl: Label = w["pct_lbl"]
				p_lbl.text = GameManager.format_money(cur_p)
				pct_lbl.text = "%s%.1f%%" % [("+" if up else ""), pct]
				pct_lbl.add_theme_color_override("font_color", p_col)
				chart.values = hist.duplicate()
				chart.line_color = p_col
				chart.queue_redraw()
				break


func _on_offline_earnings(seconds_away: int, amount: float) -> void:
	var mins: int = maxi(1, floori(float(seconds_away) / 60.0))
	_offline_text.text = "Tu so raha tha %d min,\ntere empire ne kamaya %s!" % [mins, GameManager.format_money(amount)]
	_offline_panel.visible = true


func _show_toast(msg: String) -> void:
	if _toast_lbl == null:
		return
	_toast_lbl.text = msg
	if _toast_tween != null and _toast_tween.is_valid():
		_toast_tween.kill()
	_toast_lbl.modulate.a = 1.0
	_toast_tween = create_tween()
	_toast_tween.tween_interval(1.6)
	_toast_tween.tween_property(_toast_lbl, "modulate:a", 0.0, 0.45)


func _stat_tile(title: String, value: String, color: Color) -> PanelContainer:
	var p: PanelContainer = PanelContainer.new()
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p.add_theme_stylebox_override("panel", _panel_style(CARD_BG, 18, BORDER_SOFT))
	var v: VBoxContainer = VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	p.add_child(v)
	v.add_child(_lbl(title, 13, TEXT_MUTED))
	v.add_child(_lbl(value, 22, color))
	return p


func _action_btn(txt: String, bg_col: Color) -> Button:
	var b: Button = Button.new()
	b.text = txt
	b.custom_minimum_size = Vector2(142, 64)
	b.add_theme_font_size_override("font_size", 16)
	b.add_theme_stylebox_override("normal", _panel_style(bg_col, 14, Color(1, 1, 1, 0.14)))
	b.add_theme_color_override("font_color", TEXT_MAIN)
	return b


func _lbl(txt: String, size: int, color: Color) -> Label:
	var l: Label = Label.new()
	l.text = txt
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	return l


func _panel_style(bg: Color, radius: int, border: Color) -> StyleBoxFlat:
	var s: StyleBoxFlat = StyleBoxFlat.new()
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
