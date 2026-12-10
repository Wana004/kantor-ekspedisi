extends Node
## Autoload "GameState": semua data permainan, simulasi satu hari kerja,
## aksi pemain (rekrut, latih, pecat, dll.) dan simpan/muat progres.

signal changed

const SAVE_PATH := "user://save_warung.json"

var started: bool = false
var game_over: bool = false
var company_name: String = "Kilat Express"
var office_id: String = ""
var money: int = 0
var rating: float = 3.0
var day: int = 1
var next_id: int = 1
var employees: Array = []
var applicants: Array = []
var vehicles: Array = []
var next_vid: int = 1
var level: int = 1
var stock: Dictionary = {}
var stock_incoming: Dictionary = {}
var stock_spent_today: int = 0
var stories_seen: Array = []
var history: Array = []
var last_report: Dictionary = {}

var rng := RandomNumberGenerator.new()


func _ready() -> void:
	rng.randomize()


# ---------------------------------------------------------------- permainan baru

func new_game(office: String, cname: String) -> void:
	rng.randomize()
	started = true
	game_over = false
	var clean: String = cname.strip_edges()
	company_name = clean if clean != "" else "Warung Berkah"
	office_id = office
	money = GameData.START_MONEY
	rating = GameData.START_RATING
	day = 1
	level = 1
	next_id = 1
	employees = []
	applicants = []
	vehicles = []
	next_vid = 1
	history = []
	stories_seen = []
	last_report = {}
	stock_spent_today = 0
	stock = {}
	stock_incoming = {}
	for cat in GameData.STOCK_ORDER:
		stock[cat] = GameData.START_STOCK
		stock_incoming[cat] = 0
	_add_vehicle("moto")
	employees.append(_make_employee(3, 6, "kasir"))
	save_game()
	changed.emit()


func office() -> Dictionary:
	return GameData.OFFICES[office_id]


func slots_total() -> int:
	var o: Dictionary = office()
	return int(o["slots"]) + GameData.extra_slots(level)


func parking_total() -> int:
	var o: Dictionary = office()
	return int(o["park"]) + GameData.extra_park(level)


# ---------------------------------------------------------------- stok dan upgrade

func shelf_cap() -> int:
	return GameData.shelf_cap(level)


func stock_of(cat: String) -> int:
	return int(stock.get(cat, 0))


func incoming_of(cat: String) -> int:
	return int(stock_incoming.get(cat, 0))


func stock_total() -> int:
	var t: int = 0
	for cat in GameData.STOCK_ORDER:
		t += stock_of(cat)
	return t


func order_stock(cat: String, qty: int) -> String:
	if not GameData.STOCK.has(cat) or qty <= 0:
		return "Pesanan tidak valid."
	var free: int = shelf_cap() - stock_of(cat) - incoming_of(cat)
	if free <= 0:
		return "Rak %s sudah penuh. Naikkan level warung untuk rak lebih besar." % str(GameData.STOCK[cat]["name"])
	if qty > free:
		return "Tempat di rak hanya cukup untuk %d barang lagi." % free
	var cost: int = qty * int(GameData.STOCK[cat]["cost"])
	if money < cost:
		return "Uang tidak cukup untuk belanja %s." % UI.rp(cost)
	money -= cost
	stock_spent_today += cost
	stock_incoming[cat] = incoming_of(cat) + qty
	_commit()
	return ""


func next_upgrade() -> Dictionary:
	return GameData.upgrade_for(level + 1)


func buy_upgrade() -> String:
	if level >= GameData.MAX_LEVEL:
		return "Warungmu sudah level maksimal."
	var u: Dictionary = next_upgrade()
	var cost: int = int(u["cost"])
	if money < cost:
		return "Uang belum cukup. Butuh %s." % UI.rp(cost)
	money -= cost
	level += 1
	if level == 5:
		rating = minf(5.0, rating + 0.2)
	_commit()
	return ""


func story_seen(l: int) -> bool:
	return stories_seen.has(l)


func mark_story_seen(l: int) -> void:
	if not stories_seen.has(l):
		stories_seen.append(l)
		save_game()


func expected_customers() -> int:
	var o: Dictionary = office()
	return roundi(float(o["walkin"]) * (0.7 + 0.1 * rating) * GameData.customer_mult(level))


