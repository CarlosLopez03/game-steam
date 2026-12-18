extends Control
## Fondo del combate: cielo al anochecer, luna, montañas, pagoda y pétalos.
## Con zone = 1, el bosque de bambú: cañas en capas, torii, niebla, luciérnagas y hojas.
## Todo dibujado con código (placeholder hasta tener ilustraciones).

const GROUND_RATIO := 0.56

var t := 0.0
var petals: Array = []
var zone := 0   # 0 = valle, 1 = bosque de bambú (lo pone quien crea el fondo)
## Fase del jefe: el escenario cambia poco a poco hacia ella (valle: 1 = arde;
## bosque: 1 = niebla espesa, 2 = luna roja).
var phase := 0
var mood := 0.0


func set_phase(p: int) -> void:
	phase = p


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var rng = RandomNumberGenerator.new()
	rng.seed = 7
	for i in 40:
		petals.append({
			"x": rng.randf(), "y": rng.randf(), "s": rng.randf_range(1.8, 4.0),
			"v": rng.randf_range(0.6, 1.4), "p": rng.randf() * TAU,
		})


func _process(delta: float) -> void:
	t += delta
	mood = move_toward(mood, float(phase), delta * 0.8)
	queue_redraw()


func _draw() -> void:
	if zone >= 1:
		_draw_forest()
		return
	var w = size.x
	var h = size.y
	var gy = h * GROUND_RATIO
	var fire = clampf(mood, 0.0, 1.0)   # fase 2 de Kurogane: el valle arde

	# Cielo
	_vgrad(0.0, gy, Color("0d0f22").lerp(Color("1c0607"), fire), Color("5a3156").lerp(Color("a3361a"), fire))
	# Luna
	var mc = Vector2(w * 0.8, h * 0.19)
	for i in 6:
		draw_circle(mc, 60.0 + i * 16.0, Color(1, 0.85 - 0.4 * fire, 0.7 - 0.45 * fire, 0.03 + 0.02 * fire))
	draw_circle(mc, 56.0, Color("f6e7c8").lerp(Color("ff7a52"), fire))
	draw_circle(mc + Vector2(16, -12), 9.0, Color("e7d4ae").lerp(Color("e0553a"), fire))
	draw_circle(mc + Vector2(-18, 14), 6.0, Color("e7d4ae").lerp(Color("e0553a"), fire))
	# Montañas (con el fuego, resplandor naranja tras ellas)
	if fire > 0.0:
		_vgrad(gy - h * 0.22, gy, Color(1.0, 0.35, 0.1, 0.0), Color(1.0, 0.4, 0.1, 0.45 * fire))
	_mountains(gy, h * 0.30, Color("3b2b55").lerp(Color("4a1a1a"), fire), 0.0045, 1.3)
	_mountains(gy, h * 0.17, Color("261c3c").lerp(Color("2a0c0c"), fire), 0.008, 4.1)
	# Pagoda lejana
	_pagoda(Vector2(w * 0.06, gy), Color("1a142b").lerp(Color("140505"), fire))
	# Suelo
	_vgrad(gy, h, Color("2a2138").lerp(Color("3a1610"), fire), Color("0c0a13").lerp(Color("120404"), fire))
	draw_line(Vector2(0, gy), Vector2(w, gy), Color("4d3c62").lerp(Color("c8501f"), fire), 2.0)
	for i in 5:
		var y = gy + 18.0 * pow(1.6, i)
		draw_line(Vector2(0, y), Vector2(w, y), Color(1, 1, 1, 0.025), 1.0)
	# Pétalos de cerezo que, con el fuego, se vuelven brasas que suben
	for p in petals:
		var x = fposmod(p.x * w + sin(t * 0.8 + p.p) * 30.0 - t * 22.0 * p.v, w)
		if fire > 0.5:
			var ey = fposmod(p.y * h - t * 46.0 * p.v, h)
			var a = (fire - 0.5) * 2.0 * (0.5 + 0.4 * sin(t * 6.0 + p.p * 5.0))
			draw_circle(Vector2(x, ey), p.s * 1.8, Color(1.0, 0.45, 0.1, 0.18 * a))
			draw_circle(Vector2(x, ey), p.s * 0.7, Color(1.0, 0.75, 0.3, a))
		else:
			var y = fposmod(p.y * h + t * 28.0 * p.v, h)
			draw_circle(Vector2(x, y), p.s, Color(1.0, 0.72, 0.82, 0.55 * (1.0 - fire * 2.0)))


