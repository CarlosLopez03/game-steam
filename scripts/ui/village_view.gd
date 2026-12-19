extends Control
## Panorama de la aldea dibujado por código (estilo tinta, como los personajes).
## Tres edificios que evolucionan con tu progreso y se pueden pulsar para abrir su pestaña:
##   herrería        según la suma de niveles de las piezas (chimenea, humo, armero, estandarte…)
##   sala de trofeos un pedestal por trofeo de Kurogane; faroles y adornos dorados al llenarla
##   academia        un pergamino por jutsu aprendido; faroles, cerezo y torii al completarla
##   dojo            siempre igual: sala de entrenamiento con su muñeco y el sensei
##   espíritus       santuario pequeño: una llama por espíritu que tienes y el que llevas a su lado
##   tablón          tablón de anuncios: un papel por misión (dorado si está cumplida)
## Los logros del tablón añaden adornos: faroles, estandartes, gran cerezo, campana, zorro y torii.
## Cada edificio tiene su NPC (herrero, guardián, maestra) cuando ya tiene algo de progreso.

signal building_pressed(tab: String)

const NinjaSprite = preload("res://scripts/ui/ninja_sprite.gd")
const CompanionSprite = preload("res://scripts/ui/companion_sprite.gd")
const ItemDB = preload("res://scripts/data/item_db.gd")
const SkillDB = preload("res://scripts/data/skill_db.gd")
const VillageDB = preload("res://scripts/data/village_db.gd")

const OUT := Color("15111d")
const OW := 2.0
const TABS := ["forge", "trophies", "academy", "dojo", "board", "spirits"]
const NAMES := {"forge": "Herrería", "trophies": "Sala de trofeos", "academy": "Academia", "dojo": "Dojo", "board": "Tablón", "spirits": "Espíritus"}  # i18n
const X := {"forge": 0.085, "trophies": 0.265, "academy": 0.455, "dojo": 0.635, "board": 0.78, "spirits": 0.925}   # centro de cada edificio (fracción del ancho)
const NPC_SCALE := 0.42

var forge_stage := 0          # niveles subidos en la herrería (0 … 12)
var trophies: Array = []      # ids de los trofeos que tienes
var carry := ""               # trofeo que llevarás (su pedestal queda vacío)
var academy: Array = []       # jutsus aprendidos en la academia
var spirits := 0              # espíritus que tienes
var companion := ""           # el que llevas (aparece junto al santuario)
var missions: Array = []      # una entrada por misión del tablón: true si está cumplida
var adornos: Array = []       # adornos ganados con logros (ver achievement_db.gd)
var _comp: Control = null
var selected := "forge"
var t := 0.0
var _hover := ""
var _npcs := {}               # tab → sprite


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	clip_contents = true


## Actualiza el progreso que se dibuja y quién está en la aldea.
func set_state(p_forge_stage: int, p_trophies: Array, p_carry: String, p_academy: Array, p_selected: String,
		p_spirits := 0, p_companion := "", p_missions := [], p_adornos := []) -> void:
	spirits = p_spirits
	missions = p_missions
	adornos = p_adornos
	if p_companion != companion and _comp != null:
		_comp.queue_free()
		_comp = null
	companion = p_companion
	if companion != "" and _comp == null:
		_comp = CompanionSprite.new()
		_comp.kind = companion
		_comp.size = Vector2(70, 90)
		_comp.scale = Vector2(0.8, 0.8)
		add_child(_comp)
	forge_stage = p_forge_stage
	trophies = p_trophies
	carry = p_carry
	academy = p_academy
	selected = p_selected
	_npc("forge", forge_stage > 0, "ronin", Color("8a5a3c"), -1.0, -0.085)
	_npc("trophies", not trophies.is_empty(), "samurai", Color("7a2b35"), 1.0, -0.14)
	_npc("academy", not academy.is_empty(), "monk", Color("5b4a8a"), 1.0, -0.035)
	_npc("dojo", true, "ninja", Color("3d4a5c"), -1.0, 0.07)
	queue_redraw()


func _npc(tab: String, show: bool, look: String, col: Color, facing: float, dx: float) -> void:
	if not show:
		if _npcs.has(tab):
			_npcs[tab].queue_free()
			_npcs.erase(tab)
		return
	if _npcs.has(tab):
		return
	var s = NinjaSprite.new()
	s.look = look
	s.base_color = col
	s.facing = facing
	s.size = Vector2(120, 220)
	s.scale = Vector2(NPC_SCALE, NPC_SCALE)
	s.set_meta("dx", dx)
	add_child(s)
	_npcs[tab] = s
	_place_npcs()


