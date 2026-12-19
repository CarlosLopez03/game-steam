extends Control
## Personaje dibujado por código con estilo de tinta: contorno oscuro + sombreado plano.
## Usa un esqueleto sencillo (cadera, pecho, hombros, codos, manos, rodillas, pies)
## con poses que se mezclan sobre la respiración en reposo:
##   idle · attack (estocada) · cast (sello de manos) · hurt (retroceso).
## Cuando haya arte definitivo se puede sustituir por un AnimatedSprite2D.
## El origen de dibujo son los pies (abajo al centro del nodo).

const ForestLooks = preload("res://scripts/ui/forest_looks.gd")

const OUT := Color("15111d")
const OW := 2.4  # grosor del contorno (a cada lado)

var look := "ninja"
var base_color := Color.WHITE
var facing := 1.0
var flash := 0.0
var t := 0.0
var pose := "idle"
var pose_w := 0.0
var chakra_color := Color("6fd3ff")
var skin_palette: Dictionary = {}   # skin: colores que cambia (ver skin_db.gd)
var scale_override := 1.0   # escala extra solo del dibujo (tarjetas pequeñas)
var detail := ""                     # skin: adorno extra (flame_band, oni_mask, flower, hood, rosary, straw_hat)
var _blink_off := 0.0
var _pose_tw: Tween


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	t = randf() * 10.0
	_blink_off = randf() * 3.0


const IDLE_STEP := 1.0 / 30.0   # B-001: en reposo se redibuja 30 veces por segundo
var _since_draw := 0.0


func _process(delta: float) -> void:
	t += delta
	_since_draw += delta
	# En una pose (ataque, sello, golpe) o un destello se redibuja en cada imagen para que vaya fluido
	if pose_w > 0.001 or flash > 0.0 or _since_draw >= IDLE_STEP:
		_since_draw = 0.0
		queue_redraw()


func scale_factor() -> float:
	match look:
		"oni":
			return 1.25
		"samurai":
			return 1.08
		"spider_queen":
			return 1.35
		"treant":
			return 1.15
		"priestess":
			return 1.06
	return 1.0


func get_height() -> float:
	# Altura hasta lo más alto del dibujo (pelo, sombrero, cuernos...).
	var h := 178.0
	match look:
		"wolf":
			return 100.0
		"dummy":
			return 168.0
		"fox":
			return 112.0
		"spider", "spider_queen":
			return 82.0 * scale_factor()
		"frog":
			return 82.0
		"lantern":
			return 166.0
		"bamboo":
			return 178.0
		"treant":
			return 222.0 * scale_factor()
		"tengu":
			h = 192.0
		"priestess":
			h = 200.0
		"hero":
			h = 185.0
		"kunoichi":
			h = 182.0
		"stone_monk":
			h = 182.0
		"ronin":
			h = 186.0
		"monk":
			h = 200.0
		"samurai":
			h = 205.0
		"oni":
			h = 212.0
	return h * scale_factor()


## Lanza una pose ("attack", "cast", "hurt") que se mezcla y vuelve a reposo.
func play_pose(p: String, hold := 0.18) -> void:
	pose = p
	if _pose_tw and _pose_tw.is_valid():
		_pose_tw.kill()
	_pose_tw = create_tween()
	_pose_tw.tween_property(self, "pose_w", 1.0, 0.07)
	_pose_tw.tween_interval(hold)
	_pose_tw.tween_property(self, "pose_w", 0.0, 0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)


# --- Primitivas ---------------------------------------------------------------

func _c(col: Color) -> Color:
	if flash <= 0.0:
		return col
	var out = col.lerp(Color.WHITE, flash)
	out.a = col.a
	return out


func _ellipse(center: Vector2, rx: float, ry: float, n := 24) -> PackedVector2Array:
	var pts = PackedVector2Array()
	for i in n:
		var a = TAU * i / n
		pts.append(center + Vector2(cos(a) * rx, sin(a) * ry))
	return pts


## Cápsula rellena que se estrecha de wa a wb (sin contorno).
func _cap(a: Vector2, b: Vector2, wa: float, wb: float, col: Color) -> void:
	var d = b - a
	if d.length() < 0.5:
		draw_circle(a, maxf(wa, wb) * 0.5, col)
		return
	var n = d.normalized().orthogonal()
	draw_colored_polygon(PackedVector2Array([a + n * wa * 0.5, b + n * wb * 0.5, b - n * wb * 0.5, a - n * wa * 0.5]), col)
	draw_circle(a, wa * 0.5, col)
	draw_circle(b, wb * 0.5, col)


## Extremidad con contorno y una franja de sombra en el lado trasero/inferior.
func _limb(a: Vector2, b: Vector2, wa: float, wb: float, col: Color, shade := true) -> void:
	_cap(a, b, wa + OW * 2.0, wb + OW * 2.0, _c(OUT))
	_cap(a, b, wa, wb, _c(col))
	if shade and (b - a).length() > 0.5:
		var n = (b - a).normalized().orthogonal()
		_cap(a - n * wa * 0.22, b - n * wb * 0.22, wa * 0.5, wb * 0.5, _c(col.darkened(0.28)))


## Polígono relleno con contorno de tinta.
func _shape(pts, col: Color, line := true) -> void:
	var p = PackedVector2Array(pts)
	if line:
		var loop = p.duplicate()
		loop.append(p[0])
		draw_polyline(loop, _c(OUT), OW * 2.0, true)
	draw_colored_polygon(p, _c(col))


func _fill(pts, col: Color) -> void:
	draw_colored_polygon(PackedVector2Array(pts), _c(col))


func _line(pts, col: Color, width: float) -> void:
	draw_polyline(PackedVector2Array(pts), _c(col), width, true)


func _ball(c: Vector2, r: float, col: Color) -> void:
	draw_circle(c, r + OW, _c(OUT))
	draw_circle(c, r, _c(col))


## Codo/rodilla por cinemática inversa de dos segmentos iguales de longitud l.
func _joint(a: Vector2, b: Vector2, l: float, bend: float) -> Vector2:
	var d = b - a
	var dist = d.length()
	var mid = (a + b) * 0.5
	if dist < 0.01 or dist >= l * 2.0:
		return mid
	var h = sqrt(l * l - dist * dist * 0.25)
	return mid + d.normalized().orthogonal() * h * bend


func _bulk() -> float:
	match look:
		"oni":
			return 1.45
		"samurai":
			return 1.15
		"monk":
			return 1.05
		"kunoichi":
			return 0.9
		"stone_monk":
			return 1.25
	return 1.0


func _palette() -> Dictionary:
	var m = base_color
	var skin = Color("efcfa8")
	var p = {
		"cloth": m, "pants": m.darkened(0.35), "sleeve": m, "forearm": m.darkened(0.1),
		"skin": skin, "hand": skin, "shoe": Color("2a2533"), "accent": Color("d9455f"),
		"hair": Color("1d1a26"), "metal": Color("d3d9e4"), "iris": Color("3b2a20"),
	}
	match look:
		"hero":
			p.pants = Color("1f2538")
			p.forearm = Color("e6dfcc")
			p.iris = Color("d98a3a")
		"kunoichi":
			p.pants = Color("241c2e")
			p.sleeve = m
			p.forearm = Color("2b2b38")
			p.hand = Color("2b2b38")
			p.accent = Color("8fd14f")
			p.hair = Color("2a1830")
			p.iris = Color("9fe06a")
			p.shoe = Color("1d1a26")
		"stone_monk":
			p.skin = Color("d9a878")
			p.hand = p.skin
			p.sleeve = p.skin
			p.forearm = p.skin
			p.pants = Color("8a7350")
			p.shoe = Color("5a4630")
			p.accent = Color("9a9488")
			p.iris = Color("6b4a2c")
		"ninja":
			p.pants = m.darkened(0.3)
			p.forearm = m.darkened(0.2)
			p.hand = Color("2b2b38")
			p.accent = Color("8fa3c7")
			p.iris = Color("d84a4a")
		"ronin":
			p.pants = Color("4a3a2e")
			p.forearm = skin.darkened(0.08)
			p.accent = Color("c9a46a")
		"monk":
			p.accent = Color("e3b341")
			p.pants = m.darkened(0.3)
			p.forearm = skin
			p.shoe = Color("6b4a2c")
		"tengu":
			p.pants = m.darkened(0.3)
			p.forearm = Color("1d1a26")
			p.hand = Color("d9b24a")
			p.shoe = Color("d9b24a")
			p.accent = Color("c23b3b")
			p.iris = Color("ffd84a")
		"priestess":
			p.cloth = Color("f2eee6").lerp(m, 0.25)
			p.sleeve = p.cloth
			p.forearm = p.cloth
			p.pants = Color("b8323f")
			p.skin = Color("e8eaf2")
			p.hand = p.skin
			p.shoe = Color("e8e2d6")
			p.accent = Color("b8323f")
			p.iris = Color("9fd8ff")
		"samurai":
			p.pants = Color("2a2430")
			p.sleeve = Color("2a2430")
			p.forearm = m.darkened(0.1)
			p.hand = Color("3a2a22")
			p.accent = Color("d4af37")
			p.iris = Color("ffde7a")
		"oni":
			p.skin = m.lightened(0.08)
			p.hand = p.skin
			p.sleeve = p.skin
			p.forearm = p.skin
			p.pants = p.skin.darkened(0.12)
			p.shoe = p.skin.darkened(0.25)
			p.accent = Color("d4af37")
			p.hair = Color("ece6da")
			p.iris = Color("ffd84a")
	for k in skin_palette:
		p[k] = skin_palette[k]
	return p


