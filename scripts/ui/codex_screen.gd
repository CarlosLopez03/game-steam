extends Control
## Enciclopedia: enemigos, jutsus, objetos y eventos descubiertos. Lo que aún no has visto
## sale como «???». A la izquierda la lista de la sección; a la derecha el detalle.
## Lo descubierto en la incursión guardada (aún sin terminar) se muestra marcado como pendiente:
## pasa al perfil, con su tinta, cuando la incursión termina.

signal closed

const CodexDB = preload("res://scripts/data/codex_db.gd")
const EnemyDB = preload("res://scripts/data/enemy_db.gd")
const SkillDB = preload("res://scripts/data/skill_db.gd")
const PlayerDB = preload("res://scripts/data/player_db.gd")
const ItemDB = preload("res://scripts/data/item_db.gd")
const EventDB = preload("res://scripts/data/event_db.gd")
const TagDB = preload("res://scripts/data/tag_db.gd")
const UITheme = preload("res://scripts/ui/ui_theme.gd")
const ArenaBG = preload("res://scripts/ui/arena_bg.gd")
const ItemView = preload("res://scripts/ui/item_view.gd")
const TagView = preload("res://scripts/ui/tag_view.gd")
const NinjaSprite = preload("res://scripts/ui/ninja_sprite.gd")

const LIST_W := 640.0
const DETAIL_W := 520.0
const UNKNOWN_COL := Color("5c5a72")
const PENDING_COL := Color("7fd0ff")
const INTENT_NAMES := {"attack": "Ataque", "debuff": "Debilita", "defend": "Defensa", "buff": "Apoyo",  # i18n
	"summon": "Invoca", "charge": "Carga", "wait": "Espera", "fog": "Niebla"}  # i18n

var section := "enemies"
var selected := ""
var seen: Dictionary = {}
var kills: Dictionary = {}
var pending: Dictionary = {}        # claves vistas solo en la incursión guardada
var pending_kills: Dictionary = {}  # vencidos en la incursión guardada

var _body: HBoxContainer
var _tabs: HBoxContainer
var _count_label: Label


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	seen = Save.codex_seen()
	kills = Save.codex_kills()
	_load_pending()
	var bg = ArenaBG.new()
	add_child(bg)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var dim = ColorRect.new()
	dim.color = Color(0.02, 0.02, 0.06, 0.6)
	add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var margin = MarginContainer.new()
	add_child(margin)
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right"]:
		margin.add_theme_constant_override("margin_" + side, 40)
	margin.add_theme_constant_override("margin_top", 22)
	margin.add_theme_constant_override("margin_bottom", 20)
	var vb = VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	margin.add_child(vb)

	var head = HBoxContainer.new()
	vb.add_child(head)
	var title = UITheme.label(tr("Enciclopedia"), 34, UITheme.GOLD, true)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	_count_label = UITheme.label("", 15, UITheme.MUTED)
	_count_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(_count_label)
	var back = Button.new()
	back.text = tr("Volver  (Esc)")
	back.custom_minimum_size = Vector2(160, 40)
	back.pressed.connect(func(): closed.emit())
	head.add_child(back)

	_tabs = HBoxContainer.new()
	_tabs.add_theme_constant_override("separation", 8)
	vb.add_child(_tabs)
	_body = HBoxContainer.new()
	_body.add_theme_constant_override("separation", 20)
	_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(_body)
	_build()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		closed.emit()


func _known(key: String) -> bool:
	return seen.has(key) or pending.has(key)


func _load_pending() -> void:
	var d = Save.load_run() if Save.has_run() else {}
	for k in d.get("codex_new", []):
		if not seen.has(String(k)):
			pending[String(k)] = true
	var pk = d.get("codex_kills", {})
	if typeof(pk) == TYPE_DICTIONARY:
		pending_kills = pk


func _count(sec: String) -> Array:
	var all = CodexDB.entries(sec)
	return [all.filter(func(k): return _known(k)).size(), all.size()]