func _place_npcs() -> void:
	if _comp != null:
		_comp.position = Vector2(size.x * X.spirits - 84, _ground() - 90 * 0.8)
	for tab in _npcs:
		var s = _npcs[tab]
		var x = size.x * (X[tab] + float(s.get_meta("dx")))
		s.position = Vector2(x - s.size.x * 0.5 * NPC_SCALE, _ground() - s.size.y * NPC_SCALE)


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		_place_npcs()
	elif what == NOTIFICATION_MOUSE_EXIT:
		_hover = ""
		mouse_default_cursor_shape = Control.CURSOR_ARROW


func _process(delta: float) -> void:
	t += delta
	queue_redraw()


func _ground() -> float:
	return size.y - 30.0


# --- Clics ---------------------------------------------------------------------------------

func _tab_at(pos: Vector2) -> String:   # el edificio más cercano
	var best := ""
	var dist := size.x * 0.09
	for tab in TABS:
		var d = absf(pos.x - size.x * X[tab])
		if d < dist and pos.y > 20.0:
			best = tab
			dist = d
	return best


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var h = _tab_at(event.position)
		if h != _hover:
			_hover = h
			mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if h != "" else Control.CURSOR_ARROW
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var tab = _tab_at(event.position)
		if tab != "":
			building_pressed.emit(tab)
			accept_event()


# --- Dibujo --------------------------------------------------------------------------------

func _draw() -> void:
	var w = size.x
	var h = size.y
	var gy = _ground()
	# Cielo, luna y montañas
	draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(w, 0), Vector2(w, gy), Vector2(0, gy)]),
		PackedColorArray([Color("10122a"), Color("10122a"), Color("5a3156"), Color("5a3156")]))
	var mc = Vector2(w * 0.5, 40)
	for i in 4:
		draw_circle(mc, 26.0 + i * 10.0, Color(1, 0.85, 0.7, 0.035))
	draw_circle(mc, 24.0, Color("f6e7c8"))
	_hills(gy, 70.0, Color("3b2b55"), 0.006, 1.0)
	_hills(gy, 40.0, Color("2a1f40"), 0.011, 3.0)
	if "torii" in adornos:   # en la colina lejana, asomando tras el dojo
		_hill_torii(w * 0.585, gy - 100)
	if "farol" in adornos:
		_garland(w, 60.0)
	if "campana" in adornos:
		_bell_tower(w * 0.175, gy)
	if "cerezo" in adornos:
		_big_cherry(w * 0.36, gy)
	# Suelo y camino
	draw_rect(Rect2(0, gy, w, h - gy), Color("231b30"))
	draw_line(Vector2(0, gy), Vector2(w, gy), Color("4d3c62"), 2.0)
	for tab in TABS:
		if tab == selected or tab == _hover:
			var cx = w * X[tab]
			var a = 0.16 if tab == selected else 0.08
			draw_colored_polygon(_ellipse(Vector2(cx, gy + 2), 100, 12), Color(1.0, 0.82, 0.45, a))
	_forge(w * X.forge, gy)
	_hall(w * X.trophies, gy)
	_academy(w * X.academy, gy)
	_dojo(w * X.dojo, gy)
	_board(w * X.board, gy)
	_shrine(w * X.spirits, gy)
	if "estandarte" in adornos:
		for fx in [0.172, 0.545, 0.853]:
			_banner(w * fx, gy)
	if "zorro" in adornos:
		_fox_statue(w * X.board + 50, gy)
	# Nombres
	var font = get_theme_default_font()
	for tab in TABS:
		var col = Color("f0c674") if tab == selected else (Color("e8e2f0") if tab == _hover else Color("a59fb8"))
		draw_string(font, Vector2(w * X[tab] - 120, h - 8), tr(NAMES[tab]), HORIZONTAL_ALIGNMENT_CENTER, 240, 15, col)


func _hills(base_y: float, height: float, col: Color, freq: float, phase: float) -> void:
	var pts = PackedVector2Array()
	var x = 0.0
	while x <= size.x + 40.0:
		pts.append(Vector2(x, base_y - height * (0.5 + 0.5 * sin(x * freq + phase) * (0.6 + 0.4 * sin(x * freq * 2.3)))))
		x += 40.0
	pts.append(Vector2(size.x + 40.0, base_y))
	pts.append(Vector2(0, base_y))
	draw_colored_polygon(pts, col)


