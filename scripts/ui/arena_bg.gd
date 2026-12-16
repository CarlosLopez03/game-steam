extends Control
## Fondo del combate: cielo al anochecer, luna, montañas, pagoda y pétalos.
## Todo dibujado con código (placeholder hasta tener ilustraciones).

const GROUND_RATIO := 0.56

var t := 0.0
var petals: Array = []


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
	queue_redraw()


func _draw() -> void:
	var w = size.x
	var h = size.y
	var gy = h * GROUND_RATIO

	# Cielo
	_vgrad(0.0, gy, Color("0d0f22"), Color("5a3156"))
	# Luna
	var mc = Vector2(w * 0.8, h * 0.19)
	for i in 6:
		draw_circle(mc, 60.0 + i * 16.0, Color(1, 0.85, 0.7, 0.03))
	draw_circle(mc, 56.0, Color("f6e7c8"))
	draw_circle(mc + Vector2(16, -12), 9.0, Color("e7d4ae"))
	draw_circle(mc + Vector2(-18, 14), 6.0, Color("e7d4ae"))
	# Montañas
	_mountains(gy, h * 0.30, Color("3b2b55"), 0.0045, 1.3)
	_mountains(gy, h * 0.17, Color("261c3c"), 0.008, 4.1)
	# Pagoda lejana
	_pagoda(Vector2(w * 0.06, gy), Color("1a142b"))
	# Suelo
	_vgrad(gy, h, Color("2a2138"), Color("0c0a13"))
	draw_line(Vector2(0, gy), Vector2(w, gy), Color("4d3c62"), 2.0)
	for i in 5:
		var y = gy + 18.0 * pow(1.6, i)
		draw_line(Vector2(0, y), Vector2(w, y), Color(1, 1, 1, 0.025), 1.0)
	# Pétalos de cerezo
	for p in petals:
		var x = fposmod(p.x * w + sin(t * 0.8 + p.p) * 30.0 - t * 22.0 * p.v, w)
		var y = fposmod(p.y * h + t * 28.0 * p.v, h)
		draw_circle(Vector2(x, y), p.s, Color(1.0, 0.72, 0.82, 0.55))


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
