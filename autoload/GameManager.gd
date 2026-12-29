extends Node

signal state_updated()
signal market_ticked()
signal cash_changed(new_cash: float, income_per_hour: float)
signal offline_earnings_ready(seconds_away: int, amount: float)
signal toast_requested(message: String)
signal story_unlocked(chapter_idx: int)

const SAVE_PATH: String = "user://richlife_empire_save.json"
const SAVE_INTERVAL: float = 10.0
const MARKET_TICK_INTERVAL: float = 2.0
const HISTORY_LEN: int = 28

var cash: float = 250.0
var total_earned: float = 250.0
var total_taps: int = 0
var tap_level: int = 1
var card_skin: int = 0
var unlocked_chapter: int = 0
var active_story_idx: int = 0
var voice_enabled: bool = true

var _save_timer: float = 0.0
var _market_timer: float = 0.0
var _voice_player: AudioStreamPlayer
var _audio_cache: Dictionary = {}
var _current_speaker: String = ""

var character_order: Array = ["reky", "priya", "ananya", "meera", "kavya", "zara", "nisha"]

var characters: Dictionary = {
	"reky": {"name": "Reky", "role": "MC Hero", "color": Color(0.961, 0.725, 0.259)},
	"priya": {"name": "Priya", "role": "CFO & Co-Founder", "color": Color(0.32, 0.62, 0.98)},
	"ananya": {"name": "Ananya", "role": "Crypto Genius", "color": Color(0.66, 0.42, 0.98)},
	"meera": {"name": "Meera", "role": "Real Estate Queen", "color": Color(0.16, 0.80, 0.56)},
	"kavya": {"name": "Kavya", "role": "Fashion Director", "color": Color(0.96, 0.36, 0.34)},
	"zara": {"name": "Zara", "role": "VC Tycoon", "color": Color(0.96, 0.78, 0.32)},
	"nisha": {"name": "Nisha", "role": "Luxury Host", "color": Color(0.98, 0.84, 0.52)},
}

var sample_lines: Dictionary = {
	"reky": "Yaar, jeb mein sirf $250 hain... par sapna Trillionaire banne ka hai! Chalo card tap karke pehli kamai shuru karte hain!",
	"priya": "Good move Reky! Main hoon tumhari CFO Priya. Sirf kamane se log ameer nahi bante—Stocks aur business mein invest karo!",
	"ananya": "OMG Reky! Market spike hone wala hai! Meri algo ready hai—Crypto aur tech stocks mein abhi jump maarte hain!",
	"meera": "Impressive, Reky. Skyline ke sabse hot towers ab tumhare naam hone wale hain. Ready ho pehli luxury property ke liye?",
	"kavya": "Oh Reky, tu toh star ban gaya! Ab har party, billboard aur super yacht pe tera hi naam hoga, baby!",
	"zara": "Billionaire club mein welcome, Reky. Pehle mujhe laga tha tum sirf dream kar rahe ho... par ab main khud tumhare side hoon.",
	"nisha": "Welcome Mr. Reky! Aapka Private Jet, Emerald Island aur champagne lounge ready hai!",
}

var story_chapters: Array = [
	{
		"title": "Chapter 1: Shuruat",
		"req_nw": 0.0,
		"speaker": "reky",
		"line": "Yaar, jeb mein sirf $250 hain... par sapna Trillionaire banne ka hai! Chalo card tap karke pehli kamai shuru karte hain!",
	},
	{
		"title": "Chapter 2: Smart Partner",
		"req_nw": 600.0,
		"speaker": "priya",
		"line": "Good move Reky! Main hoon tumhari CFO Priya. Pehla business open ho gaya—ab smartly expand aur invest karte hain!",
	},
	{
		"title": "Chapter 3: Crypto Storm",
		"req_nw": 50000.0,
		"speaker": "ananya",
		"line": "OMG Reky! Market spike hone wala hai! Meri algo ready hai—Crypto aur Tech stocks mein jump maarte hain!",
	},
	{
		"title": "Chapter 4: Skyline Queen",
		"req_nw": 500000.0,
		"speaker": "meera",
		"line": "Impressive, Reky. Skyline ke sabse hot towers ab tumhare naam hone wale hain. Ready for Real Estate empire?",
	},
	{
		"title": "Chapter 5: Star Power",
		"req_nw": 10000000.0,
		"speaker": "kavya",
		"line": "Oh Reky, tu toh star ban gaya! Ab har party, billboard aur super yacht pe tera hi chehra hoga, baby!",
	},
	{
		"title": "Chapter 6: Billionaire Club",
		"req_nw": 1000000000.0,
		"speaker": "zara",
		"line": "Billionaire club mein welcome, Reky. Pehle mujhe laga tha tum sirf dream kar rahe ho... par ab main khud tumhare side hoon.",
	},
	{
		"title": "Chapter 7: Ultra Trillionaire",
		"req_nw": 1000000000000.0,
		"speaker": "nisha",
		"line": "Welcome Ultra Trillionaire Mr. Reky! Aapka Private Jet, Emerald Island aur pura shehar aapka hai!",
	},
]

