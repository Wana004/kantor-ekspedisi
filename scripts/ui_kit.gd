class_name UI
extends RefCounted
## Perlengkapan tampilan: warna, tema, tombol, kartu, ikon dan grafik batang.

const BG := Color("0f1b33")
const PANEL := Color("1b2c4f")
const PANEL2 := Color("2a4170")
const ACCENT := Color("ffb627")
const GOOD := Color("3ddc97")
const BAD := Color("ff6b6b")
const BLUE := Color("4aa8ff")
const PURPLE := Color("b388ff")
const TEXT := Color("f4f7fb")
const MUTED := Color("9db0cf")


# ---------------------------------------------------------------- format angka

static func num(n: int) -> String:
	var s: String = str(absi(n))
	var out: String = ""
	var count: int = 0
	for i in range(s.length() - 1, -1, -1):
		out = s[i] + out
		count += 1
		if count % 3 == 0 and i > 0:
			out = "." + out
	return ("-" if n < 0 else "") + out


static func rp(n: int) -> String:
	if n < 0:
		return "-Rp " + num(-n)
	return "Rp " + num(n)


static func signed_rp(n: int) -> String:
	if n > 0:
		return "+" + rp(n)
	return rp(n)


# ---------------------------------------------------------------- gaya

static func box(bg: Color, radius: int = 20, bottom: int = 0, bottom_color: Color = Color(0, 0, 0, 0.35)) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.set_corner_radius_all(radius)
	sb.border_width_bottom = bottom
	sb.border_color = bottom_color
	sb.content_margin_left = 22
	sb.content_margin_right = 22
	sb.content_margin_top = 12 + (0 if bottom > 0 else 0)
	sb.content_margin_bottom = 12 + bottom
	return sb


static func make_theme() -> Theme:
	var th := Theme.new()
	th.default_font_size = 30
	th.set_color("font_color", "Label", TEXT)
	th.set_color("font_color", "LineEdit", TEXT)
	th.set_color("font_placeholder_color", "LineEdit", MUTED)
	th.set_color("caret_color", "LineEdit", ACCENT)
	var le := box(PANEL2, 16)
	le.content_margin_top = 14
	le.content_margin_bottom = 14
	th.set_stylebox("normal", "LineEdit", le)
	th.set_stylebox("focus", "LineEdit", le)
	th.set_constant("separation", "VBoxContainer", 14)
	th.set_constant("separation", "HBoxContainer", 12)
	th.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	return th


static func label(text: String, size: int = 30, color: Color = TEXT, wrap: bool = false) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	if wrap:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l


static func _dark(c: Color) -> Color:
	return Color(c.r * 0.55, c.g * 0.55, c.b * 0.6, 1.0)


static func button(text: String, cb: Callable, color: Color = ACCENT, height: int = 88, size: int = 32) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, height)
	b.add_theme_font_size_override("font_size", size)
	b.focus_mode = Control.FOCUS_NONE
	var light: bool = color.get_luminance() > 0.45
	var txt: Color = BG if light else TEXT
	var normal := box(color, 22, 8, _dark(color))
	var pressed := box(color.darkened(0.12), 22, 2, _dark(color))
	pressed.content_margin_top = 18
	var disabled := box(Color("3a4766"), 22, 8, Color("27304a"))
	b.add_theme_stylebox_override("normal", normal)
	b.add_theme_stylebox_override("hover", normal)
	b.add_theme_stylebox_override("pressed", pressed)
	b.add_theme_stylebox_override("disabled", disabled)
	for key in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(key, txt)
	b.add_theme_color_override("font_disabled_color", Color("8391b0"))
	if cb.is_valid():
		b.pressed.connect(cb)
	return b


static func card(parent: Node, color: Color = PANEL) -> VBoxContainer:
	var p := PanelContainer.new()
	var sb := box(color, 26, 0)
	sb.content_margin_left = 26
	sb.content_margin_right = 26
	sb.content_margin_top = 22
	sb.content_margin_bottom = 22
	sb.shadow_color = Color(0, 0, 0, 0.28)
	sb.shadow_size = 8
	sb.shadow_offset = Vector2(0, 4)
	p.add_theme_stylebox_override("panel", sb)
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(p)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	p.add_child(v)
	return v


static func chip(text: String, color: Color, size: int = 22) -> PanelContainer:
	var p := PanelContainer.new()
	var sb := box(color.darkened(0.45), 14, 0)
	sb.content_margin_left = 14
	sb.content_margin_right = 14
	sb.content_margin_top = 4
	sb.content_margin_bottom = 4
	sb.border_width_left = 2
	sb.border_width_right = 2
	sb.border_width_top = 2
	sb.border_width_bottom = 2
	sb.border_color = color
	p.add_theme_stylebox_override("panel", sb)
	p.add_child(label(text, size, color.lightened(0.35)))
	return p


static func bar(value: float, max_value: float, color: Color, height: int = 18) -> ProgressBar:
	var pb := ProgressBar.new()
	pb.min_value = 0.0
	pb.max_value = maxf(max_value, 0.001)
	pb.value = clampf(value, 0.0, max_value)
	pb.show_percentage = false
	pb.custom_minimum_size = Vector2(0, height)
	pb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var bg := box(Color(0, 0, 0, 0.35), 9, 0)
	var fill := box(color, 9, 0)
	pb.add_theme_stylebox_override("background", bg)
	pb.add_theme_stylebox_override("fill", fill)
	return pb