func _build() -> void:
	for c in _tabs.get_children():
		c.queue_free()
	for c in _body.get_children():
		c.queue_free()
	var total := [0, 0]
	for sec in CodexDB.SECTIONS:
		var n = _count(sec)
		total[0] += n[0]
		total[1] += n[1]
		var b = Button.new()
		b.text = "%s  (%d / %d)" % [tr(CodexDB.SECTION_NAMES[sec]), n[0], n[1]]
		b.custom_minimum_size = Vector2(200, 38)
		b.toggle_mode = true
		b.button_pressed = sec == section
		b.pressed.connect(func():
			section = sec
			selected = ""
			_build())
		_tabs.add_child(b)
	_count_label.text = tr("Descubierto: %d / %d  ·  +%d de tinta por entrada nueva   ") % [total[0], total[1], CodexDB.TINTA_PER_ENTRY]
	var n_pending = pending.keys().filter(func(k): return CodexDB.is_entry(k)).size()
	if n_pending > 0:
		var pend_txt = tr("1 pendiente") if n_pending == 1 else tr("%d pendientes") % n_pending
		_count_label.text = tr("Descubierto: %d / %d  (%s)  ·  +%d de tinta por entrada nueva   ") % [total[0], total[1], pend_txt, CodexDB.TINTA_PER_ENTRY]

	var entries = CodexDB.entries(section)
	if selected == "" or not selected in entries:
		var first_known = entries.filter(func(k): return _known(k))
		selected = first_known[0] if not first_known.is_empty() else entries[0]

	# Lista
	var scroll = ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(LIST_W, 0)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_body.add_child(scroll)
	var list = VBoxContainer.new()
	list.add_theme_constant_override("separation", 10)
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(list)
	if section == "items":
		_group(list, tr("Piezas"), entries.filter(func(k): return CodexDB.kind(k) == "base"))
		_group(list, tr("Legendarios (trofeos de Kurogane)"), entries.filter(func(k): return CodexDB.kind(k) == "legend"))
		_group(list, tr("Efectos de equipo"), entries.filter(func(k): return CodexDB.kind(k) == "effect"), 2)
	else:
		_group(list, "", entries, 2 if section == "events" else 3)

	# Detalle
	var panel = PanelContainer.new()
	panel.custom_minimum_size = Vector2(DETAIL_W, 0)
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.add_theme_stylebox_override("panel", UITheme.box(UITheme.PANEL, UITheme.BORDER, 10, 2, 16))
	_body.add_child(panel)
	var dscroll = ScrollContainer.new()
	dscroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	panel.add_child(dscroll)
	var detail = VBoxContainer.new()
	detail.add_theme_constant_override("separation", 8)
	detail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dscroll.add_child(detail)
	if not _known(selected):
		_unknown_detail(detail)
		return
	if pending.has(selected):
		detail.add_child(_para("● " + tr("Nuevo · pendiente: lo viste en la incursión guardada. Se suma a la enciclopedia, con +%d de tinta, cuando la termines.") % CodexDB.TINTA_PER_ENTRY, PENDING_COL, 13))
	match CodexDB.kind(selected):
		"enemy":
			_enemy_detail(detail, CodexDB.id_of(selected))
		"skill":
			_skill_detail(detail, CodexDB.id_of(selected))
		"base":
			_base_detail(detail, CodexDB.id_of(selected))
		"legend":
			detail.add_child(ItemView.card(ItemDB.legendary(CodexDB.id_of(selected)), DETAIL_W - 40, tr("LEGENDARIO")))
			var owned = CodexDB.id_of(selected) in Save.owned_trophies()
			detail.add_child(_para(tr("Lo tienes en la sala de trofeos.") if owned else tr("Lo has visto, pero aún no está en tu sala de trofeos."), UITheme.GOOD if owned else UITheme.MUTED))
		"effect":
			_effect_detail(detail, CodexDB.id_of(selected))
		"event":
			_event_detail(detail, CodexDB.id_of(selected))


func _group(list: VBoxContainer, title: String, keys: Array, cols := 3) -> void:
	if title != "":
		list.add_child(UITheme.label(title, 15, UITheme.TEXT, true))
	var grid = GridContainer.new()
	grid.columns = cols
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 6)
	list.add_child(grid)
	var w = (LIST_W - 24 - 8 * (cols - 1)) / cols
	for k in keys:
		var b = Button.new()
		var known = _known(k)
		b.text = _short(tr(CodexDB.entry_name(k)), 42 if cols == 2 else 24) if known else "???"
		if pending.has(k):
			b.text = "● " + b.text
			b.tooltip_text = tr("Nuevo en la incursión guardada: se suma al terminarla.")
		b.custom_minimum_size = Vector2(w, 34)
		b.clip_text = true
		b.add_theme_font_size_override("font_size", 13)
		b.toggle_mode = true
		b.button_pressed = k == selected
		var col = _entry_color(k) if known else UNKNOWN_COL
		for s in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color"]:
			b.add_theme_color_override(s, col)
		b.pressed.connect(func():
			selected = k
			_build())
		grid.add_child(b)


