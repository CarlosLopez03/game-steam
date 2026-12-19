extends Control
## Espíritu acompañante dibujado por código (estilo tinta, como ninja_sprite.gd).
## Flota o camina junto al ninja con una animación sencilla. El origen es abajo al centro.
## kind: zorro | cuervo | luciernaga | tanuki | koi (ver companion_db.gd).

const OUT := Color("15111d")
const OW := 1.8

var kind := "zorro"
var facing := 1.0
var dim := false   # en sombra (aún no lo tienes): silueta gris azulada con borde claro
var zoom := 1.0    # escala del dibujo (las tarjetas de la aldea lo agrandan)
const DIM_FILL := Color("39405a")
const DIM_LINE := Color("6b7499")
var t := 0.0
static var bad_shapes := 0   # polígonos que no se pudieron rellenar (lo mira tests/companion_draw_check.gd)


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	t = randf() * 10.0


const IDLE_STEP := 1.0 / 30.0   # B-001: se redibuja 30 veces por segundo
var _since_draw := 0.0


func _process(delta: float) -> void:
	t += delta
	_since_draw += delta
	if _since_draw >= IDLE_STEP:
		_since_draw = 0.0
		queue_redraw()


func _c(col: Color) -> Color:
	return DIM_FILL if dim else col


func _shape(pts: Array, col: Color) -> void:
	var p = PackedVector2Array(pts)
	var loop = p.duplicate()
	loop.append(p[0])
	if Geometry2D.triangulate_polygon(p).is_empty():   # por si una animación lo cruza
		bad_shapes += 1
	else:
		draw_colored_polygon(p, _c(col))
	draw_polyline(loop, DIM_LINE if dim else OUT, OW, true)


func _ell(c: Vector2, rx: float, ry: float, n := 18) -> Array:
	var pts: Array = []
	for i in n:
		var a = TAU * i / n
		pts.append(c + Vector2(cos(a) * rx, sin(a) * ry))
	return pts


func _ball(c: Vector2, r: float, col: Color) -> void:
	draw_circle(c, r + OW, DIM_LINE if dim else OUT)
	draw_circle(c, r, _c(col))


func _draw() -> void:
	var base = Vector2(size.x * 0.5, size.y)
	draw_set_transform(base, 0.0, Vector2(facing, 1.0) * zoom)
	match kind:
		"zorro":
			_fox()
		"cuervo":
			_crow()
		"luciernaga":
			_firefly()
		"tanuki":
			_tanuki()
		"koi":
			_koi()
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## Sombra en el suelo (los que flotan, más pequeña).
func _shadow(w: float) -> void:
	if not dim:
		draw_colored_polygon(PackedVector2Array(_ell(Vector2(0, -2), w, 4)), Color(0, 0, 0, 0.3))


func _fox() -> void:
	_shadow(20)
	var hop = absf(sin(t * 2.6)) * 3.0
	var o = Vector2(0, -hop)
	var col = Color("e8eef5")
	# Niebla a sus pies
	if not dim:
		for i in 3:
			var k = fposmod(t * 0.4 + i * 0.33, 1.0)
			draw_circle(Vector2(-14 + i * 12, -4 - k * 10), 6.0 + k * 4.0, Color(0.85, 0.9, 1.0, 0.25 * (1.0 - k)))
	# Cola grande que ondea
	var sway = sin(t * 3.0) * 4.0
	_shape([o + Vector2(-10, -14), o + Vector2(-28 + sway, -30), o + Vector2(-34 + sway, -42), o + Vector2(-22 + sway, -36), o + Vector2(-6, -22)], col)
	draw_circle(o + Vector2(-33 + sway, -41), 3.0, _c(Color("9fd8ff")))
	# Cuerpo sentado y patas
	_shape(_ell(o + Vector2(0, -16), 12, 13), col)
	_shape([o + Vector2(2, -6), o + Vector2(7, -6), o + Vector2(7, 0), o + Vector2(2, 0)], col)
	# Cabeza, orejas y hocico
	var h = o + Vector2(6, -34)
	_shape([h + Vector2(-8, -4), h + Vector2(-6, -16), h + Vector2(-1, -7)], col)
	_shape([h + Vector2(2, -7), h + Vector2(7, -17), h + Vector2(9, -4)], col)
	_shape(_ell(h, 9, 8), col)
	_shape([h + Vector2(5, -2), h + Vector2(16, 2), h + Vector2(5, 5)], col)
	draw_circle(h + Vector2(16, 2), 1.6, OUT)
	if not dim:
		draw_line(h + Vector2(2, -1), h + Vector2(6, -2), Color("c23b3b"), 2.0)   # marca roja
		draw_line(h + Vector2(3, 1), h + Vector2(7, 0), OUT, 1.6)   # ojo entornado


