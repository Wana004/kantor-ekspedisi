extends Control
## Seluruh tampilan dibuat lewat kode supaya mudah diubah dan tidak bergantung
## pada banyak file .tscn. Layar: menu, pilih kantor, kantor, tim, rekrut, laporan.

const C_BG := Color("0f1b33")
const C_PANEL := Color("1b2a49")
const C_PANEL2 := Color("2a3d63")
const C_ACCENT := Color("f5a623")
const C_GOOD := Color("4cd18a")
const C_BAD := Color("ff6b6b")
const C_TEXT := Color("f2f5fa")
const C_MUTED := Color("9fb0cc")

var scroll: ScrollContainer
var content: VBoxContainer
var header_box: VBoxContainer
var nav_box: HBoxContainer
var overlay: Control = null
var current_screen: String = "menu"
var pending_company: String = "Kilat Express"
var name_edit: LineEdit = null


func _ready() -> void:
	theme = Theme.new()
	theme.default_font_size = 38

	var bg := ColorRect.new()
	bg.color = C_BG
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 32)
	margin.add_theme_constant_override("margin_right", 32)
	margin.add_theme_constant_override("margin_top", 60)
	margin.add_theme_constant_override("margin_bottom", 40)
	add_child(margin)

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 16)
	margin.add_child(root)

	header_box = VBoxContainer.new()
	root.add_child(header_box)

	scroll = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root.add_child(scroll)

	content = VBoxContainer.new()
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", 20)
	scroll.add_child(content)

	nav_box = HBoxContainer.new()
	nav_box.add_theme_constant_override("separation", 10)
	root.add_child(nav_box)

	show_screen("menu")


# ------------------------------------------------------------------ pembantu UI

func _clear(node: Node) -> void:
	for c in node.get_children():
		node.remove_child(c)
		c.queue_free()


func _rp(n: int) -> String:
	var neg: bool = n < 0
	var s: String = str(absi(n))
	var out: String = ""
	var count: int = 0
	for i in range(s.length() - 1, -1, -1):
		out = s[i] + out
		count += 1
		if count % 3 == 0 and i > 0:
			out = "." + out
	return ("-Rp " if neg else "Rp ") + out


func _label(text: String, fsize: int = 38, color: Color = C_TEXT) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", fsize)
	l.add_theme_color_override("font_color", color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l


func _button(text: String, cb: Callable, color: Color = C_ACCENT, min_h: int = 110, font_size: int = 38) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, min_h)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.add_theme_font_size_override("font_size", font_size)
	var txt: Color = C_BG if color == C_ACCENT else C_TEXT
	for key in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(key, txt)
	b.add_theme_color_override("font_disabled_color", C_MUTED)
	var states: Dictionary = {
		"normal": color,
		"hover": color.lightened(0.08),
		"pressed": color.darkened(0.2),
		"focus": color,
		"disabled": color.darkened(0.55),
	}
	for state in states.keys():
		var sb := StyleBoxFlat.new()
		sb.bg_color = states[state]
		sb.set_corner_radius_all(20)
		sb.content_margin_left = 16
		sb.content_margin_right = 16
		sb.content_margin_top = 10
		sb.content_margin_bottom = 10
		b.add_theme_stylebox_override(state, sb)
	b.pressed.connect(cb)
	return b


func _card(parent: Node, color: Color = C_PANEL) -> VBoxContainer:
	var p := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = color
	sb.set_corner_radius_all(24)
	sb.content_margin_left = 28
	sb.content_margin_right = 28
	sb.content_margin_top = 24
	sb.content_margin_bottom = 24
	p.add_theme_stylebox_override("panel", sb)
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	p.add_child(v)
	return v


func _row(parent: Node) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	h.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(h)
	return h


func _stat_color(v: float, max_v: float = 10.0) -> Color:
	var r: float = v / max_v
	if r >= 0.65:
		return C_GOOD
	if r >= 0.4:
		return C_ACCENT
	return C_BAD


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
	dim.color = Color(0, 0, 0, 0.7)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(center)
	var box := _card(center, C_PANEL2)
	var panel := box.get_parent() as Control
	panel.custom_minimum_size = Vector2(900, 0)
	box.add_child(_label(title, 44, C_ACCENT))
	if body != "":
		box.add_child(_label(body, 36, C_TEXT))
	for bdef in buttons:
		var color: Color = bdef.get("color", C_ACCENT)
		var cb: Callable = bdef.get("cb", Callable())
		box.add_child(_button(str(bdef["text"]), _popup_press.bind(cb), color, 100))