# --- Esqueleto -----------------------------------------------------------------

func _rig() -> Dictionary:
	var br = sin(t * 2.2)
	var w = pose_w
	var bulk = _bulk()
	var lean := 0.0
	var crouch := 0.0
	var step := 0.0
	match pose:
		"attack":
			lean = 14.0
			crouch = 9.0
			step = 12.0
		"cast":
			lean = 3.0
			crouch = 4.0
		"hurt":
			lean = -13.0
			crouch = 3.0
			step = -4.0
	var hip = Vector2(lean * 0.35 * w, -78.0 + crouch * w + br * 0.6)
	var chest = Vector2(3.0 + lean * w, -126.0 + crouch * 1.2 * w + br * 1.4)
	var head = chest + Vector2(3.0 + lean * 0.2 * w, -27.0)
	if pose == "hurt":
		head += Vector2(-5.0, 2.0) * w
	var foot_f = Vector2(24.0 + step * w, 0.0)
	var foot_b = Vector2(-20.0 - maxf(0.0, step) * 0.3 * w, 0.0)
	var hip_f = hip + Vector2(6.0 * bulk, 0.0)
	var hip_b = hip + Vector2(-6.0 * bulk, 0.0)
	var sh_f = chest + Vector2(9.0 * bulk, 5.0)
	var sh_b = chest + Vector2(-9.0 * bulk, 5.0)

	# Manos en reposo según el personaje (relativas al hombro).
	var hf: Vector2
	var hb: Vector2
	match look:
		"monk", "priestess":
			hf = Vector2(22, 24)
			hb = Vector2(-4, 40)
		"oni":
			hf = Vector2(30, 26)
			hb = Vector2(-16, 44)
		"samurai", "ronin":
			hf = Vector2(30, 20)
			hb = Vector2(26, 22)
		_:
			hf = Vector2(30, 14)
			hb = Vector2(-6, 40)
	hf.y += br
	var pf = hf
	var pb = hb
	match pose:
		"attack":
			pf = Vector2(56, 0)
			pb = Vector2(-26, 20)
		"cast":
			pf = Vector2(18, 12)
			pb = Vector2(34, 10)
		"hurt":
			pf = Vector2(-2, -22)
			pb = Vector2(-28, -6)
	var hand_f = sh_f + hf.lerp(pf, w)
	var hand_b = sh_b + hb.lerp(pb, w)
	var arm_l = 24.0 * (1.15 if look == "oni" else 1.0)
	return {
		"hip": hip, "chest": chest, "head": head,
		"hip_f": hip_f, "hip_b": hip_b, "foot_f": foot_f, "foot_b": foot_b,
		"knee_f": _joint(hip_f, foot_f + Vector2(0, -8), 41.0, 1.0),
		"knee_b": _joint(hip_b, foot_b + Vector2(0, -8), 41.0, 1.0),
		"sh_f": sh_f, "sh_b": sh_b, "hand_f": hand_f, "hand_b": hand_b,
		"el_f": _joint(sh_f, hand_f, arm_l, -1.0),
		"el_b": _joint(sh_b, hand_b, arm_l, -1.0),
		"breath": br,
	}


# --- Dibujo --------------------------------------------------------------------

func _draw() -> void:
	var sc = scale_factor() * scale_override
	draw_colored_polygon(_ellipse(Vector2(size.x * 0.5, size.y - 2), 46 * sc, 9 * sc), Color(0, 0, 0, 0.38))
	draw_set_transform(Vector2(size.x * 0.5, size.y), 0.0, Vector2(facing * sc, sc))
	if look in ForestLooks.CREATURES:
		ForestLooks.draw(self, look)
	elif look == "wolf":
		_draw_wolf()
	elif look == "dummy":
		_draw_dummy()
	else:
		_draw_humanoid()
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_humanoid() -> void:
	var r = _rig()
	var s = _palette()
	# Capas traseras
	match look:
		"hero":
			_draw_scarf(r.chest + Vector2(-12, -3), s.accent, 10.0, [[13, 2.0, 0.0], [9, 3.4, 1.3]])
		"ninja":
			_draw_scarf(r.head + Vector2(-16, -7), s.accent.darkened(0.35), 5.0, [[6, 1.5, 0.0], [5, 2.6, 1.1]])
		"kunoichi":
			# Coleta larga que ondea y bufanda verde
			_draw_scarf(r.head + Vector2(-14, -12), s.hair, 9.0, [[9, 2.2, 0.0]])
			_draw_scarf(r.chest + Vector2(-10, -4), s.accent.darkened(0.2), 6.0, [[8, 2.4, 0.6]])
		"ronin":
			_draw_cape(r, s)
		"oni":
			_draw_mane(r.head, s.hair, true)
		"tengu":
			_draw_wings(r, s)
		"priestess":
			ForestLooks.mist(self, r.hip + Vector2(-10, 40), 60.0, 6)
			# Melena larga hasta la cadera
			var h: Vector2 = r.head
			var sway = sin(t * 1.8) * 3.0
			_shape([h + Vector2(-18, -6), h + Vector2(4, -20), h + Vector2(8, 4), r.hip + Vector2(-6 + sway, 4), r.hip + Vector2(-26 + sway, 0)], s.hair)
	_draw_arm(r.sh_b, r.el_b, r.hand_b, s, true)
	_draw_leg(r.hip_b, r.knee_b, r.foot_b, s, true)
	_draw_leg(r.hip_f, r.knee_f, r.foot_f, s, false)
	_draw_body(r, s)
	_draw_head(r, s)
	_draw_weapon(r, s)
	_draw_arm(r.sh_f, r.el_f, r.hand_f, s, false)
	# Brillo de chakra durante el sello de manos
	if pose == "cast" and pose_w > 0.02:
		var mid = (r.hand_f + r.hand_b) * 0.5
		var pulse = 1.0 + sin(t * 20.0) * 0.15
		draw_circle(mid, 16.0 * pose_w * pulse, Color(chakra_color.r, chakra_color.g, chakra_color.b, 0.25 * pose_w))
		draw_circle(mid, 8.0 * pose_w * pulse, Color(1, 1, 1, 0.45 * pose_w))


func _draw_leg(hip: Vector2, knee: Vector2, foot: Vector2, s: Dictionary, back: bool) -> void:
	var bulk = _bulk()
	var pants: Color = s.pants
	if back:
		pants = pants.darkened(0.25)
	var tw = 17.0 * bulk
	var ankle = foot + Vector2(0, -8)
	_limb(hip, knee, tw, tw * 0.78, pants)
	var shin_col = pants
	if look in ["hero", "ninja", "kunoichi"]:
		shin_col = s.forearm if look == "hero" else pants.darkened(0.1)
	_limb(knee, ankle, tw * 0.74, 10.0 * bulk, shin_col)
	if look in ["hero", "ninja", "kunoichi", "stone_monk"]:
		# Vendas en la espinilla
		for i in 3:
			var p = knee.lerp(ankle, 0.3 + i * 0.22)
			_line([p + Vector2(-6 * bulk, -2), p + Vector2(6 * bulk, 2)], OUT, 1.5)
	if look == "samurai":
		# Espinillera (suneate)
		_shape([knee + Vector2(-2, 6), knee + Vector2(10, 8), ankle + Vector2(8, -2), ankle + Vector2(-4, -2)], base_color.darkened(0.15 if not back else 0.4))
	var shoe: Color = s.shoe if not back else s.shoe.darkened(0.2)
	var fw = bulk
	_shape([foot + Vector2(-8 * fw, -11), foot + Vector2(5 * fw, -11), foot + Vector2(17 * fw, -3),
		foot + Vector2(17 * fw, 0), foot + Vector2(-9 * fw, 0)], shoe)