func _crow() -> void:
	_shadow(12)
	var y = -48.0 + sin(t * 2.2) * 5.0
	var o = Vector2(0, y)
	var flap = 0.5 + 0.5 * sin(t * 9.0)   # 0..1: el ala sube y baja sin cruzarse con el cuerpo
	var col = Color("2e2a3a")
	# Ala trasera
	_shape([o + Vector2(-2, -2), o + Vector2(-16, -8 - flap * 14), o + Vector2(-26, -4 - flap * 10), o + Vector2(-8, 4)], col.lightened(0.08))
	# Cuerpo y cola
	_shape(_ell(o, 12, 8), col)
	_shape([o + Vector2(-10, 0), o + Vector2(-22, -4), o + Vector2(-22, 6), o + Vector2(-10, 4)], col)
	# Cabeza y pico
	var h = o + Vector2(11, -5)
	_ball(h, 6.0, col)
	_shape([h + Vector2(4, -2), h + Vector2(14, 1), h + Vector2(4, 3)], Color("e0b341"))
	if not dim:
		draw_circle(h + Vector2(2, -1), 1.6, Color("ffd84a"))
	# Ala delantera
	_shape([o + Vector2(0, -2), o + Vector2(-10, -10 - flap * 16), o + Vector2(-22, -6 - flap * 12), o + Vector2(-4, 4)], col.lightened(0.15))
	# Moneda brillante en las patas
	if not dim:
		draw_circle(o + Vector2(2, 9), 3.2, Color("f0c674"))


func _firefly() -> void:
	_shadow(8)
	var o = Vector2(sin(t * 1.3) * 6.0, -52.0 + sin(t * 2.0) * 6.0)
	var pulse = 0.5 + 0.5 * sin(t * 3.5)
	if not dim:
		draw_circle(o + Vector2(-2, 4), 18.0 + pulse * 6.0, Color(0.78, 0.94, 0.42, 0.12 + 0.1 * pulse))
		draw_circle(o + Vector2(-2, 4), 9.0, Color(0.85, 1.0, 0.5, 0.35 + 0.3 * pulse))
	# Alas translúcidas
	var flap = sin(t * 22.0) * 3.0
	draw_colored_polygon(PackedVector2Array(_ell(o + Vector2(-2, -8 - flap), 7, 4)), _c(Color(0.9, 0.95, 1.0, 0.55)))
	draw_colored_polygon(PackedVector2Array(_ell(o + Vector2(4, -8 + flap), 7, 4)), _c(Color(0.9, 0.95, 1.0, 0.45)))
	# Cuerpo y abdomen luminoso
	_ball(o + Vector2(-3, 4), 5.0, Color("dff58a"))
	_ball(o + Vector2(4, -1), 4.0, Color("2e2a3a"))
	_ball(o + Vector2(9, -3), 3.0, Color("2e2a3a"))
	if not dim:
		draw_line(o + Vector2(10, -5), o + Vector2(15, -11), OUT, 1.2)
		draw_line(o + Vector2(9, -5), o + Vector2(11, -12), OUT, 1.2)


