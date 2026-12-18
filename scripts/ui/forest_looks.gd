extends RefCounted
## Criaturas del bosque de bambú, dibujadas con las primitivas de ninja_sprite.gd (mismo estilo
## de tinta). Cada función recibe el sprite y dibuja en su sistema: origen en los pies, mirando a +x.
## El Cuervo tengu y Sayo son humanoides: se dibujan en ninja_sprite.gd con el esqueleto.

const CREATURES := ["fox", "spider", "spider_queen", "frog", "lantern", "bamboo", "treant"]


static func draw(s, look: String) -> void:
	match look:
		"fox":
			_fox(s)
		"spider":
			_spider(s, false)
		"spider_queen":
			_spider(s, true)
		"frog":
			_frog(s)
		"lantern":
			_lantern(s)
		"bamboo":
			_bamboo(s)
		"treant":
			_treant(s)


## Desplazamiento horizontal de la pose: hacia delante al atacar, atrás al recibir.
static func _lunge(s, fwd: float, back: float) -> float:
	match s.pose:
		"attack":
			return fwd * s.pose_w
		"hurt":
			return -back * s.pose_w
	return 0.0


## Jirones de niebla que flotan alrededor (zorro y Sayo).
static func mist(s, c: Vector2, spread: float, n := 5) -> void:
	for i in n:
		var ph = fmod(s.t * 0.25 + i / float(n), 1.0)
		var p = c + Vector2(sin(i * 2.1 + s.t * 0.7) * spread, -ph * spread * 0.8)
		var a = 0.16 * sin(ph * PI)
		s.draw_circle(p, 10.0 + i * 2.0, Color(0.85, 0.9, 0.98, a))


# --- Zorro de niebla ---------------------------------------------------------------

static func _fox(s) -> void:
	var br = sin(s.t * 3.2) * 1.4
	var lunge = _lunge(s, 18.0, 10.0)
	var main: Color = s.base_color
	var dark = main.darkened(0.3)
	var white = Color("f3ece0")
	mist(s, Vector2(-10, -40), 46.0)
	# Cola grande y peluda con punta blanca
	var sw = sin(s.t * 2.6) * 7.0
	var tail = [Vector2(-30, -48 + br), Vector2(-52, -70 + sw * 0.4), Vector2(-70, -84 + sw), Vector2(-74, -100 + sw * 1.2)]
	s._line(tail, s.OUT, 26.0 + s.OW * 2.0)
	s._line(tail, main, 26.0)
	s._line(tail.slice(2, 4), white, 16.0)
	# Patas lejanas
	_paw_leg(s, Vector2(-22, -40 + br), Vector2(-26, -20), Vector2(-24, 0), dark.darkened(0.15))
	_paw_leg(s, Vector2(14 + lunge * 0.5, -40 + br), Vector2(18 + lunge * 0.7, -20), Vector2(14 + lunge, 0), dark.darkened(0.15))
	# Cuerpo esbelto
	var c = Vector2(lunge * 0.5, br)
	var body = [c + Vector2(30, -62), c + Vector2(4, -64), c + Vector2(-20, -60), c + Vector2(-36, -50),
		c + Vector2(-32, -34), c + Vector2(-10, -30), c + Vector2(14, -32), c + Vector2(30, -38)]
	s._shape(body, main)
	s._fill([c + Vector2(-32, -34), c + Vector2(-10, -30), c + Vector2(14, -32), c + Vector2(30, -38), c + Vector2(26, -46), c + Vector2(-28, -44)], dark)
	# Pecho blanco
	s._fill([c + Vector2(30, -62), c + Vector2(38, -46), c + Vector2(30, -38), c + Vector2(22, -50)], white)
	_paw_leg(s, Vector2(-16, -36 + br), Vector2(-22, -18), Vector2(-16, 0), main)
	_paw_leg(s, Vector2(22 + lunge * 0.5, -36 + br), Vector2(26 + lunge * 0.8, -18), Vector2(22 + lunge * 1.1, 0), main)
	# Cabeza: orejas altas, hocico fino
	var h = Vector2(40 + lunge, -66 + br)
	s._shape([h + Vector2(-12, -6), h + Vector2(-12, -34), h + Vector2(-1, -12)], dark)
	s._shape([h + Vector2(-2, -10), h + Vector2(4, -36), h + Vector2(11, -9)], main)
	s._fill([h + Vector2(1, -12), h + Vector2(4, -28), h + Vector2(8, -11)], Color("3a2a2a"))
	s._ball(h, 13.0, main)
	s._shape([h + Vector2(5, -6), h + Vector2(30, 2), h + Vector2(28, 6), h + Vector2(6, 9)], white)
	s._ball(h + Vector2(29, 3), 2.6, Color("111111"))
	# Marcas de espíritu en la cara
	s._line([h + Vector2(-6, -2), h + Vector2(2, 2)], Color("c23b3b"), 2.0)
	s._glow_eye(h + Vector2(7, -3), Color("9fd8ff"), 0.85)


