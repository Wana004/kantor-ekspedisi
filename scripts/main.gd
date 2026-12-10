extends Control
## Semua tampilan dibuat lewat kode. Bagian atas layar selalu pemandangan 2D kantor
## (OfficeScene), di bawahnya kartu-kartu informasi dan menu navigasi.
## Layar: menu, pick, office, team, hire, fleet, report.

const SCENE_H := {
	"menu": 780, "pick": 560, "office": 640, "team": 300,
	"hire": 300, "fleet": 440, "report": 300, "stock": 320, "upgrade": 520,
}
const DEMO_EMPS: Array = [
	{"id": 1, "pos": "kasir", "speed": 5, "rest": false, "stamina": 100.0},
	{"id": 2, "pos": "sortir", "speed": 5, "rest": false, "stamina": 100.0},
	{"id": 4, "pos": "cs", "speed": 5, "rest": false, "stamina": 100.0},
	{"id": 5, "pos": "kurir", "speed": 6, "rest": false, "stamina": 100.0},
	{"id": 6, "pos": "kurir", "speed": 4, "rest": false, "stamina": 100.0},
]
const DEMO_VEH: Array = [{"id": 1, "type": "moto"}, {"id": 2, "type": "boks"}]

var scene: OfficeScene
var scroll: ScrollContainer
var content: VBoxContainer
var header_box: VBoxContainer
var nav_box: HBoxContainer
var overlay: Control = null
var toast_label: Label = null
var current_screen: String = "menu"
var pending_company: String = "Warung Berkah"
var preview_office: String = "desa"
var name_edit: LineEdit = null
var run_button: Button = null
var busy: bool = false


func _ready() -> void:
	theme = UI.make_theme()
	var bg := ColorRect.new()
	bg.color = UI.BG
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var root := VBoxContainer.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_theme_constant_override("separation", 0)
	add_child(root)

	scene = OfficeScene.new()
	scene.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scene.custom_minimum_size = Vector2(0, 780)
	root.add_child(scene)

	var margin := MarginContainer.new()
	margin.size_flags_vertical = Control.SIZE_EXPAND_FILL
	margin.add_theme_constant_override("margin_left", 28)
	margin.add_theme_constant_override("margin_right", 28)
	margin.add_theme_constant_override("margin_top", 16)
	margin.add_theme_constant_override("margin_bottom", 28)
	root.add_child(margin)

	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", 14)
	margin.add_child(body)

	header_box = VBoxContainer.new()
	body.add_child(header_box)

	scroll = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	body.add_child(scroll)

	content = VBoxContainer.new()
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", 18)
	scroll.add_child(content)

	nav_box = HBoxContainer.new()
	nav_box.add_theme_constant_override("separation", 8)
	body.add_child(nav_box)

	show_screen("menu")


# ------------------------------------------------------------------ pembantu

func _clear(node: Node) -> void:
	for c in node.get_children():
		node.remove_child(c)
		c.queue_free()


func _lbl(text: String, size: int = 32, color: Color = UI.TEXT) -> Label:
	return UI.label(text, size, color, true)


func _btn(text: String, cb: Callable, color: Color = UI.ACCENT, h: int = 92, size: int = 32) -> Button:
	var b: Button = UI.button(text, cb, color, h, size)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return b


func _stat_color(v: float, max_v: float = 10.0) -> Color:
	var r: float = v / max_v
	if r >= 0.65:
		return UI.GOOD
	if r >= 0.4:
		return UI.ACCENT
	return UI.BAD


func _stat_row(parent: Node, name: String, value: float, max_v: float, show: String = "") -> void:
	var r := UI.hrow(parent)
	var l := UI.label(name, 28, UI.MUTED)
	l.custom_minimum_size = Vector2(190, 0)
	r.add_child(l)
	var col: Color = _stat_color(value, max_v)
	var b: ProgressBar = UI.bar(value, max_v, col, 20)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	r.add_child(b)
	var v := UI.label(show if show != "" else str(int(value)), 28, col)
	v.custom_minimum_size = Vector2(70, 0)
	v.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	r.add_child(v)


func _toast(text: String, color: Color = UI.GOOD) -> void:
	if toast_label != null and is_instance_valid(toast_label):
		toast_label.queue_free()
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", 30)
	l.add_theme_color_override("font_color", UI.BG)
	var sb := UI.box(color, 26, 0)
	sb.content_margin_left = 30
	sb.content_margin_right = 30
	l.add_theme_stylebox_override("normal", sb)
	l.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	l.grow_horizontal = Control.GROW_DIRECTION_BOTH
	l.grow_vertical = Control.GROW_DIRECTION_BEGIN
	l.position.y -= 190.0
	add_child(l)
	toast_label = l
	l.modulate.a = 0.0
	var tw: Tween = l.create_tween()
	tw.tween_property(l, "modulate:a", 1.0, 0.15)
	tw.tween_interval(1.4)
	tw.tween_property(l, "modulate:a", 0.0, 0.4)
	tw.tween_callback(l.queue_free)


# ------------------------------------------------------------------ popup

func _close_popup() -> void:
	if overlay != null and is_instance_valid(overlay):
		overlay.queue_free()
	overlay = null


func _popup_press(cb: Callable) -> void:
	_close_popup()
	if cb.is_valid():
		cb.call()


