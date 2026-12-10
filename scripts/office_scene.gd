class_name OfficeScene
extends Control
## Pemandangan 2D kantor ekspedisi (digambar lewat kode, tanpa file gambar):
## langit siang-malam, gedung sesuai jenis kantor, karyawan, kendaraan, lalu lintas.

signal day_finished

const W := 1080.0
const DEBUG_POLY := false

const BRANDS := [
	Color("ff8a1f"), Color("e8453c"), Color("2f7bff"),
	Color("22a867"), Color("8a5cf6"), Color("12a9b8"),
]
const SKIN := [Color("f2c6a0"), Color("e0a878"), Color("c68a5b"), Color("a8693f"), Color("f6d3b3")]
const HAIR := [Color("1d1a1a"), Color("3b2a20"), Color("5a3b26"), Color("111827"), Color("6b4a2f")]
const SKY_KEYS := [
	[0.00, Color("0b1330"), Color("1b2858")],
	[0.20, Color("1a2550"), Color("3a3f7a")],
	[0.27, Color("4a5fae"), Color("ffa56e")],
	[0.34, Color("5aa9f2"), Color("ffd9a0")],
	[0.45, Color("3f9cf0"), Color("b8e4ff")],
	[0.62, Color("4aa3ee"), Color("cfeaff")],
	[0.72, Color("4b7fd6"), Color("ffc27a")],
	[0.78, Color("3b3f95"), Color("ff7a59")],
	[0.85, Color("1c2455"), Color("5a3f7a")],
	[0.93, Color("0d1535"), Color("1c2a58")],
	[1.00, Color("0b1330"), Color("1b2858")],
]

var office_id: String = "ruko"
var company: String = "Kilat Express"
var employees: Array = []
var vehicles: Array = []
var incoming: int = 60

var phase: float = 0.36
var tt: float = 0.0
var running: bool = false
var run_p: float = 0.0
var run_dur: float = 9.0
var run_revenue: int = 0
var pile_scale: float = 1.0

var K: float = 1.0
var H: float = 640.0
var brand: Color = BRANDS[0]
var _dark: float = 0.0
var _pairs: Array = []
var _fired: Dictionary = {}
var floaters: Array = []
var traffic: Array = []
var walkers: Array = []
var clouds: Array = []
var stars: Array = []
var skyline: Array = []
var _decor_for: String = ""
var _vs: float = 1.0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(0, 300)
	_rng.seed = 20261209
	_build_ambient()
	_build_decor()


# ---------------------------------------------------------------- data dari luar

func set_data(oid: String, cname: String, emps: Array, vehs: Array, incoming_est: int) -> void:
	office_id = oid if GameData.OFFICES.has(oid) else "ruko"
	company = cname
	employees = emps
	vehicles = vehs
	incoming = incoming_est
	var h: int = 0
	for i in range(company.length()):
		h += company.unicode_at(i) * (i + 1)
	brand = BRANDS[h % BRANDS.size()]
	var couriers: Array = []
	for e in employees:
		if e["pos"] == "kurir":
			couriers.append(e)
	_pairs = GameData.assign_fleet(couriers, vehicles)
	if _decor_for != office_id:
		_build_decor()
	queue_redraw()


## Mainkan animasi satu hari kerja. Sinyal day_finished muncul setelah selesai.
func play_day(revenue: int) -> void:
	running = true
	run_p = 0.0
	run_revenue = revenue
	_fired = {}
	floaters = []
	phase = 0.27


func skip_day() -> void:
	if running:
		run_p = 1.0


# ---------------------------------------------------------------- dekorasi acak yang tetap

func _build_ambient() -> void:
	clouds = []
	for i in range(6):
		clouds.append({"x": _rng.randf_range(0, W + 300), "y": _rng.randf_range(40, 190), "s": _rng.randf_range(0.7, 1.4), "v": _rng.randf_range(6, 16)})
	stars = []
	for i in range(34):
		stars.append({"x": _rng.randf_range(0, W), "y": _rng.randf_range(10, 250), "r": _rng.randf_range(1.2, 2.6), "p": _rng.randf_range(0, 6.28)})
	traffic = []
	var kinds: Array = ["car", "angkot", "moto", "truck", "car", "moto"]
	for i in range(kinds.size()):
		var dir: float = 1.0 if i % 2 == 0 else -1.0
		traffic.append({
			"kind": kinds[i], "x": _rng.randf_range(0, W), "dir": dir,
			"v": _rng.randf_range(55, 120), "c": _rng.randi_range(0, 5),
		})
	walkers = []
	for i in range(3):
		walkers.append({"x": _rng.randf_range(0, W), "dir": 1.0 if i % 2 == 0 else -1.0, "v": _rng.randf_range(18, 34), "id": 31 + i * 7})


func _build_decor() -> void:
	_decor_for = office_id
	skyline = []
	var x: float = -20.0
	while x < W + 40.0:
		var w: float = _rng.randf_range(46, 96)
		var hh: float = _rng.randf_range(60, 230)
		if office_id == "gudang":
			hh = _rng.randf_range(30, 110)
		skyline.append({"x": x, "w": w, "h": hh, "t": _rng.randf_range(0.0, 1.0)})
		x += w + _rng.randf_range(2, 14)


# ---------------------------------------------------------------- animasi

func _process(delta: float) -> void:
	tt += delta
	if running:
		run_p += delta / run_dur
		phase = lerpf(0.27, 0.80, clampf(run_p, 0.0, 1.0))
		pile_scale = lerpf(1.0, 0.12, clampf((run_p - 0.1) / 0.5, 0.0, 1.0))
		_check_floaters()
		if run_p >= 1.0:
			running = false
			pile_scale = 0.12
			day_finished.emit()
	else:
		phase = fposmod(phase + delta / 150.0, 1.0)
		pile_scale = minf(1.0, pile_scale + delta * 0.25)
	for c in clouds:
		c["x"] = fposmod(float(c["x"]) + float(c["v"]) * delta, W + 400.0)
	for t in traffic:
		t["x"] = float(t["x"]) + float(t["v"]) * float(t["dir"]) * delta
		if float(t["x"]) > W + 260.0:
			t["x"] = -260.0
		elif float(t["x"]) < -260.0:
			t["x"] = W + 260.0
	for w in walkers:
		w["x"] = float(w["x"]) + float(w["v"]) * float(w["dir"]) * delta
		if float(w["x"]) > W + 40.0:
			w["x"] = -40.0
		elif float(w["x"]) < -40.0:
			w["x"] = W + 40.0
	for f in floaters:
		f["age"] = float(f["age"]) + delta
	floaters = floaters.filter(func(f: Dictionary) -> bool: return float(f["age"]) < 2.2)
	queue_redraw()


func _check_floaters() -> void:
	var n: int = _pairs.size()
	if n == 0:
		return
	var share: int = run_revenue / n
	for i in range(n):
		var ret_end: float = _return_start(i, n) + 0.16
		if run_p >= ret_end and not _fired.has(i):
			_fired[i] = true
			floaters.append({"x": _spot_x(i, n), "y": H - 150.0, "text": "+" + UI.rp(share), "age": 0.0})


func _stagger(n: int) -> float:
	return minf(0.07, 0.3 / float(maxi(n, 1)))


func _depart_start(i: int, n: int) -> float:
	return 0.06 + _stagger(n) * float(i)


func _return_start(i: int, n: int) -> float:
	return 0.55 + _stagger(n) * 0.8 * float(i)


# ---------------------------------------------------------------- bantu gambar

func _nc(c: Color) -> Color:
	return Color(c.r * (1.0 - 0.55 * _dark), c.g * (1.0 - 0.5 * _dark), c.b * (1.0 - 0.22 * _dark), c.a)


func _base() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(K, K))


func _xf(x: float, y: float, s: float = 1.0, flip: bool = false) -> void:
	draw_set_transform(Vector2(x * K, y * K), 0.0, Vector2((-s if flip else s) * K, s * K))


func _poly(pts: Array, col: Color) -> void:
	var arr := PackedVector2Array()
	for p in pts:
		arr.append(p)
	if DEBUG_POLY and Geometry2D.triangulate_polygon(arr).is_empty():
		print("POLY GAGAL: ", arr)
	draw_colored_polygon(arr, col)