func _draw_arm(sh: Vector2, el: Vector2, hand: Vector2, s: Dictionary, back: bool) -> void:
	var bulk = _bulk()
	var sleeve: Color = s.sleeve
	var fore: Color = s.forearm
	var hand_col: Color = s.hand
	if back:
		sleeve = sleeve.darkened(0.25)
		fore = fore.darkened(0.25)
		hand_col = hand_col.darkened(0.2)
	_limb(sh, el, 14.0 * bulk, 11.5 * bulk, sleeve)
	_limb(el, hand, 11.0 * bulk, 9.0 * bulk, fore)
	match look:
		"hero":
			# Protector de antebrazo
			_limb(el.lerp(hand, 0.35), el.lerp(hand, 0.8), 12.5, 11.0, Color("3a4566").darkened(0.25 if back else 0.0), false)
		"oni":
			_limb(el.lerp(hand, 0.55), el.lerp(hand, 0.85), 17.0, 16.0, s.accent.darkened(0.3 if back else 0.0), false)
		"stone_monk":
			# Brazales de piedra
			_limb(el.lerp(hand, 0.3), el.lerp(hand, 0.85), 17.0, 16.0, s.accent.darkened(0.3 if back else 0.0), false)
			_line([el.lerp(hand, 0.45) + Vector2(-6, -2), el.lerp(hand, 0.6) + Vector2(5, 3)], OUT, 1.4)
		"kunoichi":
			_limb(el.lerp(hand, 0.4), el.lerp(hand, 0.8), 11.5, 10.5, s.accent.darkened(0.45 if back else 0.25), false)
		"samurai":
			_limb(sh + Vector2(0, -2), sh.lerp(el, 0.55), 22.0, 20.0, base_color.darkened(0.3 if back else 0.05), false)
			for i in 3:
				var p = sh.lerp(el, 0.12 + i * 0.16)
				_line([p + Vector2(-10, 0), p + Vector2(10, 0)], s.accent.darkened(0.3), 1.5)
	_ball(hand, 5.5 * bulk, hand_col)


func _torso(chest: Vector2, hip: Vector2, sw: float, ww: float, col: Color) -> Vector2:
	var u = (chest - hip).normalized()
	var p = Vector2(-u.y, u.x)
	var m = hip.lerp(chest, 0.45)
	var mw = ww * 0.92
	_shape([chest + p * sw, m + p * mw, hip + p * ww, hip - p * ww, m - p * mw, chest - p * sw], col)
	_fill([chest, chest - p * sw, m - p * mw, hip - p * ww, hip], col.darkened(0.22))
	return p


func _draw_body(r: Dictionary, s: Dictionary) -> void:
	var bulk = _bulk()
	var chest: Vector2 = r.chest
	var hip: Vector2 = r.hip
	var top = chest + Vector2(0, -2)
	var cloth: Color = s.cloth
	match look:
		"hero":
			var p = _torso(top, hip + Vector2(0, 6), 17, 15, cloth)
			# Camiseta interior y solapas con ribete rojo
			_fill([top + p * 2, top + p * 10, chest.lerp(hip, 0.55) + p * 4], Color("161a28"))
			_line([top + p * 10, chest.lerp(hip, 0.55) + p * 4, hip + p * 8], s.accent, 3.0)
			_line([top + p * 2, chest.lerp(hip, 0.55) + p * 4], s.accent, 2.0)
			# Faldón de la chaqueta
			_shape([hip + Vector2(-15, 2), hip + Vector2(15, 2), hip + Vector2(19, 22), hip + Vector2(4, 18), hip + Vector2(-18, 22)], cloth.darkened(0.12))
			_belt(hip, 16, s.accent)
			# Bufanda enrollada al cuello (de aquí salen las colas)
			_shape([top + Vector2(-15, -5), top + Vector2(13, -7), top + Vector2(16, 3), top + Vector2(2, 7), top + Vector2(-15, 5)], s.accent)
			_line([top + Vector2(-12, 0), top + Vector2(12, -2)], s.accent.darkened(0.3), 1.6)
			# Portakunais en el muslo
			_shape([r.hip_f + Vector2(2, 8), r.hip_f + Vector2(12, 8), r.hip_f + Vector2(12, 20), r.hip_f + Vector2(2, 20)], Color("3a2c26"))
		"kunoichi":
			var p = _torso(top, hip + Vector2(0, 4), 14, 12, cloth)
			# Cruce del kimono corto y faja ancha
			_fill([top + p * 10, top - p * 3, chest.lerp(hip, 0.55) + p * 4], Color("1d1a26"))
			_line([top + p * 10, chest.lerp(hip, 0.55) + p * 4], s.accent.darkened(0.2), 2.0)
			_shape([hip + Vector2(-14, 2), hip + Vector2(14, 2), hip + Vector2(18, 18), hip + Vector2(2, 14), hip + Vector2(-16, 18)], cloth.darkened(0.15))
			_belt(hip, 14, s.accent.darkened(0.25))
			# Bolsa de agujas en la cadera
			_shape([r.hip_b + Vector2(-12, 2), r.hip_b + Vector2(-3, 2), r.hip_b + Vector2(-3, 14), r.hip_b + Vector2(-12, 14)], Color("3a2c26"))
			for i in 3:
				_line([r.hip_b + Vector2(-11 + i * 3, 2), r.hip_b + Vector2(-11 + i * 3, -6)], s.metal, 1.2)
		"stone_monk":
			# Torso desnudo con chaleco corto, pantalón ancho y cuerda
			var p = _torso(top, hip + Vector2(0, 4), 19, 16, s.skin)
			_line([top + Vector2(-12, 10), top + Vector2(0, 16), top + Vector2(14, 8)], s.skin.darkened(0.3), 2.0)
			_line([top + Vector2(1, 18), hip + Vector2(2, -6)], s.skin.darkened(0.28), 1.6)
			_shape([top + Vector2(-19, -2), top + Vector2(-6, -2), hip + Vector2(-8, -2), hip + Vector2(-19, -2)], cloth)
			_shape([top + Vector2(10, -2), top + Vector2(19, -2), hip + Vector2(18, -2), hip + Vector2(12, -2)], cloth.darkened(0.1))
			_shape([hip + Vector2(-19, 0), hip + Vector2(19, 0), hip + Vector2(23, 22), hip + Vector2(-21, 22)], s.pants)
			_belt(hip + Vector2(0, -1), 20, Color("c9b38a"))
			# Collar de cuentas grandes de piedra
			for i in 9:
				var a = PI * 0.12 + PI * 0.76 * i / 8.0
				_ball(top + Vector2(cos(a) * 14.0 + 3.0, sin(a) * 12.0 + 2.0), 3.2, s.accent)
		"ninja":
			var p = _torso(top, hip + Vector2(0, 4), 16, 14, cloth)
			# Correas cruzadas
			_line([top + p * 14 + Vector2(0, 2), hip - p * 10], Color("2a2733"), 4.0)
			_line([top - p * 12 + Vector2(0, 2), hip + p * 10], Color("2a2733"), 3.0)
			_belt(hip, 15, s.accent.darkened(0.3))
		"ronin":
			var p = _torso(top, hip + Vector2(0, 6), 17, 16, cloth)
			# Cruce del kimono
			_fill([top + p * 12, top - p * 4, chest.lerp(hip, 0.6) + p * 6], Color("d9cbb0"))
			_line([top + p * 12, chest.lerp(hip, 0.6) + p * 6], OUT, 1.8)
			# Faldón tipo hakama
			_shape([hip + Vector2(-17, 2), hip + Vector2(17, 2), hip + Vector2(24, 30), hip + Vector2(-22, 30)], s.pants)
			_line([hip + Vector2(2, 6), hip + Vector2(4, 30)], OUT, 1.5)
			# Cuerda
			_belt(hip, 17, Color("b8a07a"))
		"monk":
			var hem_y = -6.0
			var front = r.foot_f.x + 6.0
			_shape([top + Vector2(-17, 0), top + Vector2(17, 0), hip + Vector2(20, 6), Vector2(front + 4, hem_y),
				Vector2(r.foot_b.x - 10, hem_y), hip + Vector2(-20, 6)], cloth)
			_fill([top + Vector2(-17, 0), top + Vector2(-2, 0), Vector2(r.foot_b.x * 0.3, hem_y), Vector2(r.foot_b.x - 10, hem_y), hip + Vector2(-20, 6)], cloth.darkened(0.2))
			# Pliegues
			for i in 3:
				var x = -8.0 + i * 10.0
				_line([hip + Vector2(x, 10), Vector2(x * 1.4 + 2, hem_y - 4)], cloth.darkened(0.35), 1.6)
			# Kesa (banda en diagonal)
			_shape([top + Vector2(-14, -1), top + Vector2(-4, -1), hip + Vector2(18, 8), hip + Vector2(6, 12)], s.accent.darkened(0.15))
			_belt(hip + Vector2(0, -2), 18, Color("5a2a24"))
			# Collar de cuentas
			for i in 9:
				var a = PI * 0.12 + PI * 0.76 * i / 8.0
				_ball(top + Vector2(cos(a) * 12.0 + 3.0, sin(a) * 10.0 + 2.0), 2.4, Color("6b3e1f"))
		"samurai":
			var p = _torso(top, hip, 18 * bulk * 0.9, 16, s.pants)
			# Coraza (do) con láminas
			_shape([top + Vector2(-17, 4), top + Vector2(19, 4), hip + Vector2(19, -2), hip + Vector2(-17, -2)], cloth)
			_fill([top + Vector2(-17, 4), top + Vector2(0, 4), hip + Vector2(0, -2), hip + Vector2(-17, -2)], cloth.darkened(0.2))
			for i in 4:
				var y = lerpf(top.y + 14.0, hip.y - 4.0, i / 3.0)
				_line([Vector2(top.x - 16, y), Vector2(top.x + 18, y)], OUT, 1.6)
				_line([Vector2(top.x - 14, y + 2), Vector2(top.x + 16, y + 2)], s.accent.darkened(0.25), 1.2)
			# Faldar (kusazuri)
			for i in 3:
				var x0 = -19.0 + i * 13.0
				_shape([hip + Vector2(x0, 0), hip + Vector2(x0 + 13, 0), hip + Vector2(x0 + 15, 26), hip + Vector2(x0 - 1, 26)], cloth.darkened(0.08 + i * 0.05))
				_line([hip + Vector2(x0 + 1, 9), hip + Vector2(x0 + 13, 9)], s.accent.darkened(0.2), 1.2)
				_line([hip + Vector2(x0 + 1, 17), hip + Vector2(x0 + 14, 17)], s.accent.darkened(0.2), 1.2)
			_belt(hip + Vector2(0, -2), 19, Color("7a2230"))
			# Hombrera trasera
			_shape([r.sh_b + Vector2(-12, -4), r.sh_b + Vector2(8, -6), r.sh_b + Vector2(6, 20), r.sh_b + Vector2(-14, 22)], cloth.darkened(0.35))
		"tengu":
			var p = _torso(top, hip + Vector2(0, 4), 16, 14, cloth)
			# Pompones del yuigesa (estola de los ascetas de montaña)
			for i in 3:
				_ball(top.lerp(hip, 0.15 + i * 0.25) + p * 4.0, 4.5, Color("f2eee6"))
			_belt(hip, 15, s.accent.darkened(0.2))
			# Plumas al cuello
			for i in 4:
				_fill([top + Vector2(-14 + i * 8, -2), top + Vector2(-10 + i * 8, 10), top + Vector2(-6 + i * 8, -2)], Color("1d1a26"))
		"priestess":
			# Kosode blanco y hakama rojo hasta los pies
			_torso(top, hip + Vector2(0, 4), 16, 15, cloth)
			_fill([top + Vector2(-4, 0), top + Vector2(10, 0), chest.lerp(hip, 0.6) + Vector2(4, 0)], s.accent.lightened(0.1))
			var hem_y = -6.0
			var front = r.foot_f.x + 8.0
			_shape([hip + Vector2(-18, -2), hip + Vector2(18, -2), Vector2(front + 4, hem_y), Vector2(r.foot_b.x - 12, hem_y)], s.pants)
			_fill([hip + Vector2(-18, -2), hip + Vector2(0, -2), Vector2(r.foot_b.x * 0.3, hem_y), Vector2(r.foot_b.x - 12, hem_y)], s.pants.darkened(0.2))
			for i in 3:
				var x = -8.0 + i * 10.0
				_line([hip + Vector2(x, 6), Vector2(x * 1.5 + 2, hem_y - 4)], s.pants.darkened(0.35), 1.6)
			_belt(hip + Vector2(0, -2), 18, s.pants.darkened(0.1))
		"oni":
			var p = _torso(top + Vector2(0, -4), hip, 27, 21, s.skin)
			# Pectorales y abdominales
			_line([top + Vector2(-14, 10), top + Vector2(0, 18), top + Vector2(18, 8)], s.skin.darkened(0.35), 2.2)
			_line([top + Vector2(2, 20), hip + Vector2(3, -6)], s.skin.darkened(0.3), 1.8)
			for i in 2:
				var y = lerpf(top.y + 28.0, hip.y - 8.0, i / 1.5)
				_line([Vector2(top.x - 8, y), Vector2(top.x + 12, y + 1)], s.skin.darkened(0.3), 1.6)
			# Cicatriz
			_line([top + Vector2(10, 6), top + Vector2(-4, 30)], s.skin.darkened(0.45), 2.0)
			# Taparrabos de piel de tigre
			_shape([hip + Vector2(-24, -6), hip + Vector2(24, -6), hip + Vector2(20, 26), hip + Vector2(8, 20),
				hip + Vector2(-4, 28), hip + Vector2(-22, 20)], Color("e39b2d"))
			for i in 4:
				var x = -16.0 + i * 11.0
				_fill([hip + Vector2(x, -4), hip + Vector2(x + 4, -4), hip + Vector2(x + 1, 14)], Color("1f1712"))
			_belt(hip + Vector2(0, -6), 25, Color("4a3a2a"))
			# Cuerda sagrada (shimenawa) al cuello
			_line([top + Vector2(-20, 4), top + Vector2(0, 12), top + Vector2(22, 2)], Color("e8dcc0"), 5.0)
			_line([top + Vector2(-20, 4), top + Vector2(0, 12), top + Vector2(22, 2)], OUT, 1.0)