## buttons: Array berisi Dictionary {"text": String, "cb": Callable, "color": Color}
func _popup(title: String, body: String, buttons: Array) -> void:
	_close_popup()
	overlay = Control.new()
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(overlay)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.72)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(center)
	var box := UI.card(center, UI.PANEL2)
	var panel := box.get_parent() as Control
	panel.custom_minimum_size = Vector2(900, 0)
	box.add_child(_lbl(title, 42, UI.ACCENT))
	if body != "":
		box.add_child(_lbl(body, 32, UI.TEXT))
	for bdef in buttons:
		var color: Color = bdef.get("color", UI.ACCENT)
		var cb: Callable = bdef.get("cb", Callable())
		box.add_child(_btn(str(bdef["text"]), _popup_press.bind(cb), color, 96))
	UI.fade_in(dim, 0.15)
	await get_tree().process_frame
	if is_instance_valid(panel):
		UI.pop_in(panel)


func _info(title: String, body: String) -> void:
	_popup(title, body, [{"text": "OK", "cb": Callable(), "color": UI.ACCENT}])


# ------------------------------------------------------------------ navigasi

func _refresh() -> void:
	var sv: int = scroll.scroll_vertical
	show_screen(current_screen, false)
	await get_tree().process_frame
	scroll.scroll_vertical = sv


func _sync_scene() -> void:
	if GameState.started and current_screen != "menu" and current_screen != "pick":
		var est: Dictionary = GameState.estimate()
		scene.set_data(GameState.office_id, GameState.company_name, GameState.employees, GameState.vehicles, int(est["incoming"]), GameState.level, int(est["customers"]))
	elif current_screen == "pick":
		scene.set_data(preview_office, pending_company, DEMO_EMPS, DEMO_VEH, 12, 1, 40)
	else:
		scene.set_data("desa", "Warung Berkah", DEMO_EMPS, DEMO_VEH, 12, 3, 60)


func _resize_scene(screen: String) -> void:
	var h: int = int(SCENE_H.get(screen, 300))
	var tw: Tween = scene.create_tween()
	tw.tween_property(scene, "custom_minimum_size", Vector2(0, h), 0.28).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func show_screen(screen: String, animate: bool = true) -> void:
	if busy:
		return
	current_screen = screen
	_clear(content)
	_clear(header_box)
	_clear(nav_box)
	if animate:
		scroll.scroll_vertical = 0
	run_button = null
	match screen:
		"menu":
			_screen_menu()
		"pick":
			_screen_pick()
		"office":
			_screen_office()
		"team":
			_screen_team()
		"hire":
			_screen_hire()
		"fleet":
			_screen_fleet()
		"stock":
			_screen_stock()
		"upgrade":
			_screen_upgrade()
		"report":
			_screen_report()
	if GameState.started and screen != "menu" and screen != "pick":
		_build_header()
		_build_nav()
	_sync_scene()
	if animate:
		_resize_scene(screen)
		UI.fade_in(content)


func _build_header() -> void:
	var p := PanelContainer.new()
	var sb := UI.box(UI.PANEL, 24, 0)
	sb.content_margin_top = 12
	sb.content_margin_bottom = 12
	p.add_theme_stylebox_override("panel", sb)
	header_box.add_child(p)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	p.add_child(h)
	h.add_child(UI.Icon.new("coin", UI.ACCENT, 46))
	var money_color: Color = UI.GOOD if GameState.money >= 0 else UI.BAD
	var m := UI.label(UI.rp(GameState.money), 32, money_color)
	m.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(m)
	h.add_child(UI.Icon.new("star", UI.ACCENT, 38))
	h.add_child(UI.label("%.1f" % GameState.rating, 30, _stat_color(GameState.rating, 5.0)))
	h.add_child(UI.chip("Lv %d" % GameState.level, UI.PURPLE, 24))
	h.add_child(UI.label("H%d" % GameState.day, 30, UI.TEXT))


func _build_nav() -> void:
	var items: Array = [["office", "Warung"], ["team", "Tim"], ["stock", "Stok"], ["upgrade", "Upgrade"], ["fleet", "Armada"]]
	for it in items:
		var color: Color = UI.ACCENT if current_screen == it[0] else UI.PANEL2
		if current_screen == "hire" and it[0] == "team":
			color = UI.ACCENT
		if current_screen == "report" and it[0] == "office":
			color = UI.ACCENT
		nav_box.add_child(_btn(str(it[1]), _go.bind(str(it[0])), color, 88, 26))


func _go(screen: String) -> void:
	show_screen(screen)


# ------------------------------------------------------------------ menu

func _screen_menu() -> void:
	content.add_child(_lbl("Warung dan Agen Paket", 60, UI.ACCENT))
	content.add_child(_lbl("Jadi Bu Rahma, pemilik warung kampung. Kelola stok, karyawan, dan kendaraan, naikkan level warung, lalu jadi mitra agen paket.", 32, UI.MUTED))
	content.add_child(UI.spacer(8))
	if GameState.has_save():
		content.add_child(_btn("Lanjutkan", _on_continue, UI.ACCENT, 120, 38))
		content.add_child(_btn("Permainan Baru", _on_new_pressed, UI.PANEL2, 110, 34))
	else:
		content.add_child(_btn("Mulai Permainan", _on_new_pressed, UI.ACCENT, 120, 38))
	content.add_child(_lbl("Versi 3. Nama tempat, tokoh, dan perusahaan dalam game ini fiktif.", 26, UI.MUTED))


func _on_continue() -> void:
	if GameState.load_game():
		show_screen("office")
	else:
		_info("Gagal memuat", "Data simpanan tidak bisa dibaca. Mulai permainan baru ya.")