func _ellipse(cx: float, cy: float, rx: float, ry: float, col: Color) -> void:
	var arr := PackedVector2Array()
	for i in range(14):
		var a: float = float(i) / 14.0 * TAU
		arr.append(Vector2(cx + cos(a) * rx, cy + sin(a) * ry))
	draw_colored_polygon(arr, col)


func _rrect(x: float, y: float, w: float, h: float, r: float, col: Color) -> void:
	var rr: float = minf(r, minf(w, h) * 0.5)
	draw_rect(Rect2(x + rr, y, w - rr * 2.0, h), col)
	draw_rect(Rect2(x, y + rr, rr, h - rr * 2.0), col)
	draw_rect(Rect2(x + w - rr, y + rr, rr, h - rr * 2.0), col)
	draw_circle(Vector2(x + rr, y + rr), rr, col)
	draw_circle(Vector2(x + w - rr, y + rr), rr, col)
	draw_circle(Vector2(x + rr, y + h - rr), rr, col)
	draw_circle(Vector2(x + w - rr, y + h - rr), rr, col)


func _text(s: String, x: float, y: float, size: int, col: Color, width: float = -1.0) -> void:
	var font: Font = ThemeDB.fallback_font
	draw_string(font, Vector2(x, y), s, HORIZONTAL_ALIGNMENT_CENTER, width, size, col)


func _glow(x: float, y: float, r: float, col: Color) -> void:
	if _dark < 0.08:
		return
	for i in range(3):
		var k: float = 1.0 - float(i) * 0.3
		draw_circle(Vector2(x, y), r * k * 0.7, Color(col.r, col.g, col.b, 0.05 * _dark))


func _box(x: float, y: float, w: float, h: float, col: Color) -> void:
	draw_rect(Rect2(x, y, w, h), _nc(col))
	draw_rect(Rect2(x, y, w, h * 0.22), _nc(col.lightened(0.15)))
	draw_rect(Rect2(x + w * 0.42, y, w * 0.16, h), _nc(Color("e9d9b4")))
	draw_rect(Rect2(x, y, w, h), _nc(col.darkened(0.45)), false, 1.5)


func _sky_at(p: float) -> Array:
	for i in range(SKY_KEYS.size() - 1):
		var a: Array = SKY_KEYS[i]
		var b: Array = SKY_KEYS[i + 1]
		if p >= float(a[0]) and p <= float(b[0]):
			var f: float = (p - float(a[0])) / maxf(float(b[0]) - float(a[0]), 0.0001)
			return [(a[1] as Color).lerp(b[1] as Color, f), (a[2] as Color).lerp(b[2] as Color, f)]
	var last: Array = SKY_KEYS[0]
	return [last[1], last[2]]


# ---------------------------------------------------------------- gambar utama

func _draw() -> void:
	K = maxf(size.x, 1.0) / W
	H = size.y / K
	var s: float = sin((phase - 0.25) * TAU)
	_dark = 1.0 - smoothstep(-0.15, 0.35, s)
	var sw: float = H - 160.0       # puncak trotoar
	var base_y: float = H - 150.0   # lantai bangunan
	_base()
	_draw_sky(sw)
	_draw_far(sw)
	_draw_ground(sw)
	_draw_building(base_y)
	_draw_sidewalk_props(sw)
	_draw_lot_and_fleet(sw)
	_draw_traffic()
	_draw_foreground(sw)
	_draw_floaters()
	_draw_night_overlay()


func _draw_sky(sw: float) -> void:
	var cols: Array = _sky_at(phase)
	var top: Color = cols[0]
	var bot: Color = cols[1]
	var n: int = 20
	var hh: float = sw / float(n) + 1.0
	for i in range(n):
		var f: float = float(i) / float(n - 1)
		draw_rect(Rect2(0, float(i) * sw / float(n), W, hh), top.lerp(bot, f * f * 0.4 + f * 0.6))
	# bintang
	if _dark > 0.3:
		for st in stars:
			var tw: float = 0.5 + 0.5 * sin(tt * 2.0 + float(st["p"]))
			draw_circle(Vector2(float(st["x"]), float(st["y"])), float(st["r"]), Color(1, 1, 0.9, (_dark - 0.3) * tw))
	# matahari
	var sp: float = (phase - 0.25) / 0.5
	if sp > -0.04 and sp < 1.04:
		var a: float = clampf(sp, 0.0, 1.0) * PI
		var sx: float = lerpf(90.0, W - 90.0, clampf(sp, 0.0, 1.0))
		var sy: float = sw - 40.0 - sin(a) * (sw - 130.0)
		var warm: Color = Color("ffd36b").lerp(Color("ff7f45"), 1.0 - sin(a))
		draw_circle(Vector2(sx, sy), 120.0, Color(warm.r, warm.g, warm.b, 0.10))
		draw_circle(Vector2(sx, sy), 78.0, Color(warm.r, warm.g, warm.b, 0.16))
		draw_circle(Vector2(sx, sy), 46.0, warm)
	# bulan
	var mp: float = fposmod(phase - 0.75, 1.0) / 0.5
	if mp < 1.0:
		var ma: float = mp * PI
		var mx: float = lerpf(90.0, W - 90.0, mp)
		var my: float = sw - 40.0 - sin(ma) * (sw - 150.0)
		draw_circle(Vector2(mx, my), 62.0, Color(0.85, 0.9, 1.0, 0.12))
		draw_circle(Vector2(mx, my), 34.0, Color("eef2ff"))
		draw_circle(Vector2(mx - 10, my - 6), 7.0, Color("d3daf0"))
		draw_circle(Vector2(mx + 11, my + 9), 5.0, Color("d3daf0"))
	# awan
	for c in clouds:
		var cx: float = float(c["x"]) - 200.0
		var cy: float = float(c["y"])
		var sc: float = float(c["s"])
		var cc: Color = _nc(Color(1, 1, 1, 1))
		draw_circle(Vector2(cx, cy), 26.0 * sc, cc)
		draw_circle(Vector2(cx + 28.0 * sc, cy - 10.0 * sc), 32.0 * sc, cc)
		draw_circle(Vector2(cx + 62.0 * sc, cy), 26.0 * sc, cc)
		draw_rect(Rect2(cx, cy, 62.0 * sc, 26.0 * sc), cc)


func _hills(base: float, amp: float, off: float, col: Color) -> void:
	# digambar sebagai potongan segiempat agar aman untuk triangulasi
	var x: float = -30.0
	var prev_y: float = base - amp * 0.55
	var first: bool = true
	while x <= W + 60.0:
		var y: float = base - amp * (0.55 + 0.45 * sin(x * 0.006 + off)) - amp * 0.25 * sin(x * 0.017 + off * 2.0)
		y = minf(y, base - 3.0)
		if not first:
			_poly([Vector2(x - 30.0, prev_y), Vector2(x, y), Vector2(x, base + 6.0), Vector2(x - 30.0, base + 6.0)], col)
		first = false
		prev_y = y
		x += 30.0