var businesses: Array = [
	{"id": "retail", "name": "City Retail Store", "cat": "Retail", "cost": 150.0, "growth": 1.18, "income_hr": 180.0, "level": 0, "max_lvl": 50, "color": Color(0.22, 0.74, 0.97)},
	{"id": "cafe", "name": "Artisan Bistro", "cat": "Food", "cost": 650.0, "growth": 1.19, "income_hr": 620.0, "level": 0, "max_lvl": 50, "color": Color(0.98, 0.57, 0.24)},
	{"id": "taxi", "name": "Metro Taxi Fleet", "cat": "Transport", "cost": 2800.0, "growth": 1.20, "income_hr": 2400.0, "level": 0, "max_lvl": 50, "color": Color(0.98, 0.80, 0.22)},
	{"id": "construction", "name": "Apex Construction", "cat": "Builder", "cost": 14000.0, "growth": 1.21, "income_hr": 11500.0, "level": 0, "max_lvl": 50, "color": Color(0.20, 0.83, 0.60)},
	{"id": "it", "name": "NovaTech IT Studio", "cat": "Tech", "cost": 65000.0, "growth": 1.22, "income_hr": 52000.0, "level": 0, "max_lvl": 50, "color": Color(0.42, 0.54, 1.0)},
	{"id": "bank", "name": "Sovereign Bank", "cat": "Finance", "cost": 380000.0, "growth": 1.23, "income_hr": 290000.0, "level": 0, "max_lvl": 50, "color": Color(0.95, 0.72, 0.25)},
	{"id": "airline", "name": "SkyLine Airlines", "cat": "Aviation", "cost": 2400000.0, "growth": 1.24, "income_hr": 1850000.0, "level": 0, "max_lvl": 50, "color": Color(0.82, 0.40, 0.98)},
]

var stocks: Array = [
	{"id": "AURA", "name": "Aura Motors", "price": 42.5, "base": 42.5, "div_hr": 0.45, "vol": 0.045, "owned": 0, "avg": 0.0, "history": []},
	{"id": "NXTQ", "name": "NexTech Cloud", "price": 118.0, "base": 118.0, "div_hr": 1.10, "vol": 0.055, "owned": 0, "avg": 0.0, "history": []},
	{"id": "GLBX", "name": "Global Energy", "price": 64.0, "base": 64.0, "div_hr": 0.75, "vol": 0.035, "owned": 0, "avg": 0.0, "history": []},
	{"id": "VLTB", "name": "Vault Banking", "price": 215.0, "base": 215.0, "div_hr": 2.40, "vol": 0.030, "owned": 0, "avg": 0.0, "history": []},
]

var cryptos: Array = [
	{"id": "BTCX", "name": "BitCore", "price": 2450.0, "base": 2450.0, "vol": 0.09, "owned": 0, "avg": 0.0, "history": []},
	{"id": "ETHX", "name": "EtherFlow", "price": 420.0, "base": 420.0, "vol": 0.11, "owned": 0, "avg": 0.0, "history": []},
	{"id": "SOLX", "name": "SolPulse", "price": 58.0, "base": 58.0, "vol": 0.14, "owned": 0, "avg": 0.0, "history": []},
]