func _on_new_pressed() -> void:
	if GameState.has_save():
		_popup("Mulai dari awal?", "Progres yang tersimpan akan dihapus.", [
			{"text": "Ya, mulai baru", "cb": _start_new, "color": UI.BAD},
			{"text": "Batal", "cb": Callable(), "color": UI.PANEL},
		])
	else:
		_start_new()


func _start_new() -> void:
	GameState.delete_save()
	show_screen("pick")


# ------------------------------------------------------------------ pilih kantor

func _screen_pick() -> void:
	content.add_child(_lbl("Pilih Lokasi Warung", 52, UI.ACCENT))
	content.add_child(_lbl("Nama warungmu (nama fiktif, bukan merek asli):", 28, UI.MUTED))
	name_edit = LineEdit.new()
	name_edit.text = pending_company
	name_edit.max_length = 24
	name_edit.custom_minimum_size = Vector2(0, 90)
	name_edit.add_theme_font_size_override("font_size", 36)
	name_edit.text_changed.connect(_on_name_changed)
	content.add_child(name_edit)

	for id in GameData.OFFICE_ORDER:
		var o: Dictionary = GameData.OFFICES[id]
		var selected: bool = (str(id) == preview_office)
		var box := UI.card(content, UI.PANEL2 if selected else UI.PANEL)
		box.add_child(_lbl(str(o["name"]), 38, UI.ACCENT))
		box.add_child(_lbl(str(o["desc"]), 28, UI.MUTED))
		var r1 := UI.hrow(box)
		r1.add_child(UI.chip("Biaya %s/hari" % UI.rp(int(o["rent"])), UI.BAD))
		r1.add_child(UI.chip("Maks %d orang" % int(o["slots"]), UI.BLUE))
		var r2 := UI.hrow(box)
		r2.add_child(UI.chip("~%d pembeli/hari" % int(o["walkin"]), UI.GOOD))
		r2.add_child(UI.chip("Parkir %d" % int(o["park"]), UI.PURPLE))
		var br := UI.hrow(box)
		br.add_child(_btn("Lihat", _on_preview.bind(str(id)), UI.PANEL2 if not selected else UI.BLUE, 84, 30))
		br.add_child(_btn("Buka warung di sini", _on_pick_office.bind(str(id)), UI.ACCENT, 84, 28))
	content.add_child(_btn("Kembali", _go.bind("menu"), UI.PANEL2, 88, 30))


func _on_name_changed(t: String) -> void:
	pending_company = t if t.strip_edges() != "" else "Warung Berkah"
	scene.company = pending_company
	var h: int = 0
	for i in range(pending_company.length()):
		h += pending_company.unicode_at(i) * (i + 1)
	scene.brand = OfficeScene.BRANDS[h % OfficeScene.BRANDS.size()]


func _on_preview(id: String) -> void:
	preview_office = id
	_refresh()


func _on_pick_office(id: String) -> void:
	if name_edit != null and is_instance_valid(name_edit):
		pending_company = name_edit.text
	GameState.new_game(id, pending_company)
	show_screen("office")
	_show_story(1)


# ------------------------------------------------------------------ kantor