func _draw_far(sw: float) -> void:
	if office_id == "desa":
		# gunung berapi
		var vx: float = W * 0.80
		_poly([Vector2(vx - 330, sw), Vector2(vx - 110, sw - 190), Vector2(vx - 34, sw - 262), Vector2(vx + 34, sw - 262), Vector2(vx + 120, sw - 190), Vector2(vx + 340, sw)], _nc(Color("5f86a6")))
		_poly([Vector2(vx - 34, sw - 262), Vector2(vx + 34, sw - 262), Vector2(vx + 70, sw - 226), Vector2(vx - 60, sw - 232)], _nc(Color("86a8c4")))
		for i in range(4):
			draw_circle(Vector2(vx + 20.0 + float(i) * 18.0, sw - 285.0 - float(i) * 22.0 - sin(tt + float(i)) * 4.0), 16.0 + float(i) * 6.0, _nc(Color(0.9, 0.92, 0.95, 0.55)))
		_hills(sw - 4.0, 70.0, 1.0, _nc(Color("4f8f5a")))
		_hills(sw, 44.0, 3.0, _nc(Color("3f7d4c")))
		# sawah berundak
		for i in range(3):
			draw_rect(Rect2(0, sw - 22.0 + float(i) * 8.0, W, 8.0), _nc(Color("86c15a") if i % 2 == 0 else Color("6eae4a")))
	elif office_id == "gudang":
		_hills(sw - 6.0, 60.0, 0.5, _nc(Color("5c7fa0")))
		for b in skyline:
			var bx: float = float(b["x"])
			var bw: float = float(b["w"])
			var bh: float = float(b["h"])
			draw_rect(Rect2(bx, sw - bh, bw, bh), _nc(Color("8a9bb0").darkened(float(b["t"]) * 0.12)))
			draw_rect(Rect2(bx, sw - bh, bw, 6.0), _nc(Color("6c7e96")))
		# cerobong
		draw_rect(Rect2(880, sw - 190, 26, 190), _nc(Color("a0614a")))
		draw_rect(Rect2(880, sw - 190, 26, 10), _nc(Color("d9d9d9")))
		for i in range(3):
			draw_circle(Vector2(900.0 + float(i) * 20.0, sw - 205.0 - float(i) * 24.0), 14.0 + float(i) * 6.0, _nc(Color(0.85, 0.87, 0.9, 0.5)))
	else:
		_hills(sw - 6.0, 50.0, 2.0, _nc(Color("6b88b4")))
		for b in skyline:
			var bx2: float = float(b["x"])
			var bw2: float = float(b["w"])
			var bh2: float = float(b["h"])
			var tone: Color = Color("7d93bd").darkened(float(b["t"]) * 0.2)
			draw_rect(Rect2(bx2, sw - bh2, bw2, bh2), _nc(tone))
			if _dark > 0.25:
				var wy: float = sw - bh2 + 12.0
				while wy < sw - 14.0:
					var wx: float = bx2 + 8.0
					while wx < bx2 + bw2 - 10.0:
						if fmod(wx * 7.0 + wy * 3.0, 5.0) > 1.6:
							draw_rect(Rect2(wx, wy, 6.0, 8.0), Color(1.0, 0.86, 0.5, _dark * 0.85))
						wx += 16.0
					wy += 22.0


func _draw_ground(sw: float) -> void:
	# trotoar
	draw_rect(Rect2(0, sw, W, 42.0), _nc(Color("c9ccd3")))
	draw_rect(Rect2(0, sw, W, 5.0), _nc(Color("e3e5ea")))
	draw_rect(Rect2(0, sw + 36.0, W, 6.0), _nc(Color("8d929d")))
	# jalan
	var ry: float = sw + 42.0
	draw_rect(Rect2(0, ry, W, H - ry), _nc(Color("3a3f4d")))
	draw_rect(Rect2(0, ry, W, 4.0), _nc(Color("2d313c")))
	var dx: float = 10.0
	var ly: float = ry + (H - ry) * 0.5 - 2.0
	while dx < W:
		draw_rect(Rect2(dx, ly, 46.0, 5.0), _nc(Color("f1e8b0")))
		dx += 86.0


# ---------------------------------------------------------------- bangunan

func _draw_building(by: float) -> void:
	if office_id == "ruko":
		_b_ruko(by)
	elif office_id == "gudang":
		_b_gudang(by)
	elif office_id == "kios":
		_b_kios(by)
	else:
		_b_desa(by)


func _interior(x0: float, x1: float, ytop: float, ybot: float, wall: Color, floor_c: Color) -> void:
	draw_rect(Rect2(x0, ytop, x1 - x0, ybot - ytop), _nc(wall))
	draw_rect(Rect2(x0, ytop, x1 - x0, 14.0), _nc(wall.darkened(0.18)))
	draw_rect(Rect2(x0, ybot - 16.0, x1 - x0, 16.0), _nc(floor_c))
	draw_rect(Rect2(x0, ybot - 18.0, x1 - x0, 3.0), _nc(floor_c.darkened(0.25)))
	# lampu neon
	var n: int = maxi(1, int((x1 - x0) / 180.0))
	for i in range(n):
		var lx: float = x0 + (x1 - x0) * (float(i) + 0.5) / float(n)
		draw_rect(Rect2(lx - 34.0, ytop + 14.0, 68.0, 6.0), Color("fffbe6"))
		_glow(lx, ytop + 30.0, 70.0, Color("ffe9a8"))
		if _dark < 0.4:
			draw_rect(Rect2(lx - 34.0, ytop + 14.0, 68.0, 6.0), Color(1, 1, 1, 0.5))
	# jam dinding
	var cx: float = x0 + 70.0
	draw_circle(Vector2(cx, ytop + 56.0), 17.0, _nc(Color("f4f1e8")))
	draw_circle(Vector2(cx, ytop + 56.0), 17.0, _nc(Color("5a4a3a")), false, 2.5)
	var ang: float = phase * TAU * 2.0
	draw_line(Vector2(cx, ytop + 56.0), Vector2(cx, ytop + 56.0) + Vector2(sin(ang), -cos(ang)) * 11.0, Color("33291f"), 2.5)
	draw_line(Vector2(cx, ytop + 56.0), Vector2(cx, ytop + 56.0) + Vector2(sin(ang * 12.0), -cos(ang * 12.0)) * 14.0, Color("33291f"), 1.5)


func _rack(x: float, y: float, w: float, rows: int, seed_v: int) -> void:
	# rak berisi kardus (y = lantai)
	var h: float = float(rows) * 38.0 + 8.0
	draw_rect(Rect2(x, y - h, 6.0, h), _nc(Color("5a6b86")))
	draw_rect(Rect2(x + w - 6.0, y - h, 6.0, h), _nc(Color("5a6b86")))
	for r in range(rows):
		var sy: float = y - float(r) * 38.0 - 4.0
		draw_rect(Rect2(x, sy, w, 5.0), _nc(Color("ff9f43")))
		var bx: float = x + 10.0
		var k: int = 0
		while bx < x + w - 24.0:
			var bw: float = 22.0 + float((seed_v + r * 3 + k) % 3) * 6.0
			var bh: float = 22.0 + float((seed_v + k * 2 + r) % 3) * 4.0
			_box(bx, sy - bh, bw, bh, Color("c8955a") if (k + r) % 2 == 0 else Color("b9824a"))
			bx += bw + 5.0
			k += 1


func _floor_slots(x0: float, x1: float) -> Array:
	var inside: Array = []
	for pos in ["sortir", "gudang", "cs"]:
		for e in employees:
			if e["pos"] == pos:
				inside.append(e)
	var res: Array = []
	var n: int = inside.size()
	for i in range(n):
		res.append({"e": inside[i], "x": x0 + (x1 - x0) * (float(i) + 0.5) / float(maxi(n, 1))})
	return res


func _staff(x0: float, x1: float, fy: float) -> void:
	var slots: Array = _floor_slots(x0, x1)
	for sl in slots:
		var e: Dictionary = sl["e"]
		var x: float = float(sl["x"])
		var pos: String = e["pos"]
		if pos == "sortir":
			_desk_person(x, fy, e)
		elif pos == "gudang":
			_rack(x - 70.0, fy - 6.0, 66.0, 2, int(e["id"]))
			_person(x + 20.0, fy, e, "carry", tt + float(e["id"]))
		else:
			_person(x, fy, e, "stand", tt + float(e["id"]))
			# konter
			draw_rect(Rect2(x + 10.0, fy - 50.0, 74.0, 50.0), _nc(Color("8b5a2b")))
			draw_rect(Rect2(x + 6.0, fy - 54.0, 82.0, 8.0), _nc(Color("c58b4a")))
			draw_rect(Rect2(x + 30.0, fy - 78.0, 26.0, 20.0), _nc(Color("2b3350")))
			draw_rect(Rect2(x + 33.0, fy - 75.0, 20.0, 14.0), Color("8fd3ff") if _dark < 0.5 else Color("ffe9a8"))
	if slots.is_empty():
		_rack(x0 + 30.0, fy - 6.0, 90.0, 3, 1)
		_rack(x1 - 130.0, fy - 6.0, 90.0, 2, 4)