## Alas de cuervo plegadas a la espalda (Cuervo tengu): se abren un poco al atacar.
func _draw_wings(r: Dictionary, s: Dictionary) -> void:
	var c: Vector2 = r.chest + Vector2(-6, 0)
	var open = 0.35 * pose_w if pose == "attack" else 0.06 * sin(t * 2.4)
	var col = Color("1d1a26")
	for k in [0, 1]:
		var rot = -0.25 - open - k * 0.35
		var pts: Array = [c]
		for i in 6:
			var a = rot - PI * 0.5 - i * 0.22
			pts.append(c + Vector2.from_angle(a) * Vector2(1.0, 1.0) * (70.0 - i * 6.0) + Vector2(-20 - i * 4, 40 - i * 2))
		pts.append(c + Vector2(-8, 20))
		_shape(pts, col.lightened(0.06 * k))
		for i in 4:
			_line([c + Vector2(-4, 8), pts[i + 1]], Color("3a3550"), 1.2)


func _belt(hip: Vector2, half: float, col: Color) -> void:
	_shape([hip + Vector2(-half, -5), hip + Vector2(half, -5), hip + Vector2(half, 3), hip + Vector2(-half, 3)], col)
	# Nudo con cintas
	var k = hip + Vector2(-half + 4, -1)
	var sway = sin(t * 4.0) * 2.0
	_shape([k, k + Vector2(-10, 12 + sway), k + Vector2(-5, 13 + sway)], col.darkened(0.15))
	_shape([k, k + Vector2(-3, 15 - sway), k + Vector2(2, 14 - sway)], col.darkened(0.25))
	_ball(k, 3.0, col.lightened(0.1))


## Cola de tela que ondea: varias puntas que se estrechan desde la raíz.
## tails: lista de [largo_en_segmentos, caída, desfase] para cada punta.
func _draw_scarf(root: Vector2, col: Color, width: float, tails: Array) -> void:
	var flow = 1.0 + pose_w * (1.6 if pose == "attack" else 0.6)
	var idx := 0
	for tl in tails:
		var segs: int = tl[0]
		var drop: float = tl[1]
		var phase: float = tl[2]
		var pts: Array = [root]
		for i in range(1, segs + 1):
			var k = float(i)
			var wave = sin(t * 6.0 - k * 0.7 + phase) * k * 0.8 * flow
			pts.append(root + Vector2(-k * 6.0 * flow, k * drop + wave))
		var shade = col if idx == 0 else col.darkened(0.22)
		_ribbon(pts, width * (1.0 if idx == 0 else 0.85), width * 0.35, shade)
		idx += 1


## Tira de tela con contorno que se estrecha de w0 a w1.
func _ribbon(pts: Array, w0: float, w1: float, col: Color) -> void:
	var n = pts.size()
	if n < 2:
		return
	for layer in 2:
		for i in n - 1:
			var wa = lerpf(w0, w1, float(i) / (n - 1))
			var wb = lerpf(w0, w1, float(i + 1) / (n - 1))
			if layer == 0:
				_cap(pts[i], pts[i + 1], wa + OW * 2.0, wb + OW * 2.0, _c(OUT))
			else:
				_cap(pts[i], pts[i + 1], wa, wb, _c(col))
	# Brillo del pliegue
	_line(pts.slice(0, maxi(2, int(n * 0.6))), col.lightened(0.2), w0 * 0.25)

func _draw_cape(r: Dictionary, s: Dictionary) -> void:
	var c: Vector2 = r.chest
	var h: Vector2 = r.hip
	var wv = sin(t * 3.0) * 4.0
	var col: Color = s.cloth.darkened(0.35)
	_shape([c + Vector2(6, -6), c + Vector2(-16, -2), h + Vector2(-30 + wv, 30), h + Vector2(-22 + wv, 36),
		h + Vector2(-16 + wv * 0.6, 30), h + Vector2(-8 + wv * 0.5, 38), h + Vector2(-2, 30), h + Vector2(4, 10)], col)