func _info(title: String, body: String) -> void:
	_popup(title, body, [{"text": "OK", "cb": Callable(), "color": C_ACCENT}])


# ------------------------------------------------------------------ navigasi

func _refresh() -> void:
	var sv: int = scroll.scroll_vertical
	show_screen(current_screen)
	await get_tree().process_frame
	scroll.scroll_vertical = sv


func show_screen(screen: String) -> void:
	current_screen = screen
	_clear(content)
	_clear(header_box)
	_clear(nav_box)
	scroll.scroll_vertical = 0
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
		"report":
			_screen_report()
	if GameState.started and screen != "menu" and screen != "pick":
		_build_header()
		_build_nav()


func _build_header() -> void:
	var box := _card(header_box, C_PANEL)
	box.add_child(_label(GameState.company_name, 46, C_ACCENT))
	var r1 := _row(box)
	r1.add_child(_label("Hari %d" % GameState.day, 36, C_TEXT))
	r1.add_child(_label("Rating %.1f / 5" % GameState.rating, 36, _stat_color(GameState.rating, 5.0)))
	var money_color: Color = C_GOOD if GameState.money >= 0 else C_BAD
	box.add_child(_label("Uang: " + _rp(GameState.money), 40, money_color))


func _build_nav() -> void:
	var items: Array = [["office", "Kantor"], ["team", "Tim"], ["hire", "Rekrut"], ["report", "Laporan"]]
	for it in items:
		var color: Color = C_ACCENT if current_screen == it[0] else C_PANEL2
		nav_box.add_child(_button(str(it[1]), _go.bind(str(it[0])), color, 100, 34))


func _go(screen: String) -> void:
	show_screen(screen)


# ------------------------------------------------------------------ menu

func _screen_menu() -> void:
	content.add_child(_label("", 60))
	content.add_child(_label("Kantor Ekspedisi", 72, C_ACCENT))
	content.add_child(_label("Bangun kantor ekspedisimu, rekrut karyawan yang tepat, dan kirim paket sampai tujuan.", 38, C_MUTED))
	content.add_child(_label("", 40))
	if GameState.has_save():
		content.add_child(_button("Lanjutkan", _on_continue, C_ACCENT, 130))
		content.add_child(_button("Permainan Baru", _on_new_pressed, C_PANEL2, 130))
	else:
		content.add_child(_button("Mulai Permainan", _on_new_pressed, C_ACCENT, 130))
	content.add_child(_label("", 20))
	content.add_child(_label("Versi 1. Nama perusahaan dan semua karakter dalam game ini fiktif.", 30, C_MUTED))


func _on_continue() -> void:
	if GameState.load_game():
		show_screen("office")
	else:
		_info("Gagal memuat", "Data simpanan tidak bisa dibaca. Mulai permainan baru ya.")


func _on_new_pressed() -> void:
	if GameState.has_save():
		_popup("Mulai dari awal?", "Progres yang tersimpan akan dihapus.", [
			{"text": "Ya, mulai baru", "cb": _start_new, "color": C_BAD},
			{"text": "Batal", "cb": Callable(), "color": C_PANEL},
		])
	else:
		_start_new()


func _start_new() -> void:
	GameState.delete_save()
	show_screen("pick")


# ------------------------------------------------------------------ pilih kantor