static func _paw_leg(s, a: Vector2, k: Vector2, f: Vector2, col: Color) -> void:
	s._limb(a, k, 10.0, 7.0, col)
	s._limb(k, f + Vector2(0, -4), 7.0, 5.5, col)
	s._shape([f + Vector2(-4, -5), f + Vector2(6, -4), f + Vector2(7, 0), f + Vector2(-4, 0)], col.darkened(0.2))


# --- Araña tejedora / Reina tejedora -----------------------------------------------

static func _spider(s, queen: bool) -> void:
	var br = sin(s.t * 2.6) * 1.5
	var lunge = _lunge(s, 14.0, 8.0)
	var main: Color = s.base_color
	var dark = main.darkened(0.4)
	var body_c = Vector2(-16 + lunge * 0.4, -40 + br)
	var head_c = Vector2(16 + lunge, -34 + br)
	# Hilo del que cuelga (solo la tejedora común)
	if not queen:
		s._line([body_c + Vector2(0, -24), body_c + Vector2(0, -140)], Color(0.9, 0.9, 0.95, 0.35), 1.2)
	# Patas: 4 por lado; las lejanas más oscuras
	for side in [0, 1]:
		var col = dark.darkened(0.3) if side == 0 else dark
		for i in 4:
			var root = head_c.lerp(body_c, 0.15 + i * 0.12) + Vector2(0, 4)
			var dir = 1.0 if i < 2 else -1.0
			var reach = (22.0 + i * 8.0) * dir + (6.0 if side == 0 else -2.0)
			var step = sin(s.t * 6.0 + i * 1.7 + side * 2.0) * 2.5
			var knee = root + Vector2(reach * 0.6, -26.0 - i * 2.0 + step)
			var foot = Vector2(root.x + reach * 1.25 + (lunge * 0.6 if i < 2 else 0.0), 0)
			s._limb(root, knee, 6.0, 5.0, col, false)
			s._limb(knee, foot, 5.0, 2.5, col, false)
	# Abdomen con dibujo
	s._shape(Array(s._ellipse(body_c, 30.0, 23.0, 24)), main)
	s._fill(Array(s._ellipse(body_c + Vector2(-4, 6), 24.0, 13.0, 20)), dark)
	var mark = Color("e0c65a") if queen else Color("d9d2e8")
	s._fill([body_c + Vector2(-8, -14), body_c + Vector2(4, -8), body_c + Vector2(-8, -2), body_c + Vector2(-20, -8)], mark)
	s._fill([body_c + Vector2(-8, 2), body_c + Vector2(0, 8), body_c + Vector2(-8, 12), body_c + Vector2(-16, 8)], mark.darkened(0.2))
	# Cefalotórax, colmillos y ojos
	s._ball(head_c, 15.0, main.lightened(0.08))
	var bite = 0.4 * s.pose_w if s.pose == "attack" else 0.1 * sin(s.t * 3.0)
	for k in [-1.0, 1.0]:
		var base = head_c + Vector2(12, 6 + k * 3.0)
		s._shape([base, base + Vector2(10, 4 + k * 2.0).rotated(bite * k), base + Vector2(4, 8 + k * 1.0)], Color("efe6d6"))
	for e in [[6, -6, 1.0], [11, -3, 0.8], [2, -9, 0.6], [9, -10, 0.55]]:
		s._glow_eye(head_c + Vector2(e[0], e[1]), Color("ff4d6a"), e[2])
	if queen:
		# Corona de quitina
		for i in 3:
			var p = head_c + Vector2(-6 + i * 7, -13)
			s._shape([p + Vector2(-3, 0), p + Vector2(0, -12 - (4 if i == 1 else 0)), p + Vector2(3, 0)], Color("d4af37"))