var properties: Array = [
	{"id": "apt", "name": "Studio Apartment", "price": 4500.0, "rent_hr": 260.0, "owned": 0, "city": "Downtown"},
	{"id": "condo", "name": "Skyline Condo", "price": 28000.0, "rent_hr": 1750.0, "owned": 0, "city": "Bayfront"},
	{"id": "villa", "name": "Palm Resort Villa", "price": 165000.0, "rent_hr": 11200.0, "owned": 0, "city": "Coastal"},
	{"id": "plaza", "name": "Commercial Plaza", "price": 980000.0, "rent_hr": 72000.0, "owned": 0, "city": "Financial"},
	{"id": "tower", "name": "Grand Signature Tower", "price": 6500000.0, "rent_hr": 520000.0, "owned": 0, "city": "Metro Core"},
]

var luxury_items: Array = [
	{"id": "sedan", "name": "Executive SUV", "cat": "Car", "price": 3200.0, "owned": false, "color": Color(0.58, 0.64, 0.72)},
	{"id": "sport", "name": "V12 Hyper Coupe", "cat": "Supercar", "price": 75000.0, "owned": false, "color": Color(0.94, 0.27, 0.27)},
	{"id": "penthouse", "name": "Glass Penthouse", "cat": "Mansion", "price": 420000.0, "owned": false, "color": Color(0.96, 0.73, 0.24)},
	{"id": "yacht", "name": "Super Yacht 180ft", "cat": "Marine", "price": 2800000.0, "owned": false, "color": Color(0.22, 0.74, 0.97)},
	{"id": "helicopter", "name": "Agusta VIP Helicopter", "cat": "Heli", "price": 6800000.0, "owned": false, "color": Color(0.98, 0.56, 0.22)},
	{"id": "jet", "name": "Private Gulf Jet", "cat": "Aviation", "price": 15000000.0, "owned": false, "color": Color(0.65, 0.55, 0.98)},
	{"id": "island", "name": "Private Emerald Island", "cat": "Estate", "price": 95000000.0, "owned": false, "color": Color(0.16, 0.84, 0.58)},
]


func _ready() -> void:
	randomize()
	_voice_player = AudioStreamPlayer.new()
	_voice_player.volume_db = 2.0
	add_child(_voice_player)
	for cid in character_order:
		_load_voice(String(cid))
	_init_market_histories()
	load_game()
	_check_story_progress(false)
	emit_signal("cash_changed", cash, get_income_per_hour())
	emit_signal("state_updated")


const VoiceDataScript = preload("res://scripts/VoiceData.gd")

func _load_voice(speaker_id: String) -> AudioStream:
	if _audio_cache.has(speaker_id):
		return _audio_cache[speaker_id]
	var stream: AudioStream = null
	var path: String = "res://assets/audio/voice_%s.mp3" % speaker_id
	if ResourceLoader.exists(path):
		var res = load(path)
		if res is AudioStream:
			stream = res
	if stream == null and VoiceDataScript != null:
		stream = VoiceDataScript.get_mp3_stream(speaker_id)
	_audio_cache[speaker_id] = stream
	return stream


func stop_tts() -> void:
	if _voice_player != null and _voice_player.playing:
		_voice_player.stop()
	_current_speaker = ""


func is_speaking(speaker_id: String = "") -> bool:
	if _voice_player == null or not _voice_player.playing:
		return false
	if speaker_id.is_empty():
		return true
	return _current_speaker == speaker_id


func speak_line(speaker_id: String, _text: String = "") -> void:
	if not voice_enabled:
		return
	var stream: AudioStream = _load_voice(speaker_id)
	if stream != null and _voice_player != null:
		_voice_player.stop()
		_voice_player.stream = stream
		_current_speaker = speaker_id
		_voice_player.play()


