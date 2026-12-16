extends Control
## Ilustración de un evento, dibujada por código dentro de un marco.
## art: torii | waterfall | forge | scroll | fog | statue | wounded | ronin

const SpriteScript = preload("res://scripts/ui/ninja_sprite.gd")

const INK := Color("15111d")

var art := "torii"
var t := 0.0
var _sprite


func _ready() -> void:
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	match art:
		"wounded":
			_sprite = _make_sprite("ninja", Color("4b5a7a"), 1.0)
			_sprite.rotation = -PI / 2.0
		"ronin":
			_sprite = _make_sprite("ronin", Color("8a6b4e"), -1.0)
		"statue":
			_sprite = _make_sprite("samurai", Color("8d8a86"), -1.0)
			_sprite.set_process(false)
			_sprite.modulate = Color(0.78, 0.78, 0.82)
	resized.connect(_place_sprite)
	_place_sprite()


func _make_sprite(look: String, col: Color, facing: float):
	var s = SpriteScript.new()
	s.look = look
	s.base_color = col
	s.facing = facing
	s.size = Vector2(220, 260)
	add_child(s)
	return s


func _place_sprite() -> void:
	if _sprite == null:
		return
	var ground = size.y * 0.78
	match art:
		"wounded":
			# Tumbado: gira sobre los pies, que quedan a la derecha; la cabeza apunta a la izquierda
			_sprite.pivot_offset = Vector2(110, 260)
			var feet = Vector2(size.x * 0.5 + 90, ground - 22)
			_sprite.position = feet - _sprite.pivot_offset
		"statue":
			_sprite.position = Vector2(size.x * 0.5 - 110, ground - 260 - 34)
		_:
			_sprite.position = Vector2(size.x * 0.5 - 110, ground - 260)


func _process(delta: float) -> void:
	t += delta
	queue_redraw()


func _draw() -> void:
	var w = size.x
	var h = size.y
	var ground = h * 0.78
	# Cielo
	for i in 16:
		var c = Color("120f22").lerp(Color("3a2546"), i / 15.0)
		draw_rect(Rect2(0, h * i / 16.0 * 0.8, w, h * 0.8 / 16.0 + 1), c)
	draw_circle(Vector2(w * 0.78, h * 0.2), 34, Color("f3e6c4"))
	draw_circle(Vector2(w * 0.78, h * 0.2), 50, Color(1, 0.95, 0.8, 0.08))
	# Colinas y suelo
	var hills = PackedVector2Array([Vector2(0, ground)])
	for i in 7:
		hills.append(Vector2(w * i / 6.0, ground - 40 - 30 * abs(sin(i * 1.9))))
	hills.append(Vector2(w, ground))
	draw_colored_polygon(hills, Color("231a33"))
	draw_rect(Rect2(0, ground, w, h - ground), Color("17121f"))

	match art:
		"torii":
			_draw_torii(w, ground)
		"waterfall":
			_draw_waterfall(w, h, ground)
		"forge":
			_draw_forge(w, ground)
		"scroll":
			_draw_scroll_chest(w, ground)
		"fog":
			_draw_fog(w, h, ground)
		"shop":
			_draw_shop(w, ground)
		"statue":
			draw_rect(Rect2(w * 0.5 - 60, ground - 36, 120, 36), Color("5a5560"))
			draw_rect(Rect2(w * 0.5 - 70, ground - 42, 140, 10), Color("6a6570"))
			draw_rect(Rect2(w * 0.5 - 60, ground - 36, 120, 36), INK, false, 2.0)
		"ronin":
			# Puente de madera
			draw_rect(Rect2(0, ground - 6, w, 10), Color("5a3a24"))
			for i in 9:
				draw_line(Vector2(w * i / 8.0, ground - 6), Vector2(w * i / 8.0, ground - 40), Color("4a2e1c"), 5.0)
			draw_line(Vector2(0, ground - 38), Vector2(w, ground - 38), Color("6a4630"), 6.0)
		"wounded":
			draw_colored_polygon(_blob(Vector2(w * 0.5 + 10, ground + 6), 50, 8), Color(0.45, 0.05, 0.08, 0.55))
	# Pétalos
	for i in 10:
		var px = fmod(i * 97.0 + t * 20.0, w)
		var py = fmod(i * 53.0 + t * 30.0, h)
		draw_circle(Vector2(px, py), 2.0, Color(1, 0.75, 0.85, 0.4))
	# Marco
	draw_rect(Rect2(Vector2.ZERO, size), Color("c9a46a"), false, 4.0)
	draw_rect(Rect2(Vector2(5, 5), size - Vector2(10, 10)), Color("5a3a24"), false, 2.0)