func _screen_pick() -> void:
	content.add_child(_label("Pilih Kantor", 60, C_ACCENT))
	content.add_child(_label("Nama perusahaanmu (nama fiktif, bukan merek asli):", 36, C_MUTED))
	name_edit = LineEdit.new()
	name_edit.text = pending_company
	name_edit.max_length = 24
	name_edit.custom_minimum_size = Vector2(0, 100)
	name_edit.add_theme_font_size_override("font_size", 40)
	content.add_child(name_edit)

	for id in GameData.OFFICES.keys():
		var o: Dictionary = GameData.OFFICES[id]
		var box := _card(content)
		box.add_child(_label(str(o["name"]), 44, C_ACCENT))
		box.add_child(_label(str(o["desc"]), 34, C_MUTED))
		box.add_child(_label("Sewa: %s / hari" % _rp(int(o["rent"])), 36))
		box.add_child(_label("Maksimal karyawan: %d orang" % int(o["slots"]), 36))
		box.add_child(_label("Paket masuk: sekitar %d / hari" % int(o["demand"]), 36))
		box.add_child(_label("Ongkir: %s / paket" % _rp(int(o["fee"])), 36))
		box.add_child(_button("Bangun di sini", _on_pick_office.bind(str(id)), C_ACCENT, 100))
	content.add_child(_button("Kembali", _go.bind("menu"), C_PANEL2, 100))


func _on_pick_office(id: String) -> void:
	if name_edit != null and is_instance_valid(name_edit):
		pending_company = name_edit.text
	GameState.new_game(id, pending_company)
	show_screen("office")
	_info("Selamat datang, Bos!", "Kamu mulai dengan satu sortir dan satu kurir. Rekrut tim di menu Rekrut, lalu tekan Mulai Hari di menu Kantor.")


# ------------------------------------------------------------------ kantor

func _screen_office() -> void:
	var o: Dictionary = GameState.office()
	var box := _card(content)
	box.add_child(_label(str(o["name"]), 44, C_ACCENT))
	box.add_child(_label(str(o["desc"]), 34, C_MUTED))

	var est: Dictionary = GameState.estimate()
	var info := _card(content)
	info.add_child(_label("Perkiraan hari ini", 42, C_ACCENT))
	info.add_child(_label("Paket masuk: sekitar %d" % int(est["incoming"]), 38))
	info.add_child(_label("Kapasitas sortir: %d paket" % int(est["sort_cap"]), 38, _stat_color(float(est["sort_cap"]), float(est["incoming"]))))
	info.add_child(_label("Kapasitas kurir: %d paket" % int(est["courier_cap"]), 38, _stat_color(float(est["courier_cap"]), float(est["incoming"]))))
	info.add_child(_label("Bisa diproses: sekitar %d paket" % int(est["can_process"]), 40, C_GOOD))
	if int(est["sort_cap"]) <= 0:
		info.add_child(_label("Belum ada yang menyortir. Atur posisi di menu Tim.", 34, C_BAD))
	if int(est["courier_cap"]) <= 0:
		info.add_child(_label("Belum ada kurir. Atur posisi di menu Tim.", 34, C_BAD))

	var cost := _card(content)
	cost.add_child(_label("Biaya harian", 42, C_ACCENT))
	cost.add_child(_label("Gaji karyawan: %s" % _rp(GameState.payroll()), 38))
	cost.add_child(_label("Sewa kantor: %s" % _rp(int(o["rent"])), 38))
	cost.add_child(_label("Karyawan: %d / %d" % [GameState.employees.size(), GameState.slots_total()], 38))

	if GameState.game_over:
		var over := _card(content, C_PANEL2)
		over.add_child(_label("Perusahaan bangkrut", 46, C_BAD))
		over.add_child(_label("Utangmu sudah terlalu besar. Mulai lagi dan coba strategi lain.", 36))
		over.add_child(_button("Mulai ulang", _start_new, C_ACCENT, 110))
	else:
		content.add_child(_button("Mulai Hari %d" % GameState.day, _on_run_day, C_ACCENT, 140))
		content.add_child(_label("Karyawan yang diberi istirahat tetap digaji tapi tidak bekerja hari ini.", 30, C_MUTED))


func _on_run_day() -> void:
	GameState.run_day()
	show_screen("report")
	if GameState.game_over:
		_info("Bangkrut!", "Uangmu minus terlalu dalam. Permainan berakhir.")


# ------------------------------------------------------------------ tim

func _screen_team() -> void:
	content.add_child(_label("Tim (%d / %d)" % [GameState.employees.size(), GameState.slots_total()], 48, C_ACCENT))
	if GameState.employees.is_empty():
		content.add_child(_label("Belum ada karyawan. Buka menu Rekrut.", 36, C_MUTED))
	for e in GameState.employees:
		_employee_card(e)


