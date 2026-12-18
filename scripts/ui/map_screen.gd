extends Control
## Mapa de la incursión dibujado como un pergamino ninja (makimono).
## Se sube de abajo (entrada) a arriba (jefe) eligiendo en cada fila uno de los
## nodos conectados con el actual.

signal node_chosen(id: int)
signal equipment_requested

const SkillDB = preload("res://scripts/data/skill_db.gd")
const UITheme = preload("res://scripts/ui/ui_theme.gd")
const TagDB = preload("res://scripts/data/tag_db.gd")
const ItemDB = preload("res://scripts/data/item_db.gd")
const VillageDB = preload("res://scripts/data/village_db.gd")

const PAPER := Color("e9dcc0")
const PAPER_DARK := Color("c9b48c")
const INK := Color("2a2230")
const SEAL := Color("b8323f")
const NODE_R := 21.0

const KIND_INFO := {
	"combat": {"name": "Combate", "desc": "2 o 3 enemigos. Al ganar eliges un pergamino.", "col": "2a2230"},
	"elite": {"name": "Élite", "desc": "Un enemigo muy fuerte. Al ganar eliges entre 4 pergaminos.", "col": "8a2c3a"},
	"event": {"name": "Evento", "desc": "Algo inesperado en el camino. Tendrás que decidir: a veces arriesgar trae recompensa.", "col": "3a5a8a"},
	"shop": {"name": "Tienda", "desc": "Un mercader ambulante. Compra jutsus, entrenamiento o remedios con tus ryō.", "col": "2f6b4a"},
	"rest": {"name": "Santuario", "desc": "Descansa (+35% de vida) o entrena un jutsu que ya tienes.", "col": "b8642a"},
	"boss": {"name": "Jefe", "desc": "Kurogane, el Oni. Al vencerlo eliges: volver a la aldea con la victoria o adentrarte en el bosque.", "col": "b8323f"},
}

var auto_pick := false
var t := 0.0
var hovered := -1
var _reach: Array = []
var _info_title: Label
var _info_desc: Label
var _scroll := Rect2()
var _petals: Array = []


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_reach = Run.reachable()
	for i in 26:
		_petals.append(Vector3(randf(), randf(), randf_range(0.5, 1.5)))
	_build_side_panels()
	resized.connect(queue_redraw)
	if auto_pick:
		await get_tree().create_timer(0.7).timeout
		_choose(_auto_choice())


func _process(delta: float) -> void:
	t += delta
	queue_redraw()


# --- Paneles laterales -----------------------------------------------------------