func _desk_person(x: float, fy: float, e: Dictionary) -> void:
	# kursi, orang duduk, meja + monitor
	draw_rect(Rect2(x - 22.0, fy - 28.0, 28.0, 6.0), _nc(Color("333a52")))
	draw_rect(Rect2(x - 26.0, fy - 56.0, 6.0, 30.0), _nc(Color("333a52")))
	draw_rect(Rect2(x - 12.0, fy - 22.0, 5.0, 22.0), _nc(Color("333a52")))
	_person(x - 8.0, fy, e, "sit", tt + float(e["id"]))
	draw_rect(Rect2(x + 14.0, fy - 46.0, 82.0, 6.0), _nc(Color("a8733d")))
	draw_rect(Rect2(x + 22.0, fy - 40.0, 6.0, 40.0), _nc(Color("7b5228")))
	draw_rect(Rect2(x + 82.0, fy - 40.0, 6.0, 40.0), _nc(Color("7b5228")))
	var screen_on: Color = Color("8fd3ff") if _dark < 0.5 else Color("e6f4ff")
	draw_rect(Rect2(x + 44.0, fy - 84.0, 40.0, 30.0), _nc(Color("1d2236")))
	draw_rect(Rect2(x + 47.0, fy - 81.0, 34.0, 24.0), screen_on)
	draw_rect(Rect2(x + 60.0, fy - 54.0, 8.0, 8.0), _nc(Color("1d2236")))
	if bool(e["rest"]):
		_text("Zz", x + 6.0, fy - 112.0, 24, Color("c8e6ff"))


# --- ruko

func _b_ruko(by: float) -> void:
	var x0: float = 60.0
	var x1: float = 650.0
	var gh: float = 190.0
	var top: float = by - gh - 130.0
	# lantai atas
	draw_rect(Rect2(x0, top, x1 - x0, 130.0), _nc(brand.lightened(0.62)))
	draw_rect(Rect2(x0 - 8.0, top - 14.0, x1 - x0 + 16.0, 16.0), _nc(brand.darkened(0.15)))
	for i in range(3):
		var wx: float = x0 + 40.0 + float(i) * 180.0
		draw_rect(Rect2(wx, top + 30.0, 110.0, 76.0), _nc(Color("33415c")))
		var gl: Color = Color("a9dcff") if _dark < 0.5 else Color("ffd98a")
		draw_rect(Rect2(wx + 5.0, top + 35.0, 100.0, 66.0), gl if _dark > 0.4 else _nc(gl))
		draw_line(Vector2(wx + 55.0, top + 35.0), Vector2(wx + 55.0, top + 101.0), _nc(Color("33415c")), 4.0)
		draw_rect(Rect2(wx - 6.0, top + 104.0, 122.0, 8.0), _nc(Color("33415c")))
		if _dark > 0.4:
			_glow(wx + 55.0, top + 68.0, 90.0, Color("ffd98a"))
	# tandon di atap
	draw_rect(Rect2(x1 - 90.0, top - 64.0, 64.0, 50.0), _nc(Color("3a8fd6")))
	draw_rect(Rect2(x1 - 94.0, top - 68.0, 72.0, 8.0), _nc(Color("2a6aa6")))
	draw_rect(Rect2(x1 - 80.0, top - 14.0, 6.0, 12.0), _nc(Color("555")))
	draw_rect(Rect2(x1 - 44.0, top - 14.0, 6.0, 12.0), _nc(Color("555")))
	# papan nama
	_sign(x0 + 24.0, top + 4.0, x1 - x0 - 48.0, 28.0, 22)
	# lantai dasar (terbuka)
	_interior(x0 + 14.0, x1 - 14.0, by - gh, by, Color("f3e3c3"), Color("b78a5c"))
	_staff(x0 + 40.0, x1 - 60.0, by - 14.0)
	# tiang
	draw_rect(Rect2(x0, by - gh, 16.0, gh), _nc(brand.lightened(0.45)))
	draw_rect(Rect2(x1 - 16.0, by - gh, 16.0, gh), _nc(brand.lightened(0.45)))
	_awning(x0, x1, by - gh - 4.0, 34.0, 12)
	_plant(x0 - 8.0, by + 4.0)


# --- gudang

func _b_gudang(by: float) -> void:
	var x0: float = 36.0
	var x1: float = 740.0
	var hh: float = 250.0
	var top: float = by - hh
	draw_rect(Rect2(x0, top, x1 - x0, hh), _nc(Color("b8c4d6")))
	var ly: float = top
	while ly < by:
		draw_rect(Rect2(x0, ly, x1 - x0, 2.0), _nc(Color("98a6bb")))
		ly += 14.0
	# atap berpelana
	var mid: float = (x0 + x1) * 0.5
	_poly([Vector2(x0 - 22.0, top + 8.0), Vector2(mid, top - 78.0), Vector2(x1 + 22.0, top + 8.0)], _nc(Color("69788f")))
	_poly([Vector2(x0 - 22.0, top + 8.0), Vector2(mid, top - 78.0), Vector2(mid, top - 62.0), Vector2(x0 - 22.0, top + 22.0)], _nc(Color("57657b")))
	# papan nama besar
	_sign(mid - 190.0, top - 40.0, 380.0, 38.0, 26)
	# dua bay terbuka
	var bays: Array = [[x0 + 30.0, mid - 22.0], [mid + 22.0, x1 - 30.0]]
	var idx: int = 0
	for b in bays:
		var bx0: float = float(b[0])
		var bx1: float = float(b[1])
		_interior(bx0, bx1, by - 200.0, by, Color("d7dce6"), Color("8c93a1"))
		# rolling door yang terangkat
		var d: float = by - 200.0
		draw_rect(Rect2(bx0, d, bx1 - bx0, 40.0), _nc(Color("8794a8")))
		var rl: float = d
		while rl < d + 40.0:
			draw_rect(Rect2(bx0, rl, bx1 - bx0, 2.0), _nc(Color("6d7a8f")))
			rl += 7.0
		if idx == 0:
			_staff(bx0 + 30.0, bx1 - 20.0, by - 14.0)
		else:
			_rack(bx0 + 20.0, by - 16.0, 110.0, 4, 2)
			_rack(bx0 + 150.0, by - 16.0, 110.0, 3, 5)
			# palet
			for k in range(3):
				_box(bx1 - 130.0 + float(k) * 36.0, by - 50.0, 32.0, 34.0, Color("c8955a"))
		idx += 1
	draw_rect(Rect2(mid - 22.0, top + 40.0, 44.0, hh - 40.0), _nc(Color("8794a8")))
	draw_rect(Rect2(x0, by - 6.0, x1 - x0, 6.0), _nc(Color("7f8797")))


# --- kios

func _b_kios(by: float) -> void:
	var x0: float = 90.0
	var x1: float = 620.0
	var hh: float = 215.0
	var top: float = by - hh
	# kios tetangga
	_neighbor(0.0, 90.0, by, 170.0, Color("3ba776"), Color("ffd24a"))
	_neighbor(x1, x1 + 130.0, by, 180.0, Color("8a5cf6"), Color("f4f7fb"))
	# badan
	draw_rect(Rect2(x0, top, x1 - x0, hh), _nc(Color("fbf1da")))
	draw_rect(Rect2(x0 - 6.0, top - 12.0, x1 - x0 + 12.0, 16.0), _nc(brand.darkened(0.1)))
	_sign(x0 + 20.0, top - 56.0, x1 - x0 - 40.0, 40.0, 24)
	# bendera pasar
	var fx: float = x0 - 20.0
	var k: int = 0
	draw_line(Vector2(x0 - 20.0, top - 10.0), Vector2(x1 + 60.0, top - 22.0), _nc(Color("444")), 2.0)
	while fx < x1 + 56.0:
		var fcol: Color = [Color("ff5a5f"), Color("ffd24a"), Color("3ba776"), Color("4aa8ff")][k % 4]
		_poly([Vector2(fx, top - 10.0 - (fx - x0) * 0.02), Vector2(fx + 16.0, top - 9.0 - (fx - x0) * 0.02), Vector2(fx + 8.0, top + 8.0 - (fx - x0) * 0.02)], _nc(fcol))
		fx += 24.0
		k += 1
	# dalam kios
	_interior(x0 + 12.0, x1 - 12.0, top + 8.0, by, Color("fff4d6"), Color("c7a57a"))
	_staff(x0 + 40.0, x1 - 60.0, by - 14.0)
	# etalase depan
	draw_rect(Rect2(x0 + 12.0, by - 44.0, x1 - x0 - 24.0, 44.0), _nc(Color("a8733d")))
	draw_rect(Rect2(x0 + 8.0, by - 50.0, x1 - x0 - 16.0, 8.0), _nc(Color("d49a58")))
	for i in range(5):
		_box(x0 + 40.0 + float(i) * 96.0, by - 78.0, 34.0, 28.0, Color("c8955a"))
	_awning(x0, x1, top + 4.0, 44.0, 16, true)