func _blob(c: Vector2, rx: float, ry: float) -> PackedVector2Array:
	var pts = PackedVector2Array()
	for i in 16:
		var a = TAU * i / 16.0
		pts.append(c + Vector2(cos(a) * rx * (0.85 + 0.15 * sin(i * 2.7)), sin(a) * ry))
	return pts


func _draw_torii(w: float, ground: float) -> void:
	var red = Color("c0392b")
	var cx = w * 0.5
	for x in [cx - 80.0, cx + 80.0]:
		draw_rect(Rect2(x - 9, ground - 190, 18, 190), red)
		draw_rect(Rect2(x - 12, ground - 14, 24, 14), INK)
	draw_rect(Rect2(cx - 115, ground - 160, 230, 14), red)
	var top = PackedVector2Array([Vector2(cx - 135, ground - 196), Vector2(cx, ground - 186), Vector2(cx + 135, ground - 196),
		Vector2(cx + 125, ground - 180), Vector2(cx, ground - 172), Vector2(cx - 125, ground - 180)])
	draw_colored_polygon(top, red.darkened(0.1))
	draw_rect(Rect2(cx - 128, ground - 172, 256, 6), INK)
	draw_rect(Rect2(cx - 8, ground - 172, 16, 12), red.darkened(0.3))
	# Zorros de piedra
	for s in [-1.0, 1.0]:
		var b = Vector2(cx + s * 140, ground)
		draw_rect(Rect2(b.x - 18, b.y - 16, 36, 16), Color("6a6570"))
		draw_colored_polygon(PackedVector2Array([b + Vector2(-12, -16), b + Vector2(12, -16), b + Vector2(4, -52), b + Vector2(-6, -48)]), Color("b9b3a8"))
		draw_colored_polygon(PackedVector2Array([b + Vector2(-6, -48), b + Vector2(-10, -62), b + Vector2(-1, -52)]), Color("b9b3a8"))
		draw_colored_polygon(PackedVector2Array([b + Vector2(1, -52), b + Vector2(6, -64), b + Vector2(5, -50)]), Color("b9b3a8"))
	# Farolillo
	var lp = Vector2(cx, ground - 120)
	draw_circle(lp, 26, Color(1, 0.6, 0.2, 0.12 + 0.04 * sin(t * 4.0)))
	draw_rect(Rect2(lp.x - 8, lp.y - 12, 16, 22), Color("f2c14e"))


func _draw_waterfall(w: float, h: float, ground: float) -> void:
	var cliff = PackedVector2Array([Vector2(w * 0.2, ground), Vector2(w * 0.25, h * 0.15), Vector2(w * 0.75, h * 0.1), Vector2(w * 0.82, ground)])
	draw_colored_polygon(cliff, Color("2e2a3a"))
	var fx0 = w * 0.42
	var fx1 = w * 0.6
	draw_rect(Rect2(fx0, h * 0.12, fx1 - fx0, ground - h * 0.12), Color("6fa8d6"))
	for i in 14:
		var x = fx0 + (fx1 - fx0) * i / 13.0
		var off = fmod(t * 160.0 + i * 37.0, 60.0)
		for k in 6:
			var y = h * 0.12 + off + k * 60.0
			if y < ground:
				draw_line(Vector2(x, y), Vector2(x, minf(y + 26.0, ground)), Color(1, 1, 1, 0.35), 2.0)
	draw_colored_polygon(_blob(Vector2(w * 0.51, ground + 14), 150, 22), Color("3f7fb0"))
	for i in 5:
		draw_circle(Vector2(fx0 + i * 25.0, ground - 6 + sin(t * 3.0 + i) * 3.0), 18, Color(1, 1, 1, 0.12))
	# Musgo
	var moss = [Vector2(0.3, 0.25), Vector2(0.34, 0.27), Vector2(0.28, 0.5), Vector2(0.68, 0.18),
		Vector2(0.72, 0.42), Vector2(0.66, 0.44), Vector2(0.36, 0.7), Vector2(0.75, 0.66)]
	for m in moss:
		draw_colored_polygon(_blob(Vector2(w * m.x, h * m.y), 16, 9), Color("3c5a3a"))