# ---------------------------------------------------------------- kendaraan

func _add_vehicle(type: String) -> void:
	vehicles.append({"id": next_vid, "type": type})
	next_vid += 1


func sell_value(v: Dictionary) -> int:
	var price: int = int(GameData.VEHICLES[str(v["type"])]["price"])
	return roundi(float(price) * GameData.SELL_RATIO)


func buy_vehicle(type: String) -> String:
	if not GameData.VEHICLES.has(type):
		return "Kendaraan tidak dikenal."
	if vehicles.size() >= parking_total():
		return "Tempat parkir penuh (maksimal %d kendaraan di kantor ini). Jual salah satu dulu." % parking_total()
	var price: int = int(GameData.VEHICLES[type]["price"])
	if money < price:
		return "Uang tidak cukup untuk membeli kendaraan ini."
	money -= price
	_add_vehicle(type)
	_commit()
	return ""


func sell_vehicle(id: int) -> String:
	for i in range(vehicles.size()):
		if int(vehicles[i]["id"]) == id:
			money += sell_value(vehicles[i])
			vehicles.remove_at(i)
			_commit()
			return ""
	return "Kendaraan tidak ditemukan."


func couriers_of(list: Array) -> Array:
	var result: Array = []
	for e in list:
		if e["pos"] == "kurir":
			result.append(e)
	return result


## Pasangan kurir + kendaraan untuk tampilan (semua kurir, termasuk yang istirahat).
func fleet_pairs() -> Array:
	return GameData.assign_fleet(couriers_of(employees), vehicles)


# ---------------------------------------------------------------- karyawan

func _random_name() -> String:
	var first: String = GameData.FIRST_NAMES[rng.randi_range(0, GameData.FIRST_NAMES.size() - 1)]
	var last: String = GameData.LAST_NAMES[rng.randi_range(0, GameData.LAST_NAMES.size() - 1)]
	return first + " " + last


func _random_traits() -> Array:
	var keys: Array = GameData.TRAITS.keys()
	var count: int = 1 if rng.randf() < 0.65 else 2
	var result: Array = []
	while result.size() < count:
		var t: String = keys[rng.randi_range(0, keys.size() - 1)]
		if not result.has(t):
			result.append(t)
	return result


func _make_employee(lo: int, hi: int, pos: String) -> Dictionary:
	var s: int = rng.randi_range(lo, hi)
	var c: int = rng.randi_range(lo, hi)
	var f: int = rng.randi_range(lo, hi)
	var e: Dictionary = {
		"id": next_id,
		"name": _random_name(),
		"speed": s,
		"care": c,
		"friendly": f,
		"stamina": 100.0,
		"loyalty": 70.0,
		"wage": GameData.market_wage(s, c, f),
		"pos": pos,
		"traits": _random_traits(),
		"rest": false,
		"days": 0,
	}
	next_id += 1
	return e


func find_employee(id: int) -> Dictionary:
	for e in employees:
		if int(e["id"]) == id:
			return e
	return {}


func _remove_employee(id: int) -> void:
	for i in range(employees.size()):
		if int(employees[i]["id"]) == id:
			employees.remove_at(i)
			return


func _trait_product(e: Dictionary, key: String) -> float:
	var result: float = 1.0
	for t in e["traits"]:
		var info: Dictionary = GameData.TRAITS[t]
		result *= float(info[key])
	return result


func _trait_sum(e: Dictionary, key: String) -> float:
	var result: float = 0.0
	for t in e["traits"]:
		var info: Dictionary = GameData.TRAITS[t]
		result += float(info[key])
	return result


func _trait_max(e: Dictionary, key: String) -> float:
	var result: float = 0.0
	for t in e["traits"]:
		var info: Dictionary = GameData.TRAITS[t]
		result = maxf(result, float(info[key]))
	return result


func eff_care(e: Dictionary) -> float:
	return clampf(float(e["care"]) + _trait_sum(e, "care_add"), 1.0, 12.0)


func eff_friendly(e: Dictionary) -> float:
	return clampf(float(e["friendly"]) + _trait_sum(e, "friendly_add"), 1.0, 12.0)