func _employee_card(e: Dictionary) -> void:
	var id: int = int(e["id"])
	var box := _card(content)
	var pos: String = e["pos"]
	box.add_child(_label(str(e["name"]), 44, C_TEXT))
	box.add_child(_label("Posisi: " + str(GameData.POSITION_LABEL[pos]), 36, C_ACCENT))
	var r1 := _row(box)
	r1.add_child(_label("Cepat %d" % int(e["speed"]), 34, _stat_color(float(e["speed"]))))
	r1.add_child(_label("Teliti %d" % int(e["care"]), 34, _stat_color(float(e["care"]))))
	r1.add_child(_label("Ramah %d" % int(e["friendly"]), 34, _stat_color(float(e["friendly"]))))
	var r2 := _row(box)
	r2.add_child(_label("Stamina %d" % int(e["stamina"]), 34, _stat_color(float(e["stamina"]), 100.0)))
	r2.add_child(_label("Loyalitas %d" % int(e["loyalty"]), 34, _stat_color(float(e["loyalty"]), 100.0)))
	var market: int = GameData.market_wage(int(e["speed"]), int(e["care"]), int(e["friendly"]))
	var wage_color: Color = C_GOOD if int(e["wage"]) >= market else C_BAD
	box.add_child(_label("Gaji %s / hari (pasaran %s)" % [_rp(int(e["wage"])), _rp(market)], 32, wage_color))
	for t in e["traits"]:
		var info: Dictionary = GameData.TRAITS[t]
		box.add_child(_label("%s: %s" % [t, info["desc"]], 30, C_MUTED))

	var b1 := _row(box)
	b1.add_child(_button("Ganti posisi", _on_cycle.bind(id), C_PANEL2, 90, 32))
	var rest_text: String = "Istirahat: Ya" if bool(e["rest"]) else "Istirahat: Tidak"
	b1.add_child(_button(rest_text, _on_rest.bind(id), C_GOOD if bool(e["rest"]) else C_PANEL2, 90, 32))
	var b2 := _row(box)
	b2.add_child(_button("Latih", _on_train_menu.bind(id), C_PANEL2, 90, 32))
	b2.add_child(_button("Naikkan gaji", _on_raise.bind(id), C_PANEL2, 90, 32))
	b2.add_child(_button("Bonus", _on_bonus.bind(id), C_PANEL2, 90, 32))
	box.add_child(_button("Pecat", _on_fire_ask.bind(id), C_BAD, 90, 32))


func _on_cycle(id: int) -> void:
	GameState.cycle_position(id)
	_refresh()


func _on_rest(id: int) -> void:
	GameState.toggle_rest(id)
	_refresh()


func _on_raise(id: int) -> void:
	GameState.raise_wage(id)
	_refresh()


func _on_bonus(id: int) -> void:
	var cost: int = GameState.bonus_cost(id)
	_popup("Beri bonus?", "Biaya %s. Loyalitas naik 15." % _rp(cost), [
		{"text": "Beri bonus", "cb": _do_bonus.bind(id), "color": C_ACCENT},
		{"text": "Batal", "cb": Callable(), "color": C_PANEL},
	])


func _do_bonus(id: int) -> void:
	GameState.give_bonus(id)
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
			text = "%s %d -> %d  (%s)" % [labels[stat], level, level + 1, _rp(GameState.train_cost(id, stat))]
		buttons.append({"text": text, "cb": _do_train.bind(id, stat), "color": C_ACCENT})
	buttons.append({"text": "Batal", "cb": Callable(), "color": C_PANEL})
	_popup("Latih %s" % e["name"], "Pilih yang mau dilatih. Setelah naik, gaji pasaran ikut naik.", buttons)


func _do_train(id: int, stat: String) -> void:
	var err: String = GameState.train(id, stat)
	_refresh()
	if err != "":
		_info("Tidak bisa", err)


func _on_fire_ask(id: int) -> void:
	var e: Dictionary = GameState.find_employee(id)
	if e.is_empty():
		return
	var severance: int = int(e["wage"]) * 3
	_popup("Pecat %s?" % e["name"], "Pesangon %s (3 hari gaji)." % _rp(severance), [
		{"text": "Ya, pecat", "cb": _do_fire.bind(id), "color": C_BAD},
		{"text": "Batal", "cb": Callable(), "color": C_PANEL},
	])


