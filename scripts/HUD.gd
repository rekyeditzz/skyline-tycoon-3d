extends CanvasLayer

# RichLife Empire - FINAL Full-Screen Visual Edition (Godot 4.3)
# Real bundled MP3 voice dialogues (100% Android audible) + 4 HD scene graphics
# + 7 HD animated character portraits + full-screen sparkles & zero empty space!

const BG_DARK: Color = Color(0.055, 0.075, 0.145)
const CARD_BG: Color = Color(0.095, 0.130, 0.225, 0.96)
const CARD_ALT: Color = Color(0.125, 0.168, 0.275, 0.96)
const BORDER_SOFT: Color = Color(1.0, 1.0, 1.0, 0.14)
const ACCENT_GREEN: Color = Color(0.133, 0.773, 0.369)
const ACCENT_GOLD: Color = Color(0.961, 0.725, 0.259)
const ACCENT_BLUE: Color = Color(0.231, 0.510, 0.965)
const ACCENT_RED: Color = Color(0.937, 0.267, 0.267)
const TEXT_MAIN: Color = Color(0.965, 0.976, 1.0)
const TEXT_MUTED: Color = Color(0.680, 0.739, 0.822)

const CARD_SKINS: Array = [
	{"name": "Obsidian", "c1": Color(0.12, 0.15, 0.24), "accent": Color(0.96, 0.73, 0.26)},
	{"name": "Emerald", "c1": Color(0.07, 0.38, 0.26), "accent": Color(0.45, 0.96, 0.68)},
	{"name": "Sapphire", "c1": Color(0.10, 0.26, 0.58), "accent": Color(0.52, 0.78, 1.0)},
	{"name": "24K Gold", "c1": Color(0.76, 0.56, 0.14), "accent": Color(1.0, 0.94, 0.68)},
	{"name": "Diamond", "c1": Color(0.32, 0.20, 0.54), "accent": Color(0.84, 0.70, 1.0)},
]

var _portrait_cache: Dictionary = {}
var _graphic_cache: Dictionary = {}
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

var _loading_layer: Control
var _loading_bar: ColorRect
var _loading_bar_bg: ColorRect
var _loading_status: Label
var _loading_pct: Label
var _loading_progress: float = 0.0
var _loading_active: bool = true


class AnimatedBackdrop extends Control:
	var _t: float = 0.0
	var _pts: Array = []

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		for i in range(26):
			_pts.append({
				"x": float((i * 137) % 100) / 100.0,
				"y": float((i * 73) % 100) / 100.0,
				"sp": 0.015 + float(i % 5) * 0.008,
				"r": 2.0 + float(i % 4) * 1.4,
				"gold": (i % 2 == 0),
			})

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	func _draw() -> void:
		var w: float = size.x
		var h: float = size.y
		if w < 10.0 or h < 10.0:
			return
		# Rich deep sapphire-to-royal-blue vertical background gradient bands
		var bands: int = 8
		for b in range(bands):
			var frac: float = float(b) / float(bands)
			var col: Color = Color(0.055, 0.075, 0.145).lerp(Color(0.085, 0.125, 0.255), frac)
			draw_rect(Rect2(0.0, frac * h, w, h / float(bands) + 2.0), col)
		# Floating shimmering gold & emerald particles
		for p in _pts:
			var px: float = float(p["x"]) * w + sin(_t * 0.9 + float(p["r"])) * 10.0
			var py: float = fmod(float(p["y"]) + 1.0 - _t * float(p["sp"]), 1.0) * h
			var a: float = 0.18 + absf(sin(_t * 1.8 + float(p["x"]) * 6.0)) * 0.26
			var c: Color = Color(0.96, 0.78, 0.30, a) if bool(p["gold"]) else Color(0.22, 0.85, 0.62, a)
			draw_circle(Vector2(px, py), float(p["r"]), c)