func stamina_mult(e: Dictionary) -> float:
	var st: float = float(e["stamina"])
	if st < 30.0:
		return 0.6
	if st < 60.0:
		return 0.85
	return 1.0


## Kapasitas tim (daftar karyawan yang bekerja).
func _team_numbers(working: Array) -> Dictionary:
	var leaders: int = 0
	for e in working:
		if e["traits"].has("Pemimpin"):
			leaders += 1
	var leader_bonus: float = minf(1.12, 1.0 + 0.04 * float(leaders))
	# pemilik warung ikut melayani dan menyortir
	var serve_cap: float = float(GameData.OWNER_SERVE + GameData.OWNER_SERVE_PER_LEVEL * level)
	var sort_cap: float = float(GameData.OWNER_SORT + GameData.OWNER_SORT_PER_LEVEL * level)
	var courier_cap: float = 0.0
	var fuel_full: int = 0
	var walkers: int = 0
	var care_sum: float = 0.0
	var care_n: int = 0
	var friendly_sum: float = 0.0
	var friendly_n: int = 0
	var cs_power: float = 0.0
	for e in working:
		var pos: String = e["pos"]
		var base: float = float(e["speed"]) * _trait_product(e, "speed_mult") * stamina_mult(e) * leader_bonus
		if pos == "sortir":
			sort_cap += base * GameData.SORT_PER_SPEED
		elif pos == "kasir" or pos == "gudang":
			serve_cap += base * GameData.SERVE_PER_SPEED
		elif pos == "cs":
			cs_power += eff_friendly(e) * 0.05 * stamina_mult(e)
		if pos != "cs":
			care_sum += eff_care(e)
			care_n += 1
		var w: int = 2 if pos == "cs" else 1
		friendly_sum += eff_friendly(e) * float(w)
		friendly_n += w
	var pairs: Array = GameData.assign_fleet(couriers_of(working), vehicles)
	for p in pairs:
		var c: Dictionary = p["emp"]
		var v: Dictionary = p["veh"]
		var trips: float = (GameData.TRIP_BASE + float(c["speed"]) * GameData.TRIP_PER_SPEED)
		trips *= _trait_product(c, "speed_mult") * stamina_mult(c) * leader_bonus
		var load_mult: float = 1.15 if c["traits"].has("Kuat angkat") else 1.0
		courier_cap += trips * float(GameData.load_of(v)) * load_mult
		fuel_full += GameData.fuel_of(v)
		if v.is_empty():
			walkers += 1
	return {
		"sort_cap": sort_cap,
		"serve_cap": serve_cap,
		"courier_cap": courier_cap,
		"fuel_full": fuel_full,
		"walkers": walkers,
		"couriers": pairs.size(),
		"care_avg": care_sum / float(care_n) if care_n > 0 else 3.0,
		"friendly_avg": friendly_sum / float(friendly_n) if friendly_n > 0 else 3.0,
		"cs_power": cs_power,
	}


func expected_incoming() -> int:
	var o: Dictionary = office()
	return roundi(float(o["demand"]) * GameData.pkg_mult(level) * (0.7 + 0.1 * rating))


## Perkiraan hari ini kalau semua yang tidak istirahat masuk kerja.
func estimate() -> Dictionary:
	var working: Array = []
	for e in employees:
		if not e["rest"]:
			working.append(e)
	var n: Dictionary = _team_numbers(working)
	n["incoming"] = expected_incoming()
	n["can_process"] = mini(int(n["incoming"]), mini(int(n["sort_cap"]), int(n["courier_cap"])))
	var cc: float = maxf(float(n["courier_cap"]), 1.0)
	var util: float = clampf(float(n["can_process"]) / cc, 0.0, 1.0)
	n["fuel"] = roundi(float(n["fuel_full"]) * (0.4 + 0.6 * util))
	var cust: int = expected_customers()
	var served: int = mini(cust, int(n["serve_cap"]))
	n["customers"] = cust
	n["customers_served"] = served
	var items: float = float(served) * GameData.ITEMS_PER_CUSTOMER
	var shop_rev: int = 0
	var lack: Array = []
	for cat in GameData.STOCK_ORDER:
		var want: int = roundi(items * float(GameData.STOCK[cat]["share"]))
		var have: int = stock_of(cat) + incoming_of(cat)
		shop_rev += mini(want, have) * GameData.stock_price(cat, level)
		if have < want:
			lack.append(cat)
	n["shop_revenue"] = shop_rev
	n["stock_lack"] = lack
	return n