func _draw_forest() -> void:
	var w = size.x
	var h = size.y
	var gy = h * GROUND_RATIO
	var thick = clampf(mood, 0.0, 1.0)        # Sayo fase 2: la niebla se espesa
	var red = clampf(mood - 1.0, 0.0, 1.0)    # Sayo fase 3: luna roja
	# Cielo verde azulado entre la niebla y luna pálida
	_vgrad(0.0, gy, Color("08161a").lerp(Color("14060a"), red), Color("2f5a4e").lerp(Color("5a1a26"), red))
	var mc = Vector2(w * 0.22, h * 0.16)
	for i in 6:
		draw_circle(mc, 50.0 + i * 16.0, Color(0.8 + 0.2 * red, 1.0 - 0.7 * red, 0.9 - 0.6 * red, 0.035 + 0.03 * red))
	draw_circle(mc, 44.0 + 8.0 * red, Color("e2f0dc").lerp(Color("d8303a"), red))
	# Torii lejano
	_torii(Vector2(w * 0.84, gy), Color("14302a"))
	# Capas de bambú: lejos (claras y finas) a cerca (oscuras y gruesas)
	_bamboo_layer(gy, Color("1d3d35"), 9.0, 26, 3.0)
	_fog_band(gy - h * 0.12, Color(0.75, 0.9, 0.85, 0.08))
	_bamboo_layer(gy, Color("12291f"), 14.0, 15, 11.0)
	# Suelo de hojas
	_vgrad(gy, h, Color("1c2d24"), Color("070d0a"))
	draw_line(Vector2(0, gy), Vector2(w, gy), Color("3f6150"), 2.0)
	for i in 5:
		var y = gy + 18.0 * pow(1.6, i)
		draw_line(Vector2(0, y), Vector2(w, y), Color(1, 1, 1, 0.022), 1.0)
	_fog_band(gy + 10.0, Color(0.8, 0.92, 0.9, 0.07))
	# Niebla espesa (fases de Sayo): velo general y bancos que tapan los bambúes; con la luna roja, más oscura
	if thick > 0.0:
		var fog_col = Color(0.78, 0.9, 0.88).lerp(Color(0.35, 0.18, 0.24), red)
		draw_rect(Rect2(0, 0, w, h), Color(fog_col, 0.16 * thick))
		for k in 3:
			_fog_band(gy - h * (0.28 - k * 0.1), Color(fog_col, 0.13 * thick))
		_fog_band(gy + 40.0, Color(fog_col, 0.12 * thick))
	# Cañas cercanas en los bordes, enmarcando el combate
	for x in [w * 0.015, w * 0.05, w * 0.955, w * 0.99]:
		_cane(x, -10.0, h, 22.0, Color("0b1a14").lerp(Color("1a080c"), red))
	# Luciérnagas (rojas con la luna roja) y hojas que caen
	for p in petals:
		var x = fposmod(p.x * w + sin(t * 0.5 + p.p) * 40.0, w)
		if p.s > 3.0:
			var y = p.y * gy + cos(t * 0.7 + p.p) * 20.0
			var a = 0.35 + 0.35 * sin(t * 2.0 + p.p * 3.0)
			draw_circle(Vector2(x, y), 5.0, Color(0.8, 1.0, 0.5).lerp(Color(1.0, 0.25, 0.2), red) * Color(1, 1, 1, a * 0.25))
			draw_circle(Vector2(x, y), 1.8, Color(0.9, 1.0, 0.6).lerp(Color(1.0, 0.45, 0.35), red) * Color(1, 1, 1, a))
		else:
			var y = fposmod(p.y * h + t * 20.0 * p.v, h)
			var d = Vector2.from_angle(t * p.v + p.p) * p.s * 2.0
			draw_colored_polygon(PackedVector2Array([Vector2(x, y) - d, Vector2(x, y) + d.orthogonal() * 0.4, Vector2(x, y) + d]), Color(0.55, 0.75, 0.4, 0.6))