func get_next_chapter_info() -> Dictionary:
	var nw: float = get_net_worth()
	for i in range(story_chapters.size()):
		var ch: Dictionary = story_chapters[i]
		if float(ch["req_nw"]) > nw:
			var prev_req: float = 0.0
			if i > 0:
				var prev_ch: Dictionary = story_chapters[i - 1]
				prev_req = float(prev_ch["req_nw"])
			var span: float = maxf(float(ch["req_nw"]) - prev_req, 1.0)
			var ratio: float = clampf((nw - prev_req) / span, 0.0, 1.0)
			return {"title": String(ch["title"]), "req": float(ch["req_nw"]), "ratio": ratio, "done": false}
	return {"title": "Ultra Trillionaire Achieved!", "req": 1000000000000.0, "ratio": 1.0, "done": true}


func get_owned_luxury_count() -> int:
	var c: int = 0
	for item in luxury_items:
		if bool(item["owned"]):
			c += 1
	return c


func _init_market_histories() -> void:
	for s in stocks:
		var sh: Array = s["history"]
		if sh.is_empty():
			var p: float = float(s["price"])
			var arr: Array = []
			for i in range(HISTORY_LEN):
				p = maxf(float(s["base"]) * 0.45, p * (1.0 + randf_range(-0.025, 0.028)))
				arr.append(p)
			s["history"] = arr
			s["price"] = float(arr[arr.size() - 1])
	for c in cryptos:
		var ch: Array = c["history"]
		if ch.is_empty():
			var p: float = float(c["price"])
			var arr: Array = []
			for i in range(HISTORY_LEN):
				p = maxf(float(c["base"]) * 0.35, p * (1.0 + randf_range(-0.055, 0.06)))
				arr.append(p)
			c["history"] = arr
			c["price"] = float(arr[arr.size() - 1])


func _process(delta: float) -> void:
	var iph: float = get_income_per_hour()
	if iph > 0.0:
		var earn: float = (iph / 3600.0) * delta
		cash += earn
		total_earned += earn
		emit_signal("cash_changed", cash, iph)

	_market_timer += delta
	if _market_timer >= MARKET_TICK_INTERVAL:
		_market_timer = 0.0
		_tick_markets()
		_check_story_progress(true)

	_save_timer += delta
	if _save_timer >= SAVE_INTERVAL:
		_save_timer = 0.0
		save_game()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_APPLICATION_PAUSED:
		save_game()


func _check_story_progress(announce: bool) -> void:
	var nw: float = get_net_worth()
	var best: int = unlocked_chapter
	for i in range(story_chapters.size()):
		var ch: Dictionary = story_chapters[i]
		if nw >= float(ch["req_nw"]):
			best = i
	if best > unlocked_chapter:
		unlocked_chapter = best
		active_story_idx = best
		if announce:
			var best_ch: Dictionary = story_chapters[best]
			emit_signal("story_unlocked", best)
			emit_signal("toast_requested", "Naya Chapter! %s" % String(best_ch["title"]))
		save_game()


func _tick_markets() -> void:
	for s in stocks:
		var vol: float = float(s["vol"])
		var base_p: float = float(s["base"])
		var cur_p: float = float(s["price"])
		var drift: float = (base_p - cur_p) / maxf(base_p, 0.01) * 0.04
		var next_p: float = maxf(base_p * 0.35, cur_p * (1.0 + drift + randf_range(-vol, vol)))
		s["price"] = snappedf(next_p, 0.01)
		var sh: Array = s["history"]
		sh.append(s["price"])
		if sh.size() > HISTORY_LEN:
			sh.pop_front()

	for c in cryptos:
		var vol: float = float(c["vol"])
		var base_p: float = float(c["base"])
		var cur_p: float = float(c["price"])
		var drift: float = (base_p - cur_p) / maxf(base_p, 0.01) * 0.03
		var next_p: float = maxf(base_p * 0.25, cur_p * (1.0 + drift + randf_range(-vol, vol)))
		c["price"] = snappedf(next_p, 0.01)
		var ch: Array = c["history"]
		ch.append(c["price"])
		if ch.size() > HISTORY_LEN:
			ch.pop_front()

	emit_signal("market_ticked")


func get_tap_value() -> float:
	return roundf(1.0 + pow(float(tap_level), 1.65) * 1.8)


func get_tap_upgrade_cost() -> float:
	return roundf(45.0 * pow(1.48, float(tap_level - 1)))