func _neighbor(x0: float, x1: float, by: float, hh: float, wall: Color, awn: Color) -> void:
	draw_rect(Rect2(x0, by - hh, x1 - x0, hh), _nc(wall.lightened(0.3)))
	draw_rect(Rect2(x0 + 8.0, by - hh * 0.62, x1 - x0 - 16.0, hh * 0.62), _nc(Color("fff4d6").darkened(0.12)))
	var sx: float = x0
	var i: int = 0
	while sx < x1:
		draw_rect(Rect2(sx, by - hh * 0.64, minf(18.0, x1 - sx), 22.0), _nc(awn if i % 2 == 0 else Color("fdfdfd")))
		sx += 18.0
		i += 1


# --- desa

func _b_desa(by: float) -> void:
	var x0: float = 120.0
	var x1: float = 580.0
	var hh: float = 170.0
	var top: float = by - hh
	# pohon kelapa
	_palm(60.0, by + 4.0, 1.0)
	_palm(680.0, by + 4.0, 0.9)
	# dinding kayu
	draw_rect(Rect2(x0, top, x1 - x0, hh), _nc(Color("a8733d")))
	var px: float = x0
	while px < x1:
		draw_line(Vector2(px, top), Vector2(px, by), _nc(Color("8b5a2b")), 2.0)
		px += 22.0
	# atap joglo
	_poly([Vector2(x0 - 44.0, top + 12.0), Vector2(x0 + 60.0, top - 74.0), Vector2(x1 - 60.0, top - 74.0), Vector2(x1 + 44.0, top + 12.0)], _nc(Color("b5452f")))
	var rx: float = x0 - 30.0
	var j: int = 0
	while rx < x1 + 30.0:
		draw_line(Vector2(rx, top + 8.0), Vector2(rx + 18.0, top - 70.0 + absf(rx - (x0 + x1) * 0.5) * 0.0), _nc(Color("8f3322")), 2.0)
		rx += 24.0
		j += 1
	_poly([Vector2(x0 + 60.0, top - 74.0), Vector2(x1 - 60.0, top - 74.0), Vector2(x1 - 90.0, top - 110.0), Vector2(x0 + 90.0, top - 110.0)], _nc(Color("9c3a28")))
	# papan nama kayu
	_sign(x0 + 80.0, top - 70.0, x1 - x0 - 160.0, 30.0, 20)
	# ruang dalam
	_interior(x0 + 18.0, x1 - 18.0, top + 14.0, by, Color("f0dcb4"), Color("a97b4f"))
	_staff(x0 + 50.0, x1 - 50.0, by - 14.0)
	# pagar teras
	draw_rect(Rect2(x0 - 26.0, by - 40.0, x1 - x0 + 52.0, 6.0), _nc(Color("6e4520")))
	var fx: float = x0 - 22.0
	while fx < x1 + 22.0:
		draw_rect(Rect2(fx, by - 40.0, 5.0, 40.0), _nc(Color("6e4520")))
		fx += 26.0
	# teras
	draw_rect(Rect2(x0 - 30.0, by - 6.0, x1 - x0 + 60.0, 8.0), _nc(Color("8b5a2b")))


# ---------------------------------------------------------------- perabot bangunan

func _sign(x: float, y: float, w: float, h: float, base_size: int) -> void:
	draw_rect(Rect2(x, y, w, h), _nc(brand.darkened(0.25)))
	draw_rect(Rect2(x + 3.0, y + 3.0, w - 6.0, h - 6.0), _nc(brand))
	var fs: int = clampi(base_size - maxi(0, company.length() - 11), 14, base_size)
	_text(company.to_upper(), x, y + h * 0.5 + float(fs) * 0.36, fs, Color(1, 1, 1), w)
	if _dark > 0.4:
		_glow(x + w * 0.5, y + h * 0.5, w * 0.5, brand.lightened(0.4))


func _awning(x0: float, x1: float, y: float, h: float, stripes: int, strong: bool = false) -> void:
	var sw: float = (x1 - x0 + 16.0) / float(stripes)
	for i in range(stripes):
		var col: Color = brand if i % 2 == 0 else Color("fdfdfd")
		var ax: float = x0 - 8.0 + float(i) * sw
		_poly([Vector2(ax, y), Vector2(ax + sw, y), Vector2(ax + sw, y + h - 8.0), Vector2(ax + sw * 0.5, y + h), Vector2(ax, y + h - 8.0)], _nc(col))
	draw_rect(Rect2(x0 - 8.0, y - 3.0, x1 - x0 + 16.0, 5.0), _nc(brand.darkened(0.3)))


func _plant(x: float, y: float) -> void:
	_ellipse(x, y, 16.0, 4.0, Color(0, 0, 0, 0.2))
	draw_rect(Rect2(x - 11.0, y - 22.0, 22.0, 22.0), _nc(Color("b5603a")))
	draw_circle(Vector2(x, y - 34.0), 16.0, _nc(Color("3fa05a")))
	draw_circle(Vector2(x - 12.0, y - 28.0), 11.0, _nc(Color("2f8a4a")))
	draw_circle(Vector2(x + 12.0, y - 28.0), 11.0, _nc(Color("4bb36a")))


func _palm(x: float, y: float, s: float) -> void:
	var sway: float = sin(tt * 1.3 + x) * 5.0
	var trunk: Array = [Vector2(x - 7.0 * s, y), Vector2(x + 7.0 * s, y), Vector2(x + 4.0 * s + sway * 0.4, y - 190.0 * s), Vector2(x - 4.0 * s + sway * 0.4, y - 190.0 * s)]
	_poly(trunk, _nc(Color("8b6a45")))
	var cx: float = x + sway * 0.4
	var cy: float = y - 190.0 * s
	for i in range(7):
		var a: float = -PI + float(i) / 6.0 * PI
		var ex: float = cx + cos(a) * 82.0 * s + sway
		var ey: float = cy + sin(a) * 42.0 * s + 34.0 * s * absf(cos(a))
		draw_line(Vector2(cx, cy), Vector2(ex, ey), _nc(Color("2f8a4a")), 9.0 * s)
		draw_line(Vector2(cx, cy), Vector2((cx + ex) * 0.5, (cy + ey) * 0.5 - 4.0), _nc(Color("46b066")), 5.0 * s)
	draw_circle(Vector2(cx - 5.0 * s, cy + 8.0 * s), 7.0 * s, _nc(Color("6b4a2a")))
	draw_circle(Vector2(cx + 7.0 * s, cy + 10.0 * s), 7.0 * s, _nc(Color("6b4a2a")))


# ---------------------------------------------------------------- orang