class SceneBanner extends Control:
	var scene_tex: Texture2D = null
	var border_color: Color = Color(0.961, 0.725, 0.259)
	var title_text: String = ""
	var sub_text: String = ""
	var _t: float = 0.0

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	func _draw() -> void:
		var w: float = size.x
		var h: float = size.y
		if w < 20.0 or h < 20.0:
			return
		var sb: StyleBoxFlat = StyleBoxFlat.new()
		sb.bg_color = Color(0.08, 0.11, 0.20)
		sb.set_corner_radius_all(20)
		sb.border_width_left = 2
		sb.border_width_top = 2
		sb.border_width_right = 2
		sb.border_width_bottom = 2
		sb.border_color = border_color
		draw_style_box(sb, Rect2(Vector2.ZERO, size))
		if scene_tex != null:
			var breath: float = sin(_t * 1.4) * 2.5
			draw_texture_rect(scene_tex, Rect2(Vector2(3.0, 3.0 + breath * 0.4), Vector2(w - 6.0, h - 6.0 - breath * 0.4)), false)
		# Bottom dark scrim for crisp readable labels
		draw_rect(Rect2(Vector2(3.0, h * 0.56), Vector2(w - 6.0, h * 0.44 - 3.0)), Color(0.03, 0.05, 0.10, 0.72))


class PortraitFrame extends Control:
	var portrait_tex: Texture2D = null
	var rim_color: Color = Color(0.961, 0.725, 0.259)
	var bg_color: Color = Color(0.09, 0.13, 0.24)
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
		var pulse: float = absf(sin(_t * 14.0)) * 0.65 if is_talking else 0.0
		var jump: float = sin(_bounce * PI) * 5.0
		var sb: StyleBoxFlat = StyleBoxFlat.new()
		sb.bg_color = bg_color
		sb.set_corner_radius_all(18)
		sb.border_width_left = 2 + int(pulse * 2.0)
		sb.border_width_top = 2 + int(pulse * 2.0)
		sb.border_width_right = 2 + int(pulse * 2.0)
		sb.border_width_bottom = 2 + int(pulse * 2.0)
		sb.border_color = rim_color.lightened(pulse * 0.35)
		draw_style_box(sb, Rect2(Vector2(0.0, -jump * 0.35), Vector2(w, h)))
		if portrait_tex != null:
			var pad: float = 4.0
			var breathe: float = sin(_t * 2.6) * 2.0
			draw_texture_rect(portrait_tex, Rect2(Vector2(pad, pad + breathe * 0.5 - jump * 0.35), Vector2(maxf(8.0, w - pad * 2.0), maxf(8.0, h - pad * 2.0))), false)
		else:
			draw_circle(Vector2(w * 0.5, h * 0.52), minf(w, h) * 0.28, rim_color)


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
		sb.bg_color = Color(accent.r, accent.g, accent.b, 0.24)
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
			"helicopter":
				var h_bob: float = sin(_t * 5.0) * 3.0
				var rotor_w: float = 20.0 + sin(_t * 36.0) * 5.0
				draw_line(c + Vector2(-rotor_w, -12 + h_bob), c + Vector2(rotor_w, -12 + h_bob), Color.WHITE, 3.0)
				draw_rect(Rect2(c + Vector2(-12, -4 + h_bob), Vector2(24, 13)), accent)
				draw_line(c + Vector2(12, 1 + h_bob), c + Vector2(22, -2 + h_bob), accent, 4.0)
				draw_line(c + Vector2(-10, 13 + h_bob), c + Vector2(10, 13 + h_bob), Color.WHITE, 2.5)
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
		draw_polyline(pts, Color(line_color.r, line_color.g, line_color.b, 0.28), 5.5, true)
		draw_polyline(pts, line_color, 2.8, true)
		draw_circle(pts[pts.size() - 1], 4.8, line_color)


