extends Node

signal state_updated()
signal market_ticked()
signal cash_changed(new_cash: float, income_per_hour: float)
signal offline_earnings_ready(seconds_away: int, amount: float)
signal toast_requested(message: String)
signal story_unlocked(chapter_idx: int)

const SAVE_PATH := "user://richlife_empire_save.json"
const SAVE_INTERVAL := 10.0
const MARKET_TICK_INTERVAL := 2.0
const HISTORY_LEN := 28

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

# 7 Unique Characters — ONLY Reky (MC) is male; all 6 partners are glamorous female characters
# Each character has a unique Android TTS voice profile (pitch, rate, preferred gender, voice pool index)
var character_order: Array[String] = ["reky", "priya", "ananya", "meera", "kavya", "zara", "nisha"]

var characters: Dictionary = {
	"reky": {"name": "Reky", "role": "MC Hero", "pitch": 0.96, "rate": 1.04, "prefer": "male", "vidx": 0},
	"priya": {"name": "Priya", "role": "CFO & Co-Founder", "pitch": 1.18, "rate": 1.04, "prefer": "female", "vidx": 0},
	"ananya": {"name": "Ananya", "role": "Crypto Genius", "pitch": 1.32, "rate": 1.14, "prefer": "female", "vidx": 1},
	"meera": {"name": "Meera", "role": "Real Estate Queen", "pitch": 1.10, "rate": 0.95, "prefer": "female", "vidx": 2},
	"kavya": {"name": "Kavya", "role": "Fashion Director", "pitch": 1.38, "rate": 1.09, "prefer": "female", "vidx": 3},
	"zara": {"name": "Zara", "role": "VC Tycoon", "pitch": 0.98, "rate": 0.91, "prefer": "female", "vidx": 4},
	"nisha": {"name": "Nisha", "role": "Luxury Host", "pitch": 1.24, "rate": 0.90, "prefer": "female", "vidx": 5},
}

var sample_lines: Dictionary = {
	"reky": "Yaar, jeb mein sirf $250 hain... par sapna Trillionaire banne ka hai!",
	"priya": "Smart investment karo Reky, paisa double hoga!",
	"ananya": "OMG Reky! Market spike hone wala hai—Crypto mein jump maaro!",
	"meera": "Skyline ke sabse hot towers ab tumhare naam hone wale hain.",
	"kavya": "Oh Reky, tu toh star ban gaya! Har party mein tera naam hai, baby!",
	"zara": "Billionaire club mein welcome, Reky. Ab main tumhare side hoon.",
	"nisha": "Welcome Mr. Reky! Aapka Private Jet aur Island ready hai.",
}