## Fila de cañas de bambú con nudos y alguna hoja.
func _bamboo_layer(base_y: float, col: Color, width: float, count: int, seed_off: float) -> void:
	for i in count:
		var k = float(i) / count
		var x = fposmod(k * size.x + sin(i * 12.9898 + seed_off) * 40.0, size.x)
		_cane(x, base_y, base_y + 10.0, width * (0.8 + 0.4 * fposmod(sin(i * 3.1 + seed_off) * 43758.5, 1.0)), col)


func _cane(x: float, top: float, bottom: float, width: float, col: Color) -> void:
	var sway = sin(t * 0.6 + x * 0.01) * 3.0
	var top_y = minf(top, 0.0) - 20.0
	draw_colored_polygon(PackedVector2Array([Vector2(x - width * 0.5 + sway, top_y), Vector2(x + width * 0.5 + sway, top_y),
		Vector2(x + width * 0.5, bottom), Vector2(x - width * 0.5, bottom)]), col)
	var y = bottom - 50.0
	var step = width * 5.0
	while y > top_y:
		var s = sway * (1.0 - (y - top_y) / maxf(1.0, bottom - top_y))
		draw_line(Vector2(x - width * 0.6 + s, y), Vector2(x + width * 0.6 + s, y), col.lightened(0.12), 2.0)
		y -= step


func _fog_band(y: float, col: Color) -> void:
	for i in 5:
		var x = fposmod(i * size.x / 4.0 + t * 12.0 * (1 + i % 2), size.x + 400.0) - 200.0
		draw_colored_polygon(_oval(Vector2(x, y + sin(t * 0.4 + i) * 6.0), 260.0, 34.0), col)


func _oval(c: Vector2, rx: float, ry: float) -> PackedVector2Array:
	var pts = PackedVector2Array()
	for i in 20:
		var a = TAU * i / 20.0
		pts.append(c + Vector2(cos(a) * rx, sin(a) * ry))
	return pts


func _torii(base: Vector2, col: Color) -> void:
	var hgt = 120.0
	var half = 56.0
	for k in [-1.0, 1.0]:
		draw_rect(Rect2(base.x + k * half * 0.75 - 5.0, base.y - hgt, 10.0, hgt), col)
	draw_rect(Rect2(base.x - half * 0.8, base.y - hgt * 0.78, half * 1.6, 7.0), col)
	draw_colored_polygon(PackedVector2Array([Vector2(base.x - half * 1.2, base.y - hgt - 6.0), Vector2(base.x + half * 1.2, base.y - hgt - 6.0),
		Vector2(base.x + half, base.y - hgt + 6.0), Vector2(base.x - half, base.y - hgt + 6.0)]), col)


func _vgrad(y0: float, y1: float, top: Color, bottom: Color) -> void:
	var pts = PackedVector2Array([Vector2(0, y0), Vector2(size.x, y0), Vector2(size.x, y1), Vector2(0, y1)])
	draw_polygon(pts, PackedColorArray([top, top, bottom, bottom]))


func _mountains(base_y: float, height: float, col: Color, freq: float, phase: float) -> void:
	var pts = PackedVector2Array()
	var x = 0.0
	while x <= size.x + 40.0:
		var n = 0.55 + 0.45 * sin(x * freq + phase) * (0.6 + 0.4 * sin(x * freq * 2.7 + phase * 2.0))
		pts.append(Vector2(x, base_y - height * n))
		x += 40.0
	pts.append(Vector2(size.x + 40.0, base_y))
	pts.append(Vector2(0, base_y))
	draw_colored_polygon(pts, col)


func _pagoda(base: Vector2, col: Color) -> void:
	var y = base.y
	var width = 70.0
	for i in 4:
		var body_h = 26.0 - i * 3.0
		draw_rect(Rect2(base.x - width * 0.32, y - body_h, width * 0.64, body_h), col)
		y -= body_h
		draw_colored_polygon(PackedVector2Array([
			Vector2(base.x - width * 0.62, y + 4), Vector2(base.x + width * 0.62, y + 4),
			Vector2(base.x + width * 0.3, y - 12), Vector2(base.x - width * 0.3, y - 12),
		]), col)
		y -= 12.0
		width *= 0.8
	draw_line(Vector2(base.x, y), Vector2(base.x, y - 28), col, 3.0)