func tap_card() -> float:
	var gain: float = get_tap_value()
	cash += gain
	total_earned += gain
	total_taps += 1
	_check_story_progress(true)
	emit_signal("cash_changed", cash, get_income_per_hour())
	return gain


func upgrade_tap() -> bool:
	var cost: float = get_tap_upgrade_cost()
	if cash < cost:
		emit_signal("toast_requested", "Card upgrade ke liye %s chahiye!" % format_money(cost))
		return false
	cash -= cost
	tap_level += 1
	emit_signal("toast_requested", "Card Lv.%d! Ab +%s per tap!" % [tap_level, format_money(get_tap_value())])
	speak_line("reky")
	_check_story_progress(true)
	emit_signal("cash_changed", cash, get_income_per_hour())
	emit_signal("state_updated")
	save_game()
	return true


func get_business_upgrade_cost(b: Dictionary) -> float:
	return roundf(float(b["cost"]) * pow(float(b["growth"]), float(b["level"])))


func get_business_income_hr(b: Dictionary) -> float:
	var lvl: int = int(b["level"])
	if lvl <= 0:
		return 0.0
	var milestone_mult: float = pow(1.5, float(floori(float(lvl) / 10.0)))
	return float(b["income_hr"]) * float(lvl) * milestone_mult


func upgrade_business(id: String) -> bool:
	for b in businesses:
		if String(b["id"]) == id:
			if int(b["level"]) >= int(b["max_lvl"]):
				return false
			var cost: float = get_business_upgrade_cost(b)
			if cash < cost:
				emit_signal("toast_requested", "%s ke liye %s chahiye!" % [String(b["name"]), format_money(cost)])
				return false
			cash -= cost
			var was_new: bool = int(b["level"]) == 0
			b["level"] = int(b["level"]) + 1
			if was_new:
				emit_signal("toast_requested", "Shabash Reky! %s khul gaya!" % String(b["name"]))
				speak_line("priya")
			elif int(b["level"]) % 10 == 0:
				emit_signal("toast_requested", "%s Lv.%d! +50%% profit!" % [String(b["name"]), int(b["level"])])
				speak_line("zara")
			_check_story_progress(true)
			emit_signal("state_updated")
			emit_signal("cash_changed", cash, get_income_per_hour())
			save_game()
			return true
	return false


func buy_asset(is_crypto: bool, id: String, qty: int = 1) -> bool:
	var list: Array = cryptos if is_crypto else stocks
	for a in list:
		if String(a["id"]) == id:
			var cost: float = float(a["price"]) * float(qty)
			if cash < cost:
				emit_signal("toast_requested", "%s ke liye %s chahiye!" % [id, format_money(cost)])
				return false
			cash -= cost
			var old_owned: int = int(a["owned"])
			var new_owned: int = old_owned + qty
			a["avg"] = ((float(a["avg"]) * float(old_owned)) + cost) / float(new_owned)
			a["owned"] = new_owned
			emit_signal("toast_requested", "%d %s kharida!" % [qty, id])
			if is_crypto:
				speak_line("ananya")
			else:
				speak_line("priya")
			_check_story_progress(true)
			emit_signal("state_updated")
			emit_signal("cash_changed", cash, get_income_per_hour())
			save_game()
			return true
	return false


func sell_asset(is_crypto: bool, id: String, qty: int = 1) -> bool:
	var list: Array = cryptos if is_crypto else stocks
	for a in list:
		if String(a["id"]) == id:
			var owned: int = int(a["owned"])
			if owned <= 0:
				return false
			var sell_qty: int = mini(qty, owned)
			var gain: float = float(a["price"]) * float(sell_qty)
			cash += gain
			a["owned"] = owned - sell_qty
			if int(a["owned"]) == 0:
				a["avg"] = 0.0
			emit_signal("toast_requested", "%d %s becha: %s!" % [sell_qty, id, format_money(gain)])
			emit_signal("state_updated")
			emit_signal("cash_changed", cash, get_income_per_hour())
			save_game()
			return true
	return false