func payroll() -> int:
	var total: int = 0
	for e in employees:
		total += int(e["wage"])
	return total


# ---------------------------------------------------------------- aksi pemain

func open_ads() -> String:
	if money < GameData.AD_COST:
		return "Uang tidak cukup untuk memasang lowongan."
	money -= GameData.AD_COST
	applicants = []
	for i in range(3):
		applicants.append(_make_employee(2, 8, "sortir"))
	_commit()
	return ""


func hire(id: int) -> String:
	if employees.size() >= slots_total():
		return "Kantor sudah penuh. Pecat seseorang atau pindah ke kantor yang lebih besar."
	for i in range(applicants.size()):
		if int(applicants[i]["id"]) == id:
			var e: Dictionary = applicants[i]
			applicants.remove_at(i)
			var n_sort: int = 0
			var n_courier: int = 0
			for x in employees:
				if x["pos"] == "sortir":
					n_sort += 1
				elif x["pos"] == "kurir":
					n_courier += 1
			e["pos"] = "sortir" if n_sort <= n_courier else "kurir"
			employees.append(e)
			_commit()
			return ""
	return "Pelamar tidak ditemukan."


func fire(id: int) -> String:
	var e: Dictionary = find_employee(id)
	if e.is_empty():
		return "Karyawan tidak ditemukan."
	var severance: int = int(e["wage"]) * 3
	money -= severance
	_remove_employee(id)
	_commit()
	return ""


func cycle_position(id: int) -> void:
	var e: Dictionary = find_employee(id)
	if e.is_empty():
		return
	var idx: int = GameData.POSITIONS.find(e["pos"])
	e["pos"] = GameData.POSITIONS[(idx + 1) % GameData.POSITIONS.size()]
	_commit()


func toggle_rest(id: int) -> void:
	var e: Dictionary = find_employee(id)
	if e.is_empty():
		return
	e["rest"] = not bool(e["rest"])
	_commit()


func raise_wage(id: int) -> void:
	var e: Dictionary = find_employee(id)
	if e.is_empty():
		return
	var new_wage: int = int(round(float(e["wage"]) * 1.1 / 1000.0)) * 1000
	if new_wage <= int(e["wage"]):
		new_wage = int(e["wage"]) + 1000
	e["wage"] = new_wage
	e["loyalty"] = minf(100.0, float(e["loyalty"]) + 8.0)
	_commit()


func bonus_cost(id: int) -> int:
	var e: Dictionary = find_employee(id)
	if e.is_empty():
		return 0
	return int(e["wage"])


func give_bonus(id: int) -> void:
	var e: Dictionary = find_employee(id)
	if e.is_empty():
		return
	money -= int(e["wage"])
	e["loyalty"] = minf(100.0, float(e["loyalty"]) + 15.0)
	_commit()


func train_cost(id: int, stat: String) -> int:
	var e: Dictionary = find_employee(id)
	if e.is_empty():
		return 0
	return 200000 + int(e[stat]) * 60000


func train(id: int, stat: String) -> String:
	var e: Dictionary = find_employee(id)
	if e.is_empty():
		return "Karyawan tidak ditemukan."
	if int(e[stat]) >= 10:
		return "Statistik ini sudah maksimal."
	var cost: int = train_cost(id, stat)
	if money < cost:
		return "Uang tidak cukup untuk pelatihan."
	money -= cost
	e[stat] = int(e[stat]) + 1
	e["loyalty"] = minf(100.0, float(e["loyalty"]) + 3.0)
	_commit()
	return ""


# ---------------------------------------------------------------- simulasi hari