func _draw_mane(h: Vector2, col: Color, back: bool) -> void:
	var spikes: Array = [[-2.9, 30.0], [-2.5, 36.0], [-2.1, 38.0], [-1.75, 34.0], [-3.3, 26.0], [2.8, 22.0]]
	var outs: Array = []
	for sp in spikes:
		var a: float = sp[0]
		var l: float = sp[1]
		var sway = Vector2(sin(t * 3.0 + a) * 3.0, cos(t * 2.5 + a) * 2.0)
		var d = Vector2.from_angle(a)
		outs.append([h + Vector2.from_angle(a - 0.4) * 16.0, h + d * (22.0 + l) + sway, h + Vector2.from_angle(a + 0.4) * 16.0])
	for tri in outs:
		var loop = PackedVector2Array(tri)
		loop.append(tri[0])
		draw_polyline(loop, _c(OUT), OW * 2.0, true)
	for tri in outs:
		_fill(tri, col.darkened(0.12) if back else col)


func _hair_spikes(h: Vector2, col: Color, spikes: Array, base_r: float) -> void:
	var tris: Array = []
	for sp in spikes:
		var a: float = sp[0]
		var l: float = sp[1]
		var sway = Vector2(sin(t * 4.0 + a * 2.0) * 1.6, cos(t * 3.0 + a) * 1.0)
		tris.append([h + Vector2.from_angle(a - 0.38) * base_r, h + Vector2.from_angle(a) * (base_r + l) + sway,
			h + Vector2.from_angle(a + 0.38) * base_r])
	for tri in tris:
		var loop = PackedVector2Array(tri)
		loop.append(tri[0])
		draw_polyline(loop, _c(OUT), OW * 2.0, true)
	for tri in tris:
		_fill(tri, col)


## Ojo estilo anime con parpadeo. size escala el ojo (el lejano es más pequeño).
func _eye(p: Vector2, iris: Color, size_k := 1.0, angry := true) -> void:
	var blink = fmod(t + _blink_off, 3.7) < 0.13
	if blink:
		_line([p + Vector2(-4.5, 0) * size_k, p + Vector2(4.5, 0.5) * size_k], OUT, 2.0)
		return
	draw_colored_polygon(_ellipse(p, 4.8 * size_k, 3.6 * size_k, 14), _c(Color("f7f3ea")))
	draw_circle(p + Vector2(1.2, 0.2) * size_k, 2.7 * size_k, _c(iris))
	draw_circle(p + Vector2(1.4, 0.3) * size_k, 1.3 * size_k, _c(Color("0e0b12")))
	draw_circle(p + Vector2(0.4, -1.0) * size_k, 0.9 * size_k, Color(1, 1, 1, 0.95))
	# Párpado superior
	_line([p + Vector2(-5.2, -1.5) * size_k, p + Vector2(0, -3.9) * size_k, p + Vector2(5.2, -2.6) * size_k], OUT, 1.8)
	if angry:
		_line([p + Vector2(-4, -7.8) * size_k, p + Vector2(5.5, -5.6) * size_k], OUT, 2.4)


## Nariz de perfil: pequeño saliente en el borde delantero de la cara.
func _nose(h: Vector2, skin: Color) -> void:
	_fill([h + Vector2(16, 1), h + Vector2(20.5, 6), h + Vector2(16, 7.5)], skin)
	_line([h + Vector2(17, 1.5), h + Vector2(20.5, 6), h + Vector2(16.5, 7.5)], OUT, 1.6)


func _glow_eye(p: Vector2, col: Color, size_k := 1.0) -> void:
	draw_circle(p, 7.0 * size_k, Color(col.r, col.g, col.b, 0.22 + 0.1 * sin(t * 5.0)))
	draw_colored_polygon(_ellipse(p, 4.2 * size_k, 2.2 * size_k, 12), _c(col))
	draw_circle(p, 1.2 * size_k, Color(1, 1, 1, 0.9))


