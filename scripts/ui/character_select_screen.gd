extends Control
## Elegir personaje antes de una incursión nueva (desde el título o la aldea).
## Los bloqueados se ven en sombra con su condición. La elección se guarda en el perfil.
## Debajo de cada personaje se elige su skin (ver skin_db.gd); las que faltan salen en sombra con su reto.

signal chosen(id: String)
signal back

const UITheme = preload("res://scripts/ui/ui_theme.gd")
const ArenaBG = preload("res://scripts/ui/arena_bg.gd")
const NinjaSprite = preload("res://scripts/ui/ninja_sprite.gd")
const PlayerDB = preload("res://scripts/data/player_db.gd")
const SkillDB = preload("res://scripts/data/skill_db.gd")
const CompanionDB = preload("res://scripts/data/companion_db.gd")
const SkinDB = preload("res://scripts/data/skin_db.gd")
const SealDB = preload("res://scripts/data/seal_db.gd")
const SeedDB = preload("res://scripts/data/seed_db.gd")

const CARD_W := 372

var auto_pick := false
var selected := ""
var _cards := {}
var _sprites := {}    # personaje -> su dibujo grande (cambia con la skin)
var _thumbs := {}     # personaje -> {skin: panel de la miniatura}
var _start: Button
var _seal_row: HBoxContainer   # ‹ Sello N › del personaje elegido
var _seal_l: Label
var _seal_rules: Label
var _seal_prev: Button
var _seal_next: Button
var _titles := {}             # personaje -> etiqueta del título (se ve en el elegido)
var _seed_edit: LineEdit       # semilla opcional (vacía = al azar)
var seed_value := 0            # la semilla válida escrita (0 = al azar); main la lee al elegir
var _done := false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bg = ArenaBG.new()
	add_child(bg)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var dim = ColorRect.new()
	dim.color = Color(0.03, 0.02, 0.06, 0.72)
	add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var center = CenterContainer.new()
	add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var vb = VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	center.add_child(vb)

	var title = UITheme.label(tr("Elige tu ninja"), 32, UITheme.GOLD, true)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(title)

	var row = HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 16)
	vb.add_child(row)
	selected = Save.selected_character()
	for id in PlayerDB.ids():
		var card = _card(id)
		_cards[id] = card
		row.add_child(card)

	# Reglas del sello elegido y espíritu que llevas (una línea)
	_seal_rules = UITheme.label("", 13, UITheme.MUTED)
	_seal_rules.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_seal_rules.custom_minimum_size = Vector2(CARD_W * 3 - 40, 0)
	_seal_rules.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(_seal_rules)

	# Abajo: ‹ Sello N › (dificultad voluntaria del personaje elegido), Volver y Empezar
	var buttons = HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override("separation", 16)
	vb.add_child(buttons)
	_seal_row = HBoxContainer.new()
	_seal_row.add_theme_constant_override("separation", 4)
	buttons.add_child(_seal_row)
	_seal_prev = Button.new()
	_seal_prev.text = "‹"
	_seal_prev.custom_minimum_size = Vector2(36, 44)
	_seal_prev.pressed.connect(func(): _change_seal(-1))
	_seal_row.add_child(_seal_prev)
	_seal_l = UITheme.label("", 18, Color("ff8a8a"), true)
	_seal_l.custom_minimum_size = Vector2(110, 0)
	_seal_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_seal_l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_seal_row.add_child(_seal_l)
	_seal_next = Button.new()
	_seal_next.text = "›"
	_seal_next.custom_minimum_size = Vector2(36, 44)
	_seal_next.pressed.connect(func(): _change_seal(1))
	_seal_row.add_child(_seal_next)
	_seed_edit = LineEdit.new()
	_seed_edit.placeholder_text = tr("Semilla (opcional)")
	_seed_edit.custom_minimum_size = Vector2(170, 44)
	_seed_edit.max_length = 12
	_seed_edit.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_seed_edit.tooltip_text = tr("Pega el código de una incursión (p. ej. K7QM-2XRA) para jugarla. Vacío: al azar.")
	_seed_edit.text_changed.connect(func(_t): _refresh_seal())
	_seed_edit.text_submitted.connect(func(_t): _confirm())
	buttons.add_child(_seed_edit)
	var b_back = Button.new()
	b_back.text = tr("Volver")
	b_back.custom_minimum_size = Vector2(150, 44)
	b_back.pressed.connect(func(): if not _done: back.emit())
	buttons.add_child(b_back)
	_start = Button.new()
	_start.custom_minimum_size = Vector2(270, 44)
	_start.pressed.connect(_confirm)
	buttons.add_child(_start)
	_refresh()
	_start.grab_focus()

	if auto_pick:
		await get_tree().create_timer(0.6).timeout
		_confirm()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and not _done:
		get_viewport().set_input_as_handled()
		back.emit()