func run_day() -> Dictionary:
	var o: Dictionary = office()
	var events: Array = []
	var report: Dictionary = {"day": day, "events": events, "level": level}

	# 0. pesanan stok tiba pagi hari
	var arrived: int = 0
	for cat in GameData.STOCK_ORDER:
		var q: int = incoming_of(cat)
		if q > 0:
			stock[cat] = stock_of(cat) + q
			arrived += q
			stock_incoming[cat] = 0
	if arrived > 0:
		events.append("Pesanan stok tiba pagi ini: %d barang." % arrived)

	# 1. siapa yang masuk
	var working: Array = []
	var absent_ids: Array = []
	for e in employees:
		if e["rest"]:
			continue
		if rng.randf() < _trait_max(e, "absent"):
			absent_ids.append(int(e["id"]))
			events.append("%s izin tidak masuk." % e["name"])
		else:
			working.append(e)
	var n: Dictionary = _team_numbers(working)

	# 2. pembeli warung
	var cust_demand: int = roundi(float(o["walkin"]) * (0.7 + 0.1 * rating) * GameData.customer_mult(level) * rng.randf_range(0.85, 1.15))
	var served: int = mini(cust_demand, int(n["serve_cap"]))
	var lost_customers: int = cust_demand - served
	var items_total: float = float(served) * GameData.ITEMS_PER_CUSTOMER
	var want_all: int = roundi(float(cust_demand) * GameData.ITEMS_PER_CUSTOMER)
	var shop_revenue: int = 0
	var items_sold: int = 0
	var lost_items: int = 0
	var lines: Dictionary = {}
	for cat in GameData.STOCK_ORDER:
		var want: int = roundi(items_total * float(GameData.STOCK[cat]["share"]))
		var have: int = stock_of(cat)
		var sold: int = mini(want, have)
		stock[cat] = have - sold
		lost_items += want - sold
		items_sold += sold
		shop_revenue += sold * GameData.stock_price(cat, level)
		lines[cat] = {"sold": sold, "want": want, "left": have - sold}
		if want > sold:
			events.append("Stok %s habis, %d barang tidak terjual." % [str(GameData.STOCK[cat]["name"]), want - sold])
	if lost_customers > 0:
		events.append("%d pembeli tidak terlayani karena kasir kewalahan." % lost_customers)

	# 3. paket titipan
	var pkg_demand: float = float(o["demand"]) * GameData.pkg_mult(level) * (0.7 + 0.1 * rating) * rng.randf_range(0.85, 1.15)
	var incoming: int = roundi(pkg_demand)
	var processed: int = mini(incoming, mini(int(n["sort_cap"]), int(n["courier_cap"])))
	var error_rate: float = clampf(0.16 - 0.013 * float(n["care_avg"]), 0.01, 0.2)
	if level >= 7:
		error_rate *= 0.8
	var damaged: int = roundi(float(processed) * error_rate * rng.randf_range(0.7, 1.3))
	damaged = clampi(damaged, 0, processed)
	var delivered: int = processed - damaged
	var lost: int = incoming - processed
	if incoming > 0 and int(n["courier_cap"]) <= 0 and level >= 5:
		events.append("Tidak ada kurir yang jalan, paket tidak terkirim. Rekrut kurir di menu Tim.")

	# 4. uang
	var parcel_revenue: int = delivered * int(o["fee"])
	var compensation: int = damaged * GameData.COMPENSATION_PER_DAMAGE
	if level >= 7:
		compensation = compensation / 2
	var wages: int = payroll()
	var rent: int = int(o["rent"])
	var cc: float = maxf(float(n["courier_cap"]), 1.0)
	var util: float = clampf(float(processed) / cc, 0.0, 1.0)
	var fuel: int = roundi(float(n["fuel_full"]) * (0.4 + 0.6 * util))
	var revenue: int = parcel_revenue + shop_revenue
	var stock_spent: int = stock_spent_today
	# belanja stok sudah dibayar saat memesan, jadi hanya dipakai untuk laporan
	money += revenue - compensation - wages - rent - fuel
	var net: int = revenue - compensation - wages - rent - fuel - stock_spent
	stock_spent_today = 0
	if int(n["walkers"]) > 0:
		events.append("%d kurir jalan kaki karena tidak kebagian kendaraan. Beli kendaraan di menu Armada." % int(n["walkers"]))

	# 5. rating
	# paket hanya memengaruhi rating kalau warung memang punya kurir yang melayaninya
	var pkg_active: bool = int(n["courier_cap"]) > 0 and incoming > 0
	var lost_pkg: int = int(float(lost) * 0.3) if pkg_active else 0
	var complaints_raw: int = damaged + lost_pkg + int(float(lost_items) * 0.04) + int(float(lost_customers) * 0.04)
	var cs_cut: float = minf(0.8, float(n["cs_power"]))
	var complaints: int = roundi(float(complaints_raw) * (1.0 - cs_cut))
	var shop_ratio: float = float(items_sold) / float(maxi(want_all, 1))
	var ratio: float = shop_ratio
	if pkg_active:
		ratio = 0.65 * shop_ratio + 0.35 * (float(delivered) / float(maxi(incoming, 1)))
	var delta: float = (ratio - 0.8) * 0.3 - float(complaints) * 0.008 + (float(n["friendly_avg"]) - 5.0) * 0.004
	delta = clampf(delta, -0.1, 0.12)
	var old_rating: float = rating
	rating = clampf(rating + delta, 1.0, 5.0)

	# 6. stamina dan loyalitas, lalu yang resign
	var resigned_ids: Array = []
	for e in employees:
		var id: int = int(e["id"])
		e["days"] = int(e["days"]) + 1
		var stamina: float = float(e["stamina"])
		var loyalty: float = float(e["loyalty"])
		if e["rest"]:
			stamina = minf(100.0, stamina + 35.0)
			loyalty += 2.0
		elif absent_ids.has(id):
			stamina = minf(100.0, stamina + 10.0)
		else:
			stamina = maxf(0.0, stamina - 12.0 * _trait_product(e, "drain"))
		var market: int = GameData.market_wage(int(e["speed"]), int(e["care"]), int(e["friendly"]))
		if int(e["wage"]) >= market:
			loyalty += 1.0
		else:
			loyalty -= 2.0
		if stamina < 30.0:
			loyalty -= 3.0
		if old_rating >= 4.0:
			loyalty += 1.0
		if level >= 8:
			loyalty += 1.0
		loyalty = clampf(loyalty, 0.0, 100.0)
		e["stamina"] = stamina
		e["loyalty"] = loyalty
		e["rest"] = false
		if loyalty <= 10.0 and rng.randf() < 0.3:
			resigned_ids.append(id)
	for id in resigned_ids:
		var gone: Dictionary = find_employee(int(id))
		if not gone.is_empty():
			events.append("%s mengundurkan diri karena tidak betah." % gone["name"])
		_remove_employee(int(id))

	# 7. rapikan hari
	applicants = []
	day += 1
	if money < GameData.BANKRUPT_LIMIT:
		game_over = true

	report["customers"] = cust_demand
	report["served"] = served
	report["lost_customers"] = lost_customers
	report["items_sold"] = items_sold
	report["lost_items"] = lost_items
	report["shop_lines"] = lines
	report["shop_revenue"] = shop_revenue
	report["parcel_revenue"] = parcel_revenue
	report["stock_spent"] = stock_spent
	report["incoming"] = incoming
	report["processed"] = processed
	report["delivered"] = delivered
	report["damaged"] = damaged
	report["lost"] = lost
	report["revenue"] = revenue
	report["compensation"] = compensation
	report["wages"] = wages
	report["rent"] = rent
	report["fuel"] = fuel
	report["net"] = net
	report["vehicles"] = vehicles.size()
	report["unit_profit"] = roundi(float(net) / float(maxi(served + delivered, 1)))
	report["complaints"] = complaints
	report["rating_before"] = old_rating
	report["rating_after"] = rating
	report["money_after"] = money
	last_report = report
	history.append({"day": int(report["day"]), "net": net})
	while history.size() > 14:
		history.pop_front()
	_commit()
	return report