func _draw_head(r: Dictionary, s: Dictionary) -> void:
	var h: Vector2 = r.head
	var skin: Color = s.skin
	match look:
		"hero":
			# Cintas de la bandana (detrás de la cabeza)
			_draw_scarf(h + Vector2(-16, -6), s.accent, 4.5, [[6, 1.2, 0.5], [5, 2.4, 1.6]])
			# Pelo de atrás
			_hair_spikes(h, s.hair, [[-2.7, 14.0], [-2.25, 17.0], [-1.85, 14.0], [-3.1, 11.0]], 16.0)
			_ball(h, 18.0, skin)
			_fill(_arc_pts(h, 18.0, PI * 0.5, PI * 1.05), skin.darkened(0.15))
			# Flequillo
			_hair_spikes(h, s.hair, [[-1.45, 12.0], [-1.0, 13.0], [-0.55, 10.0]], 15.0)
			_fill(_arc_pts(h, 18.5, PI * 1.05, PI * 1.98), s.hair)
			# Bandana con placa
			_shape([h + Vector2(-19, -9), h + Vector2(19, -12), h + Vector2(19, -4), h + Vector2(-19, -1)], s.accent)
			_shape([h + Vector2(3, -12), h + Vector2(16, -13), h + Vector2(16, -4), h + Vector2(3, -3)], s.metal)
			draw_circle(h + Vector2(9.5, -8), 2.0, _c(Color("8e98aa")))
			# Cara de perfil: un ojo, nariz y boca
			_eye(h + Vector2(8, 2), s.iris)
			_nose(h, skin)
			_line([h + Vector2(9, 12), h + Vector2(14, 11.5)], OUT, 1.6)
		"kunoichi":
			_ball(h, 17.0, s.skin)
			_fill(_arc_pts(h, 17.0, PI * 0.5, PI * 1.1), s.skin.darkened(0.15))
			# Pelo recogido y flequillo de lado
			_fill(_arc_pts(h, 18.0, PI * 0.95, PI * 2.0), s.hair)
			_shape([h + Vector2(-4, -18), h + Vector2(18, -8), h + Vector2(14, -2), h + Vector2(0, -8)], s.hair)
			_ball(h + Vector2(-15, -10), 6.0, s.hair)
			# Media máscara y ojo verde
			_shape([h + Vector2(-4, 4), h + Vector2(19, 3), h + Vector2(15, 14), h + Vector2(-2, 15)], base_color.darkened(0.2))
			_eye(h + Vector2(8, -2), s.iris, 0.95)
			# Horquilla con borla verde
			_line([h + Vector2(-20, -16), h + Vector2(-8, -6)], s.metal, 2.0)
			_ball(h + Vector2(-21, -17), 2.6, s.accent)
		"stone_monk":
			_ball(h, 18.0, s.skin)
			_fill(_arc_pts(h, 18.0, PI * 0.5, PI * 1.1), s.skin.darkened(0.15))
			draw_circle(h + Vector2(-5, -10), 3.5, Color(1, 1, 1, 0.22))
			# Cinta de cuerda en la frente, cejas gruesas y barba corta
			_shape([h + Vector2(-19, -8), h + Vector2(19, -10), h + Vector2(19, -5), h + Vector2(-19, -3)], Color("c9b38a"))
			_line([h + Vector2(4, -2), h + Vector2(14, -1)], OUT, 2.6)
			_eye(h + Vector2(9, 3), s.iris, 0.9)
			_nose(h, s.skin)
			_shape([h + Vector2(-4, 9), h + Vector2(17, 8), h + Vector2(12, 19), h + Vector2(-2, 17)], Color("3a2c22"))
			draw_arc(h + Vector2(-10, 3), 3.5, PI * 0.5, PI * 1.6, 8, _c(s.skin.darkened(0.35)), 1.5)
		"ninja":
			_ball(h, 18.0, base_color.darkened(0.25))
			_fill(_arc_pts(h, 18.0, PI * 0.5, PI * 1.1), base_color.darkened(0.45))
			# Franja visible de los ojos
			_shape([h + Vector2(-4, -6), h + Vector2(18, -6), h + Vector2(17, 5), h + Vector2(-4, 5)], skin, false)
			_eye(h + Vector2(9, 0), s.iris, 0.95)
			# Bandana rayada (renegado)
			_shape([h + Vector2(-19, -10), h + Vector2(19, -13), h + Vector2(19, -6), h + Vector2(-19, -3)], s.accent.darkened(0.35))
			_shape([h + Vector2(4, -13), h + Vector2(16, -14), h + Vector2(16, -6), h + Vector2(4, -5)], Color("9aa3b3"))
			_line([h + Vector2(5, -6), h + Vector2(15, -13)], Color("7a2230"), 2.0)
		"ronin":
			_ball(h, 17.0, skin)
			_fill(_arc_pts(h, 17.0, PI * 0.5, PI * 1.1), skin.darkened(0.15))
			_hair_spikes(h, s.hair, [[-2.8, 8.0], [-2.4, 9.0]], 15.0)
			# Barba de varios días y pañuelo
			_shape([h + Vector2(-8, 6), h + Vector2(17, 5), h + Vector2(13, 17), h + Vector2(-6, 16)], Color("5a3e2c"))
			_eye(h + Vector2(8, 0), s.iris)
			_nose(h, skin)
			# Sombrero de paja (kasa)
			var tilt = sin(t * 1.5) * 1.0
			var hat = [h + Vector2(-38, -5 + tilt), h + Vector2(2, -30), h + Vector2(40, -7 - tilt), h + Vector2(34, -2 - tilt), h + Vector2(-32, 0 + tilt)]
			_shape(hat, s.accent)
			_fill([h + Vector2(-38, -5 + tilt), h + Vector2(2, -30), h + Vector2(-32, 0 + tilt)], s.accent.darkened(0.2))
			for i in 4:
				var a = h + Vector2(2, -30)
				_line([a, h + Vector2(-26 + i * 18, -3)], s.accent.darkened(0.35), 1.2)
		"monk":
			_ball(h, 17.0, skin)
			_fill(_arc_pts(h, 17.0, PI * 0.5, PI * 1.1), skin.darkened(0.15))
			draw_circle(h + Vector2(-5, -9), 3.5, Color(1, 1, 1, 0.25))
			# Marca en la frente y ojos cerrados serenos
			draw_circle(h + Vector2(7, -11), 1.6, _c(Color("c0392b")))
			_line([h + Vector2(4, 1), h + Vector2(8, 3), h + Vector2(13, 1)], OUT, 1.8)
			_line([h + Vector2(-5, 1), h + Vector2(-2, 2.5), h + Vector2(1, 1)], OUT, 1.5)
			_line([h + Vector2(6, 11), h + Vector2(12, 11)], OUT, 1.4)
			# Oreja
			draw_arc(h + Vector2(-10, 3), 3.5, PI * 0.5, PI * 1.6, 8, _c(skin.darkened(0.35)), 1.5)
			# Cejas pobladas
			_line([h + Vector2(4, -4), h + Vector2(13, -4)], Color("e8e2d6"), 2.2)
		"samurai":
			_ball(h, 17.0, skin)
			# Máscara (mempo) roja
			_shape([h + Vector2(-8, 1), h + Vector2(18, 1), h + Vector2(14, 16), h + Vector2(-6, 15)], Color("8a2432"))
			_line([h + Vector2(4, 8), h + Vector2(14, 8)], Color("e6d6b0"), 1.5)
			_glow_eye(h + Vector2(8, -4), s.iris)
			# Casco (kabuto): cubrenuca + cúpula + cuernos dorados
			_shape([h + Vector2(-24, -6), h + Vector2(-20, -14), h + Vector2(18, -14), h + Vector2(14, -6), h + Vector2(-6, -2), h + Vector2(-26, 8)], base_color.darkened(0.3))
			_shape(Array(_arc_pts(h + Vector2(0, -6), 19.0, PI, TAU)), base_color.darkened(0.05))
			for i in 4:
				var a = PI + PI * (i + 1) / 5.0
				_line([h + Vector2(0, -6), h + Vector2(0, -6) + Vector2.from_angle(a) * 19.0], OUT, 1.2)
			_shape([h + Vector2(-2, -22), h + Vector2(-16, -46), h + Vector2(-8, -48), h + Vector2(4, -24)], s.accent)
			_shape([h + Vector2(4, -24), h + Vector2(18, -48), h + Vector2(24, -44), h + Vector2(10, -22)], s.accent)
			_ball(h + Vector2(4, -22), 4.0, s.accent.lightened(0.2))
		"oni":
			_ball(h, 20.0, skin)
			_fill(_arc_pts(h, 20.0, PI * 0.5, PI * 1.1), skin.darkened(0.2))
			_draw_mane(h, s.hair, false)
			# Cuernos (por delante de la melena)
			_shape([h + Vector2(-12, -12), h + Vector2(-4, -17), h + Vector2(-18, -46)], Color("efe3c6"))
			_shape([h + Vector2(5, -17), h + Vector2(13, -12), h + Vector2(20, -48)], Color("efe3c6"))
			_fill([h + Vector2(-8, -15), h + Vector2(-4, -17), h + Vector2(-18, -46)], Color("c9b994"))
			_fill([h + Vector2(9, -14), h + Vector2(13, -12), h + Vector2(20, -48)], Color("c9b994"))
			_line([h + Vector2(-12, -24), h + Vector2(-6, -25)], Color("9c8c6a"), 1.5)
			_line([h + Vector2(11, -26), h + Vector2(16, -25)], Color("9c8c6a"), 1.5)
			# Boca con colmillos
			_shape([h + Vector2(2, 8), h + Vector2(19, 6), h + Vector2(17, 14), h + Vector2(4, 15)], Color("2a0f12"))
			_fill([h + Vector2(4, 8), h + Vector2(8, 8), h + Vector2(6, 15)], Color.WHITE)
			_fill([h + Vector2(13, 7), h + Vector2(17, 7), h + Vector2(15, 14)], Color.WHITE)
			_glow_eye(h + Vector2(9, -4), s.iris, 1.2)
			_line([h + Vector2(2, -12), h + Vector2(16, -8)], OUT, 3.0)
		"tengu":
			# Cabeza de cuervo: pico amarillo, ojo brillante y tokin (gorrito de asceta)
			_ball(h, 17.0, Color("1d1a26"))
			_fill(_arc_pts(h, 17.0, PI * 0.5, PI * 1.1), Color("2e2a3a"))
			var gape = 0.25 * pose_w if pose == "attack" else 0.0
			_shape([h + Vector2(10, -6), h + Vector2(40, 2), h + Vector2(12, 4)], Color("e0b341"))
			_shape([h + Vector2(12, 4), h + Vector2(36, 6).rotated(gape), h + Vector2(10, 10)], Color("c9962e"))
			_glow_eye(h + Vector2(6, -6), s.iris, 0.9)
			_line([h + Vector2(0, -12), h + Vector2(12, -9)], OUT, 2.6)
			_shape([h + Vector2(-6, -16), h + Vector2(6, -18), h + Vector2(4, -26), h + Vector2(-4, -26)], OUT)
			for i in 3:
				_fill([h + Vector2(-16, -4 + i * 6), h + Vector2(-28, -8 + i * 8), h + Vector2(-16, 2 + i * 6)], Color("1d1a26"))
		"priestess":
			_ball(h, 17.0, skin)
			_fill(_arc_pts(h, 17.0, PI * 0.5, PI * 1.1), skin.darkened(0.1))
			# Flequillo recto (hime) y mechones a los lados
			_fill(_arc_pts(h, 18.0, PI * 1.0, PI * 2.0), s.hair)
			_shape([h + Vector2(-2, -18), h + Vector2(18, -10), h + Vector2(17, -4), h + Vector2(-2, -6)], s.hair)
			_shape([h + Vector2(10, -6), h + Vector2(16, -4), h + Vector2(14, 22), h + Vector2(9, 18)], s.hair)
			# Ojos de espíritu y labios rojos
			_glow_eye(h + Vector2(6, 1), s.iris, 0.85)
			_line([h + Vector2(8, 11), h + Vector2(12, 11)], s.accent, 2.0)
			# Máscara de zorro a un lado de la cabeza
			var mk = h + Vector2(-10, -12)
			_shape([mk + Vector2(-9, 2), mk + Vector2(-8, -12), mk + Vector2(-2, -5), mk + Vector2(4, -12), mk + Vector2(6, 2), mk + Vector2(-1, 10)], Color("f7f3ea"))
			_line([mk + Vector2(-6, -2), mk + Vector2(-2, -1)], s.accent, 1.6)
			_line([mk + Vector2(1, -1), mk + Vector2(4, -2)], s.accent, 1.6)
			# Adorno: cinta roja
			_shape([h + Vector2(-18, -2), h + Vector2(-12, -6), h + Vector2(-12, 4)], s.accent)
	if detail != "":
		_draw_detail(h, s)