var story_chapters: Array[Dictionary] = [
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

var businesses: Array[Dictionary] = [
	{"id": "retail", "name": "City Retail Store", "cat": "Retail", "cost": 150.0, "growth": 1.18, "income_hr": 180.0, "level": 0, "max_lvl": 50, "color": Color(0.22, 0.74, 0.97)},
	{"id": "cafe", "name": "Artisan Bistro", "cat": "Food", "cost": 650.0, "growth": 1.19, "income_hr": 620.0, "level": 0, "max_lvl": 50, "color": Color(0.98, 0.57, 0.24)},
	{"id": "taxi", "name": "Metro Taxi Fleet", "cat": "Transport", "cost": 2800.0, "growth": 1.20, "income_hr": 2400.0, "level": 0, "max_lvl": 50, "color": Color(0.98, 0.80, 0.22)},
	{"id": "construction", "name": "Apex Construction", "cat": "Builder", "cost": 14000.0, "growth": 1.21, "income_hr": 11500.0, "level": 0, "max_lvl": 50, "color": Color(0.20, 0.83, 0.60)},
	{"id": "it", "name": "NovaTech IT Studio", "cat": "Tech", "cost": 65000.0, "growth": 1.22, "income_hr": 52000.0, "level": 0, "max_lvl": 50, "color": Color(0.42, 0.54, 1.0)},
	{"id": "bank", "name": "Sovereign Bank", "cat": "Finance", "cost": 380000.0, "growth": 1.23, "income_hr": 290000.0, "level": 0, "max_lvl": 50, "color": Color(0.95, 0.72, 0.25)},
	{"id": "airline", "name": "SkyLine Airlines", "cat": "Aviation", "cost": 2400000.0, "growth": 1.24, "income_hr": 1850000.0, "level": 0, "max_lvl": 50, "color": Color(0.82, 0.40, 0.98)},
]

var stocks: Array[Dictionary] = [
	{"id": "AURA", "name": "Aura Motors", "price": 42.5, "base": 42.5, "div_hr": 0.45, "vol": 0.045, "owned": 0, "avg": 0.0, "history": []},
	{"id": "NXTQ", "name": "NexTech Cloud", "price": 118.0, "base": 118.0, "div_hr": 1.10, "vol": 0.055, "owned": 0, "avg": 0.0, "history": []},
	{"id": "GLBX", "name": "Global Energy", "price": 64.0, "base": 64.0, "div_hr": 0.75, "vol": 0.035, "owned": 0, "avg": 0.0, "history": []},
	{"id": "VLTB", "name": "Vault Banking", "price": 215.0, "base": 215.0, "div_hr": 2.40, "vol": 0.030, "owned": 0, "avg": 0.0, "history": []},
]

var cryptos: Array[Dictionary] = [
	{"id": "BTCX", "name": "BitCore", "price": 2450.0, "base": 2450.0, "vol": 0.09, "owned": 0, "avg": 0.0, "history": []},
	{"id": "ETHX", "name": "EtherFlow", "price": 420.0, "base": 420.0, "vol": 0.11, "owned": 0, "avg": 0.0, "history": []},
	{"id": "SOLX", "name": "SolPulse", "price": 58.0, "base": 58.0, "vol": 0.14, "owned": 0, "avg": 0.0, "history": []},
]

var properties: Array[Dictionary] = [
	{"id": "apt", "name": "Studio Apartment", "price": 4500.0, "rent_hr": 260.0, "owned": 0, "city": "Downtown"},
	{"id": "condo", "name": "Skyline Condo", "price": 28000.0, "rent_hr": 1750.0, "owned": 0, "city": "Bayfront"},
	{"id": "villa", "name": "Palm Resort Villa", "price": 165000.0, "rent_hr": 11200.0, "owned": 0, "city": "Coastal"},
	{"id": "plaza", "name": "Commercial Plaza", "price": 980000.0, "rent_hr": 72000.0, "owned": 0, "city": "Financial"},
	{"id": "tower", "name": "Grand Signature Tower", "price": 6500000.0, "rent_hr": 520000.0, "owned": 0, "city": "Metro Core"},
]

var luxury_items: Array[Dictionary] = [
	{"id": "sedan", "name": "Executive Sedan", "cat": "Car", "price": 3200.0, "owned": false, "color": Color(0.58, 0.64, 0.72)},
	{"id": "sport", "name": "V12 Hyper Coupe", "cat": "Car", "price": 75000.0, "owned": false, "color": Color(0.94, 0.27, 0.27)},
	{"id": "penthouse", "name": "Glass Penthouse", "cat": "Home", "price": 420000.0, "owned": false, "color": Color(0.96, 0.73, 0.24)},
	{"id": "yacht", "name": "Super Yacht 180ft", "cat": "Marine", "price": 2800000.0, "owned": false, "color": Color(0.22, 0.74, 0.97)},
	{"id": "jet", "name": "Private Gulf Jet", "cat": "Aviation", "price": 15000000.0, "owned": false, "color": Color(0.65, 0.55, 0.98)},
	{"id": "island", "name": "Private Emerald Island", "cat": "Estate", "price": 95000000.0, "owned": false, "color": Color(0.16, 0.84, 0.58)},
]


func _ready() -> void:
	randomize()
	_init_market_histories()
	load_game()
	_check_story_progress(false)
	emit_signal("cash_changed", cash, get_income_per_hour())
	emit_signal("state_updated")


func speak_line(speaker_id: String, text: String) -> void:
	if not voice_enabled or text.is_empty():
		return
	var ch: Dictionary = characters.get(speaker_id, characters["reky"])
	var voices_hi := DisplayServer.tts_get_voices_for_language("hi")
	var voices_en := DisplayServer.tts_get_voices_for_language("en")
	var pool: PackedStringArray = voices_hi if voices_hi.size() > 0 else voices_en
	var voice_id := ""
	if pool.size() > 0:
		var idx := 0
		if ch["prefer"] == "female":
			idx = (1 + int(ch.get("vidx", 0))) % pool.size()
		else:
			idx = 0
		voice_id = pool[idx]
	DisplayServer.tts_stop()
	if voice_id != "":
		DisplayServer.tts_speak(text, voice_id, 92, float(ch["pitch"]), float(ch["rate"]))


func _init_market_histories() -> void:
	for s in stocks:
		if s["history"].is_empty():
			var p: float = s["price"]
			var arr: Array[float] = []
			for i in range(HISTORY_LEN):
				p = maxf(s["base"] * 0.45, p * (1.0 + randf_range(-0.025, 0.028)))
				arr.append(p)
			s["history"] = arr
			s["price"] = arr[arr.size() - 1]
	for c in cryptos:
		if c["history"].is_empty():
			var p: float = c["price"]
			var arr: Array[float] = []
			for i in range(HISTORY_LEN):
				p = maxf(c["base"] * 0.35, p * (1.0 + randf_range(-0.055, 0.06)))
				arr.append(p)
			c["history"] = arr
			c["price"] = arr[arr.size() - 1]


func _process(delta: float) -> void:
	var iph := get_income_per_hour()
	if iph > 0.0:
		var earn := (iph / 3600.0) * delta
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
	var nw := get_net_worth()
	var best := unlocked_chapter
	for i in range(story_chapters.size()):
		if nw >= float(story_chapters[i]["req_nw"]):
			best = i
	if best > unlocked_chapter:
		unlocked_chapter = best
		active_story_idx = best
		if announce:
			emit_signal("story_unlocked", best)
			emit_signal("toast_requested", "Naya Chapter! %s" % story_chapters[best]["title"])
		save_game()


func get_character_stage() -> int:
	var nw := get_net_worth()
	if nw >= 1_000_000_000_000.0:
		return 4
	if nw >= 1_000_000_000.0:
		return 3
	if nw >= 1_000_000.0:
		return 2
	if nw >= 50_000.0:
		return 1
	return 0


func _tick_markets() -> void:
	for s in stocks:
		var vol: float = s["vol"]
		var drift := (s["base"] - s["price"]) / s["base"] * 0.04
		var next_p := maxf(s["base"] * 0.35, s["price"] * (1.0 + drift + randf_range(-vol, vol)))
		s["price"] = snappedf(next_p, 0.01)
		s["history"].append(s["price"])
		if s["history"].size() > HISTORY_LEN:
			s["history"].pop_front()

	for c in cryptos:
		var vol: float = c["vol"]
		var drift := (c["base"] - c["price"]) / c["base"] * 0.03
		var next_p := maxf(c["base"] * 0.25, c["price"] * (1.0 + drift + randf_range(-vol, vol)))
		c["price"] = snappedf(next_p, 0.01)
		c["history"].append(c["price"])
		if c["history"].size() > HISTORY_LEN:
			c["history"].pop_front()

	emit_signal("market_ticked")


func get_tap_value() -> float:
	return roundf(1.0 + pow(float(tap_level), 1.65) * 1.8)


func get_tap_upgrade_cost() -> float:
	return roundf(45.0 * pow(1.48, float(tap_level - 1)))


func tap_card() -> float:
	var gain := get_tap_value()
	cash += gain
	total_earned += gain
	total_taps += 1
	_check_story_progress(true)
	emit_signal("cash_changed", cash, get_income_per_hour())
	return gain


func upgrade_tap() -> bool:
	var cost := get_tap_upgrade_cost()
	if cash < cost:
		emit_signal("toast_requested", "Card upgrade ke liye %s chahiye!" % format_money(cost))
		return false
	cash -= cost
	tap_level += 1
	emit_signal("toast_requested", "Card Lv.%d! Ab +%s per tap!" % [tap_level, format_money(get_tap_value())])
	speak_line("reky", "Nice! Ab har tap pe aur zyada paisa!")
	_check_story_progress(true)
	emit_signal("cash_changed", cash, get_income_per_hour())
	emit_signal("state_updated")
	save_game()
	return true


func get_business_upgrade_cost(b: Dictionary) -> float:
	return roundf(b["cost"] * pow(b["growth"], float(b["level"])))


func get_business_income_hr(b: Dictionary) -> float:
	if int(b["level"]) <= 0:
		return 0.0
	var milestone_mult := pow(1.5, float(floori(float(b["level"]) / 10.0)))
	return b["income_hr"] * float(b["level"]) * milestone_mult


func upgrade_business(id: String) -> bool:
	for b in businesses:
		if b["id"] == id:
			if int(b["level"]) >= int(b["max_lvl"]):
				return false
			var cost := get_business_upgrade_cost(b)
			if cash < cost:
				emit_signal("toast_requested", "%s ke liye %s chahiye!" % [b["name"], format_money(cost)])
				return false
			cash -= cost
			var was_new := int(b["level"]) == 0
			b["level"] = int(b["level"]) + 1
			if was_new:
				emit_signal("toast_requested", "Shabash Reky! %s khul gaya!" % b["name"])
				speak_line("priya", "Amazing Reky! Tumhara %s launch ho gaya!" % b["name"])
			elif int(b["level"]) % 10 == 0:
				emit_signal("toast_requested", "%s Lv.%d! +50%% profit!" % [b["name"], b["level"]])
				speak_line("zara", "Smart scaling, Reky. %s ab level %d pe hai." % [b["name"], b["level"]])
			_check_story_progress(true)
			emit_signal("state_updated")
			emit_signal("cash_changed", cash, get_income_per_hour())
			save_game()
			return true
	return false


func buy_asset(is_crypto: bool, id: String, qty: int = 1) -> bool:
	var list := cryptos if is_crypto else stocks
	for a in list:
		if a["id"] == id:
			var cost := float(a["price"]) * float(qty)
			if cash < cost:
				emit_signal("toast_requested", "%s ke liye %s chahiye!" % [id, format_money(cost)])
				return false
			cash -= cost
			var old_owned: int = int(a["owned"])
			var new_owned := old_owned + qty
			a["avg"] = ((float(a["avg"]) * float(old_owned)) + cost) / float(new_owned)
			a["owned"] = new_owned
			emit_signal("toast_requested", "%d %s kharida!" % [qty, id])
			if is_crypto:
				speak_line("ananya", "Woohoo Reky! %s moon pe jaane wala hai!" % id)
			else:
				speak_line("priya", "Smart move Reky! %s portfolio mein add ho gaya." % id)
			_check_story_progress(true)
			emit_signal("state_updated")
			emit_signal("cash_changed", cash, get_income_per_hour())
			save_game()
			return true
	return false


func sell_asset(is_crypto: bool, id: String, qty: int = 1) -> bool:
	var list := cryptos if is_crypto else stocks
	for a in list:
		if a["id"] == id:
			var owned: int = int(a["owned"])
			if owned <= 0:
				return false
			var sell_qty := mini(qty, owned)
			var gain := float(a["price"]) * float(sell_qty)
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
		if p["id"] == id:
			var cost: float = p["price"]
			if cash < cost:
				emit_signal("toast_requested", "%s ke liye %s chahiye!" % [p["name"], format_money(cost)])
				return false
			cash -= cost
			p["owned"] = int(p["owned"]) + 1
			emit_signal("toast_requested", "Nayi property! %s tera hua!" % p["name"])
			speak_line("meera", "Impressive Reky. %s ab tumhari skyline ka hissa hai." % p["name"])
			_check_story_progress(true)
			emit_signal("state_updated")
			emit_signal("cash_changed", cash, get_income_per_hour())
			save_game()
			return true
	return false


func buy_luxury(id: String) -> bool:
	for item in luxury_items:
		if item["id"] == id:
			if bool(item["owned"]):
				return false
			var cost: float = item["price"]
			if cash < cost:
				emit_signal("toast_requested", "%s ke liye %s chahiye!" % [item["name"], format_money(cost)])
				return false
			cash -= cost
			item["owned"] = true
			emit_signal("toast_requested", "Kya baat hai Reky! %s tera ho gaya!" % item["name"])
			if id == "jet" or id == "island":
				speak_line("nisha", "Welcome Mr. Reky! Aapka %s ready hai." % item["name"])
			else:
				speak_line("kavya", "So hot, Reky! %s pe tu superstar lagega!" % item["name"])
			_check_story_progress(true)
			emit_signal("state_updated")
			emit_signal("cash_changed", cash, get_income_per_hour())
			save_game()
			return true
	return false


func get_income_per_hour() -> float:
	var total := 0.0
	for b in businesses:
		total += get_business_income_hr(b)
	for s in stocks:
		total += float(s["div_hr"]) * float(s["owned"])
	for p in properties:
		total += float(p["rent_hr"]) * float(p["owned"])
	return total


func get_portfolio_value() -> float:
	var total := 0.0
	for s in stocks:
		total += float(s["price"]) * float(s["owned"])
	for c in cryptos:
		total += float(c["price"]) * float(c["owned"])
	return total


func get_real_estate_value() -> float:
	var total := 0.0
	for p in properties:
		total += float(p["price"]) * float(p["owned"])
	return total


func get_luxury_value() -> float:
	var total := 0.0
	for item in luxury_items:
		if bool(item["owned"]):
			total += float(item["price"])
	return total


func get_business_value() -> float:
	var total := 0.0
	for b in businesses:
		if int(b["level"]) > 0:
			total += float(b["cost"]) * float(b["level"]) * 1.4
	return total


func get_net_worth() -> float:
	return cash + get_business_value() + get_portfolio_value() + get_real_estate_value() + get_luxury_value()


func get_rank_title() -> String:
	var nw := get_net_worth()
	if nw >= 1_000_000_000_000.0:
		return "Ultra Trillionaire"
	if nw >= 10_000_000_000.0:
		return "Global Titan"
	if nw >= 1_000_000_000.0:
		return "Billionaire"
	if nw >= 100_000_000.0:
		return "Centimillionaire"
	if nw >= 1_000_000.0:
		return "Millionaire"
	if nw >= 50_000.0:
		return "Smart Hustler"
	return "Broke Starter"


func format_money(amount: float) -> String:
	var sign_str := "-" if amount < 0.0 else ""
	var abs_a := absf(amount)
	if abs_a >= 1_000_000_000_000.0:
		return "%s$%.2fT" % [sign_str, abs_a / 1_000_000_000_000.0]
	if abs_a >= 1_000_000_000.0:
		return "%s$%.2fB" % [sign_str, abs_a / 1_000_000_000.0]
	if abs_a >= 1_000_000.0:
		return "%s$%.2fM" % [sign_str, abs_a / 1_000_000.0]
	if abs_a >= 1_000.0:
		return "%s$%.1fK" % [sign_str, abs_a / 1_000.0]
	return "%s$%.2f" % [sign_str, abs_a] if abs_a < 100.0 else "%s$%d" % [sign_str, roundi(abs_a)]


func save_game() -> void:
	var payload := {
		"cash": cash,
		"total_earned": total_earned,
		"total_taps": total_taps,
		"tap_level": tap_level,
		"card_skin": card_skin,
		"unlocked_chapter": unlocked_chapter,
		"active_story_idx": active_story_idx,
		"voice_enabled": voice_enabled,
		"last_saved": Time.get_unix_time_from_system(),
		"businesses": businesses.map(func(b): return {"id": b["id"], "level": b["level"]}),
		"stocks": stocks.map(func(s): return {"id": s["id"], "owned": s["owned"], "avg": s["avg"], "price": s["price"]}),
		"cryptos": cryptos.map(func(c): return {"id": c["id"], "owned": c["owned"], "avg": c["avg"], "price": c["price"]}),
		"properties": properties.map(func(p): return {"id": p["id"], "owned": p["owned"]}),
		"luxury": luxury_items.map(func(i): return {"id": i["id"], "owned": i["owned"]}),
	}
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(payload))
		f.close()