# --- Rana del pantano --------------------------------------------------------------

static func _frog(s) -> void:
	var br = sin(s.t * 2.0)
	var hop = 0.0
	match s.pose:
		"attack":
			hop = -10.0 * s.pose_w
		"hurt":
			hop = 4.0 * s.pose_w
	var main: Color = s.base_color
	var dark = main.darkened(0.35)
	var belly = Color("e8dca0")
	var c = Vector2(_lunge(s, 10.0, 8.0), hop)
	# Pata trasera plegada (lejana)
	s._shape([c + Vector2(-40, -6), c + Vector2(-20, -30), c + Vector2(-4, -6), c + Vector2(-30, 0)], dark.darkened(0.2))
	# Cuerpo
	var body = s._ellipse(c + Vector2(0, -32 - br), 40.0, 30.0 + br, 26)
	s._shape(Array(body), main)
	s._fill(Array(s._ellipse(c + Vector2(10, -20 - br), 26.0, 14.0, 20)), belly)
	# Verrugas
	for p in [Vector2(-18, -48), Vector2(-6, -54), Vector2(-26, -36), Vector2(4, -46)]:
		s.draw_circle(c + p, 3.0, s._c(dark))
	# Pata trasera cercana y delanteras
	s._shape([c + Vector2(-36, -4), c + Vector2(-14, -34), c + Vector2(2, -8), c + Vector2(-22, 0)], main.darkened(0.1))
	s._shape([c + Vector2(-4, 0), c + Vector2(-24, 0), c + Vector2(-20, -5)], dark)
	s._limb(c + Vector2(24, -20), c + Vector2(30, -2), 8.0, 6.0, main)
	s._shape([c + Vector2(24, 0), c + Vector2(40, 0), c + Vector2(34, -4)], dark)
	# Saco de la garganta que se hincha
	var sac = 8.0 + 4.0 * (0.5 + 0.5 * sin(s.t * 3.5))
	s._ball(c + Vector2(30, -26 - br), sac, Color("c9b86a"))
	# Ojos saltones
	for e in [Vector2(10, -60), Vector2(26, -56)]:
		s._ball(c + e - Vector2(0, br), 9.0, main)
		s._glow_eye(c + e - Vector2(0, br), Color("ffd84a"), 0.8)
	# Boca
	s._line([c + Vector2(18, -40 - br), c + Vector2(40, -36 - br)], s.OUT, 2.0)
	# Gotas tóxicas
	for i in 3:
		var ph = fmod(s.t * 0.8 + i / 3.0, 1.0)
		s.draw_circle(c + Vector2(-20 + i * 18, -60 - ph * 30.0), 3.0 * (1.0 - ph), Color(0.56, 0.82, 0.31, 0.7 * (1.0 - ph)))


# --- Farol errante -----------------------------------------------------------------