class BankCardGraphic extends Control:
	var c1: Color = Color(0.12, 0.15, 0.24)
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
		sb.border_color = Color(accent.r, accent.g, accent.b, 0.75)
		sb.shadow_color = Color(0, 0, 0, 0.45)
		sb.shadow_size = 16
		sb.shadow_offset = Vector2(0, 8)
		draw_style_box(sb, r)

		var poly: PackedVector2Array = PackedVector2Array([Vector2(size.x * 0.42, 0), Vector2(size.x, 0), Vector2(size.x, size.y * 0.68), Vector2(size.x * 0.14, size.y)])
		draw_colored_polygon(poly, Color(1, 1, 1, 0.07 + tap_flash * 0.14))
		draw_arc(Vector2(size.x - 62, 48), 18.0, 0, TAU, 32, Color(accent.r, accent.g, accent.b, 0.90), 3.0)
		draw_arc(Vector2(size.x - 40, 48), 18.0, 0, TAU, 32, Color(1, 1, 1, 0.45), 2.5)
		var chip: Rect2 = Rect2(Vector2(28, 76), Vector2(52, 36))
		var chip_sb: StyleBoxFlat = StyleBoxFlat.new()
		chip_sb.bg_color = accent
		chip_sb.set_corner_radius_all(8)
		draw_style_box(chip_sb, chip)
		draw_line(Vector2(28, 94), Vector2(80, 94), Color(0, 0, 0, 0.28), 1.5)
		draw_line(Vector2(54, 76), Vector2(54, 112), Color(0, 0, 0, 0.28), 1.5)
		for k in range(3):
			draw_arc(Vector2(94, 94), 7.0 + float(k) * 6.5, -0.7, 0.7, 16, Color(1, 1, 1, 0.65), 2.0)
		if tap_flash > 0.01:
			var glow: StyleBoxFlat = StyleBoxFlat.new()
			glow.bg_color = Color(1, 1, 1, tap_flash * 0.18)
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


func _load_graphic(gname: String) -> Texture2D:
	if _graphic_cache.has(gname):
		return _graphic_cache[gname]
	var path: String = "res://assets/graphics/%s.png" % gname
	var tex: Texture2D = null
	if ResourceLoader.exists(path):
		var res = load(path)
		if res is Texture2D:
			tex = res
	_graphic_cache[gname] = tex
	return tex


func _ready() -> void:
	layer = 10
	for cid in GameManager.character_order:
		_load_portrait(String(cid))
	for gn in ["empire_skyline", "trading_desk", "luxury_cars_fleet", "yacht_jet_heli"]:
		_load_graphic(String(gn))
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
		_loading_progress = minf(1.0, _loading_progress + delta * 0.56)
		if _loading_bar_bg != null and _loading_bar != null:
			_loading_bar.size.x = _loading_bar_bg.size.x * _loading_progress
		if _loading_pct != null:
			_loading_pct.text = "%d%%" % int(roundf(_loading_progress * 100.0))
		if _loading_status != null:
			if _loading_progress < 0.35:
				_loading_status.text = "Loading HD Skyline & Cast..."
			elif _loading_progress < 0.70:
				_loading_status.text = "Loading Cars, Yacht & Jet..."
			elif _loading_progress < 0.96:
				_loading_status.text = "Loading Real Hinglish Voices..."
			else:
				_loading_status.text = "Welcome, Mr. Reky!"
		if _loading_progress >= 1.0:
			_finish_loading()

	if _hero_avatar != null and is_instance_valid(_hero_avatar) and _hero_avatar is PortraitFrame:
		var pf: PortraitFrame = _hero_avatar as PortraitFrame
		pf.is_talking = _talking or GameManager.is_speaking()

	if _talking and _dialogue_lbl != null and is_instance_valid(_dialogue_lbl):
		_dialogue_progress += delta * 44.0
		var chars: int = int(_dialogue_progress)
		if chars >= _dialogue_full.length():
			_dialogue_lbl.text = _dialogue_full
			_talking = false
		else:
			_dialogue_lbl.text = _dialogue_full.substr(0, chars)