func _do_fire(id: int) -> void:
	GameState.fire(id)
	_refresh()


# ------------------------------------------------------------------ rekrut

func _screen_hire() -> void:
	content.add_child(_label("Rekrut", 48, C_ACCENT))
	var box := _card(content)
	box.add_child(_label("Karyawan: %d / %d" % [GameState.employees.size(), GameState.slots_total()], 38))
	box.add_child(_label("Pasang lowongan untuk melihat 3 pelamar. Lowongan ditutup saat hari selesai.", 32, C_MUTED))
	box.add_child(_button("Pasang lowongan (%s)" % _rp(GameData.AD_COST), _on_ads, C_ACCENT, 110))

	if GameState.applicants.is_empty():
		content.add_child(_label("Belum ada pelamar.", 36, C_MUTED))
	for a in GameState.applicants:
		var id: int = int(a["id"])
		var card := _card(content)
		card.add_child(_label(str(a["name"]), 44))
		var r1 := _row(card)
		r1.add_child(_label("Cepat %d" % int(a["speed"]), 34, _stat_color(float(a["speed"]))))
		r1.add_child(_label("Teliti %d" % int(a["care"]), 34, _stat_color(float(a["care"]))))
		r1.add_child(_label("Ramah %d" % int(a["friendly"]), 34, _stat_color(float(a["friendly"]))))
		card.add_child(_label("Minta gaji %s / hari" % _rp(int(a["wage"])), 34, C_ACCENT))
		for t in a["traits"]:
			var info: Dictionary = GameData.TRAITS[t]
			card.add_child(_label("%s: %s" % [t, info["desc"]], 30, C_MUTED))
		card.add_child(_button("Rekrut", _on_hire.bind(id), C_GOOD, 100))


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


# ------------------------------------------------------------------ laporan

func _screen_report() -> void:
	var r: Dictionary = GameState.last_report
	if r.is_empty():
		content.add_child(_label("Laporan", 48, C_ACCENT))
		content.add_child(_label("Belum ada laporan. Mainkan hari pertama dari menu Kantor.", 36, C_MUTED))
		return
	content.add_child(_label("Laporan Hari %d" % int(r["day"]), 48, C_ACCENT))

	var pk := _card(content)
	pk.add_child(_label("Paket", 42, C_ACCENT))
	pk.add_child(_label("Masuk: %d" % int(r["incoming"]), 38))
	pk.add_child(_label("Diproses: %d" % int(r["processed"]), 38))
	pk.add_child(_label("Terkirim dengan baik: %d" % int(r["delivered"]), 38, C_GOOD))
	pk.add_child(_label("Salah sortir / rusak: %d" % int(r["damaged"]), 38, C_BAD if int(r["damaged"]) > 0 else C_TEXT))
	pk.add_child(_label("Tidak sempat diproses: %d" % int(r["lost"]), 38, C_BAD if int(r["lost"]) > 0 else C_TEXT))
	pk.add_child(_label("Keluhan pelanggan: %d" % int(r["complaints"]), 38))

	var mn := _card(content)
	mn.add_child(_label("Keuangan", 42, C_ACCENT))
	mn.add_child(_label("Pendapatan: %s" % _rp(int(r["revenue"])), 38, C_GOOD))
	mn.add_child(_label("Ganti rugi: -%s" % _rp(int(r["compensation"])), 38))
	mn.add_child(_label("Gaji: -%s" % _rp(int(r["wages"])), 38))
	mn.add_child(_label("Sewa: -%s" % _rp(int(r["rent"])), 38))
	var net: int = int(r["net"])
	mn.add_child(_label("Bersih: %s" % _rp(net), 44, C_GOOD if net >= 0 else C_BAD))

	var rt := _card(content)
	rt.add_child(_label("Rating: %.2f -> %.2f" % [float(r["rating_before"]), float(r["rating_after"])], 40))

	var events: Array = r.get("events", [])
	if not events.is_empty():
		var ev := _card(content)
		ev.add_child(_label("Kejadian", 42, C_ACCENT))
		for line in events:
			ev.add_child(_label(str(line), 34, C_TEXT))
	content.add_child(_button("Ke Kantor", _go.bind("office"), C_ACCENT, 110))