func _screen_office() -> void:
	var o: Dictionary = GameState.office()
	var est: Dictionary = GameState.estimate()
	var lvl: int = GameState.level
	var head := UI.card(content)
	var top := UI.hrow(head)
	var t1 := _lbl(str(o["name"]), 36, UI.ACCENT)
	t1.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(t1)
	top.add_child(UI.chip("Level %d / %d" % [lvl, GameData.MAX_LEVEL], UI.PURPLE))
	head.add_child(UI.bar(float(lvl), float(GameData.MAX_LEVEL), UI.PURPLE, 14))
	head.add_child(_btn("Baca cerita: %s" % str(GameData.STORY[lvl]["title"]), _show_story.bind(lvl), UI.PANEL2, 72, 26))

	# warung
	var cust: float = float(est["customers"])
	var serve: float = float(est["serve_cap"])
	var shop := UI.card(content)
	shop.add_child(_lbl("Warung hari ini", 36, UI.ACCENT))
	var mx: float = maxf(maxf(cust, serve), 1.0)
	_stat_row(shop, "Pembeli", cust, mx, str(int(cust)))
	_stat_row(shop, "Kasir sanggup", serve, mx, str(int(serve)))
	var shelf: int = GameState.shelf_cap()
	for cat in GameData.STOCK_ORDER:
		var have: int = GameState.stock_of(cat)
		var inc: int = GameState.incoming_of(cat)
		var label_txt: String = str(GameData.STOCK[cat]["name"]).split(" ")[0]
		_stat_row(shop, label_txt, float(have), float(shelf), "%d" % have if inc == 0 else "%d+%d" % [have, inc])
	var lack: Array = est["stock_lack"]
	if not lack.is_empty():
		var names: Array = []
		for c in lack:
			names.append(str(GameData.STOCK[c]["name"]))
		shop.add_child(_lbl("Stok kurang untuk: %s. Belanja di menu Stok (tiba besok pagi)." % ", ".join(names), 28, UI.BAD))
	if cust > serve:
		shop.add_child(_lbl("Pembeli lebih banyak dari kemampuan kasir. Rekrut kasir di menu Tim.", 28, UI.ACCENT))

	# paket
	var inc_p: float = float(est["incoming"])
	var sc: float = float(est["sort_cap"])
	var cc: float = float(est["courier_cap"])
	var pk := UI.card(content)
	pk.add_child(_lbl("Paket titipan", 36, UI.ACCENT))
	var mx2: float = maxf(maxf(inc_p, maxf(sc, cc)), 1.0)
	_stat_row(pk, "Paket masuk", inc_p, mx2, str(int(inc_p)))
	_stat_row(pk, "Admin paket", sc, mx2, str(int(sc)))
	_stat_row(pk, "Kurir", cc, mx2, str(int(cc)))
	if lvl < 6:
		pk.add_child(_lbl("Belum jadi mitra resmi, jadi paket masih sedikit. Naikkan level sampai 6 (Rak Paket dan Timbangan).", 26, UI.MUTED))
	if int(est["couriers"]) == 0 and lvl >= 5:
		pk.add_child(_lbl("Belum ada kurir. Atur posisi di menu Tim.", 28, UI.BAD))
	if int(est["walkers"]) > 0:
		pk.add_child(_lbl("%d kurir jalan kaki (muatan cuma %d paket). Beli kendaraan di menu Armada." % [int(est["walkers"]), GameData.WALK_LOAD], 28, UI.ACCENT))

	# biaya
	var wages: int = GameState.payroll()
	var rent: int = int(o["rent"])
	var fuel: int = int(est["fuel"])
	var parcel_gross: int = int(est["can_process"]) * int(o["fee"])
	var shop_gross: int = int(est["shop_revenue"])
	var spent: int = GameState.stock_spent_today
	var cost := UI.card(content)
	cost.add_child(_lbl("Perkiraan untung", 36, UI.ACCENT))
	cost.add_child(_lbl("Penjualan warung   %s" % UI.rp(shop_gross), 30, UI.GOOD))
	cost.add_child(_lbl("Jasa paket   %s" % UI.rp(parcel_gross), 30, UI.GOOD))
	cost.add_child(_lbl("Gaji   -%s" % UI.rp(wages), 30))
	cost.add_child(_lbl("Biaya tetap   -%s" % UI.rp(rent), 30))
	cost.add_child(_lbl("BBM   -%s" % UI.rp(fuel), 30))
	cost.add_child(_lbl("Belanja stok hari ini   -%s" % UI.rp(spent), 30))
	var est_net: int = shop_gross + parcel_gross - wages - rent - fuel - spent
	cost.add_child(_lbl("Untung kasar   %s" % UI.signed_rp(est_net), 34, UI.GOOD if est_net >= 0 else UI.BAD))
	cost.add_child(_lbl("Karyawan %d/%d   Kendaraan %d/%d" % [GameState.employees.size(), GameState.slots_total(), GameState.vehicles.size(), GameState.parking_total()], 26, UI.MUTED))

	if GameState.day <= 3 and not GameState.game_over:
		var tip := UI.card(content, UI.PANEL2)
		tip.add_child(_lbl("Tips Bu Rahma", 34, UI.ACCENT))
		tip.add_child(_lbl("1. Cek stok di menu Stok. Barang habis berarti pembeli pulang kecewa.\n2. Pesanan stok tiba besok pagi, jadi belanja sebelum stok benar-benar habis.\n3. Kasir yang kurang membuat pembeli antre dan pergi. Rekrut di menu Tim.\n4. Kumpulkan uang untuk upgrade supaya warung naik level.", 28, UI.TEXT))
	if GameState.game_over:
		var over := UI.card(content, UI.PANEL2)
		over.add_child(_lbl("Warung bangkrut", 42, UI.BAD))
		over.add_child(_lbl("Utangmu sudah terlalu besar. Mulai lagi dan coba strategi lain.", 30))
		over.add_child(_btn("Mulai ulang", _start_new, UI.ACCENT, 100))
	else:
		run_button = _btn("Buka Warung Hari %d" % GameState.day, _on_run_pressed, UI.ACCENT, 124, 38)
		content.add_child(run_button)
		if not GameState.last_report.is_empty():
			content.add_child(_btn("Laporan hari terakhir", _go.bind("report"), UI.PANEL2, 84, 28))
		content.add_child(_lbl("Karyawan yang diberi istirahat tetap digaji tapi tidak bekerja hari ini.", 26, UI.MUTED))


func _on_run_pressed() -> void:
	if scene.running:
		scene.skip_day()
		return
	if busy:
		return
	var report: Dictionary = GameState.run_day()
	busy = true
	if run_button != null and is_instance_valid(run_button):
		run_button.text = "Lewati animasi"
	scene.play_day(int(report["parcel_revenue"]), int(report["shop_revenue"]))
	await scene.day_finished
	busy = false
	show_screen("report")
	if GameState.game_over:
		_info("Bangkrut!", "Uangmu minus terlalu dalam. Permainan berakhir.")


# ------------------------------------------------------------------ tim

func _screen_team() -> void:
	content.add_child(_lbl("Tim (%d / %d)" % [GameState.employees.size(), GameState.slots_total()], 44, UI.ACCENT))
	content.add_child(_btn("Cari karyawan baru", _go.bind("hire"), UI.GOOD, 88, 30))
	if GameState.employees.is_empty():
		content.add_child(_lbl("Belum ada karyawan. Bu Rahma masih bekerja sendiri.", 30, UI.MUTED))
	for e in GameState.employees:
		_employee_card(e)


func _pos_chip(pos: String) -> PanelContainer:
	return UI.chip(str(GameData.POSITION_LABEL[pos]), GameData.POSITION_COLOR[pos])