func _build_loading_screen() -> void:
	_loading_layer = Control.new()
	_loading_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	_loading_layer.z_index = 100
	add_child(_loading_layer)

	var sky_tex: Texture2D = _load_graphic("empire_skyline")
	if sky_tex != null:
		var bg_img: TextureRect = TextureRect.new()
		bg_img.texture = sky_tex
		bg_img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		bg_img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		bg_img.set_anchors_preset(Control.PRESET_FULL_RECT)
		_loading_layer.add_child(bg_img)

	var shade: ColorRect = ColorRect.new()
	shade.color = Color(0.03, 0.05, 0.12, 0.68)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_loading_layer.add_child(shade)

	var center: VBoxContainer = VBoxContainer.new()
	center.set_anchors_preset(Control.PRESET_CENTER)
	center.offset_left = -300
	center.offset_right = 300
	center.offset_top = -320
	center.offset_bottom = 320
	center.alignment = BoxContainer.ALIGNMENT_CENTER
	center.add_theme_constant_override("separation", 20)
	_loading_layer.add_child(center)

	var badge: Label = _lbl("ULTRA LUXURY TYCOON", 16, ACCENT_GOLD)
	badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	center.add_child(badge)

	var title: Label = _lbl("RICHLIFE\nEMPIRE", 54, TEXT_MAIN)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	center.add_child(title)

	var sub: Label = _lbl("Broke se Ultra Trillionaire • Reky Edition", 18, TEXT_MUTED)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	center.add_child(sub)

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
	_loading_bar_bg.color = Color(0.14, 0.18, 0.28, 0.92)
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

	_loading_status = _lbl("Loading HD Skyline & Cast...", 16, TEXT_MAIN)
	_loading_status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stat_row.add_child(_loading_status)

	_loading_pct = _lbl("0%", 16, ACCENT_GOLD)
	stat_row.add_child(_loading_pct)

	var skip_btn: Button = Button.new()
	skip_btn.text = "PLAY NOW"
	skip_btn.custom_minimum_size = Vector2(220, 56)
	skip_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	skip_btn.add_theme_font_size_override("font_size", 19)
	skip_btn.add_theme_stylebox_override("normal", _panel_style(ACCENT_GREEN, 16, Color(1, 1, 1, 0.25)))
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
	var bg: AnimatedBackdrop = AnimatedBackdrop.new()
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
	header.add_theme_stylebox_override("panel", _panel_style(Color(0.06, 0.09, 0.18, 0.94), 0, Color(1, 1, 1, 0.10)))
	root.add_child(header)

	var h_pad: MarginContainer = MarginContainer.new()
	h_pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h_pad.add_theme_constant_override("margin_left", 20)
	h_pad.add_theme_constant_override("margin_right", 20)
	h_pad.add_theme_constant_override("margin_top", 24)
	h_pad.add_theme_constant_override("margin_bottom", 12)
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
	pill.add_theme_stylebox_override("panel", _panel_style(Color(0.133, 0.773, 0.369, 0.22), 14, ACCENT_GREEN))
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
	body_margin.add_theme_constant_override("margin_left", 16)
	body_margin.add_theme_constant_override("margin_right", 16)
	body_margin.add_theme_constant_override("margin_top", 14)
	body_margin.add_theme_constant_override("margin_bottom", 22)
	_scroll.add_child(body_margin)

	_content_box = VBoxContainer.new()
	_content_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_content_box.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	_content_box.add_theme_constant_override("separation", 12)
	body_margin.add_child(_content_box)

	var nav: PanelContainer = PanelContainer.new()
	nav.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nav.add_theme_stylebox_override("panel", _panel_style(Color(0.06, 0.09, 0.18, 0.96), 0, Color(1, 1, 1, 0.10)))
	root.add_child(nav)

	var nav_margin: MarginContainer = MarginContainer.new()
	nav_margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nav_margin.add_theme_constant_override("margin_left", 10)
	nav_margin.add_theme_constant_override("margin_right", 10)
	nav_margin.add_theme_constant_override("margin_top", 10)
	nav_margin.add_theme_constant_override("margin_bottom", 20)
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
	_toast_lbl.offset_top = 128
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
	_offline_panel.add_theme_stylebox_override("panel", _panel_style(Color(0.08, 0.12, 0.24, 0.98), 24, ACCENT_GOLD))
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
			b.add_theme_stylebox_override("normal", _panel_style(Color(0.231, 0.510, 0.965, 0.36), 16, ACCENT_BLUE))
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