func _short(text: String, n: int) -> String:
	text = text.replace("{v}", "X").replace("{p}", "…")
	return text if text.length() <= n else text.substr(0, n - 1) + "…"


func _entry_color(key: String) -> Color:
	var id = CodexDB.id_of(key)
	match CodexDB.kind(key):
		"enemy":
			var e = EnemyDB.ENEMIES[id]
			return UITheme.GOLD if e.get("boss", false) else (Color("ff9a6a") if e.get("elite", false) else UITheme.TEXT)
		"skill":
			return SkillDB.element_color(SkillDB.SKILLS[id].element).lightened(0.15)
		"legend":
			return Color(ItemDB.RARITIES.legendario.color)
		"effect":
			return Color("f0c674")
	return UITheme.TEXT


func _para(text: String, col := UITheme.TEXT, size := 14) -> Label:
	var l = UITheme.label(text, size, col)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(DETAIL_W - 40, 0)
	return l


func _unknown_detail(box: VBoxContainer) -> void:
	box.add_child(UITheme.label("???", 30, UNKNOWN_COL, true))
	var hint := ""
	match CodexDB.kind(selected):
		"enemy":
			hint = tr("Aún no te has cruzado con este enemigo.")
		"skill":
			hint = tr("Aún no has visto este jutsu.") + (" " + tr("Se desbloquea en la academia.") if SkillDB.SKILLS[CodexDB.id_of(selected)].get("academy", false) else "")
		"event":
			hint = tr("Aún no has llegado a este evento.")
		_:
			hint = tr("Aún no has encontrado este objeto.")
	box.add_child(_para(hint, UITheme.MUTED))


# --- Enemigos ---

func _enemy_detail(box: VBoxContainer, id: String) -> void:
	var e = EnemyDB.ENEMIES[id]
	var top = HBoxContainer.new()
	top.add_theme_constant_override("separation", 16)
	box.add_child(top)
	var holder = Control.new()
	holder.custom_minimum_size = Vector2(130, 150)
	top.add_child(holder)
	var spr = NinjaSprite.new()
	spr.look = e.look
	spr.base_color = Color(e.color)
	spr.facing = -1.0
	spr.size = Vector2(120, 220)
	var k = 0.62 if e.get("boss", false) else 0.72
	spr.scale = Vector2(k, k)
	spr.position = Vector2(65 - 60 * k, 150 - 220 * k)
	holder.add_child(spr)
	var info = VBoxContainer.new()
	info.add_theme_constant_override("separation", 4)
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(info)
	info.add_child(UITheme.label(tr(e.name), 22, _entry_color("enemy:" + id), true))
	var rank = tr("Jefe") if e.get("boss", false) else (tr("Élite") if e.get("elite", false) else tr("Común"))
	info.add_child(UITheme.label(rank + "  ·  " + tr("Pisos: %s") % CodexDB.enemy_floors(id), 13, UITheme.MUTED))
	info.add_child(UITheme.label(tr("Vida %d  ·  Esquiva %d%%  ·  Crítico %d%%") % [int(e.hp), int(round(e.dodge * 100)), int(round(e.crit * 100))], 14))
	if not (e.get("boss", false) or e.get("elite", false)):
		info.add_child(UITheme.label(tr("Más vida y daño en pisos altos."), 12, UITheme.MUTED))
	var extras: Array = []
	if e.get("stun_immune", false):
		extras.append(tr("No se puede aturdir"))
	if e.has("phases"):
		extras.append(tr("%d fases") % (e.phases.size() + 1))
	if e.has("awaken"):
		extras.append(tr("Puede aparecer despertado"))
	if not extras.is_empty():
		info.add_child(UITheme.label("  ·  ".join(extras), 13, Color("ff9a6a")))
	var vk = UITheme.label(tr("Vencidos: %d") % int(kills.get(id, 0)), 14, UITheme.GOLD, true)
	if int(pending_kills.get(id, 0)) > 0:
		var pk = int(pending_kills[id])
		vk.text += "  " + (tr("(+1 pendiente)") if pk == 1 else tr("(+%d pendientes)") % pk)
	info.add_child(vk)

	box.add_child(UITheme.label(tr("Movimientos"), 16, UITheme.TEXT, true))
	_move_rows(box, e.moves)
	# Fases: los movimientos cambian al bajar de vida (jefes) o si está despertado (élites)
	var phases: Array = e.get("phases", []).duplicate()
	if e.has("awaken"):
		phases.append(e.awaken)
	for ph in phases:
		var head = tr("Despertado, al %d%% de vida: %s") if e.has("awaken") else tr("Fase al %d%% de vida: %s")
		box.add_child(UITheme.label(head % [int(round(float(ph.at) * 100)), tr(ph.name)], 15, Color("ff9a6a"), true))
		_move_rows(box, ph.moves)