func _employee_card(e: Dictionary) -> void:
	var id: int = int(e["id"])
	var box := UI.card(content)
	var pos: String = e["pos"]
	var top := UI.hrow(box)
	var nm := _lbl(str(e["name"]), 38, UI.TEXT)
	nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(nm)
	top.add_child(_pos_chip(pos))
	_stat_row(box, "Cepat", float(e["speed"]), 10.0)
	_stat_row(box, "Teliti", float(e["care"]), 10.0)
	_stat_row(box, "Ramah", float(e["friendly"]), 10.0)
	_stat_row(box, "Stamina", float(e["stamina"]), 100.0)
	_stat_row(box, "Loyalitas", float(e["loyalty"]), 100.0)
	var market: int = GameData.market_wage(int(e["speed"]), int(e["care"]), int(e["friendly"]))
	var wage_color: Color = UI.GOOD if int(e["wage"]) >= market else UI.BAD
	box.add_child(_lbl("Gaji %s / hari (pasaran %s)" % [UI.rp(int(e["wage"])), UI.rp(market)], 26, wage_color))
	var tr := UI.hrow(box)
	for t in e["traits"]:
		tr.add_child(UI.chip(str(t), UI.PURPLE))
	for t in e["traits"]:
		var info: Dictionary = GameData.TRAITS[t]
		box.add_child(_lbl("%s: %s" % [t, info["desc"]], 24, UI.MUTED))

	var b1 := UI.hrow(box)
	b1.add_child(_btn("Ganti posisi", _on_cycle.bind(id), UI.PANEL2, 80, 28))
	var rest_text: String = "Istirahat: Ya" if bool(e["rest"]) else "Istirahat: Tidak"
	b1.add_child(_btn(rest_text, _on_rest.bind(id), UI.GOOD if bool(e["rest"]) else UI.PANEL2, 80, 28))
	var b2 := UI.hrow(box)
	b2.add_child(_btn("Latih", _on_train_menu.bind(id), UI.PANEL2, 80, 28))
	b2.add_child(_btn("Naikkan gaji", _on_raise.bind(id), UI.PANEL2, 80, 28))
	b2.add_child(_btn("Bonus", _on_bonus.bind(id), UI.PANEL2, 80, 28))
	box.add_child(_btn("Pecat", _on_fire_ask.bind(id), UI.BAD, 80, 28))


func _on_cycle(id: int) -> void:
	GameState.cycle_position(id)
	_refresh()


func _on_rest(id: int) -> void:
	GameState.toggle_rest(id)
	_refresh()


func _on_raise(id: int) -> void:
	GameState.raise_wage(id)
	_toast("Gaji dinaikkan")
	_refresh()


func _on_bonus(id: int) -> void:
	var cost: int = GameState.bonus_cost(id)
	_popup("Beri bonus?", "Biaya %s. Loyalitas naik 15." % UI.rp(cost), [
		{"text": "Beri bonus", "cb": _do_bonus.bind(id), "color": UI.ACCENT},
		{"text": "Batal", "cb": Callable(), "color": UI.PANEL},
	])


func _do_bonus(id: int) -> void:
	GameState.give_bonus(id)
	_toast("Bonus diberikan")
	_refresh()


func _on_train_menu(id: int) -> void:
	var e: Dictionary = GameState.find_employee(id)
	if e.is_empty():
		return
	var buttons: Array = []
	var labels: Dictionary = {"speed": "Kecepatan", "care": "Ketelitian", "friendly": "Keramahan"}
	for stat in ["speed", "care", "friendly"]:
		var level: int = int(e[stat])
		var text: String
		if level >= 10:
			text = "%s (%d, maksimal)" % [labels[stat], level]
		else:
			text = "%s %d -> %d  (%s)" % [labels[stat], level, level + 1, UI.rp(GameState.train_cost(id, stat))]
		buttons.append({"text": text, "cb": _do_train.bind(id, stat), "color": UI.ACCENT})
	buttons.append({"text": "Batal", "cb": Callable(), "color": UI.PANEL})
	_popup("Latih %s" % e["name"], "Pilih yang mau dilatih. Setelah naik, gaji pasaran ikut naik.", buttons)


func _do_train(id: int, stat: String) -> void:
	var err: String = GameState.train(id, stat)
	_refresh()
	if err != "":
		_info("Tidak bisa", err)
	else:
		_toast("Pelatihan berhasil")


func _on_fire_ask(id: int) -> void:
	var e: Dictionary = GameState.find_employee(id)
	if e.is_empty():
		return
	var severance: int = int(e["wage"]) * 3
	_popup("Pecat %s?" % e["name"], "Pesangon %s (3 hari gaji)." % UI.rp(severance), [
		{"text": "Ya, pecat", "cb": _do_fire.bind(id), "color": UI.BAD},
		{"text": "Batal", "cb": Callable(), "color": UI.PANEL},
	])


func _do_fire(id: int) -> void:
	GameState.fire(id)
	_refresh()


# ------------------------------------------------------------------ rekrut