func _build_side_panels() -> void:
	var p = Run.player
	var left = PanelContainer.new()
	add_child(left)
	left.position = Vector2(24, 86)
	left.custom_minimum_size = Vector2(270, 0)
	var vb = VBoxContainer.new()
	vb.add_theme_constant_override("separation", 6)
	left.add_child(vb)
	vb.add_child(UITheme.label(p.display_name, 22, UITheme.GOLD, true))
	vb.add_child(UITheme.label(tr("Vida %d / %d") % [p.hp, p.max_hp], 15))
	var bar = ProgressBar.new()
	bar.max_value = p.max_hp
	bar.value = p.hp
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(0, 12)
	var fill = StyleBoxFlat.new()
	fill.bg_color = Color("5fcf7d") if p.hp > p.max_hp * 0.5 else Color("e0525f")
	fill.set_corner_radius_all(3)
	var bg = StyleBoxFlat.new()
	bg.bg_color = Color(0, 0, 0, 0.5)
	bg.set_corner_radius_all(3)
	bar.add_theme_stylebox_override("fill", fill)
	bar.add_theme_stylebox_override("background", bg)
	vb.add_child(bar)
	vb.add_child(UITheme.label(tr("%d ryō") % p.gold, 16, UITheme.GOLD, true))
	var fl = Run.depth() + (1 if Run.current >= 0 else 0)
	var info = tr("Pisos superados %d / %d  ·  Derrotados %d") % [fl, Run.total_floors(), Run.kills]
	if int(Run.mods.get("seal", 0)) > 0:
		info += "  ·  " + tr("Sello %d") % int(Run.mods.seal)
	vb.add_child(UITheme.label(info, 13, UITheme.MUTED))
	if Run.mods.has("trophy"):
		var tw = UITheme.label(tr("Llevas un trofeo: %s. %s.") % [VillageDB.cost_text().to_lower(), VillageDB.reward_text()], 12, Color("ff8a8a"))
		tw.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		tw.custom_minimum_size = Vector2(200, 0)
		vb.add_child(tw)
	vb.add_child(HSeparator.new())
	vb.add_child(UITheme.label(tr("Jutsus (%d / %d)") % [p.skills.size(), SkillDB.MAX_SKILLS], 14, UITheme.TEXT, true))
	for id in p.skills:
		var s = SkillDB.SKILLS[id]
		var lvl = int(p.skill_levels.get(id, 1))
		var syn = TagDB.skill_synergies(id, p)
		var l = UITheme.label("•  %s%s%s" % [tr(s.name), "  " + tr("Nv%d") % lvl if lvl > 1 else "", "  ✦" if not syn.is_empty() else ""], 14, SkillDB.element_color(s.element).lightened(0.2))
		if not syn.is_empty():
			l.tooltip_text = tr("Combina con: %s") % ", ".join(syn)
			l.mouse_filter = Control.MOUSE_FILTER_PASS
		vb.add_child(l)
	vb.add_child(HSeparator.new())
	vb.add_child(UITheme.label(tr("Equipo"), 14, UITheme.TEXT, true))
	for slot in ItemDB.SLOTS:
		var it: Dictionary = p.equipment.get(slot, {})
		var txt = "%s: %s" % [tr(ItemDB.SLOT_NAMES[slot]), tr(it.name) if not it.is_empty() else "—"]
		var el = UITheme.label(txt, 13, ItemDB.rarity_color(it) if not it.is_empty() else UITheme.MUTED)
		if not it.is_empty():
			var tip = ItemDB.stat_lines(it.stats)
			if it.has("effect"):
				tip.append("◆ " + ItemDB.effect_text(it))
				var syn = TagDB.item_synergies(it, p)
				if not syn.is_empty():
					tip.append("✦ " + tr("Combina con: %s") % ", ".join(syn))
					el.text += "  ✦"
			el.tooltip_text = "\n".join(tip)
			el.mouse_filter = Control.MOUSE_FILTER_PASS
		vb.add_child(el)
	if p.bag.size() > 0:
		vb.add_child(UITheme.label(tr("En la bolsa: %d / %d") % [p.bag.size(), ItemDB.BAG_SIZE], 13, UITheme.MUTED))
	var gear_btn = Button.new()
	gear_btn.text = tr("Equipo y bolsa  (E)")
	gear_btn.custom_minimum_size = Vector2(0, 36)
	gear_btn.pressed.connect(_open_equipment)
	vb.add_child(gear_btn)

	var right = PanelContainer.new()
	add_child(right)
	right.custom_minimum_size = Vector2(270, 0)
	right.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	right.position = Vector2(size.x - 294, 86)
	resized.connect(func(): right.position = Vector2(size.x - 294, 86))
	var rv = VBoxContainer.new()
	rv.add_theme_constant_override("separation", 8)
	right.add_child(rv)
	_info_title = UITheme.label(tr("Elige tu camino"), 20, UITheme.GOLD, true)
	rv.add_child(_info_title)
	_info_desc = UITheme.label(tr("Los sellos que brillan son los lugares a los que puedes ir. Pasa el ratón para ver qué hay."), 14, UITheme.MUTED)
	_info_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_info_desc.custom_minimum_size = Vector2(240, 0)
	rv.add_child(_info_desc)
	rv.add_child(HSeparator.new())
	for k in ["combat", "elite", "awakened", "event", "shop", "rest", "boss"]:
		var row = HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		var icon = _LegendIcon.new()
		icon.kind = "elite" if k == "awakened" else k
		icon.awakened = k == "awakened"
		icon.owner_map = self
		icon.custom_minimum_size = Vector2(36, 36)
		row.add_child(icon)
		var txt = UITheme.label(tr("Élite despertado") if k == "awakened" else KIND_INFO[k].name, 15)
		txt.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(txt)
		rv.add_child(row)

	var title = UITheme.label(tr("Senda de Sombras  ·  %s") % Run.ZoneDB.zone_name(Run.zone), 22, UITheme.TEXT, true)
	add_child(title)
	title.position = Vector2(24, 26)
	var hint = UITheme.label(tr("Clic en un sello brillante para avanzar  ·  Esc: pausa"), 14, UITheme.MUTED)
	add_child(hint)
	hint.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	hint.position = Vector2(size.x - 420, 32)
	resized.connect(func(): hint.position = Vector2(size.x - 420, 32))