func load_game() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if not f:
		return
	var data = JSON.parse_string(f.get_as_text())
	f.close()
	if typeof(data) != TYPE_DICTIONARY:
		return

	cash = float(data.get("cash", cash))
	total_earned = float(data.get("total_earned", cash))
	total_taps = int(data.get("total_taps", 0))
	tap_level = int(data.get("tap_level", 1))
	card_skin = int(data.get("card_skin", 0))
	unlocked_chapter = int(data.get("unlocked_chapter", 0))
	active_story_idx = int(data.get("active_story_idx", unlocked_chapter))
	voice_enabled = bool(data.get("voice_enabled", true))

	for sb in data.get("businesses", []):
		for b in businesses:
			if b["id"] == sb.get("id", ""):
				b["level"] = int(sb.get("level", 0))
	for ss in data.get("stocks", []):
		for s in stocks:
			if s["id"] == ss.get("id", ""):
				s["owned"] = int(ss.get("owned", 0))
				s["avg"] = float(ss.get("avg", 0.0))
	for sc in data.get("cryptos", []):
		for c in cryptos:
			if c["id"] == sc.get("id", ""):
				c["owned"] = int(sc.get("owned", 0))
				c["avg"] = float(sc.get("avg", 0.0))
	for sp in data.get("properties", []):
		for p in properties:
			if p["id"] == sp.get("id", ""):
				p["owned"] = int(sp.get("owned", 0))
	for sl in data.get("luxury", []):
		for item in luxury_items:
			if item["id"] == sl.get("id", ""):
				item["owned"] = bool(sl.get("owned", false))

	var last_saved := float(data.get("last_saved", 0.0))
	if last_saved > 0.0:
		var elapsed := int(clampf(Time.get_unix_time_from_system() - last_saved, 0.0, 28800.0))
		var iph := get_income_per_hour()
		if elapsed >= 60 and iph > 0.0:
			var gain := (iph / 3600.0) * float(elapsed) * 0.6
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