func _move_rows(box: Control, moves: Array) -> void:
	for m in moves:
		var row = HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		box.add_child(row)
		var it = String(m.get("intent", "attack"))
		var chip = UITheme.label(tr(INTENT_NAMES.get(it, it)), 12, Color(EnemyDB.INTENT_COLORS.get(it, "ffffff")), true)
		chip.custom_minimum_size = Vector2(74, 0)
		row.add_child(chip)
		var txt = "%s — %s" % [tr(m.name), _move_text(m)]
		var l = UITheme.label(txt, 13)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size = Vector2(DETAIL_W - 130, 0)
		row.add_child(l)


func _move_text(m: Dictionary) -> String:
	var parts: Array = []
	if m.has("power"):
		var who = tr("a todos") if String(m.get("target", "")) == "all_enemies" else ""
		parts.append((tr("%d de daño") % int(m.power)) + ((" ×%d" % int(m.hits)) if int(m.get("hits", 1)) > 1 else "") + ((" " + who) if who != "" else ""))
	for st in m.get("apply", {}):
		parts.append("%s %d" % [tr(SkillDB.STATUSES[st].name), int(m.apply[st])])
	for st in m.get("self_apply", {}):
		parts.append(tr("se pone %s %d") % [tr(SkillDB.STATUSES[st].name).to_lower(), int(m.self_apply[st])])
	if m.has("heal"):
		parts.append(tr("cura %d a sus aliados") % int(m.heal))
	if m.has("stun_chance"):
		parts.append(tr("%d%% de aturdir") % int(round(float(m.stun_chance) * 100)))
	if m.has("summon"):
		var who_n = tr(EnemyDB.ENEMIES[m.summon].name)
		if int(m.get("summon_count", 1)) > 1:
			who_n = "%d × %s" % [int(m.summon_count), who_n]
		parts.append(tr("llama a: %s") % who_n)
	if m.has("then"):
		parts.append(tr("el turno siguiente golpea fuerte"))
	if int(m.get("weight", 1)) == 0:
		parts.append(tr("solo tras cargar"))
	if parts.is_empty():
		parts.append(tr("no hace nada"))
	return ", ".join(parts)


# --- Jutsus ---

func _skill_detail(box: VBoxContainer, id: String) -> void:
	var s = SkillDB.SKILLS[id]
	var col = SkillDB.element_color(s.element)
	box.add_child(UITheme.label(tr(s.name), 24, col.lightened(0.15), true))
	var chakra = tr("Gratis") if s.cost == 0 else tr("%d chakra") % s.cost
	box.add_child(UITheme.label(tr("%s · %s · Recarga %d") % [tr(SkillDB.ELEMENTS[s.element].name), chakra, s.cd], 14, UITheme.MUTED))
	box.add_child(_para(tr(s.desc), UITheme.TEXT, 15))
	if s.get("upgradable", true):
		box.add_child(_para(tr("Mejora hasta el nivel %d: +30%% de daño y efectos por nivel.") % SkillDB.MAX_LEVEL, UITheme.GOOD, 13))
	var tags = TagDB.skill_tags(id)
	if not tags.is_empty():
		box.add_child(TagView.chips(tags))
	var where := ""
	var owner = SkillDB.owner_of(id)
	var starters: Array = []
	for cid in PlayerDB.ids():
		if id in PlayerDB.info(cid).skills:
			starters.append(tr(PlayerDB.info(cid).name))
	if owner != "":
		where = tr("Exclusivo de %s: solo le sale a este personaje, en recompensas, tienda y eventos.") % tr(PlayerDB.info(owner).name)
	elif s.get("ultimate", false):
		where = tr("Jutsu definitivo: puede salir en las recompensas desde el piso %d. Solo puedes llevar uno.") % (SkillDB.ULTIMATE_FROM_DEPTH + 1)
	elif not s.get("pool", true):
		where = tr("Lo tienes desde el principio de cada incursión.") if starters.size() == PlayerDB.ids().size() \
			else tr("Jutsu inicial de %s.") % ", ".join(starters)
	elif s.get("academy", false):
		where = tr("Jutsu de la academia: sale en recompensas, tienda y eventos cuando lo desbloqueas con tinta.") + "  " + \
			(tr("(Desbloqueado)") if id in Save.unlocked_skills() else tr("(Bloqueado)"))
	else:
		where = tr("Sale en recompensas de combate, en la tienda y en algunos eventos.")
	box.add_child(_para(where, UITheme.MUTED, 13))