func _screen_hire() -> void:
	content.add_child(_lbl("Rekrut", 44, UI.ACCENT))
	content.add_child(_btn("Kembali ke Tim", _go.bind("team"), UI.PANEL2, 80, 28))
	var box := UI.card(content)
	box.add_child(_lbl("Karyawan: %d / %d" % [GameState.employees.size(), GameState.slots_total()], 32))
	box.add_child(_lbl("Pasang lowongan untuk melihat 3 pelamar. Lowongan ditutup saat hari selesai.", 26, UI.MUTED))
	box.add_child(_btn("Pasang lowongan (%s)" % UI.rp(GameData.AD_COST), _on_ads, UI.ACCENT, 100, 30))

	if GameState.applicants.is_empty():
		content.add_child(_lbl("Belum ada pelamar.", 30, UI.MUTED))
	for a in GameState.applicants:
		var id: int = int(a["id"])
		var card := UI.card(content)
		card.add_child(_lbl(str(a["name"]), 38))
		_stat_row(card, "Cepat", float(a["speed"]), 10.0)
		_stat_row(card, "Teliti", float(a["care"]), 10.0)
		_stat_row(card, "Ramah", float(a["friendly"]), 10.0)
		card.add_child(_lbl("Minta gaji %s / hari" % UI.rp(int(a["wage"])), 30, UI.ACCENT))
		var tr := UI.hrow(card)
		for t in a["traits"]:
			tr.add_child(UI.chip(str(t), UI.PURPLE))
		for t in a["traits"]:
			var info: Dictionary = GameData.TRAITS[t]
			card.add_child(_lbl("%s: %s" % [t, info["desc"]], 24, UI.MUTED))
		card.add_child(_btn("Rekrut", _on_hire.bind(id), UI.GOOD, 90, 32))


func _on_ads() -> void:
	var err: String = GameState.open_ads()
	_refresh()
	if err != "":
		_info("Tidak bisa", err)


func _on_hire(id: int) -> void:
	var err: String = GameState.hire(id)
	_refresh()
	if err != "":
		_info("Tidak bisa", err)
	else:
		_toast("Karyawan direkrut")


# ------------------------------------------------------------------ armada

func _screen_fleet() -> void:
	content.add_child(_lbl("Armada", 44, UI.ACCENT))
	var info := UI.card(content)
	info.add_child(_lbl("Parkir terpakai: %d / %d" % [GameState.vehicles.size(), GameState.parking_total()], 32))
	info.add_child(UI.bar(float(GameState.vehicles.size()), float(GameState.parking_total()), UI.BLUE, 18))
	info.add_child(_lbl("Kurir tercepat otomatis mendapat kendaraan terbesar. Kurir tanpa kendaraan jalan kaki dan hanya membawa %d paket sekali jalan." % GameData.WALK_LOAD, 26, UI.MUTED))

	var pairs: Array = GameState.fleet_pairs()
	var driver_of: Dictionary = {}
	for p in pairs:
		var v: Dictionary = p["veh"]
		if not v.is_empty():
			var emp: Dictionary = p["emp"]
			driver_of[int(v["id"])] = str(emp["name"])

	content.add_child(_lbl("Kendaraan kamu", 34, UI.ACCENT))
	if GameState.vehicles.is_empty():
		content.add_child(_lbl("Belum punya kendaraan.", 28, UI.MUTED))
	for v in GameState.vehicles:
		var t: Dictionary = GameData.VEHICLES[str(v["type"])]
		var box := UI.card(content)
		var top := UI.hrow(box)
		var nm := _lbl(str(t["name"]), 34)
		nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		top.add_child(nm)
		top.add_child(UI.chip("%d paket/jalan" % int(t["load"]), UI.GOOD))
		var driver: String = str(driver_of.get(int(v["id"]), ""))
		if driver != "":
			box.add_child(_lbl("Dipakai: %s    BBM %s/hari" % [driver, UI.rp(int(t["fuel"]))], 26, UI.MUTED))
		else:
			box.add_child(_lbl("Parkir, belum ada kurir yang memakai. Tidak makan BBM.", 26, UI.MUTED))
		box.add_child(_btn("Jual (%s)" % UI.rp(GameState.sell_value(v)), _on_sell_ask.bind(int(v["id"])), UI.PANEL2, 76, 28))

	content.add_child(_lbl("Beli kendaraan", 34, UI.ACCENT))
	for key in GameData.VEHICLE_ORDER:
		var t2: Dictionary = GameData.VEHICLES[key]
		var price: int = int(t2["price"])
		var box2 := UI.card(content)
		box2.add_child(_lbl(str(t2["name"]), 34, UI.TEXT))
		box2.add_child(_lbl(str(t2["desc"]), 26, UI.MUTED))
		var r := UI.hrow(box2)
		r.add_child(UI.chip("%d paket/jalan" % int(t2["load"]), UI.GOOD))
		r.add_child(UI.chip("BBM %s/hari" % UI.rp(int(t2["fuel"])), UI.BAD))
		var can_buy: bool = GameState.money >= price and GameState.vehicles.size() < GameState.parking_total()
		var b: Button = _btn("Beli  %s" % UI.rp(price), _on_buy.bind(str(key)), UI.GOOD, 88, 30)
		b.disabled = not can_buy
		box2.add_child(b)
	if GameState.vehicles.size() >= GameState.parking_total():
		content.add_child(_lbl("Parkir penuh. Jual satu kendaraan dulu untuk membeli yang baru.", 26, UI.ACCENT))


func _on_buy(key: String) -> void:
	var err: String = GameState.buy_vehicle(key)
	_refresh()
	if err != "":
		_info("Tidak bisa", err)
	else:
		_toast("Kendaraan dibeli")


func _on_sell_ask(id: int) -> void:
	var value: int = 0
	for v in GameState.vehicles:
		if int(v["id"]) == id:
			value = GameState.sell_value(v)
	_popup("Jual kendaraan?", "Kamu mendapat %s (60%% dari harga beli)." % UI.rp(value), [
		{"text": "Ya, jual", "cb": _do_sell.bind(id), "color": UI.BAD},
		{"text": "Batal", "cb": Callable(), "color": UI.PANEL},
	])


func _do_sell(id: int) -> void:
	GameState.sell_vehicle(id)
	_toast("Kendaraan dijual", UI.ACCENT)
	_refresh()


# ------------------------------------------------------------------ laporan