func _draw_forge(w: float, ground: float) -> void:
	var cx = w * 0.42
	draw_rect(Rect2(cx - 90, ground - 130, 180, 130), Color("4a4048"))
	draw_rect(Rect2(cx - 90, ground - 130, 180, 130), INK, false, 2.0)
	for r in 4:
		draw_line(Vector2(cx - 90, ground - 32 * r), Vector2(cx + 90, ground - 32 * r), Color("2f2830"), 2.0)
	var glow = 0.75 + 0.25 * sin(t * 5.0)
	draw_circle(Vector2(cx, ground - 50), 70, Color(1, 0.45, 0.1, 0.15 * glow))
	draw_rect(Rect2(cx - 40, ground - 80, 80, 50), Color(1.0, 0.5 * glow + 0.2, 0.1))
	draw_rect(Rect2(cx - 40, ground - 80, 80, 50), INK, false, 2.0)
	draw_rect(Rect2(cx - 20, ground - 190, 40, 60), Color("3a3238"))
	# Yunque
	var a = Vector2(w * 0.75, ground)
	draw_rect(Rect2(a.x - 14, a.y - 30, 28, 30), Color("2a2830"))
	draw_colored_polygon(PackedVector2Array([a + Vector2(-44, -48), a + Vector2(40, -48), a + Vector2(56, -40), a + Vector2(30, -30), a + Vector2(-30, -30)]), Color("3a3a44"))
	# Chispas
	for i in 8:
		var ph = fmod(t * 0.8 + i / 8.0, 1.0)
		draw_circle(Vector2(cx + sin(i * 3.1) * 30.0, ground - 80 - ph * 120.0), 2.2 * (1.0 - ph), Color(1, 0.7, 0.3, 1.0 - ph))


func _draw_scroll_chest(w: float, ground: float) -> void:
	var c = Vector2(w * 0.5, ground)
	draw_circle(c + Vector2(0, -90), 90, Color(0.6, 0.3, 0.9, 0.1 + 0.05 * sin(t * 2.0)))
	draw_rect(Rect2(c.x - 90, c.y - 70, 180, 70), Color("5a3a24"))
	draw_rect(Rect2(c.x - 90, c.y - 70, 180, 70), INK, false, 2.0)
	draw_rect(Rect2(c.x - 90, c.y - 44, 180, 8), Color("c9a46a"))
	# Pergamino
	draw_rect(Rect2(c.x - 60, c.y - 100, 120, 26), Color("e9dcc0"))
	draw_rect(Rect2(c.x - 70, c.y - 104, 12, 34), Color("7a2230"))
	draw_rect(Rect2(c.x + 58, c.y - 104, 12, 34), Color("7a2230"))
	# Cadenas
	for s in [-1.0, 1.0]:
		for i in 6:
			draw_arc(c + Vector2(s * (20 + i * 12), -88 + i * 4), 6, 0, TAU, 10, Color("9aa3b3"), 2.0)
	# Sello
	draw_circle(c + Vector2(0, -87), 11, Color("b8323f"))
	draw_line(c + Vector2(-6, -92), c + Vector2(6, -82), Color("e9dcc0"), 2.0)