# --- Objetos ---

func _base_detail(box: VBoxContainer, id: String) -> void:
	var b = ItemDB.BASES[id]
	box.add_child(UITheme.label(tr(b.name), 24, UITheme.TEXT, true))
	box.add_child(UITheme.label(tr(ItemDB.SLOT_NAMES[b.slot]), 14, UITheme.MUTED))
	var main_stat = tr(ItemDB.STAT_NAMES[b.main])
	box.add_child(_para(tr("Siempre da %s.") % main_stat))
	if b.has("pref"):
		box.add_child(_para(tr("Suele llevar también %s.") % tr(ItemDB.STAT_NAMES[b.pref]), UITheme.MUTED))
	box.add_child(_para(tr("Puede salir de cualquier rareza: común, raro, épico o legendario. A más rareza, más estadísticas y más probabilidad de efecto."), UITheme.MUTED, 13))


func _effect_detail(box: VBoxContainer, id: String) -> void:
	var e = ItemDB.EFFECTS[id]
	var params: Array = e.get("params", [])
	var sample = {"effect": {"id": id, "param": params[0] if not params.is_empty() else "", "value": float(e.get("base", 1))}}
	box.add_child(UITheme.label(tr("Efecto de equipo"), 14, UITheme.MUTED))
	box.add_child(_para(ItemDB.effect_text(sample), Color("f0c674"), 18))
	if not params.is_empty():
		var names = params.map(func(p): return tr(SkillDB.STATUSES[p].name) if SkillDB.STATUSES.has(p) else (tr(SkillDB.ELEMENTS[p].name) if SkillDB.ELEMENTS.has(p) else p))
		box.add_child(_para(tr("Variantes: %s.") % ", ".join(names), UITheme.MUTED, 13))
	box.add_child(_para(tr("En: %s.") % ", ".join(e.slots.map(func(s): return tr(ItemDB.SLOT_NAMES[s]).to_lower())), UITheme.MUTED, 13))
	if e.has("base"):
		box.add_child(_para(tr("El valor sube con la rareza (este es el de un objeto raro)."), UITheme.MUTED, 13))
	sample["stats"] = {}
	sample["slot"] = e.slots[0]
	var tags = TagDB.item_tags(sample)
	if not tags.is_empty():
		box.add_child(TagView.chips(tags))


# --- Eventos ---

func _event_detail(box: VBoxContainer, id: String) -> void:
	var ev = EventDB.EVENTS[id]
	box.add_child(UITheme.label(tr(ev.title), 22, UITheme.GOLD, true))
	box.add_child(_para(tr(ev.text), UITheme.TEXT, 13))
	for i in ev.options.size():
		var opt = ev.options[i]
		box.add_child(UITheme.label("» " + tr(opt.text), 15, UITheme.TEXT, true))
		box.add_child(_para(tr(opt.hint), UITheme.MUTED, 12))
		for j in opt.outcomes.size():
			var seen_it = _known(CodexDB.outcome_key(id, i, j))   # también los de la incursión guardada
			var l = _para(("  ✓ " + tr(opt.outcomes[j].text)) if seen_it else ("  " + tr("Resultado sin ver")), UITheme.GOOD if seen_it else UNKNOWN_COL, 12)
			box.add_child(l)