func _person(x: float, y: float, e: Dictionary, mode: String, ph: float, flip: bool = false, s: float = 1.0) -> void:
	var id: int = int(e.get("id", 1))
	var skin: Color = _nc(SKIN[id % SKIN.size()])
	var hair: Color = _nc(HAIR[(id * 3) % HAIR.size()])
	var pos: String = str(e.get("pos", "sortir"))
	var shirt: Color = _nc(GameData.POSITION_COLOR.get(pos, Color.WHITE))
	if pos == "pedestrian":
		var pal: Array = [Color("e8453c"), Color("8d99ae"), Color("2a9d8f"), Color("e9c46a"), Color("c77dff")]
		shirt = _nc(pal[id % pal.size()])
	var pants: Color = _nc(Color("2b3350"))
	_xf(x, y, s, flip)
	_ellipse(0.0, 0.0, 22.0, 5.0, Color(0, 0, 0, 0.22))
	var sw: float = sin(ph * 8.0) * 9.0 if mode == "walk" else 0.0
	var bob: float = sin(ph * 3.0 + float(id)) * 1.2 if (mode == "stand" or mode == "carry") else 0.0
	if mode == "sit":
		# paha mendatar, betis turun
		draw_rect(Rect2(-8.0, -30.0, 30.0, 10.0), pants)
		draw_rect(Rect2(14.0, -30.0, 10.0, 30.0), pants)
		draw_rect(Rect2(10.0, -4.0, 20.0, 5.0), _nc(Color("1d2236")))
		_torso(0.0, -34.0 + bob, shirt, pos, 26.0)
		var arm_y: float = -52.0 + sin(ph * 10.0) * 2.0
		draw_line(Vector2(0.0, -64.0), Vector2(30.0, arm_y), skin, 7.0)
		_head(2.0, -84.0 + bob, skin, hair, pos, ph)
	else:
		# kaki
		var lf: float = -6.0 + sw
		var rf: float = 6.0 - sw
		draw_rect(Rect2(-12.0 + lf * 0.3, -32.0, 10.0, 32.0), pants)
		draw_rect(Rect2(2.0 + rf * 0.3, -32.0, 10.0, 32.0), pants)
		draw_rect(Rect2(-13.0 + lf * 0.3, -5.0, 16.0, 5.0), _nc(Color("1d2236")))
		draw_rect(Rect2(1.0 + rf * 0.3, -5.0, 16.0, 5.0), _nc(Color("1d2236")))
		_torso(0.0, -34.0 + bob, shirt, pos, 32.0)
		if mode == "carry":
			draw_line(Vector2(0.0, -62.0 + bob), Vector2(22.0, -52.0 + bob), skin, 7.0)
			_box(10.0, -72.0 + bob, 30.0, 26.0, Color("c8955a"))
		else:
			draw_line(Vector2(0.0, -62.0 + bob), Vector2(sw * 0.8 - 2.0, -38.0 + bob), skin, 7.0)
			if pos == "kurir" and mode == "stand":
				_box(12.0, -52.0 + bob, 24.0, 20.0, Color("c8955a"))
				draw_line(Vector2(0.0, -62.0 + bob), Vector2(14.0, -44.0 + bob), skin, 7.0)
		_head(2.0, -80.0 + bob, skin, hair, pos, ph)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(K, K))
	if bool(e.get("rest", false)):
		_text("Zz", x + 6.0, y - 104.0 * s, 24, Color("c8e6ff"))
	elif float(e.get("stamina", 100.0)) < 30.0:
		draw_circle(Vector2(x + 18.0, y - 92.0 * s), 4.0, Color("6ec6ff"))


func _torso(x: float, y: float, shirt: Color, pos: String, h: float) -> void:
	_rrect(x - 16.0, y - h - 6.0, 32.0, h + 10.0, 9.0, shirt)
	if pos == "sortir":
		draw_rect(Rect2(x + 2.0, y - h - 2.0, 5.0, h * 0.6), _nc(Color("f4f7fb")))
	elif pos == "gudang":
		draw_rect(Rect2(x - 16.0, y - h * 0.5, 32.0, 6.0), _nc(Color("ffe14a")))
	elif pos == "kurir":
		draw_rect(Rect2(x - 16.0, y - h * 0.62, 32.0, 5.0), _nc(Color("fdfdfd")))


func _head(x: float, y: float, skin: Color, hair: Color, pos: String, ph: float) -> void:
	draw_circle(Vector2(x - 2.0, y - 2.0), 15.0, hair)
	draw_circle(Vector2(x + 1.0, y + 1.0), 13.0, skin)
	draw_rect(Rect2(x - 6.0, y + 10.0, 10.0, 6.0), skin)
	draw_circle(Vector2(x + 5.0, y), 1.9, Color("1d1a1a"))
	draw_circle(Vector2(x + 10.0, y), 1.9, Color("1d1a1a"))
	draw_line(Vector2(x + 5.0, y + 7.0), Vector2(x + 10.0, y + 7.0), Color("a8483a"), 1.6)
	if pos == "kurir":
		_poly([Vector2(x - 14.0, y - 4.0), Vector2(x - 12.0, y - 14.0), Vector2(x + 4.0, y - 17.0), Vector2(x + 13.0, y - 9.0), Vector2(x + 20.0, y - 6.0), Vector2(x + 14.0, y - 3.0), Vector2(x - 14.0, y - 2.0)], _nc(Color("ff8a1f")))
	elif pos == "gudang":
		_poly([Vector2(x - 15.0, y - 4.0), Vector2(x - 12.0, y - 15.0), Vector2(x + 8.0, y - 16.0), Vector2(x + 15.0, y - 4.0)], _nc(Color("ffd24a")))
	elif pos == "cs":
		draw_arc(Vector2(x - 2.0, y), 15.0, PI, TAU, 14, _nc(Color("1d2236")), 3.0)
		draw_circle(Vector2(x - 14.0, y + 3.0), 4.0, _nc(Color("1d2236")))
		draw_line(Vector2(x - 14.0, y + 5.0), Vector2(x + 3.0, y + 11.0), _nc(Color("1d2236")), 1.8)


# ---------------------------------------------------------------- kendaraan

func _wheel(x: float, y: float, r: float, rot: float) -> void:
	draw_circle(Vector2(x, y), r, _nc(Color("15171f")))
	draw_circle(Vector2(x, y), r * 0.58, _nc(Color("b9bfcc")))
	for i in range(4):
		var a: float = rot + float(i) * PI * 0.5
		draw_line(Vector2(x, y), Vector2(x, y) + Vector2(cos(a), sin(a)) * r * 0.55, _nc(Color("5b6274")), 2.0)
	draw_circle(Vector2(x, y), r * 0.16, _nc(Color("5b6274")))


func _lights(x: float, y: float, dirx: float) -> void:
	if _dark > 0.35:
		_poly([Vector2(x, y), Vector2(x + dirx * 150.0, y + 18.0), Vector2(x + dirx * 150.0, y - 22.0)], Color(1.0, 0.95, 0.7, 0.09 * _dark))
		draw_circle(Vector2(x, y), 6.0, Color(1.0, 0.95, 0.7, 0.9))


func _veh_moto(x: float, y: float, flip: bool, rot: float, col: Color, rider: Dictionary, cargo: bool) -> void:
	_xf(x, y, _vs, flip)
	_ellipse(0.0, 0.0, 52.0, 6.0, Color(0, 0, 0, 0.25))
	_wheel(-30.0, -17.0, 17.0, rot)
	_wheel(32.0, -17.0, 17.0, rot)
	_poly([Vector2(-34.0, -22.0), Vector2(-6.0, -52.0), Vector2(24.0, -50.0), Vector2(36.0, -24.0), Vector2(8.0, -22.0)], _nc(col))
	draw_rect(Rect2(-22.0, -56.0, 40.0, 7.0), _nc(Color("23283a")))
	draw_line(Vector2(24.0, -50.0), Vector2(32.0, -74.0), _nc(Color("23283a")), 4.0)
	draw_line(Vector2(26.0, -76.0), Vector2(40.0, -72.0), _nc(Color("23283a")), 4.0)
	draw_circle(Vector2(42.0, -66.0), 6.0, Color("fff3c4"))
	if cargo:
		_box(-62.0, -82.0, 38.0, 32.0, col.lightened(0.1))
		draw_rect(Rect2(-60.0, -52.0, 34.0, 4.0), _nc(Color("23283a")))
	if not rider.is_empty():
		var id: int = int(rider.get("id", 1))
		draw_rect(Rect2(-12.0, -90.0, 24.0, 40.0), _nc(Color("ff8a1f")))
		draw_line(Vector2(6.0, -82.0), Vector2(30.0, -72.0), _nc(SKIN[id % SKIN.size()]), 7.0)
		draw_circle(Vector2(2.0, -104.0), 14.0, _nc(SKIN[id % SKIN.size()]))
		draw_circle(Vector2(0.0, -108.0), 15.0, _nc(Color("ff8a1f")))
		draw_rect(Rect2(6.0, -108.0, 14.0, 6.0), _nc(Color("ffd9a0")))
	_lights(44.0, -66.0, 1.0)
	_base()