func _add_scene_banner(gname: String, title_txt: String, sub_txt: String, border_col: Color, h: float = 176.0, tap_tab: String = "") -> void:
	var holder: Control = Control.new()
	holder.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	holder.custom_minimum_size = Vector2(0, h)
	_content_box.add_child(holder)

	var banner: SceneBanner = SceneBanner.new()
	banner.scene_tex = _load_graphic(gname)
	banner.border_color = border_col
	banner.set_anchors_preset(Control.PRESET_FULL_RECT)
	holder.add_child(banner)

	var tl: Label = _lbl(title_txt, 22, TEXT_MAIN)
	tl.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	tl.offset_left = 18
	tl.offset_right = 460
	tl.offset_top = -62
	tl.offset_bottom = -34
	holder.add_child(tl)

	var sl: Label = _lbl(sub_txt, 15, border_col.lightened(0.25))
	sl.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	sl.offset_left = 18
	sl.offset_right = 520
	sl.offset_top = -34
	sl.offset_bottom = -10
	holder.add_child(sl)

	if not tap_tab.is_empty():
		var btn: Button = Button.new()
		btn.flat = true
		btn.set_anchors_preset(Control.PRESET_FULL_RECT)
		var dest: String = tap_tab
		btn.pressed.connect(func(): _switch_tab(dest))
		holder.add_child(btn)


func _render_character_banner(ch_idx: int, auto_speak: bool = true) -> void:
	var safe_idx: int = clampi(ch_idx, 0, GameManager.story_chapters.size() - 1)
	var ch: Dictionary = GameManager.story_chapters[safe_idx]
	var spk_id: String = String(ch["speaker"])
	var spk: Dictionary = GameManager.characters.get(spk_id, GameManager.characters["reky"])

	var story_card: PanelContainer = _make_card(spk.get("color", ACCENT_GOLD), Color(0.10, 0.14, 0.25, 0.96), 160.0)
	var row: HBoxContainer = HBoxContainer.new()
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 14)
	story_card.add_child(row)

	var avatar: PortraitFrame = PortraitFrame.new()
	avatar.portrait_tex = _load_portrait(spk_id)
	avatar.rim_color = spk.get("color", ACCENT_GOLD)
	avatar.custom_minimum_size = Vector2(124, 124)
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
	voice_btn.custom_minimum_size = Vector2(94, 34)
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

	_dialogue_lbl = _lbl("", 16, TEXT_MAIN)
	_dialogue_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD
	_dialogue_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(_dialogue_lbl)

	var replay_btn: Button = Button.new()
	replay_btn.text = "Play Hinglish Voice"
	replay_btn.custom_minimum_size = Vector2(180, 36)
	replay_btn.add_theme_font_size_override("font_size", 14)
	replay_btn.add_theme_stylebox_override("normal", _panel_style(ACCENT_BLUE, 10, BORDER_SOFT))
	var line_txt: String = String(ch["line"])
	replay_btn.pressed.connect(func(): _start_dialogue(spk_id, line_txt, true))
	col.add_child(replay_btn)

	_start_dialogue(spk_id, line_txt, auto_speak)