func _ellipse(c: Vector2, rx: float, ry: float, n := 24) -> PackedVector2Array:
	var pts = PackedVector2Array()
	for i in n:
		var a = TAU * i / n
		pts.append(c + Vector2(cos(a) * rx, sin(a) * ry))
	return pts


## Polígono con contorno de tinta.
func _shape(pts: Array, col: Color) -> void:
	var p = PackedVector2Array(pts)
	var loop = p.duplicate()
	loop.append(p[0])
	draw_colored_polygon(p, col)
	draw_polyline(loop, OUT, OW, true)


func _box(r: Rect2, col: Color) -> void:
	_shape([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)], col)


## Casa japonesa: muro, puerta y tejado con aleros curvados. Devuelve la altura del alero.
func _house(cx: float, gy: float, width: float, body_h: float, roof_h: float, wall: Color, roof: Color, trim := Color(0, 0, 0, 0)) -> float:
	var l = cx - width * 0.5
	var r = cx + width * 0.5
	var top = gy - body_h
	_box(Rect2(l, top, width, body_h), wall)
	for i in 3:   # vigas
		var x = l + width * (0.25 + 0.25 * i)
		draw_line(Vector2(x, top + 2), Vector2(x, gy - 1), wall.darkened(0.25), 2.0)
	_shape([Vector2(l - 20, top + 6), Vector2(l - 10, top - 2), Vector2(cx - width * 0.3, top - roof_h),
		Vector2(cx + width * 0.3, top - roof_h), Vector2(r + 10, top - 2), Vector2(r + 20, top + 6),
		Vector2(r + 4, top + 2), Vector2(l - 4, top + 2)], roof)
	if trim.a > 0:
		draw_line(Vector2(cx - width * 0.3, top - roof_h), Vector2(cx + width * 0.3, top - roof_h), trim, 3.0)
		draw_line(Vector2(l - 20, top + 6), Vector2(r + 20, top + 6), trim, 2.0)
	return top


func _door(cx: float, gy: float, w: float, h: float, glow: float) -> void:
	var base = Color("1b1424")
	_box(Rect2(cx - w * 0.5, gy - h, w, h), base.lerp(Color("ff9a3d"), glow))


func _lantern(p: Vector2, lit: bool) -> void:
	draw_line(p + Vector2(0, -8), p + Vector2(0, -3), OUT, 1.5)
	if lit:
		draw_circle(p + Vector2(0, 4), 11.0, Color(1.0, 0.6, 0.3, 0.12 + 0.04 * sin(t * 3.0 + p.x)))
	_shape([p + Vector2(-5, -3), p + Vector2(5, -3), p + Vector2(6, 6), p + Vector2(-6, 6)], Color("e0563f") if lit else Color("5b3d4a"))


# --- Herrería ------------------------------------------------------------------------------