## Icono pequeño de la leyenda (reutiliza el dibujo de los nodos).
class _LegendIcon extends Control:
	var kind := "combat"
	var awakened := false
	var owner_map

	func _draw() -> void:
		var c = size * 0.5
		if awakened:
			owner_map._draw_awakened_aura(self, c, 11.0, 1.0)
		draw_circle(c, 17, Color("e9dcc0"))
		owner_map._draw_icon(self, c, kind, 0.8, 1.0)


# --- Geometría ---------------------------------------------------------------------

func _layout_scroll() -> void:
	var w = minf(640.0, size.x - 640.0)
	_scroll = Rect2(size.x * 0.5 - w * 0.5, 78, w, size.y - 110)


func _node_pos(n: Dictionary) -> Vector2:
	var rows = float(int(Run.map.rows) - 1)
	var top = _scroll.position.y + 52.0
	var bottom = _scroll.end.y - 40.0
	var y = bottom - (bottom - top) * float(n.row) / rows
	var span = _scroll.size.x - 150.0
	var x = _scroll.position.x + 75.0 + span * float(n.col) / 4.0
	return Vector2(x + n.ox, y + n.oy)


func _node_radius(n: Dictionary) -> float:
	return NODE_R * (1.6 if n.kind == "boss" else 1.0)


# --- Entrada -----------------------------------------------------------------------

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var h = _node_at(event.position)
		if h != hovered:
			hovered = h
			_update_info()
			mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if h in _reach else Control.CURSOR_ARROW
			if h in _reach:
				Sfx.play("hover", 0.05, -6.0)
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var h = _node_at(event.position)
		if h in _reach:
			_choose(h)


func _node_at(p: Vector2) -> int:
	for n in Run.map.nodes:
		if p.distance_to(_node_pos(n)) <= _node_radius(n) + 6.0:
			return n.id
	return -1


func _update_info() -> void:
	if hovered < 0:
		_info_title.text = tr("Elige tu camino")
		_info_desc.text = tr("Los sellos que brillan son los lugares a los que puedes ir. Pasa el ratón para ver qué hay.")
		return
	var n = Run.node(hovered)
	var info = KIND_INFO[n.kind]
	var awake = n.get("awakened", false)
	_info_title.text = tr("%s  ·  Piso %d") % [tr("Élite despertado") if awake else tr(info.name), n.row + 1]
	var extra = ""
	if hovered in Run.visited:
		extra = "\n\n" + tr("Ya pasaste por aquí.")
	elif not (hovered in _reach):
		extra = "\n\n" + tr("Todavía no puedes llegar.")
	var desc = tr(info.desc)
	if n.kind == "boss" and Run.zone > 0:
		desc = tr("Sayo, la Dama de la Niebla. Derrótala para completar la incursión.")
	if awake:
		desc += "\n\n" + tr("Está despertado: a mitad de vida cambia y saca ataques nuevos. Da un %d%% más de ryō.") % int(round((Run.AWAKENED_GOLD - 1.0) * 100))
	_info_desc.text = desc + extra


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_E:
		get_viewport().set_input_as_handled()
		_open_equipment()


func _open_equipment() -> void:
	if auto_pick or _reach.is_empty():
		return   # en modo automático o mientras se elige un nodo
	equipment_requested.emit()


func _choose(id: int) -> void:
	if id < 0:
		return
	set_process_input(false)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_reach = []
	Sfx.play("pick", 0.0)
	await get_tree().create_timer(0.25, false).timeout
	node_chosen.emit(id)


func _auto_choice() -> int:
	var p = Run.player
	var opts = _reach.duplicate()
	if opts.is_empty():
		return -1
	var by_kind = func(k): return opts.filter(func(id): return Run.node(id).kind == k)
	if p.hp < p.max_hp * 0.5 and by_kind.call("rest").size() > 0:
		return by_kind.call("rest")[0]
	if p.hp < p.max_hp * 0.65:
		var safe = opts.filter(func(id): return Run.node(id).kind != "elite")
		if safe.size() > 0:
			opts = safe
	return opts[randi_range(0, opts.size() - 1)]


# --- Dibujo ------------------------------------------------------------------------