static func _lantern(s) -> void:
	var bob = sin(s.t * 2.2) * 6.0
	var sway = sin(s.t * 1.6) * 0.06 + (0.25 * s.pose_w if s.pose == "attack" else (-0.2 * s.pose_w if s.pose == "hurt" else 0.0))
	var paper: Color = s.base_color
	var c = Vector2(0, -92 + bob)
	var P = func(v: Vector2) -> Vector2: return c + v.rotated(sway)
	# Resplandor de la llama
	var glow = 0.18 + 0.06 * sin(s.t * 9.0)
	for i in 4:
		s.draw_circle(c, 70.0 - i * 14.0, Color(1.0, 0.6, 0.2, glow * 0.4))
	# Cuerpo de papel con costillas
	var pts: Array = []
	for i in 24:
		var a = TAU * i / 24.0
		pts.append(P.call(Vector2(cos(a) * 34.0, sin(a) * 44.0)))
	s._shape(pts, paper)
	s._fill([P.call(Vector2(-34, 0)), P.call(Vector2(-24, -32)), P.call(Vector2(-10, -44)), P.call(Vector2(-10, 44)), P.call(Vector2(-24, 32))], paper.darkened(0.15))
	for y in [-30.0, -15.0, 0.0, 15.0, 30.0]:
		var hw = sqrt(maxf(0.0, 1.0 - pow(y / 44.0, 2))) * 34.0
		s._line([P.call(Vector2(-hw, y)), P.call(Vector2(0, y + 2)), P.call(Vector2(hw, y))], paper.darkened(0.35), 1.4)
	# Rasgón
	s._line([P.call(Vector2(-20, -20)), P.call(Vector2(-12, -8)), P.call(Vector2(-18, 4))], s.OUT, 1.6)
	# Tapas de madera y asa
	s._shape([P.call(Vector2(-20, -42)), P.call(Vector2(20, -42)), P.call(Vector2(16, -52)), P.call(Vector2(-16, -52))], Color("3a2a22"))
	s._shape([P.call(Vector2(-18, 42)), P.call(Vector2(18, 42)), P.call(Vector2(14, 52)), P.call(Vector2(-14, 52))], Color("3a2a22"))
	s._line([P.call(Vector2(-8, -52)), P.call(Vector2(0, -64)), P.call(Vector2(8, -52))], Color("3a2a22"), 3.0)
	# Un ojo enorme y la lengua
	s._ball(P.call(Vector2(8, -12)), 11.0, Color("f7f3ea"))
	s.draw_circle(P.call(Vector2(11, -11)), 6.0, s._c(Color("ff7a3d")))
	s.draw_circle(P.call(Vector2(12, -11)), 2.5, s._c(Color("1a0f0a")))
	var tongue = [P.call(Vector2(10, 18)), P.call(Vector2(20, 30 + sin(s.t * 4.0) * 3.0)), P.call(Vector2(14, 44 + sin(s.t * 4.0) * 5.0))]
	s._line(tongue, s.OUT, 9.0)
	s._line(tongue, Color("d9455f"), 6.0)
	s._shape([P.call(Vector2(-2, 12)), P.call(Vector2(24, 10)), P.call(Vector2(20, 20)), P.call(Vector2(2, 20))], Color("2a0f12"))
	# Llamitas que se escapan por arriba
	for i in 3:
		var ph = fmod(s.t * 0.9 + i / 3.0, 1.0)
		s.draw_circle(c + Vector2(sin(i * 2.0 + s.t * 2.0) * 10.0, -60.0 - ph * 50.0), 4.0 * (1.0 - ph), Color(1.0, 0.65, 0.25, 1.0 - ph))


# --- Espíritu del bambú ------------------------------------------------------------

static func _bamboo(s) -> void:
	var br = sin(s.t * 2.0)
	var lean = sin(s.t * 1.3) * 0.04 + (0.18 * s.pose_w if s.pose == "attack" else (-0.18 * s.pose_w if s.pose == "hurt" else 0.0))
	var green: Color = s.base_color
	var P = func(x: float, y: float) -> Vector2: return Vector2(x, y).rotated(lean * clampf(-y / 160.0, 0.0, 1.0))
	# Raíces como pies
	for k in [-1.0, 1.0]:
		s._limb(P.call(k * 6, -14), P.call(k * 22, 0), 8.0, 4.0, Color("6b5a3a"))
	# Tres cañas, la central más alta
	for cane in [[-12.0, 140.0, 0.25], [12.0, 130.0, 0.15], [0.0, 160.0, 0.0]]:
		var x: float = cane[0]
		var top: float = cane[1]
		var col = green.darkened(cane[2])
		s._limb(P.call(x, -8), P.call(x, -top), 13.0, 11.0, col)
		var y = -30.0
		while y > -top + 6.0:
			s._line([P.call(x - 7, y), P.call(x + 7, y)], col.darkened(0.35), 2.2)
			y -= 26.0
	# Brazos de hojas
	for k in [-1.0, 1.0]:
		var root = P.call(k * 10, -96)
		var tip = root + Vector2(k * 34, -10 + br * 2.0 + (k * -14.0 * s.pose_w if s.pose == "attack" else 0.0))
		s._line([root, tip], Color("5a7a3a"), 3.0)
		for j in 3:
			var lp = root.lerp(tip, 0.4 + j * 0.25)
			s._shape([lp, lp + Vector2(k * 14, -8 + j * 3), lp + Vector2(k * 18, 2)], green.lightened(0.1))
	# Máscara de espíritu
	var m = P.call(2, -130 + br)
	s._ball(m, 16.0, Color("f2eee4"))
	s._line([m + Vector2(-8, -4), m + Vector2(-2, -2)], s.OUT, 2.2)
	s._line([m + Vector2(4, -2), m + Vector2(10, -4)], s.OUT, 2.2)
	s._line([m + Vector2(-4, 7), m + Vector2(0, 9), m + Vector2(5, 7)], s.OUT, 1.6)
	s.draw_circle(m + Vector2(-9, 4), 3.0, s._c(Color("e8a0a8")))
	s.draw_circle(m + Vector2(10, 4), 3.0, s._c(Color("e8a0a8")))
	# Hojas que caen a su alrededor
	for i in 4:
		var ph = fmod(s.t * 0.3 + i / 4.0, 1.0)
		var p = Vector2(sin(i * 1.9 + s.t) * 40.0, -170.0 + ph * 160.0)
		s._fill([p, p + Vector2(8, 3).rotated(s.t + i), p + Vector2(2, 6).rotated(s.t + i)], Color(0.55, 0.78, 0.45, 0.8 * (1.0 - ph)))