## Adorno de la skin, encima de la cabeza ya dibujada.
func _draw_detail(h: Vector2, s: Dictionary) -> void:
	match detail:
		"flame_band":   # llama naranja en la placa de la bandana
			var f = h + Vector2(9.5, -6)
			var k = sin(t * 9.0) * 1.5
			_shape([f + Vector2(-7, 5), f + Vector2(-6, -5), f + Vector2(-2, -1), f + Vector2(0, -13 - k), f + Vector2(3, -2), f + Vector2(7, -7 + k * 0.5), f + Vector2(7, 5)], Color("ff8a3d"))
			_fill([f + Vector2(-3, 5), f + Vector2(0, -4), f + Vector2(3, 5)], Color("ffd84a"))
		"oni_mask":   # máscara de oni roja a un lado de la cabeza, con cuernos dorados
			var m = h + Vector2(-12, -10)
			_shape([m + Vector2(-2, -9), m + Vector2(-6, -18), m + Vector2(0, -11)], s.accent)
			_shape([m + Vector2(4, -11), m + Vector2(8, -19), m + Vector2(8, -9)], s.accent)
			_shape([m + Vector2(-9, -8), m + Vector2(10, -10), m + Vector2(9, 6), m + Vector2(1, 12), m + Vector2(-7, 6)], Color("c23b3b"))
			_line([m + Vector2(-5, -3), m + Vector2(-1, -1)], OUT, 1.8)
			_line([m + Vector2(3, -2), m + Vector2(7, -4)], OUT, 1.8)
			_fill([m + Vector2(-3, 4), m + Vector2(-1, 8), m + Vector2(1, 4)], Color.WHITE)
			_fill([m + Vector2(3, 4), m + Vector2(5, 8), m + Vector2(6, 3)], Color.WHITE)
		"flower":   # orquídea en el moño
			var c = h + Vector2(-16, -14)
			for i in 5:
				var a = TAU * i / 5.0 + 0.3
				_ball(c + Vector2.from_angle(a) * 5.0, 3.6, s.accent)
			_ball(c, 2.4, Color("ffd84a"))
		"hood":   # capucha que tapa el pelo y deja ver la cara
			var pts: Array = Array(_arc_pts(h, 23.0, PI * 0.55, PI * 1.95, 18))
			pts.append_array([h + Vector2(14, -12), h + Vector2(4, -8), h + Vector2(-6, 2), h + Vector2(-10, 14)])
			_shape(pts, base_color.darkened(0.05))
			_line([h + Vector2(-16, 16), h + Vector2(-20, 2), h + Vector2(-14, -14), h + Vector2(4, -21)], s.accent, 2.0)
		"rosary":   # rosario de cuentas oscuras grandes sobre el pecho
			for i in 9:
				var a = PI * (0.1 + 0.8 * i / 8.0)
				_ball(h + Vector2(2, 20) + Vector2(cos(a) * 16.0, sin(a) * 14.0), 3.4, Color("2e2a3a"))
			_ball(h + Vector2(2, 36), 4.4, Color("6b5a8a"))
		"straw_hat":   # sombrero de paja (kasa) azafrán
			var tilt = sin(t * 1.5) * 1.0
			var straw = Color("e0b35a")
			_shape([h + Vector2(-36, -8 + tilt), h + Vector2(2, -34), h + Vector2(38, -10 - tilt), h + Vector2(32, -5 - tilt), h + Vector2(-30, -3 + tilt)], straw)
			_fill([h + Vector2(-36, -8 + tilt), h + Vector2(2, -34), h + Vector2(-30, -3 + tilt)], straw.darkened(0.2))
			for i in 4:
				_line([h + Vector2(2, -34), h + Vector2(-24 + i * 17, -6)], straw.darkened(0.35), 1.2)
			_line([h + Vector2(-30, -3 + tilt), h + Vector2(32, -5 - tilt)], s.accent, 2.5)
		"scarf":   # bufanda larga que ondea hacia atrás desde el cuello
			var n0 = h + Vector2(-4, 20)
			var pts: Array = []
			var low: Array = []
			for i in 7:
				var k = i / 6.0
				var wave = sin(t * 6.0 - k * 5.0) * (2.0 + 6.0 * k)
				pts.append(n0 + Vector2(-k * 46.0, -2.0 + wave - k * 6.0))
				low.append(n0 + Vector2(-k * 46.0, 6.0 + wave - k * 4.0 - k * 3.0))
			low.reverse()
			_shape([h + Vector2(-10, 16), h + Vector2(10, 16), h + Vector2(10, 24), h + Vector2(-10, 24)], s.accent)
			_shape(pts + low, s.accent)
			_line([n0 + Vector2(-6, 2), n0 + Vector2(-40, 0)], s.accent.darkened(0.25), 1.2)
		"crescent":   # horquilla con una luna creciente en el moño
			var c = h + Vector2(-15, -15)
			var outer: Array = Array(_arc_pts(c, 8.0, PI * 0.35, PI * 1.65, 12))
			var inner: Array = Array(_arc_pts(c + Vector2(3.5, 0), 5.5, PI * 1.6, PI * 0.4, 10))
			_shape(outer + inner, s.accent)
			_line([c + Vector2(6, 6), c + Vector2(16, 14)], Color("d4af37"), 2.0)
			draw_circle(c + Vector2(-2, -1), 10.0, _c(Color(s.accent.r, s.accent.g, s.accent.b, 0.12 + 0.05 * sin(t * 2.0))))
		"halo":   # aro de luz flotando sobre la cabeza
			var c = h + Vector2(0, -27 + sin(t * 2.0) * 1.5)
			var ring = PackedVector2Array()
			for i in 25:
				var a = TAU * i / 24.0
				ring.append(c + Vector2(cos(a) * 15.0, sin(a) * 4.5))
			draw_polyline(ring, _c(Color(s.accent.r, s.accent.g, s.accent.b, 0.35)), 6.0, true)
			draw_polyline(ring, _c(s.accent.lightened(0.3)), 2.0, true)

func _arc_pts(c: Vector2, rad: float, a0: float, a1: float, n := 14) -> PackedVector2Array:
	var pts = PackedVector2Array()
	for i in n + 1:
		pts.append(c + Vector2.from_angle(lerpf(a0, a1, float(i) / n)) * rad)
	return pts


func _weapon_angle(idle: float, attack: float) -> float:
	match pose:
		"attack":
			return lerpf(idle, attack, pose_w)
		"hurt":
			return lerpf(idle, idle - 0.6, pose_w)
		"cast":
			return lerpf(idle, idle - 0.3, pose_w)
	return idle


func _draw_weapon(r: Dictionary, s: Dictionary) -> void:
	var h: Vector2 = r.hand_f
	match look:
		"hero", "ninja", "kunoichi":
			var d = Vector2.from_angle(_weapon_angle(-0.35, 0.05))
			var n = d.orthogonal()
			_limb(h - d * 8.0, h + d * 5.0, 4.5, 4.5, Color("2a2533"), false)
			_shape([h + d * 6.0 + n * 4.0, h + d * 31.0, h + d * 6.0 - n * 4.0], s.metal)
			_line([h + d * 7.0, h + d * 29.0], Color("8e98aa"), 1.2)
			draw_arc(h - d * 11.0, 3.5, 0, TAU, 12, _c(Color("c9a46a")), 1.8)
		"ronin", "samurai":
			var d = Vector2.from_angle(_weapon_angle(-1.05, 0.3))
			var n = d.orthogonal()
			var L = 78.0
			# Empuñadura
			_limb(h - d * 12.0, h + d * 8.0, 5.5, 5.5, Color("2b1d18"), false)
			for i in 4:
				var p = h + d * (-9.0 + i * 5.0)
				_line([p + n * 2.5, p - n * 2.5 + d * 2.0], Color("c9b38a"), 1.2)
			# Hoja curva
			var blade = [h + d * 10.0 + n * 2.2, h + d * (L * 0.55) + n * 3.6, h + d * L + n * 1.5,
				h + d * (L * 0.6) - n * 0.4, h + d * 10.0 - n * 2.0]
			_shape(blade, Color("e8edf5"))
			_line([h + d * 12.0 + n * 1.6, h + d * (L * 0.55) + n * 2.8, h + d * (L - 2.0) + n * 1.4], Color("ffffff"), 1.1)
			# Tsuba
			draw_colored_polygon(_ellipse(h + d * 9.0, 3.0, 7.0, 10), _c(s.accent if look == "samurai" else Color("6b5a3a")))
		"monk":
			var d = Vector2.from_angle(_weapon_angle(-PI * 0.5 + 0.12, 0.2))
			_limb(h - d * 80.0, h + d * 92.0, 6.0, 6.0, Color("7a5634"))
			draw_arc(h + d * 100.0, 8.0, 0, TAU, 18, _c(OUT), 5.0)
			draw_arc(h + d * 100.0, 8.0, 0, TAU, 18, _c(s.accent), 2.5)
			for i in 3:
				var a = TAU * i / 3.0 + t * 1.5
				draw_arc(h + d * 100.0 + Vector2.from_angle(a) * 7.0, 3.0, 0, TAU, 10, _c(s.accent.lightened(0.15)), 1.5)
		"tengu":
			# Abanico de plumas (hauchiwa)
			var d = Vector2.from_angle(_weapon_angle(-1.0, 0.2))
			var n = d.orthogonal()
			_limb(h - d * 6.0, h + d * 14.0, 4.0, 4.0, Color("6b4a2c"), false)
			var b = h + d * 14.0
			var fan: Array = [b]
			for i in 7:
				var a = d.angle() - 0.6 + i * 0.2
				fan.append(b + Vector2.from_angle(a) * 34.0)
			_shape(fan, Color("e8e2d6"))
			for i in 7:
				_line([b, fan[i + 1]], Color("9a948a"), 1.0)
			_ball(b, 3.0, s.accent)
		"priestess":
			# Gohei: vara con tiras de papel en zigzag
			var d = Vector2.from_angle(_weapon_angle(-PI * 0.5 + 0.3, 0.1))
			_limb(h - d * 10.0, h + d * 46.0, 4.0, 4.0, Color("c9a46a"), false)
			var top = h + d * 46.0
			var n = d.orthogonal()
			for k in [-1.0, 1.0]:
				var flap = sin(t * 5.0 + k) * 2.0
				var z = [top, top + n * k * 8.0 - d * 6.0, top + n * k * 3.0 - d * 12.0 + Vector2(flap, 0), top + n * k * 10.0 - d * 18.0,
					top + n * k * 5.0 - d * 24.0 + Vector2(flap, 0), top + n * k * 11.0 - d * 30.0]
				_line(z, OUT, 6.0)
				_line(z, Color("f7f3ea"), 4.0)
		"oni":
			var d = Vector2.from_angle(_weapon_angle(-1.25, 0.4))
			var n = d.orthogonal()
			_limb(h - d * 12.0, h + d * 18.0, 9.0, 11.0, Color("3a2a22"), false)
			var a = h + d * 18.0
			var b = h + d * 88.0
			_shape([a + n * 6.0, b + n * 12.0, b + d * 5.0, b - n * 12.0, a - n * 6.0], Color("3d3436"))
			_fill([a, b + d * 5.0, b - n * 12.0, a - n * 6.0], Color("2b2426"))
			for i in 5:
				var p = a.lerp(b, 0.2 + i * 0.17)
				var wdt = lerpf(6.0, 12.0, 0.2 + i * 0.17)
				_ball(p + n * wdt * 0.55, 2.2, Color("b9b0a0"))
				_ball(p - n * wdt * 0.2, 2.2, Color("a39a8a"))
			_limb(a.lerp(b, 0.04), a.lerp(b, 0.1), 15.0, 15.0, Color("5a5052"), false)
			_shape([b + n * 12.0, b + d * 5.0, b - n * 12.0, b - n * 9.0 - d * 4.0, b + n * 9.0 - d * 4.0], Color("5a5052"))