func _render_earnings() -> void:
	# 1. Lush Skyline Hero Header
	_add_scene_banner("empire_skyline", "REKY'S EMPIRE", "%s • %d/7 Luxury Owned" % [GameManager.get_rank_title(), GameManager.get_owned_luxury_count()], ACCENT_GOLD, 162.0, "businesses")

	# 2. Active Story Character + Real MP3 Voice Banner
	_render_character_banner(GameManager.active_story_idx, false)

	# 3. Interactive Luxury Black Bank Card
	var card_holder: Control = Control.new()
	card_holder.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card_holder.custom_minimum_size = Vector2(0, 232)
	_content_box.add_child(card_holder)

	var skin: Dictionary = CARD_SKINS[clampi(GameManager.card_skin, 0, CARD_SKINS.size() - 1)]
	var card: BankCardGraphic = BankCardGraphic.new()
	card.c1 = skin["c1"]
	card.accent = skin["accent"]
	card.set_anchors_preset(Control.PRESET_FULL_RECT)
	card.custom_minimum_size = Vector2(0, 232)
	card_holder.add_child(card)
	_card_node = card

	var brand: Label = _lbl("RICHLIFE EMPIRE  BLACK", 18, Color(1, 1, 1, 0.90))
	brand.position = Vector2(28, 22)
	card.add_child(brand)

	var bal_title: Label = _lbl("AVAILABLE BALANCE", 13, Color(1, 1, 1, 0.72))
	bal_title.position = Vector2(28, 122)
	card.add_child(bal_title)

	_card_balance_lbl = _lbl(GameManager.format_money(GameManager.cash), 36, TEXT_MAIN)
	_card_balance_lbl.position = Vector2(28, 142)
	card.add_child(_card_balance_lbl)

	var num: Label = _lbl("••••   ••••   ••••   8842", 17, Color(1, 1, 1, 0.74))
	num.position = Vector2(28, 192)
	card.add_child(num)

	var tap_hint: Label = _lbl("TAP  +%s" % GameManager.format_money(GameManager.get_tap_value()), 18, ACCENT_GOLD)
	tap_hint.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	tap_hint.offset_left = -220
	tap_hint.offset_right = -24
	tap_hint.offset_top = -44
	tap_hint.offset_bottom = -16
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
		_spawn_floating_gain(card.global_position + Vector2(randf_range(120.0, 360.0), randf_range(40.0, 140.0)), "+%s" % GameManager.format_money(gain))
	)
	card.add_child(tap_btn)

	# 4. Tap Upgrade Card
	var up_card: PanelContainer = _make_card(BORDER_SOFT, CARD_BG, 86.0)
	var up_row: HBoxContainer = HBoxContainer.new()
	up_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	up_row.add_theme_constant_override("separation", 14)
	up_card.add_child(up_row)

	var up_info: VBoxContainer = VBoxContainer.new()
	up_info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	up_info.add_child(_lbl("Tap Level %d" % GameManager.tap_level, 21, TEXT_MAIN))
	up_info.add_child(_lbl("+%s per card tap" % GameManager.format_money(GameManager.get_tap_value()), 15, TEXT_MUTED))
	up_row.add_child(up_info)

	var up_btn: Button = _action_btn("Upgrade\n%s" % GameManager.format_money(GameManager.get_tap_upgrade_cost()), ACCENT_BLUE)
	up_btn.pressed.connect(func(): GameManager.upgrade_tap())
	up_row.add_child(up_btn)

	# 5. Card Finish Strip
	var skin_row: HBoxContainer = HBoxContainer.new()
	skin_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	skin_row.add_theme_constant_override("separation", 8)
	_content_box.add_child(skin_row)
	for i in range(CARD_SKINS.size()):
		var sk: Dictionary = CARD_SKINS[i]
		var sb_btn: Button = Button.new()
		sb_btn.text = String(sk["name"])
		sb_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sb_btn.custom_minimum_size = Vector2(0, 48)
		sb_btn.add_theme_font_size_override("font_size", 14)
		var border_col: Color = sk["accent"] if GameManager.card_skin == i else BORDER_SOFT
		sb_btn.add_theme_stylebox_override("normal", _panel_style(sk["c1"], 12, border_col))
		var idx: int = i
		sb_btn.pressed.connect(func():
			GameManager.card_skin = idx
			GameManager.save_game()
			_render_active_tab()
		)
		skin_row.add_child(sb_btn)

	# 6. Net Worth + Portfolio Tiles
	var snap: HBoxContainer = HBoxContainer.new()
	snap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	snap.add_theme_constant_override("separation", 12)
	_content_box.add_child(snap)
	snap.add_child(_stat_tile("NET WORTH", GameManager.format_money(GameManager.get_net_worth()), ACCENT_GOLD))
	snap.add_child(_stat_tile("PORTFOLIO", GameManager.format_money(GameManager.get_portfolio_value()), ACCENT_GREEN))

	# 7. Next Chapter Progress Bar
	var nxt: Dictionary = GameManager.get_next_chapter_info()
	var prog_card: PanelContainer = _make_card(ACCENT_GOLD, CARD_BG, 76.0)
	var pv: VBoxContainer = VBoxContainer.new()
	pv.add_theme_constant_override("separation", 8)
	prog_card.add_child(pv)
	var p_top: HBoxContainer = HBoxContainer.new()
	p_top.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pv.add_child(p_top)
	var pt: Label = _lbl("Next: %s" % String(nxt["title"]), 16, TEXT_MAIN)
	pt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p_top.add_child(pt)
	p_top.add_child(_lbl("Goal %s" % GameManager.format_money(float(nxt["req"])), 15, ACCENT_GOLD))

	var pb: ProgressBar = ProgressBar.new()
	pb.min_value = 0.0
	pb.max_value = 100.0
	pb.value = float(nxt["ratio"]) * 100.0
	pb.custom_minimum_size = Vector2(0, 14)
	pb.show_percentage = false
	pv.add_child(pb)

	# 8. Trading Computer & Luxury Showcase (eliminates empty dark bottom space!)
	_content_box.add_child(_lbl("TRADING DESK & GARAGE SHOWCASE", 14, ACCENT_GOLD))
	_add_scene_banner("trading_desk", "LIVE TRADING TERMINAL", "Tap to trade Stocks & Crypto with Ananya & Priya", ACCENT_GREEN, 168.0, "investing")
	_add_scene_banner("luxury_cars_fleet", "HYPERCARS & GLASS PENTHOUSE", "Tap to unlock V12 Coupe, SUV & Mansion", ACCENT_RED, 168.0, "items")
	_add_scene_banner("yacht_jet_heli", "YACHT, HELICOPTER & PRIVATE JET", "Tap to build your global billionaire fleet", ACCENT_BLUE, 168.0, "items")