# --- Guardián de raíces ------------------------------------------------------------

static func _treant(s) -> void:
	var br = sin(s.t * 1.6) * 1.5
	var lunge = _lunge(s, 14.0, 8.0)
	var bark: Color = s.base_color
	var dark = bark.darkened(0.35)
	var moss = Color("5f8a3a")
	var c = Vector2(lunge * 0.4, br)
	# Piernas de raíz
	for leg in [[-20.0, dark.darkened(0.2)], [16.0, dark]]:
		var x: float = leg[0]
		s._limb(c + Vector2(x, -70), Vector2(x + 4, -24), 26.0, 22.0, leg[1])
		for k in 3:
			s._limb(Vector2(x + 4, -24), Vector2(x - 14 + k * 14, 0), 10.0, 4.0, leg[1])
	# Brazo trasero
	var reach = 30.0 * s.pose_w if s.pose == "attack" else 0.0
	s._limb(c + Vector2(-26, -150), c + Vector2(-50, -100), 20.0, 16.0, dark.darkened(0.2))
	s._limb(c + Vector2(-50, -100), c + Vector2(-44, -62), 16.0, 12.0, dark.darkened(0.2))
	# Tronco
	var trunk = [c + Vector2(-36, -70), c + Vector2(-40, -150), c + Vector2(-28, -186), c + Vector2(26, -190),
		c + Vector2(40, -150), c + Vector2(34, -70)]
	s._shape(trunk, bark)
	s._fill([c + Vector2(-36, -70), c + Vector2(-40, -150), c + Vector2(-28, -186), c + Vector2(-4, -188), c + Vector2(-8, -70)], dark)
	for i in 4:
		var x = -24.0 + i * 15.0
		s._line([c + Vector2(x, -80), c + Vector2(x + 4, -120), c + Vector2(x - 2, -170)], dark.darkened(0.2), 2.0)
	# Cara en la corteza: huecos con luz
	s._fill(Array(s._ellipse(c + Vector2(14, -150), 13.0, 18.0, 16)), Color("1a120c"))
	s._glow_eye(c + Vector2(6, -156), Color("b6ff6a"), 1.1)
	s._glow_eye(c + Vector2(24, -154), Color("b6ff6a"), 0.9)
	s._fill(Array(s._ellipse(c + Vector2(16, -124), 12.0, 5.0 + 3.0 * s.pose_w, 14)), Color("1a120c"))
	# Musgo
	for p in [Vector2(-30, -100), Vector2(28, -88), Vector2(-20, -176), Vector2(10, -182)]:
		s.draw_circle(c + p, 7.0, s._c(moss))
	# Copa de hojas
	for i in 6:
		var a = PI + PI * i / 5.0
		s._ball(c + Vector2(0, -196) + Vector2.from_angle(a) * Vector2(38, 18), 16.0, moss.darkened(0.1 * (i % 2)))
	# Brazo delantero (golpea)
	var sh = c + Vector2(30, -150)
	var el = sh + Vector2(26 + reach * 0.5, 40 - reach * 0.6)
	var hand = el + Vector2(6 + reach, 36 - reach)
	s._limb(sh, el, 20.0, 16.0, bark)
	s._limb(el, hand, 16.0, 14.0, bark)
	for k in 3:
		s._limb(hand, hand + Vector2(4 + k * 6, 12 - k * 2), 6.0, 3.0, dark)