# ---------------------------------------------------------------- simpan / muat

func _commit() -> void:
	save_game()
	changed.emit()


func has_save() -> bool:
	return FileAccess.file_exists(SAVE_PATH)


func save_game() -> void:
	if not started:
		return
	var data: Dictionary = {
		"company_name": company_name,
		"office_id": office_id,
		"money": money,
		"rating": rating,
		"day": day,
		"next_id": next_id,
		"employees": employees,
		"vehicles": vehicles,
		"next_vid": next_vid,
		"history": history,
		"level": level,
		"stock": stock,
		"stock_incoming": stock_incoming,
		"stock_spent_today": stock_spent_today,
		"stories_seen": stories_seen,
		"last_report": last_report,
		"game_over": game_over,
	}
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f == null:
		return
	f.store_string(JSON.stringify(data))
	f.close()


func load_game() -> bool:
	if not has_save():
		return false
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f == null:
		return false
	var text: String = f.get_as_text()
	f.close()
	var parsed: Variant = JSON.parse_string(text)
	if typeof(parsed) != TYPE_DICTIONARY:
		return false
	var d: Dictionary = parsed
	var oid: String = str(d.get("office_id", ""))
	if not GameData.OFFICES.has(oid):
		return false
	office_id = oid
	company_name = str(d.get("company_name", "Kilat Express"))
	money = int(d.get("money", GameData.START_MONEY))
	rating = float(d.get("rating", GameData.START_RATING))
	day = int(d.get("day", 1))
	next_id = int(d.get("next_id", 1))
	game_over = bool(d.get("game_over", false))
	last_report = {}
	var rep: Variant = d.get("last_report", {})
	if typeof(rep) == TYPE_DICTIONARY:
		last_report = rep
	employees = []
	var raw_list: Variant = d.get("employees", [])
	if typeof(raw_list) == TYPE_ARRAY:
		for item in raw_list:
			if typeof(item) != TYPE_DICTIONARY:
				continue
			var traits: Array = []
			for t in item.get("traits", []):
				if GameData.TRAITS.has(str(t)):
					traits.append(str(t))
			var pos: String = str(item.get("pos", "kasir"))
			if pos == "gudang":
				pos = "kasir"
			if not GameData.POSITIONS.has(pos):
				pos = "kasir"
			employees.append({
				"id": int(item.get("id", 0)),
				"name": str(item.get("name", "Karyawan")),
				"speed": int(item.get("speed", 5)),
				"care": int(item.get("care", 5)),
				"friendly": int(item.get("friendly", 5)),
				"stamina": float(item.get("stamina", 100.0)),
				"loyalty": float(item.get("loyalty", 70.0)),
				"wage": int(item.get("wage", 100000)),
				"pos": pos,
				"traits": traits,
				"rest": bool(item.get("rest", false)),
				"days": int(item.get("days", 0)),
			})
	applicants = []
	vehicles = []
	var raw_v: Variant = d.get("vehicles", null)
	if typeof(raw_v) == TYPE_ARRAY:
		for item in raw_v:
			if typeof(item) == TYPE_DICTIONARY and GameData.VEHICLES.has(str(item.get("type", ""))):
				vehicles.append({"id": int(item.get("id", 0)), "type": str(item["type"])})
	next_vid = int(d.get("next_vid", 1))
	for v in vehicles:
		next_vid = maxi(next_vid, int(v["id"]) + 1)
	if typeof(raw_v) != TYPE_ARRAY:
		# save lama (versi 1): beri satu motor gratis
		_add_vehicle("moto")
	history = []
	var raw_h: Variant = d.get("history", [])
	if typeof(raw_h) == TYPE_ARRAY:
		for item in raw_h:
			if typeof(item) == TYPE_DICTIONARY:
				history.append({"day": int(item.get("day", 0)), "net": int(item.get("net", 0))})
	level = clampi(int(d.get("level", 1)), 1, GameData.MAX_LEVEL)
	stock = {}
	stock_incoming = {}
	var raw_s: Variant = d.get("stock", {})
	var raw_i: Variant = d.get("stock_incoming", {})
	for cat in GameData.STOCK_ORDER:
		var sv: int = GameData.START_STOCK
		var iv: int = 0
		if typeof(raw_s) == TYPE_DICTIONARY:
			sv = int(raw_s.get(cat, GameData.START_STOCK))
		if typeof(raw_i) == TYPE_DICTIONARY:
			iv = int(raw_i.get(cat, 0))
		stock[cat] = maxi(0, sv)
		stock_incoming[cat] = maxi(0, iv)
	stock_spent_today = int(d.get("stock_spent_today", 0))
	stories_seen = []
	var raw_ss: Variant = d.get("stories_seen", [])
	if typeof(raw_ss) == TYPE_ARRAY:
		for item in raw_ss:
			stories_seen.append(int(item))
	started = true
	changed.emit()
	return true


func delete_save() -> void:
	if has_save():
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))
	started = false