func _forge(cx: float, gy: float) -> void:
	var s = forge_stage
	var trim = Color("d4af37") if s >= 12 else Color(0, 0, 0, 0)
	if s >= 1:   # chimenea (detrás del tejado)
		_box(Rect2(cx + 30, gy - 112, 16, 50), Color("5a4a4a"))
	var top = _house(cx, gy, 140, 52, 26 + (6 if s >= 9 else 0), Color("6b4f3a"), Color("3a2f45"), trim)
	_door(cx - 18, gy, 30, 38, (0.55 + 0.25 * sin(t * 7.0) * sin(t * 3.1)) if s >= 3 else 0.0)
	# Humo y chispas
	if s >= 3:
		for i in 4:
			var k = fposmod(t * 0.35 + i * 0.25, 1.0)
			var p = Vector2(cx + 38 + sin(t + i) * 6.0 + k * 18.0, gy - 116 - k * 70.0)
			draw_circle(p, 5.0 + k * 9.0, Color(0.75, 0.72, 0.8, 0.32 * (1.0 - k)))
	if s >= 12:
		for i in 5:
			var k = fposmod(t * 0.9 + i * 0.2, 1.0)
			draw_circle(Vector2(cx + 38 + sin(i * 2.0 + t * 4.0) * 10.0, gy - 112 - k * 40.0), 1.6, Color(1.0, 0.75, 0.3, 1.0 - k))
	# Yunque
	var ax = cx + 64
	_shape([Vector2(ax - 14, gy - 16), Vector2(ax + 16, gy - 16), Vector2(ax + 10, gy - 10), Vector2(ax + 4, gy - 10),
		Vector2(ax + 6, gy), Vector2(ax - 6, gy), Vector2(ax - 4, gy - 10), Vector2(ax - 10, gy - 10)], Color("4a4a58"))
	# Armero con espadas
	if s >= 6:
		var rx = cx - 96
		_box(Rect2(rx - 16, gy - 8, 32, 8), Color("5a3d2a"))
		for i in 3:
			var x = rx - 10 + i * 10
			draw_line(Vector2(x, gy - 8), Vector2(x + 2, gy - 44 + i * 4), Color("d3d9e4"), 2.5)
			draw_line(Vector2(x - 4, gy - 14), Vector2(x + 4, gy - 14), Color("8a6a3a"), 2.0)
	# Estandarte
	if s >= 9:
		var bx = cx - 58
		draw_line(Vector2(bx, gy - 4), Vector2(bx, top - 44), OUT, 3.0)
		var wave = sin(t * 2.0) * 3.0
		_shape([Vector2(bx, top - 42), Vector2(bx + 24 + wave, top - 40), Vector2(bx + 22 + wave, top - 6), Vector2(bx, top - 8)], Color("b8323f"))
		draw_circle(Vector2(bx + 12 + wave * 0.5, top - 24), 5.0, Color("f0c674"))


# --- Sala de trofeos -----------------------------------------------------------------------

func _hall(cx: float, gy: float) -> void:
	var n = trophies.size()
	var full = n >= ItemDB.LEGENDARIES.size()
	var trim = Color("d4af37") if full else Color(0, 0, 0, 0)
	var top = _house(cx, gy - 10, 190, 54, 24, Color("7a6a5a"), Color("2f2a48"), trim)
	if n >= 3:   # segundo piso
		_house(cx, top - 6, 100, 22, 18, Color("7a6a5a"), Color("2f2a48"), trim)
	_box(Rect2(cx - 110, gy - 10, 220, 10), Color("5d5148"))   # plataforma
	_door(cx, gy - 10, 34, 36, 0.0)
	if n >= 3:
		_lantern(Vector2(cx - 80, top + 10), true)
		_lantern(Vector2(cx + 80, top + 10), true)
	# Pedestales: uno por legendario
	var ids = ItemDB.LEGENDARIES.keys()
	for i in ids.size():
		var px = cx - 100 + i * 40
		var pbase = gy
		_box(Rect2(px - 7, pbase - 14, 14, 14), Color("8a7f74"))
		var lid = ids[i]
		if not lid in trophies or lid == carry:
			continue
		var gcol = Color(ItemDB.RARITIES.legendario.color)
		var p = Vector2(px, pbase - 26)
		draw_circle(p, 13.0 + sin(t * 2.0 + i) * 1.5, Color(gcol.r, gcol.g, gcol.b, 0.22))
		match String(ItemDB.LEGENDARIES[lid].slot):
			"arma":
				draw_line(p + Vector2(-7, 11), p + Vector2(7, -12), OUT, 5.0)
				draw_line(p + Vector2(-7, 11), p + Vector2(7, -12), gcol.lightened(0.3), 3.0)
				draw_line(p + Vector2(-7, 2), p + Vector2(1, 6), OUT, 3.0)
			"armadura":
				_shape([p + Vector2(-9, -9), p + Vector2(9, -9), p + Vector2(7, 11), p + Vector2(-7, 11)], gcol)
			_:
				draw_circle(p, 8.0, OUT)
				draw_circle(p, 6.0, gcol.lightened(0.2))


# --- Academia ------------------------------------------------------------------------------