func _draw() -> void:
	_layout_scroll()
	# Fondo nocturno (en el bosque, verde azulado)
	var forest = Run.zone >= 1
	var sky_top = Color("08161a") if forest else Color("0d0b1a")
	var sky_bot = Color("1f3d35") if forest else Color("2a1d3a")
	for i in 24:
		var y0 = size.y * i / 24.0
		draw_rect(Rect2(0, y0, size.x, size.y / 24.0 + 1), sky_top.lerp(sky_bot, i / 23.0))
	# Pétalos
	for p in _petals:
		var x = fmod(p.x * size.x + t * 18.0 * p.z, size.x)
		var y = fmod(p.y * size.y + t * 26.0 * p.z, size.y)
		var col = Color(0.75, 1.0, 0.55, 0.45) if forest else Color(1.0, 0.72, 0.82, 0.35)
		draw_circle(Vector2(x, y), 2.2 * p.z, col)

	_draw_scroll()
	_draw_edges()
	for n in Run.map.nodes:
		_draw_node(n)
	# Marcador del jugador encima de todo, a la izquierda del nodo actual
	if Run.current >= 0:
		var cn = Run.current_node()
		_draw_marker(_node_pos(cn) + Vector2(-_node_radius(cn) - 18.0, 0))


func _draw_scroll() -> void:
	var r = _scroll
	# Sombra y papel
	draw_rect(Rect2(r.position + Vector2(8, 10), r.size), Color(0, 0, 0, 0.35))
	draw_rect(r, PAPER)
	# Bordes envejecidos
	for i in 10:
		var a = 0.05 * (10 - i) / 10.0
		draw_rect(Rect2(r.position.x + i * 3, r.position.y, 3, r.size.y), Color(PAPER_DARK, a * 4))
		draw_rect(Rect2(r.end.x - (i + 1) * 3, r.position.y, 3, r.size.y), Color(PAPER_DARK, a * 4))
	# En el bosque: cañas de bambú en tinta suave a los lados del pergamino
	if Run.zone >= 1:
		for i in 6:
			var x = r.position.x + 18.0 + i * 11.0 if i < 3 else r.end.x - 18.0 - (i - 3) * 11.0
			draw_rect(Rect2(x - 3.0, r.position.y + 12.0, 6.0, r.size.y - 24.0), Color(INK, 0.07))
			var y = r.end.y - 40.0
			while y > r.position.y + 20.0:
				draw_line(Vector2(x - 5, y), Vector2(x + 5, y), Color(INK, 0.1), 1.5)
				y -= 46.0 + i * 4.0
	# Montañas lejanas en tinta muy suave
	var base_y = r.position.y + 150.0
	var pts = PackedVector2Array([Vector2(r.position.x, base_y)])
	for i in 9:
		var x = r.position.x + r.size.x * i / 8.0
		pts.append(Vector2(x, base_y - (30.0 + 40.0 * abs(sin(i * 1.7)))))
	pts.append(Vector2(r.end.x, base_y))
	draw_colored_polygon(pts, Color(INK, 0.06))
	# Varillas de madera arriba y abajo
	for y in [r.position.y - 10.0, r.end.y - 6.0]:
		draw_rect(Rect2(r.position.x - 22, y, r.size.x + 44, 16), Color("5a3a24"))
		draw_rect(Rect2(r.position.x - 22, y + 2, r.size.x + 44, 4), Color("7a5236"))
		for x in [r.position.x - 30.0, r.end.x + 22.0]:
			draw_rect(Rect2(x, y - 3, 10, 22), Color("2a1a12"))
			draw_rect(Rect2(x + 2, y - 1, 3, 18), Color("d4af37"))
	# Sello del título
	var f = get_theme_default_font()
	draw_string(f, Vector2(r.position.x + 18, r.end.y - 18), tr("Entrada"), HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(INK, 0.55))