func _screen_report() -> void:
	var r: Dictionary = GameState.last_report
	if r.is_empty():
		content.add_child(_lbl("Laporan", 44, UI.ACCENT))
		content.add_child(_lbl("Belum ada laporan. Buka warung hari pertama dari menu Warung.", 30, UI.MUTED))
		return
	var net: int = int(r["net"])
	var top := UI.card(content, UI.PANEL2)
	top.add_child(_lbl("Laporan Hari %d" % int(r["day"]), 36, UI.ACCENT))
	top.add_child(_lbl(UI.signed_rp(net), 56, UI.GOOD if net >= 0 else UI.BAD))
	top.add_child(_lbl("Untung bersih hari ini (sudah dikurangi belanja stok). Rata-rata %s per pembeli atau paket." % UI.signed_rp(int(r.get("unit_profit", 0))), 26, UI.MUTED))

	var sh := UI.card(content)
	sh.add_child(_lbl("Warung", 34, UI.ACCENT))
	var cust: float = maxf(float(r.get("customers", 0)), 1.0)
	_stat_row(sh, "Datang", float(r.get("customers", 0)), cust, str(int(r.get("customers", 0))))
	_stat_row(sh, "Terlayani", float(r.get("served", 0)), cust, str(int(r.get("served", 0))))
	if int(r.get("lost_customers", 0)) > 0:
		sh.add_child(_lbl("Pembeli tidak terlayani: %d (kasir kewalahan)" % int(r["lost_customers"]), 28, UI.BAD))
	sh.add_child(_lbl("Barang terjual: %d   Tidak terjual karena stok habis: %d" % [int(r.get("items_sold", 0)), int(r.get("lost_items", 0))], 28, UI.BAD if int(r.get("lost_items", 0)) > 0 else UI.TEXT))
	var lines: Dictionary = r.get("shop_lines", {})
	for cat in GameData.STOCK_ORDER:
		if lines.has(cat):
			var ln: Dictionary = lines[cat]
			sh.add_child(_lbl("%s: terjual %d dari %d, sisa %d" % [str(GameData.STOCK[cat]["name"]), int(ln["sold"]), int(ln["want"]), int(ln["left"])], 26, UI.MUTED))

	if int(r.get("incoming", 0)) > 0:
		var pk := UI.card(content)
		pk.add_child(_lbl("Paket", 34, UI.ACCENT))
		var inc: float = maxf(float(r["incoming"]), 1.0)
		_stat_row(pk, "Masuk", float(r["incoming"]), inc, str(int(r["incoming"])))
		_stat_row(pk, "Terkirim", float(r["delivered"]), inc, str(int(r["delivered"])))
		pk.add_child(_lbl("Salah sortir / rusak: %d" % int(r["damaged"]), 30, UI.BAD if int(r["damaged"]) > 0 else UI.TEXT))
		pk.add_child(_lbl("Tidak sempat diproses: %d" % int(r["lost"]), 30, UI.BAD if int(r["lost"]) > 0 else UI.TEXT))
		pk.add_child(_lbl("Keluhan pelanggan: %d" % int(r["complaints"]), 30))

	var mn := UI.card(content)
	mn.add_child(_lbl("Keuangan", 34, UI.ACCENT))
	mn.add_child(_lbl("Penjualan warung   %s" % UI.rp(int(r.get("shop_revenue", 0))), 30, UI.GOOD))
	mn.add_child(_lbl("Jasa paket   %s" % UI.rp(int(r.get("parcel_revenue", 0))), 30, UI.GOOD))
	mn.add_child(_lbl("Belanja stok   -%s" % UI.rp(int(r.get("stock_spent", 0))), 30))
	mn.add_child(_lbl("Ganti rugi   -%s" % UI.rp(int(r["compensation"])), 30))
	mn.add_child(_lbl("Gaji   -%s" % UI.rp(int(r["wages"])), 30))
	mn.add_child(_lbl("Biaya tetap   -%s" % UI.rp(int(r["rent"])), 30))
	mn.add_child(_lbl("BBM kendaraan   -%s" % UI.rp(int(r.get("fuel", 0))), 30))
	mn.add_child(_lbl("Rating %.2f -> %.2f" % [float(r["rating_before"]), float(r["rating_after"])], 30, UI.MUTED))

	var ch := UI.card(content)
	ch.add_child(_lbl("Untung rugi harian", 34, UI.ACCENT))
	var chart := UI.BarChart.new()
	ch.add_child(chart)
	var recent: Array = GameState.history.slice(maxi(0, GameState.history.size() - 7))
	chart.set_values(recent)

	var events: Array = r.get("events", [])
	if not events.is_empty():
		var ev := UI.card(content)
		ev.add_child(_lbl("Kejadian", 34, UI.ACCENT))
		for line in events:
			ev.add_child(_lbl(str(line), 28, UI.TEXT))
	content.add_child(_btn("Belanja stok untuk besok", _go.bind("stock"), UI.GOOD, 92, 32))
	content.add_child(_btn("Ke Warung", _go.bind("office"), UI.ACCENT, 100, 34))


# ------------------------------------------------------------------ stok