func _veh_box(x: float, y: float, flip: bool, rot: float, col: Color, big: bool, driver: Dictionary) -> void:
	var s: float = (1.0 if not big else 1.12) * _vs
	_xf(x, y, s, flip)
	var len: float = 170.0 if not big else 200.0
	var x_back: float = -len * 0.5
	var cab_x: float = len * 0.5 - 48.0
	_ellipse(0.0, 0.0, len * 0.56, 7.0, Color(0, 0, 0, 0.25))
	# bak
	draw_rect(Rect2(x_back, -104.0, cab_x - x_back - 3.0, 80.0), _nc(Color("f4f7fb")))
	draw_rect(Rect2(x_back, -104.0, cab_x - x_back - 3.0, 22.0), _nc(col))
	draw_rect(Rect2(x_back, -52.0, cab_x - x_back - 3.0, 8.0), _nc(col))
	var fsz: int = 16
	_text(company.to_upper(), x_back, -64.0, fsz, _nc(col.darkened(0.2)), cab_x - x_back - 3.0)
	draw_rect(Rect2(x_back, -24.0, len - 4.0, 8.0), _nc(Color("3a4052")))
	# kabin
	_poly([Vector2(cab_x, -88.0), Vector2(cab_x + 26.0, -88.0), Vector2(cab_x + 46.0, -56.0), Vector2(cab_x + 48.0, -24.0), Vector2(cab_x, -24.0)], _nc(col))
	_poly([Vector2(cab_x + 5.0, -82.0), Vector2(cab_x + 23.0, -82.0), Vector2(cab_x + 38.0, -58.0), Vector2(cab_x + 5.0, -58.0)], _nc(Color("bfe4ff")))
	if not driver.is_empty():
		var id: int = int(driver.get("id", 1))
		draw_circle(Vector2(cab_x + 16.0, -68.0), 9.0, _nc(SKIN[id % SKIN.size()]))
		draw_arc(Vector2(cab_x + 15.0, -70.0), 10.0, PI, TAU, 10, _nc(Color("ff8a1f")), 5.0)
	_wheel(x_back + 38.0, -19.0, 19.0, rot)
	_wheel(cab_x + 26.0, -19.0, 19.0, rot)
	draw_circle(Vector2(len * 0.5 - 2.0, -40.0), 5.0, Color("fff3c4"))
	draw_rect(Rect2(x_back - 2.0, -46.0, 5.0, 10.0), Color("e8453c"))
	_lights(len * 0.5, -40.0, 1.0)
	_base()


func _veh_truk(x: float, y: float, flip: bool, rot: float, col: Color, driver: Dictionary) -> void:
	_xf(x, y, _vs, flip)
	var len: float = 232.0
	var x_back: float = -len * 0.5
	var cab_x: float = len * 0.5 - 56.0
	_ellipse(0.0, 0.0, len * 0.56, 7.0, Color(0, 0, 0, 0.25))
	draw_rect(Rect2(x_back, -128.0, cab_x - x_back - 3.0, 100.0), _nc(Color("f4f7fb")))
	draw_rect(Rect2(x_back, -128.0, cab_x - x_back - 3.0, 24.0), _nc(col))
	draw_rect(Rect2(x_back, -62.0, cab_x - x_back - 3.0, 10.0), _nc(col))
	_text(company.to_upper(), x_back, -80.0, 20, _nc(col.darkened(0.2)), cab_x - x_back - 3.0)
	draw_rect(Rect2(x_back, -28.0, len - 4.0, 10.0), _nc(Color("3a4052")))
	_poly([Vector2(cab_x, -98.0), Vector2(cab_x + 32.0, -98.0), Vector2(cab_x + 54.0, -62.0), Vector2(cab_x + 56.0, -28.0), Vector2(cab_x, -28.0)], _nc(col))
	_poly([Vector2(cab_x + 6.0, -92.0), Vector2(cab_x + 28.0, -92.0), Vector2(cab_x + 44.0, -66.0), Vector2(cab_x + 6.0, -66.0)], _nc(Color("bfe4ff")))
	if not driver.is_empty():
		var id: int = int(driver.get("id", 1))
		draw_circle(Vector2(cab_x + 20.0, -76.0), 10.0, _nc(SKIN[id % SKIN.size()]))
		draw_arc(Vector2(cab_x + 19.0, -78.0), 11.0, PI, TAU, 10, _nc(Color("ff8a1f")), 5.0)
	_wheel(x_back + 36.0, -21.0, 21.0, rot)
	_wheel(x_back + 82.0, -21.0, 21.0, rot)
	_wheel(cab_x + 30.0, -21.0, 21.0, rot)
	draw_circle(Vector2(len * 0.5 - 2.0, -44.0), 5.5, Color("fff3c4"))
	draw_rect(Rect2(x_back - 2.0, -54.0, 5.0, 12.0), Color("e8453c"))
	_lights(len * 0.5, -44.0, 1.0)
	_base()


# lalu lintas latar (tanpa logo)
func _veh_car(x: float, y: float, flip: bool, rot: float, ci: int) -> void:
	var cols: Array = [Color("e8453c"), Color("4aa8ff"), Color("f4f7fb"), Color("ffd24a"), Color("3ba776"), Color("8a5cf6")]
	var col: Color = cols[ci % cols.size()]
	_xf(x, y, 1.0, flip)
	_ellipse(0.0, 0.0, 66.0, 6.0, Color(0, 0, 0, 0.25))
	_poly([Vector2(-62.0, -22.0), Vector2(-60.0, -44.0), Vector2(-30.0, -48.0), Vector2(-16.0, -70.0), Vector2(30.0, -70.0), Vector2(46.0, -48.0), Vector2(64.0, -42.0), Vector2(64.0, -22.0)], _nc(col))
	_poly([Vector2(-26.0, -48.0), Vector2(-14.0, -65.0), Vector2(4.0, -65.0), Vector2(4.0, -48.0)], _nc(Color("bfe4ff")))
	_poly([Vector2(10.0, -48.0), Vector2(10.0, -65.0), Vector2(28.0, -65.0), Vector2(40.0, -48.0)], _nc(Color("bfe4ff")))
	_wheel(-34.0, -17.0, 17.0, rot)
	_wheel(38.0, -17.0, 17.0, rot)
	draw_circle(Vector2(62.0, -36.0), 4.5, Color("fff3c4"))
	_lights(64.0, -36.0, 1.0)
	_base()


func _veh_angkot(x: float, y: float, flip: bool, rot: float) -> void:
	_xf(x, y, 1.0, flip)
	_ellipse(0.0, 0.0, 78.0, 6.0, Color(0, 0, 0, 0.25))
	_poly([Vector2(-74.0, -22.0), Vector2(-74.0, -78.0), Vector2(36.0, -80.0), Vector2(60.0, -54.0), Vector2(74.0, -48.0), Vector2(74.0, -22.0)], _nc(Color("2f9be8")))
	draw_rect(Rect2(-74.0, -52.0, 148.0, 8.0), _nc(Color("fdfdfd")))
	for i in range(3):
		draw_rect(Rect2(-64.0 + float(i) * 36.0, -72.0, 28.0, 18.0), _nc(Color("bfe4ff")))
	_poly([Vector2(42.0, -72.0), Vector2(54.0, -58.0), Vector2(30.0, -58.0), Vector2(30.0, -72.0)], _nc(Color("bfe4ff")))
	_wheel(-42.0, -17.0, 17.0, rot)
	_wheel(42.0, -17.0, 17.0, rot)
	draw_circle(Vector2(72.0, -38.0), 4.5, Color("fff3c4"))
	_lights(74.0, -38.0, 1.0)
	_base()


func _veh_truck_bg(x: float, y: float, flip: bool, rot: float, ci: int) -> void:
	var cols: Array = [Color("8a5cf6"), Color("e8453c"), Color("3ba776"), Color("ffb627"), Color("4aa8ff"), Color("f4f7fb")]
	var col: Color = cols[ci % cols.size()]
	_xf(x, y, 1.0, flip)
	_ellipse(0.0, 0.0, 100.0, 6.0, Color(0, 0, 0, 0.25))
	draw_rect(Rect2(-94.0, -100.0, 128.0, 76.0), _nc(col.lightened(0.15)))
	draw_rect(Rect2(-94.0, -100.0, 128.0, 8.0), _nc(col.darkened(0.2)))
	_poly([Vector2(38.0, -78.0), Vector2(62.0, -78.0), Vector2(84.0, -46.0), Vector2(84.0, -24.0), Vector2(38.0, -24.0)], _nc(Color("f4f7fb")))
	_poly([Vector2(44.0, -72.0), Vector2(60.0, -72.0), Vector2(76.0, -48.0), Vector2(44.0, -48.0)], _nc(Color("bfe4ff")))
	draw_rect(Rect2(-94.0, -26.0, 180.0, 6.0), _nc(Color("3a4052")))
	_wheel(-60.0, -19.0, 19.0, rot)
	_wheel(-22.0, -19.0, 19.0, rot)
	_wheel(60.0, -19.0, 19.0, rot)
	draw_circle(Vector2(83.0, -38.0), 4.5, Color("fff3c4"))
	_lights(84.0, -38.0, 1.0)
	_base()


# ---------------------------------------------------------------- lahan parkir dan armada