func _draw_edges() -> void:
	var traveled: Dictionary = {}
	for i in range(1, Run.visited.size()):
		traveled[Vector2i(Run.visited[i - 1], Run.visited[i])] = true
	for n in Run.map.nodes:
		for nid in n.next:
			var m = Run.node(nid)
			var a = _node_pos(n)
			var b = _node_pos(m)
			var d = (b - a).normalized()
			a += d * (_node_radius(n) + 4.0)
			b -= d * (_node_radius(m) + 4.0)
			if traveled.has(Vector2i(n.id, nid)):
				draw_line(a, b, Color(SEAL, 0.9), 4.0, true)
				continue
			var active = n.id == Run.current and nid in _reach
			var col = Color(INK, 0.75 if active else 0.35)
			var dist = a.distance_to(b)
			if dist < 16.0:
				# Nodos muy juntos: trazo continuo para que la conexión siempre se vea.
				draw_line(a - d * 3.0, b + d * 3.0, col, 2.6 if active else 2.0, true)
				continue
			# Línea de pinceladas (discontinua)
			var steps = maxi(2, int(dist / 11.0))
			for s in steps:
				var p0 = a.lerp(b, float(s) / steps)
				var p1 = a.lerp(b, (s + 0.55) / steps)
				draw_line(p0, p1, col, 2.6 if active else 2.0, true)


func _draw_node(n: Dictionary) -> void:
	var c = _node_pos(n)
	var r = _node_radius(n)
	var reach = n.id in _reach
	var visited = n.id in Run.visited
	var past = n.row < Run.floor_idx or (n.row == Run.floor_idx and Run.current >= 0 and n.id != Run.current)
	var alpha = 1.0
	if past and not visited:
		alpha = 0.3
	elif not reach and not visited and n.kind != "boss":
		alpha = 0.78
	var sc = 1.0
	if reach:
		var pulse = 0.5 + 0.5 * sin(t * 4.0)
		draw_circle(c, r + 10.0 + pulse * 4.0, Color(UITheme.GOLD, 0.18 + 0.12 * pulse))
		if n.id == hovered:
			sc = 1.15
	r *= sc
	if n.get("awakened", false) and not visited:
		_draw_awakened_aura(self, c, r, alpha)
	draw_circle(c, r + 2.0, Color(INK, 0.85 * alpha))
	draw_circle(c, r - 1.0, Color(PAPER.lightened(0.15), alpha))
	_draw_icon(self, c, n.kind, sc * (1.5 if n.kind == "boss" else 1.0), alpha)
	if reach:
		draw_arc(c, r + 4.0, 0, TAU, 40, UITheme.GOLD, 2.5, true)
	if visited:
		# Sello rojo de "visitado"
		draw_arc(c, r + 4.0, -0.4, TAU - 0.9, 36, Color(SEAL, 0.9), 3.5, true)


## Élite despertado: aura carmesí con llamas que laten (en el mapa y en la leyenda).
func _draw_awakened_aura(ci: CanvasItem, c: Vector2, r: float, alpha: float) -> void:
	var fl = 0.5 + 0.5 * sin(t * 5.0)
	ci.draw_circle(c, r + 9.0 + fl * 3.0, Color(0.85, 0.12, 0.15, (0.22 + 0.15 * fl) * alpha))
	for i in 10:
		var a = i * TAU / 10.0 + t * 0.8
		var reach_len = r + 10.0 + 6.0 * (0.5 + 0.5 * sin(t * 6.0 + i * 1.7))
		var d = Vector2.from_angle(a)
		var base = c + d * (r + 1.0)
		ci.draw_colored_polygon(PackedVector2Array([base + d.orthogonal() * 4.0, c + d * reach_len, base - d.orthogonal() * 4.0]),
			Color(0.9, 0.2, 0.18, 0.75 * alpha))


## Marcador del jugador: pequeño shuriken que gira sobre el nodo actual.
func _draw_marker(p: Vector2) -> void:
	var pts = PackedVector2Array()
	for i in 8:
		var a = t * 3.0 + i * TAU / 8.0
		pts.append(p + Vector2.from_angle(a) * (11.0 if i % 2 == 0 else 4.0))
	draw_colored_polygon(pts, Color("d3d9e4"))
	var loop = pts.duplicate()
	loop.append(pts[0])
	draw_polyline(loop, INK, 1.5, true)
	draw_circle(p, 2.0, INK)