func _screen_stock() -> void:
	content.add_child(_lbl("Stok Barang", 44, UI.ACCENT))
	var est: Dictionary = GameState.estimate()
	var shelf: int = GameState.shelf_cap()
	var info := UI.card(content)
	info.add_child(_lbl("Rak muat %d barang untuk tiap jenis." % shelf, 30))
	info.add_child(_lbl("Pesanan lewat HP tiba besok pagi, setelah kamu menekan Buka Warung. Barang yang habis berarti pembeli pulang dengan tangan kosong.", 26, UI.MUTED))
	var items: float = float(est["customers_served"]) * GameData.ITEMS_PER_CUSTOMER
	for cat in GameData.STOCK_ORDER:
		var st: Dictionary = GameData.STOCK[cat]
		var have: int = GameState.stock_of(cat)
		var inc: int = GameState.incoming_of(cat)
		var buy: int = int(st["cost"])
		var sell: int = GameData.stock_price(cat, GameState.level)
		var per_day: int = roundi(items * float(st["share"]))
		var box := UI.card(content)
		box.add_child(_lbl(str(st["name"]), 36, UI.TEXT))
		box.add_child(_lbl(str(st["hint"]), 26, UI.MUTED))
		var r := UI.hrow(box)
		r.add_child(UI.chip("Beli %s" % UI.rp(buy), UI.BAD))
		r.add_child(UI.chip("Jual %s" % UI.rp(sell), UI.GOOD))
		r.add_child(UI.chip("Laba %s" % UI.rp(sell - buy), UI.ACCENT))
		_stat_row(box, "Stok", float(have), float(shelf), str(have))
		var days_left: String = "%.1f hari" % (float(have + inc) / float(maxi(per_day, 1)))
		box.add_child(_lbl("Terjual sekitar %d/hari. Cukup untuk %s. Dalam perjalanan: %d." % [per_day, days_left, inc], 26, UI.MUTED))
		var br := UI.hrow(box)
		for q in [20, 50, 100]:
			br.add_child(_btn("+%d" % q, _on_order.bind(str(cat), int(q)), UI.GOOD, 80, 30))
		box.add_child(_lbl("Harga per +20: %s" % UI.rp(20 * buy), 24, UI.MUTED))


func _on_order(cat: String, qty: int) -> void:
	var err: String = GameState.order_stock(cat, qty)
	_refresh()
	if err != "":
		_info("Tidak bisa", err)
	else:
		_toast("Pesanan dikirim, tiba besok pagi")


# ------------------------------------------------------------------ upgrade

func _screen_upgrade() -> void:
	content.add_child(_lbl("Upgrade Warung", 44, UI.ACCENT))
	var lv: int = GameState.level
	var top := UI.card(content)
	top.add_child(_lbl("Level %d dari %d" % [lv, GameData.MAX_LEVEL], 38))
	top.add_child(UI.bar(float(lv), float(GameData.MAX_LEVEL), UI.PURPLE, 20))
	var nxt: Dictionary = GameState.next_upgrade()
	if nxt.is_empty():
		var done := UI.card(content, UI.PANEL2)
		done.add_child(_lbl("Level maksimal!", 40, UI.GOOD))
		done.add_child(_lbl("Warungmu sudah jadi buah bibir sekecamatan. Lanjutkan mengelola tim dan armada.", 28, UI.MUTED))
	else:
		var cost: int = int(nxt["cost"])
		var box := UI.card(content, UI.PANEL2)
		box.add_child(_lbl("Berikutnya: Level %d" % int(nxt["level"]), 28, UI.MUTED))
		box.add_child(_lbl(str(nxt["name"]), 40, UI.ACCENT))
		box.add_child(_lbl(str(nxt["desc"]), 30))
		var r := UI.hrow(box)
		r.add_child(UI.chip("Harga %s" % UI.rp(cost), UI.ACCENT))
		var b: Button = _btn("Beli upgrade  %s" % UI.rp(cost), _on_buy_upgrade, UI.GOOD, 100, 32)
		b.disabled = GameState.money < cost
		box.add_child(b)
		if GameState.money < cost:
			box.add_child(_lbl("Uangmu kurang %s." % UI.rp(cost - GameState.money), 26, UI.BAD))
	# daftar sisa upgrade
	var later: Array = []
	for u in GameData.UPGRADES:
		if int(u["level"]) > lv + 1:
			later.append(u)
	if not later.is_empty():
		content.add_child(_lbl("Upgrade selanjutnya", 34, UI.ACCENT))
		for u in later:
			var c := UI.card(content)
			var rr := UI.hrow(c)
			var nm := _lbl("Lv %d  %s" % [int(u["level"]), str(u["name"])], 30)
			nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			rr.add_child(nm)
			rr.add_child(UI.chip(UI.rp(int(u["cost"])), UI.MUTED, 22))
			c.add_child(_lbl(str(u["desc"]), 24, UI.MUTED))
	# cerita yang sudah dibuka
	content.add_child(_lbl("Cerita", 34, UI.ACCENT))
	for l in range(1, lv + 1):
		var st: Dictionary = GameData.STORY[l]
		content.add_child(_btn(str(st["title"]), _show_story.bind(l), UI.PANEL2, 76, 26))


func _on_buy_upgrade() -> void:
	var err: String = GameState.buy_upgrade()
	if err != "":
		_info("Belum bisa", err)
		return
	show_screen("upgrade", false)
	_toast("Upgrade berhasil! Level %d" % GameState.level)
	_show_story(GameState.level)


# ------------------------------------------------------------------ cerita

func _show_story(l: int) -> void:
	if not GameData.STORY.has(l):
		return
	var st: Dictionary = GameData.STORY[l]
	var text: String = ""
	for ln in st["lines"]:
		text += "%s: %s\n\n" % [str(ln[0]), str(ln[1])]
	GameState.mark_story_seen(l)
	_popup(str(st["title"]), text.strip_edges(), [{"text": "Lanjut", "cb": Callable(), "color": UI.ACCENT}])