func buy_property(id: String) -> bool:
	for p in properties:
		if String(p["id"]) == id:
			var cost: float = float(p["price"])
			if cash < cost:
				emit_signal("toast_requested", "%s ke liye %s chahiye!" % [String(p["name"]), format_money(cost)])
				return false
			cash -= cost
			p["owned"] = int(p["owned"]) + 1
			emit_signal("toast_requested", "Nayi property! %s tera hua!" % String(p["name"]))
			speak_line("meera")
			_check_story_progress(true)
			emit_signal("state_updated")
			emit_signal("cash_changed", cash, get_income_per_hour())
			save_game()
			return true
	return false


func buy_luxury(id: String) -> bool:
	for item in luxury_items:
		if String(item["id"]) == id:
			if bool(item["owned"]):
				return false
			var cost: float = float(item["price"])
			if cash < cost:
				emit_signal("toast_requested", "%s ke liye %s chahiye!" % [String(item["name"]), format_money(cost)])
				return false
			cash -= cost
			item["owned"] = true
			emit_signal("toast_requested", "Kya baat hai Reky! %s tera ho gaya!" % String(item["name"]))
			if id == "jet" or id == "island" or id == "helicopter":
				speak_line("nisha")
			else:
				speak_line("kavya")
			_check_story_progress(true)
			emit_signal("state_updated")
			emit_signal("cash_changed", cash, get_income_per_hour())
			save_game()
			return true
	return false


func get_income_per_hour() -> float:
	var total: float = 0.0
	for b in businesses:
		total += get_business_income_hr(b)
	for s in stocks:
		total += float(s["div_hr"]) * float(s["owned"])
	for p in properties:
		total += float(p["rent_hr"]) * float(p["owned"])
	return total


func get_portfolio_value() -> float:
	var total: float = 0.0
	for s in stocks:
		total += float(s["price"]) * float(s["owned"])
	for c in cryptos:
		total += float(c["price"]) * float(c["owned"])
	return total


func get_real_estate_value() -> float:
	var total: float = 0.0
	for p in properties:
		total += float(p["price"]) * float(p["owned"])
	return total


func get_luxury_value() -> float:
	var total: float = 0.0
	for item in luxury_items:
		if bool(item["owned"]):
			total += float(item["price"])
	return total


func get_business_value() -> float:
	var total: float = 0.0
	for b in businesses:
		if int(b["level"]) > 0:
			total += float(b["cost"]) * float(b["level"]) * 1.4
	return total


func get_net_worth() -> float:
	return cash + get_business_value() + get_portfolio_value() + get_real_estate_value() + get_luxury_value()


func get_rank_title() -> String:
	var nw: float = get_net_worth()
	if nw >= 1000000000000.0:
		return "Ultra Trillionaire"
	if nw >= 10000000000.0:
		return "Global Titan"
	if nw >= 1000000000.0:
		return "Billionaire"
	if nw >= 100000000.0:
		return "Centimillionaire"
	if nw >= 1000000.0:
		return "Millionaire"
	if nw >= 50000.0:
		return "Smart Hustler"
	return "Broke Starter"


func format_money(amount: float) -> String:
	var sign_str: String = "-" if amount < 0.0 else ""
	var abs_a: float = absf(amount)
	if abs_a >= 1000000000000.0:
		return "%s$%.2fT" % [sign_str, abs_a / 1000000000000.0]
	if abs_a >= 1000000000.0:
		return "%s$%.2fB" % [sign_str, abs_a / 1000000000.0]
	if abs_a >= 1000000.0:
		return "%s$%.2fM" % [sign_str, abs_a / 1000000.0]
	if abs_a >= 1000.0:
		return "%s$%.1fK" % [sign_str, abs_a / 1000.0]
	return "%s$%.2f" % [sign_str, abs_a] if abs_a < 100.0 else "%s$%d" % [sign_str, roundi(abs_a)]