func _draw_shop(w: float, ground: float) -> void:
	var cx = w * 0.5
	# Mercader detrás del mostrador: cuerpo, cabeza y sombrero de paja
	var m = Vector2(cx, ground - 92)
	draw_colored_polygon(PackedVector2Array([m + Vector2(-34, 40), m + Vector2(-26, -10), m + Vector2(26, -10), m + Vector2(34, 40)]), Color("3f5a4a"))
	draw_circle(m + Vector2(0, -26), 17, Color("efcfa8"))
	draw_line(m + Vector2(-8, -24), m + Vector2(-3, -24), INK, 2.0)
	draw_line(m + Vector2(3, -24), m + Vector2(8, -24), INK, 2.0)
	draw_arc(m + Vector2(0, -18), 5, 0.2, PI - 0.2, 8, INK, 1.6)
	draw_colored_polygon(PackedVector2Array([m + Vector2(-40, -34), m + Vector2(0, -58), m + Vector2(40, -34), m + Vector2(34, -30), m + Vector2(-34, -30)]), Color("c9a46a"))
	# Toldo a rayas y postes
	for x in [cx - 130.0, cx + 130.0]:
		draw_rect(Rect2(x - 5, ground - 210, 10, 210), Color("4a2e1c"))
	for i in 8:
		var x0 = cx - 140 + i * 35.0
		var col = Color("b8323f") if i % 2 == 0 else Color("e9dcc0")
		draw_colored_polygon(PackedVector2Array([Vector2(x0, ground - 230), Vector2(x0 + 35, ground - 230),
			Vector2(x0 + 35, ground - 200), Vector2(x0 + 17.5, ground - 188), Vector2(x0, ground - 200)]), col)
	draw_line(Vector2(cx - 140, ground - 230), Vector2(cx + 140, ground - 230), INK, 3.0)
	# Farolillos
	for x in [cx - 110.0, cx + 110.0]:
		var sway = sin(t * 2.0 + x) * 3.0
		var lp = Vector2(x + sway, ground - 160)
		draw_line(Vector2(x, ground - 188), lp, INK, 1.5)
		draw_circle(lp + Vector2(0, 14), 26, Color(1, 0.6, 0.2, 0.12 + 0.04 * sin(t * 4.0 + x)))
		draw_rect(Rect2(lp.x - 9, lp.y, 18, 26), Color("e8553f"))
		draw_rect(Rect2(lp.x - 9, lp.y, 18, 26), INK, false, 1.5)
	# Mostrador con mercancía
	draw_rect(Rect2(cx - 140, ground - 54, 280, 54), Color("6a4630"))
	draw_rect(Rect2(cx - 140, ground - 60, 280, 10), Color("8a5a3a"))
	draw_rect(Rect2(cx - 140, ground - 60, 280, 64), INK, false, 2.0)
	for i in 3:
		var sx = cx - 100 + i * 36.0
		draw_rect(Rect2(sx, ground - 74, 26, 12), Color("e9dcc0"))
		draw_rect(Rect2(sx - 3, ground - 76, 5, 16), Color(["7a2230", "2f6b4a", "3a5a8a"][i]))
	for i in 3:
		var bx = cx + 40 + i * 26.0
		draw_rect(Rect2(bx, ground - 82, 18, 22), Color(["7cc6ff", "6fd39a", "ff8a8a"][i]))
		draw_rect(Rect2(bx + 5, ground - 88, 8, 6), Color("8a5a3a"))
	for i in 4:
		draw_circle(Vector2(cx + 118 - i * 6, ground - 64 - i * 3), 5, Color("d4a937"))


func _draw_fog(w: float, h: float, ground: float) -> void:
	for i in 7:
		var x = w * (i + 0.5) / 7.0
		var th = 120.0 + 60.0 * abs(sin(i * 2.1))
		draw_rect(Rect2(x - 6, ground - th, 12, th), Color("120e18"))
		draw_colored_polygon(PackedVector2Array([Vector2(x - 40, ground - th + 70), Vector2(x, ground - th - 30), Vector2(x + 40, ground - th + 70)]), Color("16121e"))
	# Ojos en la niebla
	var blink = fmod(t, 3.0) < 0.15
	if not blink:
		for e in [Vector2(w * 0.3, ground - 40), Vector2(w * 0.7, ground - 55)]:
			draw_circle(e, 3.0, Color("ff4d4d"))
			draw_circle(e + Vector2(12, 0), 3.0, Color("ff4d4d"))
	for i in 9:
		var y = ground - 100 + (i % 5) * 24.0
		var x = fmod(t * (10.0 + i * 3.0) + i * 110.0, w + 360.0) - 180.0
		draw_colored_polygon(_blob(Vector2(x, y), 170, 22), Color(0.8, 0.8, 0.9, 0.08))
		draw_colored_polygon(_blob(Vector2(x + 60, y + 10), 110, 16), Color(0.85, 0.85, 0.95, 0.06))