func _card(id: String) -> Control:
	var c: Dictionary = PlayerDB.info(id)
	var open = Save.character_unlocked(id)
	var panel = PanelContainer.new()
	panel.custom_minimum_size = Vector2(CARD_W, 0)
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	var vb = VBoxContainer.new()
	vb.add_theme_constant_override("separation", 5)
	panel.add_child(vb)

	var spr = NinjaSprite.new()
	spr.look = c.look
	spr.base_color = Color(c.color)
	spr.custom_minimum_size = Vector2(0, 122)
	spr.scale_override = 0.72
	_sprites[id] = spr
	if not open:
		spr.modulate = Color(0.08, 0.07, 0.12, 0.9)   # silueta en sombra
	vb.add_child(spr)

	var col = UITheme.GOLD if open else UITheme.MUTED
	var head = HBoxContainer.new()
	vb.add_child(head)
	head.add_theme_constant_override("separation", 8)
	var name_l = UITheme.label(tr(c.name), 24, col, true)
	head.add_child(name_l)
	var title_l = UITheme.label("", 13, UITheme.GOLD)   # título del tablón (solo en el elegido)
	title_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	title_l.clip_text = true
	title_l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	head.add_child(title_l)
	_titles[id] = title_l
	head.add_child(UITheme.label(tr(c.title), 14, UITheme.MUTED))

	if not open:
		var lock = UITheme.label("🔒 " + tr(c.unlock.text), 16, UITheme.TEXT, true)
		lock.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lock.custom_minimum_size = Vector2(CARD_W - 32, 0)
		vb.add_child(lock)
		var hint = _para(tr("Se desbloquea para siempre en cuanto lo consigas con cualquier personaje."), UITheme.MUTED, 13)
		vb.add_child(hint)
		return panel

	vb.add_child(_para(tr(c.desc), UITheme.TEXT, 14))
	vb.add_child(_para(tr("Vida %d · Chakra %d · Poder ×%s · Crítico %d%% · Esquiva %d%%") % [
		c.hp, c.chakra, String.num(c.power, 2).replace(".", ","), int(round(c.crit * 100)), int(round(c.dodge * 100))], UITheme.MUTED, 13))
	var ps: Dictionary = PlayerDB.PASSIVES[c.passive]
	vb.add_child(_para("[%s] %s" % [tr(ps.name), tr(ps.desc)], Color("7fe0a0"), 13))
	vb.add_child(_para(tr("Empieza con: %s") % ", ".join(c.skills.map(func(sid): return tr(SkillDB.SKILLS[sid].name))), UITheme.TEXT, 13))
	vb.add_child(_para(tr("Exclusivos: %s") % ", ".join(SkillDB.exclusive_skills(id).map(func(sid): return tr(SkillDB.SKILLS[sid].name))), UITheme.GOLD, 13))
	var st = Save.character_stats(id)
	var stl = tr("Incursiones %d · Victorias %d · Mejor piso %d") % [st.runs, st.wins, st.best_floor]
	if st.best_seal >= 1:
		stl += "  ·  " + tr("Sello ganado %d") % st.best_seal
	vb.add_child(_para(stl, UITheme.MUTED, 12))
	vb.add_child(_skin_row(id, c))
	panel.gui_input.connect(func(ev):
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			selected = id
			Sfx.play("click", 0.05, -6.0)
			_refresh())
	return panel


## Fila de miniaturas: la de siempre y sus skins. Las que faltan, en sombra con su reto.
const THUMB_W := 92   # cabe «🔒 Víbora de jade» sin cortarse (con 72 salía «…»)
func _skin_row(id: String, c: Dictionary) -> Control:
	var box = VBoxContainer.new()
	box.add_theme_constant_override("separation", 3)
	var row = HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	box.add_child(row)
	_thumbs[id] = {}
	var locked: Array = []
	for sid in [""] + SkinDB.of(id):
		var owned = sid == "" or Save.skin_owned(sid)
		var name = tr("De siempre") if sid == "" else tr(SkinDB.info(sid).name)
		var th = PanelContainer.new()
		th.mouse_filter = Control.MOUSE_FILTER_STOP
		th.tooltip_text = name if owned else name + "\n🔒 " + tr(SkinDB.info(sid).unlock.text)
		if owned:
			th.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		var tv = VBoxContainer.new()
		tv.add_theme_constant_override("separation", 0)
		th.add_child(tv)
		var holder = Control.new()   # no es un contenedor: deja escalar el dibujo
		holder.custom_minimum_size = Vector2(THUMB_W, 64)
		holder.clip_contents = true
		tv.add_child(holder)
		var spr = NinjaSprite.new()
		spr.look = c.look
		SkinDB.apply(spr, sid, Color(c.color))
		spr.size = Vector2(180, 230)
		spr.scale = Vector2(0.3, 0.3)
		spr.position = Vector2((THUMB_W - 180 * 0.3) * 0.5, 64 - 230 * 0.3)
		if not owned:
			spr.modulate = Color(0.32, 0.35, 0.48, 0.95)   # silueta
		holder.add_child(spr)
		var nl = UITheme.label(name if owned else "🔒 " + name, 11, UITheme.TEXT if owned else UITheme.MUTED)
		nl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		nl.custom_minimum_size = Vector2(THUMB_W, 0)
		nl.clip_text = true
		nl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		tv.add_child(nl)
		if owned:
			th.gui_input.connect(func(ev):
				if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
					Save.set_skin(id, sid)
					selected = id
					Sfx.play("click", 0.05, -6.0)
					_refresh())
		elif String(SkinDB.info(sid).unlock.kind) != "logro":   # las de logro: en el tablón y en su miniatura
			locked.append(sid)
		_thumbs[id][sid] = th
		row.add_child(th)
	for sid in locked:
		box.add_child(_para("🔒 %s: %s" % [tr(SkinDB.info(sid).name), tr(SkinDB.info(sid).unlock.text)], UITheme.MUTED, 11))
	return box