func _render_businesses() -> void:
	_add_scene_banner("empire_skyline", "YOUR BUSINESS EMPIRE", "Open & upgrade companies for passive hourly income", ACCENT_GOLD, 164.0)
	_content_box.add_child(_lbl("COMPANIES", 15, TEXT_MUTED))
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
	_add_scene_banner("trading_desk", "LIVE TRADING TERMINAL", "Stocks, Crypto & Commercial Real Estate", ACCENT_GREEN, 168.0)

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
	_add_scene_banner("luxury_cars_fleet", "GARAGE & GLASS PENTHOUSE", "Executive SUV, V12 Hypercar & Mansion", ACCENT_RED, 168.0)
	_add_scene_banner("yacht_jet_heli", "AIR, SEA & PRIVATE ISLAND", "Super Yacht, VIP Helicopter & Gulf Jet", ACCENT_BLUE, 168.0)
	_content_box.add_child(_lbl("LUXURY SHOWROOM (%d/7 OWNED)" % GameManager.get_owned_luxury_count(), 16, ACCENT_GOLD))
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

	_content_box.add_child(_lbl("CAST & REAL HINGLISH VOICES (TAP TO HEAR)", 15, ACCENT_GOLD))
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
		info.add_child(_lbl("Studio Hinglish Voice • Tap Speak", 14, TEXT_MUTED))
		row.add_child(info)

		var sb_b: Button = _action_btn("Speak", ACCENT_BLUE)
		sb_b.custom_minimum_size = Vector2(104, 54)
		sb_b.pressed.connect(func():
			av.trigger_bounce()
			GameManager.speak_line(id_str)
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
			play_b.pressed.connect(func():
				GameManager.active_story_idx = idx
				_render_active_tab()
				GameManager.speak_line(spk_c)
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
		GameManager.speak_line(String(ch["speaker"]))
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
	b.add_theme_stylebox_override("normal", _panel_style(bg_col, 14, Color(1, 1, 1, 0.16)))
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