## Dibuja el icono de un tipo de nodo en `ci` (este mapa o un icono de la leyenda).
func _draw_icon(ci: CanvasItem, c: Vector2, kind: String, k: float, alpha: float) -> void:
	var ink = Color(Color(KIND_INFO[kind].col), alpha)
	match kind:
		"combat":
			# Dos kunai cruzados
			for s in [-1.0, 1.0]:
				var d = Vector2(s * 0.7, -0.7).normalized()
				var a = c - d * 11.0 * k
				var b = c + d * 11.0 * k
				ci.draw_line(a, b, ink, 2.6 * k, true)
				var n = d.orthogonal()
				ci.draw_colored_polygon(PackedVector2Array([b, b - d * 6.0 * k + n * 3.0 * k, b - d * 6.0 * k - n * 3.0 * k]), ink)
				ci.draw_line(a + d * 4.0 * k + n * 3.0 * k, a + d * 4.0 * k - n * 3.0 * k, ink, 2.0 * k, true)
		"elite":
			# Máscara con cuernos
			ci.draw_circle(c + Vector2(0, 2) * k, 9.0 * k, ink)
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-8, -3) * k, c + Vector2(-4, -6) * k, c + Vector2(-11, -14) * k]), ink)
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(8, -3) * k, c + Vector2(4, -6) * k, c + Vector2(11, -14) * k]), ink)
			ci.draw_line(c + Vector2(-5, 0) * k, c + Vector2(-2, 1) * k, Color(PAPER, alpha), 2.0 * k)
			ci.draw_line(c + Vector2(5, 0) * k, c + Vector2(2, 1) * k, Color(PAPER, alpha), 2.0 * k)
			ci.draw_line(c + Vector2(-4, 6) * k, c + Vector2(4, 6) * k, Color(PAPER, alpha), 1.6 * k)
		"event":
			# Signo de interrogación a pincel
			var f = ThemeDB.fallback_font
			var fs = int(26 * k)
			var w = f.get_string_size("?", HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
			ci.draw_string(f, c + Vector2(-w * 0.5, fs * 0.36), "?", HORIZONTAL_ALIGNMENT_LEFT, -1, fs, ink)
			ci.draw_string(f, c + Vector2(-w * 0.5 + 0.8, fs * 0.36), "?", HORIZONTAL_ALIGNMENT_LEFT, -1, fs, ink)
		"shop":
			# Moneda con agujero cuadrado (ryō)
			ci.draw_circle(c, 10.0 * k, Color(Color("d4a937"), alpha))
			ci.draw_arc(c, 10.0 * k, 0, TAU, 20, ink, 2.0 * k, true)
			ci.draw_arc(c, 7.0 * k, 0, TAU, 20, Color(Color("a07a20"), alpha), 1.2 * k, true)
			ci.draw_rect(Rect2(c - Vector2(3, 3) * k, Vector2(6, 6) * k), Color(PAPER, alpha))
			ci.draw_rect(Rect2(c - Vector2(3, 3) * k, Vector2(6, 6) * k), ink, false, 1.5 * k)
		"rest":
			# Hoguera
			ci.draw_line(c + Vector2(-9, 9) * k, c + Vector2(9, 4) * k, Color(Color("5a3a24"), alpha), 3.0 * k, true)
			ci.draw_line(c + Vector2(-9, 4) * k, c + Vector2(9, 9) * k, Color(Color("5a3a24"), alpha), 3.0 * k, true)
			var fl = sin(t * 8.0) * 1.5
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-7, 5) * k, c + Vector2(0, -12 + fl) * k, c + Vector2(7, 5) * k]), ink)
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-3.5, 5) * k, c + Vector2(0, -4 - fl) * k, c + Vector2(3.5, 5) * k]), Color(Color("f2c14e"), alpha))
		"boss":
			# Cara de oni
			ci.draw_circle(c + Vector2(0, 2) * k, 10.0 * k, ink)
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-8, -4) * k, c + Vector2(-3, -7) * k, c + Vector2(-10, -16) * k]), Color(Color("efe3c6"), alpha))
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(8, -4) * k, c + Vector2(3, -7) * k, c + Vector2(10, -16) * k]), Color(Color("efe3c6"), alpha))
			ci.draw_circle(c + Vector2(-4, 0) * k, 1.8 * k, Color(Color("ffd84a"), alpha))
			ci.draw_circle(c + Vector2(4, 0) * k, 1.8 * k, Color(Color("ffd84a"), alpha))
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-4, 6) * k, c + Vector2(-2, 6) * k, c + Vector2(-3, 9) * k]), Color(Color.WHITE, alpha))
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(2, 6) * k, c + Vector2(4, 6) * k, c + Vector2(3, 9) * k]), Color(Color.WHITE, alpha))