func _tanuki() -> void:
	_shadow(18)
	var step = sin(t * 4.0)
	var o = Vector2(0, -absf(step) * 2.0)
	var col = Color("8a6a4a")
	# Cola rayada
	_shape(_ell(o + Vector2(-16, -14), 7, 10), col.darkened(0.1))
	if not dim:
		for i in 2:
			draw_line(o + Vector2(-22, -16 + i * 6), o + Vector2(-10, -14 + i * 6), Color("3a2c22"), 2.0)
	# Patas
	_shape([o + Vector2(-8, -6), o + Vector2(-2, -6), o + Vector2(-2 - step * 2, 0), o + Vector2(-8 - step * 2, 0)], Color("3a2c22"))
	_shape([o + Vector2(4, -6), o + Vector2(10, -6), o + Vector2(10 + step * 2, 0), o + Vector2(4 + step * 2, 0)], Color("3a2c22"))
	# Cuerpo redondo con barriga clara
	_shape(_ell(o + Vector2(0, -16), 15, 13), col)
	if not dim:
		draw_colored_polygon(PackedVector2Array(_ell(o + Vector2(4, -13), 8, 8)), Color("e3cfa8"))
	# Cabeza con antifaz y hoja
	var h = o + Vector2(6, -34)
	_shape([h + Vector2(-9, -4), h + Vector2(-7, -12), h + Vector2(-2, -7)], col)
	_shape([h + Vector2(3, -7), h + Vector2(8, -12), h + Vector2(9, -3)], col)
	_shape(_ell(h, 10, 9), col)
	if not dim:
		draw_colored_polygon(PackedVector2Array(_ell(h + Vector2(4, 0), 7, 3.5)), Color("3a2c22"))
		draw_circle(h + Vector2(6, -0.5), 1.4, Color("f7f3ea"))
		draw_circle(h + Vector2(11, 3), 1.6, OUT)
	var leaf = h + Vector2(-1, -12)
	_shape([leaf, leaf + Vector2(-6, -8), leaf + Vector2(2, -12), leaf + Vector2(6, -5)], Color("7fb86a"))


func _koi() -> void:
	_shadow(14)
	var o = Vector2(0, -50.0 + sin(t * 1.8) * 5.0)
	var wv = sin(t * 4.0)
	# Burbujas
	if not dim:
		for i in 3:
			var k = fposmod(t * 0.5 + i * 0.33, 1.0)
			draw_arc(o + Vector2(18 + i * 3, -6 - k * 26), 2.0 + i * 0.6, 0, TAU, 10, Color(0.7, 0.9, 1.0, 0.6 * (1.0 - k)), 1.0)
	# Cola en abanico
	var tail = o + Vector2(-18, wv * 3.0)
	_shape([tail, tail + Vector2(-14, -10 + wv * 4), tail + Vector2(-10, 0), tail + Vector2(-14, 10 + wv * 4)], Color("f7f3ea"))
	# Cuerpo blanco con manchas naranjas
	_shape([o + Vector2(-18, wv * 3.0), o + Vector2(-6, -8), o + Vector2(10, -8), o + Vector2(18, -1), o + Vector2(10, 7), o + Vector2(-6, 7)], Color("f7f3ea"))
	if not dim:
		draw_colored_polygon(PackedVector2Array(_ell(o + Vector2(-2, -2), 6, 4)), Color("f08a4a"))
		draw_colored_polygon(PackedVector2Array(_ell(o + Vector2(10, -2), 4, 3)), Color("e0563f"))
		draw_circle(o + Vector2(14, -2), 1.5, OUT)
	# Aletas y bigotes
	_shape([o + Vector2(0, 5), o + Vector2(-4, 13 + wv * 2), o + Vector2(6, 7)], Color("f08a4a"))
	draw_line(o + Vector2(17, 1), o + Vector2(24, 5 + wv * 2), OUT, 1.2)
