extends Node

signal cash_changed(new_cash: float, income_per_sec: float)
signal gems_changed(new_gems: int)
signal building_updated(id: String, level: int, unlocked: bool)
signal prestige_completed(prestige_level: int, multiplier: float)
signal offline_earnings_ready(seconds_away: int, amount: float)
signal toast_requested(message: String)
signal combo_changed(multiplier: float)

const SAVE_PATH := "user://skyline_tycoon_save.json"
const SAVE_INTERVAL := 10.0

var cash: float = 150.0
var gems: int = 10
var total_earned: float = 150.0
var prestige_level: int = 0
var prestige_points: int = 0

var combo_count: int = 0
var combo_timer: float = 0.0
var _save_timer: float = 0.0

# 5 3D city plots arranged on the island
var buildings: Array[Dictionary] = [
	{
		"id": "coffee",
		"name": "Artisan Café",
		"base_cost": 50.0,
		"cost_growth": 1.15,
		"base_income": 4.0,
		"tap_bonus": 8.0,
		"manager_cost": 500.0,
		"level": 1,
		"unlocked": true,
		"has_manager": false,
		"pos": Vector3(-5.5, 0.0, -2.5),
		"accent": Color(0.95, 0.56, 0.22),
		"base_color": Color(0.92, 0.88, 0.82),
		"max_tiers": 4,
	},
	{
		"id": "foodtruck",
		"name": "Street Bistro",
		"base_cost": 320.0,
		"cost_growth": 1.16,
		"base_income": 18.0,
		"tap_bonus": 28.0,
		"manager_cost": 2500.0,
		"level": 0,
		"unlocked": false,
		"has_manager": false,
		"pos": Vector3(0.0, 0.0, -4.2),
		"accent": Color(0.24, 0.78, 0.62),
		"base_color": Color(0.2, 0.24, 0.3),
		"max_tiers": 4,
	},
	{
		"id": "tech",
		"name": "Tech Hub",
		"base_cost": 1800.0,
		"cost_growth": 1.17,
		"base_income": 85.0,
		"tap_bonus": 110.0,
		"manager_cost": 14000.0,
		"level": 0,
		"unlocked": false,
		"has_manager": false,
		"pos": Vector3(5.5, 0.0, -2.2),
		"accent": Color(0.26, 0.62, 1.0),
		"base_color": Color(0.16, 0.2, 0.28),
		"max_tiers": 5,
	},
	{
		"id": "hotel",
		"name": "Grand Hotel",
		"base_cost": 12000.0,
		"cost_growth": 1.18,
		"base_income": 460.0,
		"tap_bonus": 520.0,
		"manager_cost": 90000.0,
		"level": 0,
		"unlocked": false,
		"has_manager": false,
		"pos": Vector3(-3.8, 0.0, 3.8),
		"accent": Color(0.95, 0.76, 0.25),
		"base_color": Color(0.24, 0.22, 0.28),
		"max_tiers": 6,
	},
	{
		"id": "tower",
		"name": "Sky Tower",
		"base_cost": 85000.0,
		"cost_growth": 1.2,
		"base_income": 2600.0,
		"tap_bonus": 2800.0,
		"manager_cost": 500000.0,
		"level": 0,
		"unlocked": false,
		"has_manager": false,
		"pos": Vector3(4.0, 0.0, 3.8),
		"accent": Color(0.84, 0.36, 0.96),
		"base_color": Color(0.14, 0.16, 0.24),
		"max_tiers": 7,
	},
]


func _ready() -> void:
	load_game()
	emit_signal("cash_changed", cash, get_total_income_per_sec())
	emit_signal("gems_changed", gems)


func _process(delta: float) -> void:
	var ips := get_total_income_per_sec()
	if ips > 0.0:
		var earned := ips * delta
		cash += earned
		total_earned += earned
		emit_signal("cash_changed", cash, ips)

	if combo_timer > 0.0:
		combo_timer -= delta
		if combo_timer <= 0.0:
			combo_count = 0
			emit_signal("combo_changed", 1.0)

	_save_timer += delta
	if _save_timer >= SAVE_INTERVAL:
		_save_timer = 0.0
		save_game()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_APPLICATION_PAUSED:
		save_game()


func get_prestige_multiplier() -> float:
	return 1.0 + float(prestige_points) * 0.5


func get_combo_multiplier() -> float:
	return 1.0 + minf(float(combo_count) * 0.15, 2.5)


func get_milestone_multiplier(level: int) -> float:
	if level <= 0:
		return 1.0
	var milestones := floori(float(level) / 10.0)
	return pow(2.0, float(milestones))


func get_building_index(id: String) -> int:
	for i in range(buildings.size()):
		if buildings[i]["id"] == id:
			return i
	return -1


func get_upgrade_cost(b: Dictionary) -> float:
	var lvl: int = b["level"]
	return roundf(b["base_cost"] * pow(b["cost_growth"], float(lvl)))


func get_building_income(b: Dictionary) -> float:
	if not b["unlocked"] or b["level"] <= 0:
		return 0.0
	var manager_mult := 1.25 if b["has_manager"] else 1.0
	return b["base_income"] * float(b["level"]) * get_milestone_multiplier(b["level"]) * get_prestige_multiplier() * manager_mult


func get_total_income_per_sec() -> float:
	var total := 0.0
	for b in buildings:
		total += get_building_income(b)
	return total