func _academy(cx: float, gy: float) -> void:
	var n = academy.size()
	var total = SkillDB.academy_skills().size()
	var done = n >= total
	if n >= 3:   # cerezo detrás
		var tx = cx + 108
		draw_line(Vector2(tx, gy), Vector2(tx - 4, gy - 56), Color("4a3028"), 6.0)
		for b in [Vector2(-18, -62), Vector2(4, -74), Vector2(18, -58), Vector2(-4, -54), Vector2(-10, -80)]:
			draw_circle(Vector2(tx, gy) + b, 15.0, Color("e9a3c0"))
			draw_circle(Vector2(tx, gy) + b + Vector2(3, 3), 9.0, Color("f3c2d6"))
	var top = _house(cx, gy, 150, 54, 28, Color("8b7d6b"), Color("2b3350"), Color("d4af37") if done else Color(0, 0, 0, 0))
	_door(cx + 30, gy, 28, 36, 0.0)
	# Un pergamino colgado por jutsu aprendido (del color de su elemento)
	var ids = SkillDB.academy_skills()
	for i in ids.size():
		var x = cx - 62 + i * 15
		if ids[i] in academy:
			var col = SkillDB.element_color(SkillDB.SKILLS[ids[i]].element)
			_box(Rect2(x - 5, top + 8, 10, 24 + sin(t * 1.5 + i) * 0.8), Color("efe3c8"))
			draw_line(Vector2(x - 2, top + 14), Vector2(x - 2, top + 26), col, 2.0)
			draw_line(Vector2(x + 2, top + 14), Vector2(x + 2, top + 22), col, 2.0)
		else:
			draw_line(Vector2(x - 3, top + 9), Vector2(x + 3, top + 9), Color(1, 1, 1, 0.12), 1.0)
	_lantern(Vector2(cx - 76, top + 10), n >= 2)
	_lantern(Vector2(cx + 76, top + 10), n >= 2)
	if done:   # torii
		var ox = cx - 120
		var red = Color("c23b3b")
		_box(Rect2(ox - 26, gy - 64, 6, 64), red)
		_box(Rect2(ox + 20, gy - 64, 6, 64), red)
		_shape([Vector2(ox - 36, gy - 70), Vector2(ox + 36, gy - 70), Vector2(ox + 32, gy - 62), Vector2(ox - 32, gy - 62)], red)
		_box(Rect2(ox - 28, gy - 54, 56, 5), red)

# --- Dojo ----------------------------------------------------------------------------------

func _dojo(cx: float, gy: float) -> void:
	var top = _house(cx, gy, 150, 50, 24, Color("9a8a72"), Color("3a2a2a"))
	# Paneles shōji (papel claro con listones)
	for i in 4:
		var x = cx - 60 + i * 30
		_box(Rect2(x, top + 10, 26, 34), Color("efe3c8"))
		draw_line(Vector2(x + 13, top + 10), Vector2(x + 13, top + 44), Color("8a7a62"), 1.0)
		draw_line(Vector2(x, top + 27), Vector2(x + 26, top + 27), Color("8a7a62"), 1.0)
	# Placa sobre la entrada
	_box(Rect2(cx - 22, top - 14, 44, 12), Color("2a1e18"))
	draw_line(Vector2(cx - 14, top - 8), Vector2(cx + 14, top - 8), Color("f0c674"), 2.0)
	# Muñeco de práctica a la izquierda
	var dx = cx - 100
	var sway = sin(t * 1.4) * 0.04
	var head = Vector2(dx, gy - 46).rotated(sway) - Vector2(dx, gy - 46).rotated(0) + Vector2(dx, gy - 46)
	draw_line(Vector2(dx, gy), Vector2(dx, gy - 40), Color("5a3d2a"), 4.0)
	draw_line(Vector2(dx - 14, gy - 32), Vector2(dx + 14, gy - 32), Color("5a3d2a"), 3.0)
	draw_colored_polygon(_ellipse(Vector2(dx, gy - 26), 9, 14), Color("c9a46a"))
	draw_circle(head, 7.0, OUT)
	draw_circle(head, 5.5, Color("d8c39a"))
	draw_circle(head, 2.5, Color("c23b3b"))


# --- Santuario de los espíritus ----------------------------------------------------------