# --- Lobo --------------------------------------------------------------------------

func _draw_wolf() -> void:
	var br = sin(t * 3.0) * 1.5
	var w = pose_w
	var lunge = 0.0
	match pose:
		"attack":
			lunge = 16.0 * w
		"hurt":
			lunge = -10.0 * w
	var main = base_color
	var dark = main.darkened(0.35)
	var light = main.lightened(0.25)
	var tail = sin(t * 4.0) * 6.0
	# Cola
	var tp = [Vector2(-34, -52 + br), Vector2(-50, -62 + tail * 0.5), Vector2(-64, -60 + tail), Vector2(-74, -52 + tail * 1.3)]
	_line(tp, OUT, 15.0 + OW * 2.0)
	_line(tp, dark, 15.0)
	_line(tp.slice(2, 4), light, 8.0)
	# Patas lejanas
	_wolf_leg(Vector2(-24, -44 + br), Vector2(-32, -22), Vector2(-28, 0), dark.darkened(0.2))
	_wolf_leg(Vector2(16 + lunge * 0.5, -44 + br), Vector2(20 + lunge * 0.7, -22), Vector2(14 + lunge, 0), dark.darkened(0.2))
	# Cuerpo con pelaje
	var c = Vector2(lunge * 0.5, br)
	var body = [c + Vector2(34, -66), c + Vector2(10, -70), c + Vector2(-14, -68), c + Vector2(-36, -62), c + Vector2(-42, -48),
		c + Vector2(-34, -34), c + Vector2(-24, -30), c + Vector2(-18, -36), c + Vector2(-10, -28), c + Vector2(0, -34),
		c + Vector2(10, -28), c + Vector2(20, -34), c + Vector2(30, -32)]
	_shape(body, main)
	_fill([c + Vector2(-34, -34), c + Vector2(-24, -30), c + Vector2(-18, -36), c + Vector2(-10, -28), c + Vector2(0, -34),
		c + Vector2(10, -28), c + Vector2(20, -34), c + Vector2(30, -32), c + Vector2(26, -44), c + Vector2(-30, -44)], dark)
	# Rayas de pelaje en el lomo
	for i in 3:
		var x = -24.0 + i * 14.0
		_line([c + Vector2(x, -66), c + Vector2(x + 5, -56)], dark, 2.0)
	# Patas cercanas
	_wolf_leg(Vector2(-18, -40 + br), Vector2(-26, -20), Vector2(-20, 0), main)
	_wolf_leg(Vector2(24 + lunge * 0.5, -40 + br), Vector2(28 + lunge * 0.8, -20), Vector2(24 + lunge * 1.1, 0), main)
	# Melena del cuello
	var h = Vector2(42 + lunge, -68 + br)
	_shape([h + Vector2(-26, -8), h + Vector2(-14, -18), h + Vector2(-6, -10), h + Vector2(-2, 6),
		h + Vector2(-10, 18), h + Vector2(-20, 12), h + Vector2(-28, 16), h + Vector2(-24, 4)], light.darkened(0.1))
	# Orejas
	_shape([h + Vector2(-10, -8), h + Vector2(-8, -30), h + Vector2(0, -12)], dark)
	_shape([h + Vector2(-2, -12), h + Vector2(4, -32), h + Vector2(10, -10)], main)
	_fill([h + Vector2(0, -13), h + Vector2(4, -26), h + Vector2(7, -12)], Color("8a5a6a"))
	# Cabeza y hocico (mandíbula se abre al atacar)
	_ball(h, 15.0, main)
	var jaw = 0.35 * w if pose == "attack" else 0.08 + 0.04 * sin(t * 2.0)
	var jaw_dir = Vector2.from_angle(jaw)
	_shape([h + Vector2(6, 4), h + Vector2(6, 4) + jaw_dir * 24.0, h + Vector2(6, 4) + jaw_dir * 22.0 + Vector2(0, 5), h + Vector2(2, 12)], dark)
	_shape([h + Vector2(6, -8), h + Vector2(32, -1), h + Vector2(30, 5), h + Vector2(8, 6)], main.lightened(0.08))
	_fill([h + Vector2(14, 4), h + Vector2(17, 4), h + Vector2(15.5, 9)], Color.WHITE)
	_fill([h + Vector2(22, 3), h + Vector2(25, 3), h + Vector2(23.5, 8)], Color.WHITE)
	_ball(h + Vector2(31, 0), 2.8, Color("111111"))
	_glow_eye(h + Vector2(6, -5), Color("ff4d4d"), 0.9)
	_line([h + Vector2(0, -10), h + Vector2(12, -7)], OUT, 2.2)


func _wolf_leg(a: Vector2, k: Vector2, f: Vector2, col: Color) -> void:
	_limb(a, k, 13.0, 9.0, col)
	_limb(k, f + Vector2(0, -4), 9.0, 7.0, col)
	_shape([f + Vector2(-5, -6), f + Vector2(7, -5), f + Vector2(9, 0), f + Vector2(-5, 0)], col.darkened(0.15))


# --- Muñeco de entrenamiento (dojo) --------------------------------------------

## Poste de madera con cuerpo de paja, brazos de travesaño y una diana en la cabeza.
## Se balancea hacia atrás al recibir golpes (pose "hurt").
func _draw_dummy() -> void:
	var lean = -0.22 * pose_w if pose == "hurt" else 0.0
	lean += sin(t * 1.3) * 0.012
	var wood = Color("7a5236")
	var straw = base_color
	var rope = Color("5a3d2a")
	var P = func(x: float, y: float) -> Vector2: return Vector2(x, y).rotated(lean * clampf(-y / 160.0, 0.0, 1.0))
	# Base en cruz y poste
	_shape([Vector2(-34, 0), Vector2(34, 0), Vector2(30, -8), Vector2(-30, -8)], wood.darkened(0.2))
	_limb(P.call(0, -6), P.call(0, -150), 12, 10, wood)
	# Brazos (travesaño) con mechones de paja
	_limb(P.call(-44, -112), P.call(44, -110), 9, 9, wood)
	for sx in [-1.0, 1.0]:
		var tip = P.call(46 * sx, -111)
		for k in 3:
			_line([tip, tip + Vector2(sx * (8 + k * 3), -6 + k * 6)], straw.darkened(0.1), 3.0)
	# Cuerpo de paja con cuerdas
	var body: Array = []
	for i in 20:
		var a = TAU * i / 20.0
		body.append(P.call(cos(a) * 27.0, -88.0 + sin(a) * 40.0))
	_shape(body, straw)
	_fill([P.call(-27, -88), P.call(-12, -126), P.call(-6, -50)], straw.darkened(0.12))
	for y in [-112.0, -88.0, -62.0]:
		var hw = sqrt(maxf(0.0, 1.0 - pow((y + 88.0) / 40.0, 2))) * 27.0
		_line([P.call(-hw, y), P.call(hw, y + 2)], rope, 3.0)
	# Cabeza de saco con diana
	var hc = P.call(0, -150)
	_ball(hc, 19.0, Color("d8c39a"))
	draw_circle(hc, 12.0, _c(Color("c23b3b")))
	draw_circle(hc, 8.0, _c(Color("efe3c8")))
	draw_circle(hc, 4.0, _c(Color("c23b3b")))
	_line([hc + Vector2(-19, -4), hc + Vector2(19, -6)], rope, 2.5)