func _lot_x() -> float:
	if office_id == "gudang":
		return 640.0
	if office_id == "kios":
		return 520.0
	if office_id == "desa":
		return 480.0
	return 550.0


func _spot_x(i: int, n: int) -> float:
	var xs: Array = _spots()
	if i < xs.size():
		return float(xs[i])
	return W - 60.0


## Posisi parkir semua kendaraan (kurir + kendaraan cadangan), disusun dari kiri ke kanan.
func _spots() -> Array:
	var items: Array = _lot_items()
	var start: float = _lot_x() + 10.0
	var span: float = W - 30.0 - start
	var total: float = 0.0
	for it in items:
		total += _veh_width(it["veh"])
	var gap: float = 10.0
	var need: float = total + gap * float(maxi(items.size() - 1, 0))
	_vs = clampf(span / maxf(need, 1.0), 0.62, 1.0)
	var res: Array = []
	var cx: float = start
	for it in items:
		var w: float = _veh_width(it["veh"]) * _vs
		res.append(cx + w * 0.5)
		cx += w + gap * _vs
	return res


## Daftar {"emp","veh"}: pasangan kurir lebih dulu, lalu kendaraan cadangan tanpa kurir.
func _lot_items() -> Array:
	var items: Array = []
	var used: Dictionary = {}
	for p in _pairs:
		items.append(p)
		var vv: Dictionary = p["veh"]
		if not vv.is_empty():
			used[int(vv["id"])] = true
	for v in vehicles:
		if not used.has(int(v["id"])):
			items.append({"emp": {}, "veh": v})
	return items


func _veh_width(v: Dictionary) -> float:
	if v.is_empty():
		return 60.0
	var t: String = str(v["type"])
	if t == "truk":
		return 232.0
	if t == "boks":
		return 190.0
	return 100.0


func _draw_lot_and_fleet(sw: float) -> void:
	var lane_y: float = H - 84.0
	var items: Array = _lot_items()
	var xs: Array = _spots()
	var n: int = _pairs.size()
	_draw_pile(_lot_x() - 70.0, sw + 30.0)
	for i in range(items.size()):
		var it: Dictionary = items[i]
		var e: Dictionary = it["emp"]
		var v: Dictionary = it["veh"]
		if e.is_empty():
			_draw_vehicle(v, float(xs[i]), lane_y, false, 0.0, {}, false)
		else:
			_draw_pair(i, n, items.size(), float(xs[i]), lane_y, sw, v, e)
	_vs = 1.0


func _draw_vehicle(v: Dictionary, x: float, y: float, flip: bool, rot: float, who: Dictionary, loaded: bool) -> void:
	var t: String = str(v["type"])
	var shake: float = sin(tt * 40.0) * 0.5 if not who.is_empty() else 0.0
	if t == "moto":
		_veh_moto(x, y + shake, flip, rot, brand, who, true)
	elif t == "boks":
		_veh_box(x, y + shake, flip, rot, brand, false, who)
	else:
		_veh_truk(x, y + shake, flip, rot, brand, who)


func _draw_pair(i: int, n: int, total: int, sx: float, lane_y: float, sw: float, v: Dictionary, e: Dictionary) -> void:
	var d0: float = _depart_start(i, n)
	var r0: float = _return_start(i, n)
	var q: float = run_p if running else -1.0
	var x: float = sx
	var moving: bool = false
	var visible_on_road: bool = true
	if q >= 0.0:
		if q >= d0 and q < d0 + 0.14:
			var f: float = (q - d0) / 0.14
			x = lerpf(sx, W + 300.0, f * f)
			moving = true
		elif q >= d0 + 0.14 and q < r0:
			visible_on_road = false
		elif q >= r0 and q < r0 + 0.16:
			var g: float = (q - r0) / 0.16
			x = lerpf(-300.0, sx, 1.0 - (1.0 - g) * (1.0 - g))
			moving = true
	var rot: float = tt * (14.0 if moving else 0.0)
	var away: bool = q >= 0.0 and not moving and not visible_on_road
	# kurir di trotoar (hanya kalau kendaraan di tempat)
	var courier_x: float = sx - _veh_width(v) * _vs * 0.5 - 6.0
	if not away and not moving:
		_person(courier_x, sw + 34.0, e, "stand", tt + float(e["id"]), false, 0.9)
	if away:
		return
	if v.is_empty():
		if moving:
			_person(x, lane_y, e, "walk", tt * 1.4)
		return
	var who: Dictionary = e if moving else {}
	_draw_vehicle(v, x, lane_y, false, rot, who, true)


func _draw_pile(x: float, y: float) -> void:
	var count: int = clampi(int(float(incoming) / 9.0 * pile_scale), 1, 14)
	var row: int = 0
	var placed: int = 0
	var per_row: int = 5
	while placed < count:
		var in_row: int = mini(per_row - row, count - placed)
		for k in range(in_row):
			var bx: float = x + (float(k) - float(in_row) * 0.5) * 30.0
			var by2: float = y - float(row) * 24.0
			_box(bx, by2 - 22.0, 28.0, 22.0, Color("c8955a") if (k + row) % 2 == 0 else Color("b9824a"))
		placed += in_row
		row += 1
		if row >= per_row:
			break


# ---------------------------------------------------------------- lalu lintas dan pejalan kaki

func _draw_traffic() -> void:
	var lane_y: float = H - 24.0
	for t in traffic:
		var flip: bool = float(t["dir"]) < 0.0
		var rot: float = tt * 12.0 * float(t["dir"])
		var k: String = str(t["kind"])
		var x: float = float(t["x"])
		if k == "car":
			_veh_car(x, lane_y, flip, rot, int(t["c"]))
		elif k == "angkot":
			_veh_angkot(x, lane_y, flip, rot)
		elif k == "truck":
			_veh_truck_bg(x, lane_y, flip, rot, int(t["c"]))
		else:
			var rider: Dictionary = {"id": 40 + int(t["c"]), "pos": "kurir"}
			_veh_moto(x, lane_y - 4.0, flip, rot, Color("5b6274"), rider, false)


func _draw_sidewalk_props(sw: float) -> void:
	# pejalan kaki di trotoar belakang
	for w in walkers:
		var e: Dictionary = {"id": int(w["id"]), "pos": "pedestrian", "rest": false, "stamina": 100.0}
		var fl: bool = float(w["dir"]) < 0.0
		_person(float(w["x"]), sw + 30.0, e, "walk", tt * 0.7 + float(w["id"]), fl, 0.92)


func _draw_foreground(sw: float) -> void:
	# tiang lampu
	for lx in [24.0, 1050.0]:
		draw_rect(Rect2(lx - 4.0, sw - 140.0, 8.0, 160.0), _nc(Color("4a5163")))
		draw_rect(Rect2(lx - 26.0, sw - 144.0, 40.0, 7.0), _nc(Color("4a5163")))
		draw_rect(Rect2(lx - 30.0, sw - 140.0, 22.0, 8.0), Color("fff3c4") if _dark > 0.3 else _nc(Color("d9dde6")))
		_glow(lx - 18.0, sw - 128.0, 80.0, Color("ffe9a8"))
		if _dark > 0.3:
			_poly([Vector2(lx - 26.0, sw - 132.0), Vector2(lx - 70.0, sw + 38.0), Vector2(lx + 24.0, sw + 38.0)], Color(1.0, 0.92, 0.6, 0.07 * _dark))


func _draw_floaters() -> void:
	var font: Font = ThemeDB.fallback_font
	for f in floaters:
		var a: float = float(f["age"])
		var alpha: float = clampf(1.6 - a * 0.7, 0.0, 1.0)
		var px: float = float(f["x"]) - 130.0
		var py: float = float(f["y"]) - a * 48.0
		draw_string_outline(font, Vector2(px, py), str(f["text"]), HORIZONTAL_ALIGNMENT_CENTER, 260.0, 30, 6, Color(0.05, 0.2, 0.12, alpha))
		draw_string(font, Vector2(px, py), str(f["text"]), HORIZONTAL_ALIGNMENT_CENTER, 260.0, 30, Color(0.35, 1.0, 0.65, alpha))


func _draw_night_overlay() -> void:
	# selubung biru tipis agar malam terasa
	if _dark > 0.05:
		draw_rect(Rect2(0, 0, W, H), Color(0.04, 0.08, 0.24, _dark * 0.16))