func _shrine(cx: float, gy: float) -> void:
	# Torii pequeño delante
	var red = Color("c23b3b")
	var ox = cx + 58
	_box(Rect2(ox - 18, gy - 46, 5, 46), red)
	_box(Rect2(ox + 13, gy - 46, 5, 46), red)
	_shape([Vector2(ox - 26, gy - 52), Vector2(ox + 26, gy - 52), Vector2(ox + 22, gy - 45), Vector2(ox - 22, gy - 45)], red)
	_box(Rect2(ox - 18, gy - 38, 36, 4), red)
	# Base de piedra y capilla de madera
	_box(Rect2(cx - 34, gy - 14, 68, 14), Color("7a7470"))
	var top = _house(cx, gy - 14, 50, 34, 18, Color("8a6a4a"), Color("3a2f45"), Color("d4af37") if spirits >= 5 else Color(0, 0, 0, 0))
	_box(Rect2(cx - 10, gy - 40, 20, 24), Color("1b1424").lerp(Color("9fd8ff"), 0.15 + 0.1 * sin(t * 2.0)))
	# Cuerda sagrada con papeles
	draw_line(Vector2(cx - 26, top + 4), Vector2(cx + 26, top + 4), Color("e8dcc0"), 3.0)
	for i in 3:
		var x = cx - 14 + i * 14
		_shape([Vector2(x - 2, top + 5), Vector2(x + 2, top + 5), Vector2(x + 3, top + 14), Vector2(x - 3, top + 12)], Color("f7f3ea"))
	# Una llama espiritual flotando por cada espíritu que tienes
	for i in spirits:
		var a = t * 0.8 + TAU * i / maxf(1.0, spirits)
		var p = Vector2(cx + cos(a) * 44.0, top - 18 + sin(a) * 10.0 + sin(t * 3.0 + i) * 3.0)
		draw_circle(p, 7.0, Color(0.62, 0.85, 1.0, 0.18))
		draw_circle(p, 3.2, Color(0.8, 0.94, 1.0, 0.85))


# --- Tablón de anuncios ------------------------------------------------------------------

func _board(cx: float, gy: float) -> void:
	var wood = Color("6b4f3a")
	_box(Rect2(cx - 36, gy - 66, 5, 66), wood.darkened(0.2))
	_box(Rect2(cx + 31, gy - 66, 5, 66), wood.darkened(0.2))
	_box(Rect2(cx - 32, gy - 62, 64, 40), Color("8a6a4a"))
	_shape([Vector2(cx - 46, gy - 62), Vector2(cx - 30, gy - 76), Vector2(cx + 30, gy - 76), Vector2(cx + 46, gy - 62)], Color("3a2f45"))
	# Un papel por misión; los cumplidos brillan
	for i in missions.size():
		var x = cx - 22 + i * 18
		var done = bool(missions[i])
		if done:
			draw_circle(Vector2(x + 6, gy - 44), 11.0 + sin(t * 3.0 + i) * 1.2, Color(1.0, 0.82, 0.45, 0.22))
		_box(Rect2(x, gy - 57 + (i % 2) * 3, 12, 16), Color("f0c674") if done else Color("efe3c8"))
		draw_line(Vector2(x + 3, gy - 51 + (i % 2) * 3), Vector2(x + 9, gy - 51 + (i % 2) * 3), Color("8a7a62"), 1.0)
		draw_line(Vector2(x + 3, gy - 47 + (i % 2) * 3), Vector2(x + 8, gy - 47 + (i % 2) * 3), Color("8a7a62"), 1.0)
		draw_circle(Vector2(x + 6, gy - 56 + (i % 2) * 3), 1.6, Color("c23b3b"))


# --- Adornos de logros -------------------------------------------------------------------

func _hill_torii(x: float, y: float) -> void:
	var red = Color("6e2430")
	draw_rect(Rect2(x - 14, y, 3, 26), red)
	draw_rect(Rect2(x + 11, y, 3, 26), red)
	draw_colored_polygon(PackedVector2Array([Vector2(x - 20, y - 4), Vector2(x + 20, y - 4), Vector2(x + 17, y + 1), Vector2(x - 17, y + 1)]), red)
	draw_rect(Rect2(x - 14, y + 5, 28, 2), red)


## Guirnalda de faroles de papel cruzando el cielo.
func _garland(w: float, y: float) -> void:
	var pts = PackedVector2Array()
	var n = 48
	for i in n + 1:
		var x = w * i / n
		var seg = fposmod(x / (w / 3.0), 1.0)
		pts.append(Vector2(x, y + 14.0 * sin(seg * PI)))
	draw_polyline(pts, Color("2a1f30"), 1.5, true)
	for i in range(2, n, 4):
		var p = pts[i] + Vector2(0, 2)
		var col = [Color("e0563f"), Color("f0c674"), Color("e9a3c0")][(i / 4) % 3]
		draw_circle(p + Vector2(0, 6), 9.0, Color(col.r, col.g, col.b, 0.14 + 0.05 * sin(t * 2.5 + i)))
		draw_colored_polygon(_ellipse(p + Vector2(0, 6), 4.5, 6.0, 12), col)
		draw_line(p + Vector2(-3, 0), p + Vector2(3, 0), OUT, 1.5)