static func hrow(parent: Node) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	h.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(h)
	return h


static func spacer(h: int) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(0, h)
	return c


# ---------------------------------------------------------------- animasi kecil

static func fade_in(node: CanvasItem, time: float = 0.22) -> void:
	node.modulate.a = 0.0
	var tw: Tween = node.create_tween()
	tw.tween_property(node, "modulate:a", 1.0, time)


static func pop_in(node: Control) -> void:
	node.pivot_offset = node.size * 0.5
	node.scale = Vector2(0.88, 0.88)
	node.modulate.a = 0.0
	var tw: Tween = node.create_tween()
	tw.set_parallel(true)
	tw.tween_property(node, "scale", Vector2.ONE, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(node, "modulate:a", 1.0, 0.15)


# ---------------------------------------------------------------- ikon kecil

class Icon extends Control:
	var kind: String = "coin"
	var tint: Color = Color("ffb627")

	func _init(k: String = "coin", c: Color = Color("ffb627"), s: int = 44) -> void:
		kind = k
		tint = c
		custom_minimum_size = Vector2(s, s)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var s: float = minf(size.x, size.y)
		var c: Vector2 = Vector2(size.x * 0.5, size.y * 0.5)
		var r: float = s * 0.46
		if kind == "coin":
			draw_circle(c, r, tint.darkened(0.25))
			draw_circle(c, r * 0.86, tint)
			draw_circle(c, r * 0.58, tint.darkened(0.12))
			draw_circle(c + Vector2(-r * 0.2, -r * 0.2), r * 0.18, Color(1, 1, 1, 0.55))
		elif kind == "star":
			var pts := PackedVector2Array()
			for i in range(10):
				var rad: float = r if i % 2 == 0 else r * 0.45
				var a: float = -PI / 2.0 + float(i) * PI / 5.0
				pts.append(c + Vector2(cos(a), sin(a)) * rad)
			draw_colored_polygon(pts, tint)
		elif kind == "day":
			var rect := Rect2(c.x - r, c.y - r * 0.85, r * 2.0, r * 1.8)
			draw_rect(rect, Color("f4f7fb"))
			draw_rect(Rect2(rect.position, Vector2(rect.size.x, rect.size.y * 0.32)), tint)
			for i in range(3):
				draw_rect(Rect2(rect.position.x + r * (0.3 + 0.55 * i), rect.position.y + rect.size.y * 0.5, r * 0.32, r * 0.3), Color("9db0cf"))
		elif kind == "box":
			var rect2 := Rect2(c.x - r * 0.9, c.y - r * 0.8, r * 1.8, r * 1.6)
			draw_rect(rect2, tint)
			draw_rect(Rect2(rect2.position.x, rect2.position.y, rect2.size.x, rect2.size.y * 0.28), tint.lightened(0.18))
			draw_rect(Rect2(c.x - r * 0.12, rect2.position.y, r * 0.24, rect2.size.y), tint.darkened(0.3))
		elif kind == "people":
			draw_circle(c + Vector2(-r * 0.4, -r * 0.35), r * 0.3, tint)
			draw_circle(c + Vector2(r * 0.4, -r * 0.35), r * 0.3, tint.darkened(0.2))
			draw_circle(c + Vector2(-r * 0.4, r * 0.55), r * 0.5, tint)
			draw_circle(c + Vector2(r * 0.4, r * 0.55), r * 0.5, tint.darkened(0.2))


# ---------------------------------------------------------------- grafik batang

class BarChart extends Control:
	var values: Array = []   # Array of {"day": int, "net": int}

	func _init() -> void:
		custom_minimum_size = Vector2(0, 220)
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func set_values(v: Array) -> void:
		values = v
		queue_redraw()

	func _draw() -> void:
		var font: Font = ThemeDB.fallback_font
		if values.is_empty():
			draw_string(font, Vector2(0, size.y * 0.5), "Belum ada data. Mainkan satu hari dulu.", HORIZONTAL_ALIGNMENT_LEFT, size.x, 24, Color("9db0cf"))
			return
		var top: float = 10.0
		var bottom: float = size.y - 34.0
		var max_abs: float = 1.0
		for item in values:
			max_abs = maxf(max_abs, absf(float(item["net"])))
		var zero_y: float = top + (bottom - top) * 0.5
		draw_line(Vector2(0, zero_y), Vector2(size.x, zero_y), Color(1, 1, 1, 0.25), 2.0)
		var n: int = values.size()
		var slot: float = size.x / float(maxi(n, 1))
		var bw: float = minf(slot * 0.62, 70.0)
		for i in range(n):
			var net: float = float(values[i]["net"])
			var h: float = absf(net) / max_abs * (bottom - top) * 0.5
			var x: float = slot * float(i) + (slot - bw) * 0.5
			var col: Color = Color("3ddc97") if net >= 0.0 else Color("ff6b6b")
			if net >= 0.0:
				draw_rect(Rect2(x, zero_y - h, bw, maxf(h, 3.0)), col)
			else:
				draw_rect(Rect2(x, zero_y, bw, maxf(h, 3.0)), col)
			draw_string(font, Vector2(x - 6.0, size.y - 8.0), "H" + str(int(values[i]["day"])), HORIZONTAL_ALIGNMENT_CENTER, bw + 12.0, 20, Color("9db0cf"))