func _para(text: String, col: Color, size: int) -> Label:
	var l = UITheme.label(text, size, col)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(CARD_W - 32, 0)
	return l


func _refresh() -> void:
	for id in _cards:
		var open = Save.character_unlocked(id)
		var border = UITheme.GOLD if id == selected else (UITheme.BORDER if open else UITheme.BORDER.darkened(0.4))
		_cards[id].add_theme_stylebox_override("panel", UITheme.box(UITheme.PANEL, border, 12, 3 if id == selected else 2, 16))
		if not open:
			continue
		_titles[id].text = ("«%s»" % Save.title_text()) if id == selected and Save.title_id() != "" else ""
		var cur = Save.selected_skin(id)
		SkinDB.apply(_sprites[id], cur, Color(PlayerDB.info(id).color))
		for sid in _thumbs.get(id, {}):
			var on = sid == cur
			_thumbs[id][sid].add_theme_stylebox_override("panel", UITheme.box(UITheme.PANEL.lightened(0.04), UITheme.GOLD if on else UITheme.BORDER.darkened(0.2), 6, 2, 3))
	_start.text = tr("Empezar con %s") % tr(PlayerDB.info(selected).name)
	_refresh_seal()


func _change_seal(d: int) -> void:
	var lv = clampi(Save.selected_seal(selected) + d, 0, Save.seal_open(selected))
	if Save.set_seal(selected, lv):
		Sfx.play("click", 0.05, -6.0)
	_refresh_seal()


func _refresh_seal() -> void:
	if _seal_l == null:
		return
	_seal_rules.remove_theme_color_override("font_color")
	_seal_rules.tooltip_text = ""
	_refresh_seal_rules()
	_apply_seed_note()


## Semilla escrita: si no vale, se avisa y no se puede empezar; si vale, se avisa de que es de práctica.
func _apply_seed_note() -> void:
	var typed = _seed_edit.text.strip_edges() if _seed_edit else ""
	seed_value = maxi(0, SeedDB.decode(typed))
	_start.disabled = typed != "" and seed_value == 0
	if typed == "":
		return
	_seal_rules.add_theme_color_override("font_color", Color("ffb86b") if seed_value > 0 else Color("ff8a8a"))
	if seed_value == 0:
		_seal_rules.text = tr("Esa semilla no es válida: son 8 letras y números, como K7QM-2XRA.")
	else:
		_seal_rules.text = tr("Semilla %s: incursión de práctica. Cuenta para las estadísticas y la enciclopedia, pero no da recursos, trofeos ni desbloqueos.") % SeedDB.encode(seed_value)


## Sello: botones ‹ › y la línea con sus reglas.
func _refresh_seal_rules() -> void:
	var open = Save.seal_open(selected)
	var lv = Save.selected_seal(selected)
	_seal_prev.disabled = lv <= 0
	_seal_next.disabled = lv >= open
	var comp = Save.selected_companion()
	var tail = "   ·   " + tr("Espíritu: %s") % (tr(CompanionDB.info(comp).name) if comp != "" else tr("ninguno"))
	if open == 0:
		_seal_l.text = tr("Sin sello")
		_seal_rules.text = tr("Gana una incursión con %s para abrir los Sellos: más dificultad a cambio de más recursos.") % tr(PlayerDB.info(selected).name) + tail
		return
	_seal_l.text = tr("Sello %d") % lv if lv > 0 else tr("Sin sello")
	if lv == 0:
		_seal_rules.text = tr("Dificultad normal. Tienes abiertos hasta el Sello %d.") % open + tail
	else:
		var r = SealDB.rules(lv).map(func(x): return tr(x.text))
		var head = r[-1] if lv == 1 else tr("%s, y las %d reglas anteriores") % [r[-1], lv - 1]
		_seal_rules.text = head + ".  " + tr("Recursos +%d%%.") % int(round(SealDB.reward(lv) * 100)) + tail
		_seal_rules.tooltip_text = "\n".join(r.map(func(x): return "· " + x))
		_seal_rules.mouse_filter = Control.MOUSE_FILTER_STOP


func _confirm() -> void:
	if _done or _start.disabled:   # semilla no válida
		return
	_done = true
	Save.set_character(selected)
	chosen.emit(selected)