func _bell_tower(cx: float, gy: float) -> void:
	var wood = Color("4a3a40")
	_box(Rect2(cx - 22, gy - 120, 5, 120), wood)
	_box(Rect2(cx + 17, gy - 120, 5, 120), wood)
	_box(Rect2(cx - 22, gy - 70, 44, 4), wood)
	_shape([Vector2(cx - 34, gy - 118), Vector2(cx - 22, gy - 136), Vector2(cx + 22, gy - 136), Vector2(cx + 34, gy - 118)], Color("2f2a48"))
	var sw = sin(t * 1.2) * 2.0
	var b = Vector2(cx + sw, gy - 112)
	draw_line(Vector2(cx, gy - 118), b, OUT, 2.0)
	_shape([b + Vector2(-8, 0), b + Vector2(8, 0), b + Vector2(11, 22), b + Vector2(-11, 22)], Color("b08a3c"))
	draw_line(b + Vector2(-9, 8), b + Vector2(9, 8), Color("7a5e2a"), 1.5)


func _big_cherry(cx: float, gy: float) -> void:
	draw_line(Vector2(cx, gy), Vector2(cx - 6, gy - 90), Color("3e2a24"), 10.0)
	draw_line(Vector2(cx - 4, gy - 60), Vector2(cx + 30, gy - 96), Color("3e2a24"), 6.0)
	draw_line(Vector2(cx - 5, gy - 70), Vector2(cx - 36, gy - 100), Color("3e2a24"), 6.0)
	for b in [Vector2(-40, -110), Vector2(-14, -128), Vector2(14, -122), Vector2(38, -106), Vector2(-24, -96), Vector2(22, -92), Vector2(0, -104)]:
		draw_circle(Vector2(cx, gy) + b, 22.0, Color("d98fb0"))
		draw_circle(Vector2(cx, gy) + b + Vector2(4, 4), 13.0, Color("f3c2d6"))
	for i in 6:   # pétalos cayendo
		var k = fposmod(t * 0.18 + i / 6.0, 1.0)
		var p = Vector2(cx - 40 + i * 16 + sin(t * 1.5 + i) * 10.0, gy - 100 + k * 100.0)
		draw_circle(p, 2.0, Color(0.95, 0.75, 0.84, 1.0 - k))


func _banner(x: float, gy: float) -> void:
	draw_line(Vector2(x, gy), Vector2(x, gy - 74), OUT, 2.5)
	draw_line(Vector2(x, gy - 72), Vector2(x + 13, gy - 72), OUT, 2.0)
	var wave = sin(t * 2.2 + x) * 1.5
	_shape([Vector2(x + 1, gy - 71), Vector2(x + 13 + wave, gy - 71), Vector2(x + 13 + wave * 0.5, gy - 22), Vector2(x + 1, gy - 24)], Color("b8323f"))
	draw_circle(Vector2(x + 7 + wave * 0.6, gy - 56), 3.5, Color("f0c674"))
	draw_line(Vector2(x + 4, gy - 44), Vector2(x + 10, gy - 44), Color("f7f3ea"), 1.5)
	draw_line(Vector2(x + 4, gy - 38), Vector2(x + 10, gy - 38), Color("f7f3ea"), 1.5)


func _fox_statue(x: float, gy: float) -> void:
	var stone = Color("9a948c")
	_box(Rect2(x - 11, gy - 10, 22, 10), stone.darkened(0.2))
	_shape([Vector2(x - 8, gy - 10), Vector2(x - 6, gy - 26), Vector2(x - 2, gy - 32), Vector2(x - 6, gy - 40), Vector2(x, gy - 36),
		Vector2(x + 4, gy - 41), Vector2(x + 5, gy - 32), Vector2(x + 9, gy - 22), Vector2(x + 8, gy - 10)], stone)
	_shape([Vector2(x + 7, gy - 12), Vector2(x + 16, gy - 22), Vector2(x + 13, gy - 28), Vector2(x + 10, gy - 16)], stone.lightened(0.1))
	draw_line(Vector2(x - 6, gy - 22), Vector2(x + 6, gy - 22), Color("c23b3b"), 2.5)   # babero rojo