func tap_building(id: String) -> float:
	var idx := get_building_index(id)
	if idx == -1:
		return 0.0
	var b := buildings[idx]
	if not b["unlocked"]:
		if buy_or_upgrade(id):
			return 0.0
		emit_signal("toast_requested", "Need %s to build %s" % [format_cash(get_upgrade_cost(b)), b["name"]])
		return 0.0

	combo_count = mini(combo_count + 1, 20)
	combo_timer = 2.2
	var combo_mult := get_combo_multiplier()
	emit_signal("combo_changed", combo_mult)

	var gain: float = (b["tap_bonus"] * maxf(1.0, float(b["level"]) * 0.65)) * get_prestige_multiplier() * combo_mult
	cash += gain
	total_earned += gain
	emit_signal("cash_changed", cash, get_total_income_per_sec())
	return gain


func buy_or_upgrade(id: String) -> bool:
	var idx := get_building_index(id)
	if idx == -1:
		return false
	var b := buildings[idx]
	var cost := get_upgrade_cost(b)
	if cash < cost:
		return false

	cash -= cost
	var was_locked := not bool(b["unlocked"])
	b["unlocked"] = true
	b["level"] = int(b["level"]) + 1
	buildings[idx] = b

	if was_locked:
		gems += 3
		emit_signal("gems_changed", gems)
		emit_signal("toast_requested", "Built %s! +3 Gems" % b["name"])
	elif int(b["level"]) % 10 == 0:
		gems += 5
		emit_signal("gems_changed", gems)
		emit_signal("toast_requested", "%s Lv.%d Milestone! 2x Income" % [b["name"], b["level"]])

	emit_signal("building_updated", id, b["level"], true)
	emit_signal("cash_changed", cash, get_total_income_per_sec())
	save_game()
	return true


func hire_manager(id: String) -> bool:
	var idx := get_building_index(id)
	if idx == -1:
		return false
	var b := buildings[idx]
	if not b["unlocked"] or b["has_manager"]:
		return false
	var cost: float = b["manager_cost"]
	if cash < cost:
		emit_signal("toast_requested", "Need %s for manager" % format_cash(cost))
		return false

	cash -= cost
	b["has_manager"] = true
	buildings[idx] = b
	emit_signal("building_updated", id, b["level"], true)
	emit_signal("cash_changed", cash, get_total_income_per_sec())
	emit_signal("toast_requested", "%s Manager Hired (+25% Income)" % b["name"])
	save_game()
	return true


func get_pending_prestige_points() -> int:
	if total_earned < 150000.0:
		return 0
	return maxi(0, floori(sqrt(total_earned / 50000.0)) - prestige_points)


func do_prestige() -> bool:
	var gain := get_pending_prestige_points()
	if gain <= 0:
		emit_signal("toast_requested", "Earn more cash to unlock Prestige!")
		return false

	prestige_points += gain
	prestige_level += 1
	gems += 15
	cash = 200.0 * get_prestige_multiplier()

	for i in range(buildings.size()):
		var b := buildings[i]
		b["unlocked"] = (i == 0)
		b["level"] = 1 if i == 0 else 0
		b["has_manager"] = false
		buildings[i] = b
		emit_signal("building_updated", b["id"], b["level"], b["unlocked"])

	emit_signal("gems_changed", gems)
	emit_signal("prestige_completed", prestige_level, get_prestige_multiplier())
	emit_signal("cash_changed", cash, get_total_income_per_sec())
	emit_signal("toast_requested", "Prestige! Permanent %.1fx Multiplier" % get_prestige_multiplier())
	save_game()
	return true


func format_cash(amount: float) -> String:
	if amount >= 1_000_000_000_000.0:
		return "$%.2fT" % (amount / 1_000_000_000_000.0)
	if amount >= 1_000_000_000.0:
		return "$%.2fB" % (amount / 1_000_000_000.0)
	if amount >= 1_000_000.0:
		return "$%.2fM" % (amount / 1_000_000.0)
	if amount >= 1_000.0:
		return "$%.1fK" % (amount / 1_000.0)
	return "$%d" % roundi(amount)


func save_game() -> void:
	var b_state: Array[Dictionary] = []
	for b in buildings:
		b_state.append({
			"id": b["id"],
			"level": b["level"],
			"unlocked": b["unlocked"],
			"has_manager": b["has_manager"],
		})
	var payload := {
		"cash": cash,
		"gems": gems,
		"total_earned": total_earned,
		"prestige_level": prestige_level,
		"prestige_points": prestige_points,
		"last_saved": Time.get_unix_time_from_system(),
		"buildings": b_state,
	}
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(payload))
		file.close()


func load_game() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if not file:
		return
	var raw := file.get_as_text()
	file.close()
	var data = JSON.parse_string(raw)
	if typeof(data) != TYPE_DICTIONARY:
		return

	cash = float(data.get("cash", 150.0))
	gems = int(data.get("gems", 10))
	total_earned = float(data.get("total_earned", cash))
	prestige_level = int(data.get("prestige_level", 0))
	prestige_points = int(data.get("prestige_points", 0))

	if data.has("buildings") and typeof(data["buildings"]) == TYPE_ARRAY:
		for saved_b in data["buildings"]:
			if typeof(saved_b) != TYPE_DICTIONARY:
				continue
			var idx := get_building_index(str(saved_b.get("id", "")))
			if idx != -1:
				var b := buildings[idx]
				b["level"] = int(saved_b.get("level", b["level"]))
				b["unlocked"] = bool(saved_b.get("unlocked", b["unlocked"]))
				b["has_manager"] = bool(saved_b.get("has_manager", false))
				buildings[idx] = b

	var last_saved := float(data.get("last_saved", 0.0))
	if last_saved > 0.0:
		var elapsed := int(clampf(Time.get_unix_time_from_system() - last_saved, 0.0, 28800.0)) # cap 8h
		var ips := get_total_income_per_sec()
		if elapsed >= 60 and ips > 0.0:
			var offline_gain := ips * float(elapsed) * 0.5
			cash += offline_gain
			total_earned += offline_gain
			call_deferred("emit_signal", "offline_earnings_ready", elapsed, offline_gain)