func save_game() -> void:
	var b_arr: Array = []
	for b in businesses:
		b_arr.append({"id": b["id"], "level": b["level"]})
	var s_arr: Array = []
	for s in stocks:
		s_arr.append({"id": s["id"], "owned": s["owned"], "avg": s["avg"], "price": s["price"]})
	var c_arr: Array = []
	for c in cryptos:
		c_arr.append({"id": c["id"], "owned": c["owned"], "avg": c["avg"], "price": c["price"]})
	var p_arr: Array = []
	for p in properties:
		p_arr.append({"id": p["id"], "owned": p["owned"]})
	var l_arr: Array = []
	for i in luxury_items:
		l_arr.append({"id": i["id"], "owned": i["owned"]})

	var payload: Dictionary = {
		"cash": cash,
		"total_earned": total_earned,
		"total_taps": total_taps,
		"tap_level": tap_level,
		"card_skin": card_skin,
		"unlocked_chapter": unlocked_chapter,
		"active_story_idx": active_story_idx,
		"voice_enabled": voice_enabled,
		"last_saved": Time.get_unix_time_from_system(),
		"businesses": b_arr,
		"stocks": s_arr,
		"cryptos": c_arr,
		"properties": p_arr,
		"luxury": l_arr,
	}
	var f: FileAccess = FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(payload))
		f.close()


func load_game() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var f: FileAccess = FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f == null:
		return
	var parsed = JSON.parse_string(f.get_as_text())
	f.close()
	if typeof(parsed) != TYPE_DICTIONARY:
		return
	var data: Dictionary = parsed

	cash = float(data.get("cash", cash))
	total_earned = float(data.get("total_earned", cash))
	total_taps = int(data.get("total_taps", 0))
	tap_level = int(data.get("tap_level", 1))
	card_skin = int(data.get("card_skin", 0))
	unlocked_chapter = int(data.get("unlocked_chapter", 0))
	active_story_idx = int(data.get("active_story_idx", unlocked_chapter))
	voice_enabled = bool(data.get("voice_enabled", true))

	var sb_list: Array = data.get("businesses", [])
	for sb in sb_list:
		for b in businesses:
			if String(b["id"]) == String(sb.get("id", "")):
				b["level"] = int(sb.get("level", 0))
	var ss_list: Array = data.get("stocks", [])
	for ss in ss_list:
		for s in stocks:
			if String(s["id"]) == String(ss.get("id", "")):
				s["owned"] = int(ss.get("owned", 0))
				s["avg"] = float(ss.get("avg", 0.0))
	var sc_list: Array = data.get("cryptos", [])
	for sc in sc_list:
		for c in cryptos:
			if String(c["id"]) == String(sc.get("id", "")):
				c["owned"] = int(sc.get("owned", 0))
				c["avg"] = float(sc.get("avg", 0.0))
	var sp_list: Array = data.get("properties", [])
	for sp in sp_list:
		for p in properties:
			if String(p["id"]) == String(sp.get("id", "")):
				p["owned"] = int(sp.get("owned", 0))
	var sl_list: Array = data.get("luxury", [])
	for sl in sl_list:
		for item in luxury_items:
			if String(item["id"]) == String(sl.get("id", "")):
				item["owned"] = bool(sl.get("owned", false))

	var last_saved: float = float(data.get("last_saved", 0.0))
	if last_saved > 0.0:
		var elapsed: int = int(clampf(Time.get_unix_time_from_system() - last_saved, 0.0, 28800.0))
		var iph: float = get_income_per_hour()
		if elapsed >= 60 and iph > 0.0:
			var gain: float = (iph / 3600.0) * float(elapsed) * 0.6
			cash += gain
			total_earned += gain
			call_deferred("emit_signal", "offline_earnings_ready", elapsed, gain)


func reset_save() -> void:
	cash = 250.0
	total_earned = 250.0
	total_taps = 0
	tap_level = 1
	card_skin = 0
	unlocked_chapter = 0
	active_story_idx = 0
	for b in businesses:
		b["level"] = 0
	for s in stocks:
		s["owned"] = 0
		s["avg"] = 0.0
	for c in cryptos:
		c["owned"] = 0
		c["avg"] = 0.0
	for p in properties:
		p["owned"] = 0
	for i in luxury_items:
		i["owned"] = false
	save_game()
	emit_signal("toast_requested", "Empire reset! Nayi kahani shuru.")
	emit_signal("state_updated")
	emit_signal("cash_changed", cash, 0.0)
