extends Control
## La aldea: aquí se gastan los recursos que se conservan entre incursiones.
## Edificios (pestañas): herrería (mejorar el equipo inicial), sala de trofeos (llevar un trofeo)
## academia (desbloquear jutsus nuevos con tinta), dojo (practicar contra muñecos) y espíritus
## (elegir o comprar el espíritu acompañante) y tablón (misiones, logros y títulos).

signal back_pressed
signal start_pressed
signal continue_pressed   # hay una incursión guardada
signal dojo_pressed
signal codex_pressed

const UITheme = preload("res://scripts/ui/ui_theme.gd")
const ArenaBG = preload("res://scripts/ui/arena_bg.gd")
const ItemView = preload("res://scripts/ui/item_view.gd")
const ItemDB = preload("res://scripts/data/item_db.gd")
const VillageDB = preload("res://scripts/data/village_db.gd")
const SkillDB = preload("res://scripts/data/skill_db.gd")
const TagDB = preload("res://scripts/data/tag_db.gd")
const TagView = preload("res://scripts/ui/tag_view.gd")
const VillageView = preload("res://scripts/ui/village_view.gd")
const CompanionSprite = preload("res://scripts/ui/companion_sprite.gd")
const CompanionDB = preload("res://scripts/data/companion_db.gd")
const AchievementDB = preload("res://scripts/data/achievement_db.gd")
const PlayerDB = preload("res://scripts/data/player_db.gd")

const COL_W := 300.0
const PANO_H := 196.0          # alto del panorama de la aldea

var _root: VBoxContainer
var _view: Control            # panorama (village_view.gd)
var _head: HBoxContainer      # título y recursos, encima del panorama
var _confirm_reset := ""   # pieza ("arma"…) o "academy" esperando el segundo clic de Reiniciar
var tab := "forge"            # "forge" | "trophies" | "academy" | "dojo" | "spirits"
var _sel_trophy := ""         # trofeo seleccionado en la sala
var _group := "progreso"      # grupo de logros a la vista en el tablón
var _fresh: Array = []         # logros dados al entrar (progreso de antes): se avisan en el tablón
var _notice := ""             # aviso de un logro conseguido aquí mismo (se ve una vez, bajo las pestañas)
var _dojo_scroll := 0          # posición de la lista del dojo (se conserva al elegir un jutsu)


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bg = ArenaBG.new()
	add_child(bg)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var dim = ColorRect.new()
	dim.color = Color(0.02, 0.02, 0.06, 0.7)
	add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	# Panorama arriba (los edificios se pueden pulsar) y el título encima del cielo
	_view = VillageView.new()
	add_child(_view)
	_view.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_view.offset_bottom = PANO_H
	_view.building_pressed.connect(func(t): tab = t; _confirm_reset = ""; _build())
	var hm = MarginContainer.new()
	add_child(hm)
	hm.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	hm.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side in ["left", "right"]:
		hm.add_theme_constant_override("margin_" + side, 24)
	hm.add_theme_constant_override("margin_top", 8)
	_head = HBoxContainer.new()
	_head.add_theme_constant_override("separation", 24)
	_head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hm.add_child(_head)
	# Menús debajo
	var center = CenterContainer.new()
	add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.offset_top = PANO_H + 4
	center.offset_bottom = -8
	_root = VBoxContainer.new()
	_root.add_theme_constant_override("separation", 8)
	center.add_child(_root)
	_fresh = Save.check_achievements()   # perfiles antiguos o logros de la aldea (forja, academia…)
	_build()


func _build() -> void:
	for c in _root.get_children() + _head.get_children():
		c.queue_free()
	var lv = Save.forge_levels()
	_view.set_state(int(lv.arma) + int(lv.armadura) + int(lv.accesorio) - 3, Save.owned_trophies(),
		Save.carried_trophy(), Save.unlocked_skills(), tab, Save.owned_companions().size(), Save.selected_companion(),
		Save.missions().map(func(m): return AchievementDB.mission_done(m)), Save.adornos())

	# Cabecera (sobre el cielo del panorama): título y recursos
	var head = _head
	var title = UITheme.label(tr("La aldea"), 34, UITheme.GOLD, true)
	title.add_theme_constant_override("outline_size", 8)
	title.add_theme_color_override("font_outline_color", Color("140c18"))
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	var res = Save.resources()
	for id in VillageDB.ORDER:
		var l = UITheme.label("%d %s" % [int(res.get(id, 0)), VillageDB.resource_name(id).to_lower()], 20, VillageDB.resource_color(id), true)
		l.add_theme_constant_override("outline_size", 6)
		l.add_theme_color_override("font_outline_color", Color("140c18"))
		l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		l.tooltip_text = tr(VillageDB.RESOURCES[id].desc)
		l.mouse_filter = Control.MOUSE_FILTER_STOP
		head.add_child(l)
	var bonus = VillageDB.streak_bonus(Save.loss_streak())
	if bonus > 0.0:
		var sl = UITheme.label(tr("Apoyo +%d%%") % int(round(bonus * 100)), 18, UITheme.GOOD, true)
		sl.add_theme_constant_override("outline_size", 6)
		sl.add_theme_color_override("font_outline_color", Color("140c18"))
		sl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		sl.tooltip_text = tr("Apoyo de la aldea: tu próxima incursión dará un %d%% más de acero y tinta por tus derrotas seguidas. Se reinicia al ganar.") % int(round(bonus * 100))
		sl.mouse_filter = Control.MOUSE_FILTER_STOP
		head.add_child(sl)

	# Pestañas de los edificios
	var tabs = HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 8)
	_root.add_child(tabs)
	for t in [["forge", tr("Herrería")], ["trophies", tr("Sala de trofeos  (%d / %d)") % [Save.owned_trophies().size(), ItemDB.LEGENDARIES.size()]],
			["academy", tr("Academia  (%d / %d)") % [Save.unlocked_skills().size(), SkillDB.academy_skills().size()]],
			["dojo", tr("Dojo")], ["board", tr("Tablón  (%d / %d)") % [Save.achievements().size(), AchievementDB.ids().size()] + ("  ★" if Save.missions_ready() > 0 else "")],
			["spirits", tr("Espíritus  (%d / %d)") % [Save.owned_companions().size(), CompanionDB.ids().size()]]]:
		var b = Button.new()
		b.text = t[1]
		b.toggle_mode = true
		b.button_pressed = tab == t[0]
		b.custom_minimum_size = Vector2(0, 38)
		b.add_theme_font_size_override("font_size", 15)
		b.pressed.connect(func(): tab = t[0]; _confirm_reset = ""; _build())
		tabs.add_child(b)
	if _notice != "":
		var nl = UITheme.label(_notice, 15, UITheme.GOLD, true)
		nl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_root.add_child(nl)
		_notice = ""
	if tab == "trophies":
		_trophy_room()
	elif tab == "academy":
		_academy()
	elif tab == "spirits":
		_spirits()
	elif tab == "board":
		_board()
	elif tab == "dojo":
		_dojo()   # tiene su propia fila de botones
		return
	else:
		_forge()
	_bottom()


## Logros que se acaban de cumplir con una compra en la aldea (herrería, academia, espíritus).
func _restore_scroll(scroll: ScrollContainer, v: int) -> void:
	if is_instance_valid(scroll):
		scroll.scroll_vertical = v


func _check_new() -> void:
	var new = Save.check_achievements()
	if new.is_empty():
		return
	_fresh.append_array(new)
	var a = AchievementDB.info(new[0])
	_notice = tr("¡Logro: %s! Título «%s».") % [tr(a.name), tr(a.title)]
	if new.size() > 1:
		_notice += "  ·  " + tr("y %d más en el tablón") % (new.size() - 1)
	Sfx.play("pick")


func _forge() -> void:
	var desc = UITheme.label(tr("Mejora con acero el equipo con el que empiezas cada incursión (si lo pierdes, vuelve a la siguiente)."), 14, UITheme.MUTED)
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.custom_minimum_size = Vector2(COL_W * 3 + 48, 0)
	_root.add_child(desc)
	var row = HBoxContainer.new()
	row.add_theme_constant_override("separation", 24)
	_root.add_child(row)
	var levels = Save.forge_levels()
	for slot in ItemDB.SLOTS:
		row.add_child(_forge_column(slot, int(levels[slot])))


func _bottom() -> void:
	if Save.read_only:
		var ro = UITheme.label(Save.notice, 13, Color("ff8a8a"))
		ro.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		ro.custom_minimum_size = Vector2(COL_W * 3 + 48, 0)
		_root.add_child(ro)

	# Botones
	var buttons = HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 16)
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	_root.add_child(buttons)
	var back = Button.new()
	back.text = tr("Volver")
	back.custom_minimum_size = Vector2(220, 44)
	back.pressed.connect(func(): back_pressed.emit())
	buttons.add_child(back)
	var codex = Button.new()
	codex.text = tr("Enciclopedia")
	codex.custom_minimum_size = Vector2(200, 44)
	codex.pressed.connect(func(): codex_pressed.emit())
	buttons.add_child(codex)
	var start = Button.new()
	start.custom_minimum_size = Vector2(260, 44)
	if Save.has_run():
		start.text = tr("Continuar incursión")
		start.pressed.connect(func(): continue_pressed.emit())
	else:
		start.text = tr("Nueva incursión")
		start.pressed.connect(func(): start_pressed.emit())
	buttons.add_child(start)


func _forge_column(slot: String, level: int) -> Control:
	var col = VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	col.custom_minimum_size = Vector2(COL_W, 0)
	var item = VillageDB.forge_item(slot, level)
	col.add_child(ItemView.card(item, COL_W, tr("Nivel %d de %d") % [level, VillageDB.FORGE_MAX]))

	var next_box = VBoxContainer.new()
	next_box.add_theme_constant_override("separation", 4)
	next_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(next_box)
	var btn = Button.new()
	btn.custom_minimum_size = Vector2(COL_W, 44)
	if level >= VillageDB.FORGE_MAX:
		next_box.add_child(UITheme.label(tr("Nivel máximo: esta pieza ya no se puede mejorar."), 14, UITheme.MUTED))
		btn.text = tr("Nivel máximo")
		btn.disabled = true
	else:
		var next = VillageDB.forge_item(slot, level + 1)
		next_box.add_child(UITheme.label(tr("Al subir a nivel %d:") % (level + 1), 14, UITheme.GOLD, true))
		if next.rarity != item.rarity:
			var rc = ItemDB.rarity_color(next)
			next_box.add_child(UITheme.label("▲ " + tr("Pasa a %s") % tr(ItemDB.RARITIES[next.rarity].name), 14, rc, true))
		for r in ItemView.compare_rows(next, item, 14):
			next_box.add_child(r)
		if next.has("effect") and ItemDB.effect_text(next) != ItemDB.effect_text(item):
			next_box.add_child(ItemView.effect_label(ItemDB.effect_text(next), 13, COL_W - 10))
		var cost = VillageDB.forge_cost(level)
		var have = int(Save.resources().get("acero", 0))
		if have >= cost:
			btn.text = tr("Mejorar  ·  %d de acero") % cost
		else:
			btn.text = tr("Te falta acero (%d de %d)") % [have, cost]
			btn.disabled = true
		if Save.read_only:
			btn.disabled = true
		btn.pressed.connect(_on_upgrade.bind(slot))
	var brow = HBoxContainer.new()
	brow.add_theme_constant_override("separation", 6)
	col.add_child(brow)
	btn.custom_minimum_size = Vector2(0, 44)
	btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	brow.add_child(btn)
	if level > 1:
		brow.add_child(_reset_button(slot, VillageDB.forge_refund(level), "acero"))
	return col


## Botón de reinicio con confirmación: el primer clic pregunta, el segundo devuelve los recursos.
func _reset_button(what: String, refund: int, res: String) -> Button:
	var b = Button.new()
	var asking = _confirm_reset == what
	var rname = tr(VillageDB.RESOURCES[res].name).to_lower()
	b.text = (tr("¿+%d de %s?") % [refund, rname]) if asking else tr("Reiniciar")
	b.custom_minimum_size = Vector2(124, 44)
	b.tooltip_text = tr("Vuelve al principio y recuperas todo lo gastado: %d de %s.") % [refund, rname]
	if asking:
		b.add_theme_color_override("font_color", VillageDB.resource_color(res))
	b.disabled = Save.read_only
	b.pressed.connect(_on_reset.bind(what))
	return b


func _on_reset(what: String) -> void:
	if _confirm_reset != what:
		_confirm_reset = what
		_build()
		return
	_confirm_reset = ""
	var got = Save.academy_reset() if what == "academy" else Save.forge_reset(what)
	if got > 0:
		Sfx.play("coin", 0.03)
	_build()


func _on_upgrade(slot: String) -> void:
	_confirm_reset = ""
	if Save.forge_upgrade(slot):
		Sfx.play("coin", 0.03)
		_check_new()
		_build()


# --- Sala de trofeos ---------------------------------------------------------------------

func _trophy_room() -> void:
	var owned = Save.owned_trophies()
	var carry = Save.carried_trophy()
	if _sel_trophy == "" or not ItemDB.LEGENDARIES.has(_sel_trophy):
		_sel_trophy = carry if carry != "" else (owned[0] if not owned.is_empty() else ItemDB.LEGENDARIES.keys()[0])
	var desc = UITheme.label(tr("Kurogane solo suelta trofeos que aún no tienes. Lleva uno: va en su ranura, a mitad de estadísticas y con su efecto entero."), 14, UITheme.MUTED)
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.custom_minimum_size = Vector2(COL_W * 3 + 48, 0)
	_root.add_child(desc)

	var row = HBoxContainer.new()
	row.add_theme_constant_override("separation", 24)
	_root.add_child(row)
	# Lista de los 6 trofeos
	var list = VBoxContainer.new()
	list.add_theme_constant_override("separation", 6)
	list.custom_minimum_size = Vector2(380, 0)
	row.add_child(list)
	for lid in ItemDB.LEGENDARIES:
		var l = ItemDB.LEGENDARIES[lid]
		var b = Button.new()
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.custom_minimum_size = Vector2(380, 42)
		b.toggle_mode = true
		b.button_pressed = lid == _sel_trophy
		var slot_name = tr(ItemDB.SLOT_NAMES[l.slot])
		if lid in owned:
			b.text = "%s  ·  %s" % [tr(l.name), slot_name] + ("   ◆ " + tr("Lo llevas") if lid == carry else "")
			for k in ["font_color", "font_pressed_color", "font_hover_color", "font_hover_pressed_color", "font_focus_color"]:
				b.add_theme_color_override(k, Color(ItemDB.RARITIES.legendario.color))
		else:
			b.text = "???  ·  %s  ·  %s" % [slot_name, tr("sin descubrir")]
		b.pressed.connect(func(): _sel_trophy = lid; _build())
		list.add_child(b)

	# Detalle del seleccionado
	var right = VBoxContainer.new()
	right.add_theme_constant_override("separation", 10)
	right.custom_minimum_size = Vector2(COL_W * 3 + 48 - 380 - 24, 0)
	row.add_child(right)
	if _sel_trophy in owned:
		right.add_child(ItemView.card(VillageDB.weakened_trophy(_sel_trophy), 340, tr("Si lo llevas (estadísticas a la mitad)")))
		var full = ItemDB.legendary(_sel_trophy)
		var fl = UITheme.label(tr("Completo: %s") % ", ".join(ItemDB.stat_lines(full.stats)), 13, UITheme.MUTED)
		fl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		fl.custom_minimum_size = Vector2(500, 0)
		right.add_child(fl)
		var cost = UITheme.label("⚠ " + tr("Precio: %s.") % VillageDB.cost_text(), 14, Color("ff8a8a"), true)
		cost.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		cost.custom_minimum_size = Vector2(500, 0)
		right.add_child(cost)
		var rt = VillageDB.reward_text()
		var prize = UITheme.label("★ " + tr("Premio: %s.") % (rt.left(1).to_lower() + rt.substr(1)), 14, UITheme.GOLD, true)
		prize.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		prize.custom_minimum_size = Vector2(500, 0)
		right.add_child(prize)
		var btn = Button.new()
		btn.custom_minimum_size = Vector2(340, 44)
		btn.disabled = Save.read_only
		if _sel_trophy == carry:
			btn.text = tr("Dejarlo en la sala")
			btn.pressed.connect(func(): Save.set_carried_trophy(""); _build())
		else:
			btn.text = tr("Llevarlo en la próxima incursión")
			btn.pressed.connect(func(): Save.set_carried_trophy(_sel_trophy); Sfx.play("coin", 0.03); _build())
		right.add_child(btn)
	else:
		var panel = PanelContainer.new()
		panel.add_theme_stylebox_override("panel", UITheme.box(Color("12142a"), UITheme.BORDER, 10, 2, 14))
		panel.custom_minimum_size = Vector2(340, 0)
		var pv = VBoxContainer.new()
		panel.add_child(pv)
		pv.add_child(UITheme.label(tr("Sin descubrir"), 19, UITheme.MUTED, true))
		var h = UITheme.label(tr("Vence a Kurogane para conseguir un trofeo que aún no tengas."), 14, UITheme.MUTED)
		h.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		pv.add_child(h)
		right.add_child(panel)


# --- Academia ----------------------------------------------------------------------------

func _academy() -> void:
	var unlocked = Save.unlocked_skills()
	var cost = VillageDB.academy_cost(unlocked.size())
	var have = int(Save.resources().get("tinta", 0))
	var desc = UITheme.label(tr("Desbloquea con tinta jutsus nuevos: podrán salir en recompensas, tienda y eventos. Cada uno cuesta más que el anterior."), 14, UITheme.MUTED)
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.custom_minimum_size = Vector2(COL_W * 3 + 48, 0)
	_root.add_child(desc)
	# Con 10 jutsus no caben todos: la lista se desplaza
	var scroll = ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.custom_minimum_size = Vector2(COL_W * 3 + 64, 380)
	_root.add_child(scroll)
	var grid = GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 24)
	grid.add_theme_constant_override("v_separation", 12)
	scroll.add_child(grid)
	for id in SkillDB.academy_skills():
		grid.add_child(_academy_card(id, id in unlocked, cost, have))
	if not unlocked.is_empty():
		var rrow = HBoxContainer.new()
		rrow.alignment = BoxContainer.ALIGNMENT_END
		rrow.add_theme_constant_override("separation", 10)
		_root.add_child(rrow)
		rrow.add_child(_mid_label(tr("Olvidar todos los jutsus de la academia y recuperar la tinta:")))
		var rb = _reset_button("academy", VillageDB.academy_refund(unlocked.size()), "tinta")
		rb.custom_minimum_size = Vector2(170, 36)
		rrow.add_child(rb)


func _academy_card(id: String, done: bool, cost: int, have: int) -> Control:
	var s = SkillDB.SKILLS[id]
	var col = SkillDB.element_color(s.element)
	var panel = PanelContainer.new()
	panel.custom_minimum_size = Vector2(COL_W, 0)
	panel.add_theme_stylebox_override("panel", UITheme.box(UITheme.PANEL, col.darkened(0.2) if done else UITheme.BORDER, 10, 2, 12))
	var vb = VBoxContainer.new()
	vb.add_theme_constant_override("separation", 5)
	panel.add_child(vb)
	var head = HBoxContainer.new()
	vb.add_child(head)
	var name_l = UITheme.label(tr(s.name), 17, col.lightened(0.15) if done else col.darkened(0.1), true)
	name_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(name_l)
	if done:
		head.add_child(UITheme.label("✓ " + tr("Aprendido"), 13, UITheme.GOOD, true))
	var chakra = tr("Gratis") if s.cost == 0 else tr("%d chakra") % s.cost
	vb.add_child(UITheme.label(tr("%s · %s · Recarga %d") % [tr(SkillDB.ELEMENTS[s.element].name), chakra, s.cd], 12, UITheme.MUTED))
	var d = UITheme.label(tr(s.desc), 13)
	d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	d.custom_minimum_size = Vector2(COL_W - 24, 0)
	d.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(d)
	vb.add_child(TagView.chips(TagDB.skill_tags(id)))
	if not done:
		var b = Button.new()
		b.custom_minimum_size = Vector2(0, 36)
		if have >= cost:
			b.text = tr("Desbloquear  ·  %d de tinta") % cost
		else:
			b.text = tr("Te falta tinta (%d de %d)") % [have, cost]
			b.disabled = true
		b.disabled = b.disabled or Save.read_only
		b.pressed.connect(func():
			if Save.academy_unlock(id):
				Sfx.play("coin", 0.03)
				_check_new()
				_build())
		vb.add_child(b)
	return panel


# --- Espíritus ---------------------------------------------------------------------------

const SPIRIT_W := 200.0

func _spirits() -> void:
	var desc = UITheme.label(tr("Un espíritu te acompaña en cada incursión con un bono pequeño. Llevas uno a la vez; unos se ganan con logros y otros se compran. Con ofrendas de acero y tinta suben de nivel y su bono crece."), 14, UITheme.MUTED)
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.custom_minimum_size = Vector2(COL_W * 3 + 48, 0)
	_root.add_child(desc)
	var row = HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	_root.add_child(row)
	var progress = Save.companion_progress()
	var current = Save.selected_companion()
	for id in CompanionDB.ids():
		row.add_child(_spirit_card(id, progress, current))
	var none = Button.new()
	none.text = tr("Ir sin espíritu") if current != "" else tr("Vas sin espíritu")
	none.disabled = current == "" or Save.read_only
	none.custom_minimum_size = Vector2(200, 36)
	none.size_flags_horizontal = Control.SIZE_SHRINK_END
	none.pressed.connect(func():
		Save.set_companion("")
		_build())
	_root.add_child(none)


func _spirit_card(id: String, progress: Dictionary, current: String) -> Control:
	var c = CompanionDB.info(id)
	var owned = Save.companion_owned(id)
	var on = id == current
	var panel = PanelContainer.new()
	panel.custom_minimum_size = Vector2(SPIRIT_W, 0)
	panel.add_theme_stylebox_override("panel", UITheme.box(UITheme.PANEL, UITheme.GOLD if on else (UITheme.BORDER if owned else UITheme.BORDER.darkened(0.4)), 10, 3 if on else 2, 10))
	var vb = VBoxContainer.new()
	vb.add_theme_constant_override("separation", 4)
	panel.add_child(vb)
	var spr = CompanionSprite.new()
	spr.kind = id
	spr.dim = not owned
	spr.zoom = 1.35
	spr.custom_minimum_size = Vector2(0, 104)
	vb.add_child(spr)
	var lvl = Save.spirit_level(id)
	var head = HBoxContainer.new()
	vb.add_child(head)
	var nm = UITheme.label(tr(c.name), 16, (UITheme.GOLD if on else UITheme.TEXT) if owned else UITheme.MUTED, true)
	nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(nm)
	if owned:
		head.add_child(UITheme.label(tr("Nv %d") % lvl, 13, UITheme.GOLD if lvl > 1 else UITheme.MUTED, true))
	vb.add_child(UITheme.label(CompanionDB.bonus_text(id, lvl), 13, UITheme.GOOD if owned else UITheme.MUTED, true))
	var d = UITheme.label(tr(c.desc), 12, UITheme.MUTED)
	d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	d.custom_minimum_size = Vector2(SPIRIT_W - 20, 34)
	d.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(d)
	var b = Button.new()
	b.custom_minimum_size = Vector2(0, 34)
	b.add_theme_font_size_override("font_size", 13)
	var u: Dictionary = c.unlock
	if owned:
		b.text = tr("Lo llevas") if on else tr("Llevar")
		b.disabled = on or Save.read_only
		b.pressed.connect(func():
			Save.set_companion(id)
			Sfx.play("click", 0.05)
			_build())
		vb.add_child(b)
		vb.add_child(_offering_button(id, lvl))
		return panel
	elif String(u.kind) == "buy":
		var have = int(Save.resources().get(String(u.resource), 0))
		var res_name = VillageDB.resource_name(String(u.resource)).to_lower()
		b.text = tr("Comprar · %d de %s") % [int(u.value), res_name] if have >= int(u.value) else tr("Te falta %s (%d de %d)") % [res_name, have, int(u.value)]
		b.disabled = have < int(u.value) or Save.read_only
		b.pressed.connect(func():
			if Save.buy_companion(id):
				Save.set_companion(id)
				Sfx.play("coin", 0.03)
				_check_new()
				_build())
	else:
		var cond = UITheme.label("🔒 " + tr(u.text) + "  (%d / %d)" % [mini(int(progress.get(String(u.kind), 0)), int(u.value)), int(u.value)], 12, UITheme.TEXT)
		cond.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		cond.custom_minimum_size = Vector2(SPIRIT_W - 20, 0)
		vb.add_child(cond)
		b.free()   # de logro: sin botón (si no, se queda huérfano y Godot avisa al cerrar)
		return panel
	vb.add_child(b)
	return panel


## Ofrenda (H-4): sube el espíritu al nivel siguiente con acero y tinta.
func _offering_button(id: String, lvl: int) -> Control:
	var o = Button.new()
	o.custom_minimum_size = Vector2(0, 30)
	o.add_theme_font_size_override("font_size", 12)
	var cost = CompanionDB.offering_cost(lvl)
	if cost.is_empty():
		o.text = tr("Nivel máximo")
		o.disabled = true
		return o
	var parts: Array = []
	var ok = true
	for r in VillageDB.ORDER:
		if cost.has(r):
			parts.append("%d %s" % [int(cost[r]), VillageDB.resource_name(r).to_lower()])
			ok = ok and int(Save.resources().get(r, 0)) >= int(cost[r])
	o.text = tr("Ofrenda · %s") % " + ".join(parts)
	o.tooltip_text = tr("Sube a nivel %d: %s") % [lvl + 1, CompanionDB.bonus_text(id, lvl + 1)]
	o.disabled = not ok or Save.read_only
	o.pressed.connect(func():
		if Save.offer_spirit(id):
			Sfx.play("coin", 0.03)
			_notice = tr("%s sube a nivel %d: %s.") % [tr(CompanionDB.info(id).name), lvl + 1, CompanionDB.bonus_text(id, lvl + 1)]
			_check_new()
			_build())
	return o


# --- Tablón: misiones, logros y títulos ---------------------------------------------------

const MISSION_W := 380.0

func _board() -> void:
	var text = tr("Cumple misiones para ganar acero y tinta, y logros para ganar títulos, adornos para la aldea y skins. Las incursiones con semilla elegida no cuentan.")
	if not _fresh.is_empty():
		text = tr("¡Con tu progreso ya tenías %d logros! Están marcados abajo.") % _fresh.size()
	var desc = UITheme.label(text, 14, UITheme.GOLD if not _fresh.is_empty() else UITheme.MUTED, not _fresh.is_empty())
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.custom_minimum_size = Vector2(COL_W * 3 + 48, 0)
	_root.add_child(desc)
	var row = HBoxContainer.new()
	row.add_theme_constant_override("separation", 20)
	_root.add_child(row)
	# Izquierda: misiones y título (los logros, a la derecha)
	var left = VBoxContainer.new()
	left.add_theme_constant_override("separation", 6)
	left.custom_minimum_size = Vector2(MISSION_W, 0)
	row.add_child(left)
	left.add_child(UITheme.label(tr("Misiones"), 18, UITheme.GOLD, true))
	var ms = Save.missions()
	for i in ms.size():
		left.add_child(_mission_card(ms[i], i))
	var tl = UITheme.label(tr("Título: %s") % ("«%s»" % Save.title_text() if Save.title_id() != "" else tr("ninguno")), 15, UITheme.TEXT, true)
	tl.tooltip_text = tr("Elige un logro conseguido de la lista para usar su título. Se ve al elegir personaje y al terminar una incursión.")
	tl.mouse_filter = Control.MOUSE_FILTER_STOP
	var trow = HBoxContainer.new()
	trow.add_theme_constant_override("separation", 8)
	left.add_child(trow)
	tl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	trow.add_child(tl)
	if Save.title_id() != "":
		var clear = Button.new()
		clear.text = tr("Quitar")
		clear.custom_minimum_size = Vector2(90, 30)
		clear.disabled = Save.read_only
		clear.pressed.connect(func(): Save.set_title(""); _build())
		trow.add_child(clear)
	# Derecha: logros por grupos
	var right = VBoxContainer.new()
	right.add_theme_constant_override("separation", 4)
	right.custom_minimum_size = Vector2(COL_W * 3 + 48 - MISSION_W - 20, 0)
	row.add_child(right)
	var groups = HBoxContainer.new()
	groups.add_theme_constant_override("separation", 4)
	right.add_child(groups)
	var owned = Save.achievements()
	for g in AchievementDB.GROUPS:
		var gb = Button.new()
		var n = AchievementDB.of_group(g).filter(func(id): return id in owned).size()
		gb.text = "%s %d/%d" % [tr(AchievementDB.GROUP_NAMES[g]), n, AchievementDB.of_group(g).size()]
		gb.toggle_mode = true
		gb.button_pressed = g == _group
		gb.add_theme_font_size_override("font_size", 12)
		gb.custom_minimum_size = Vector2(0, 30)
		gb.pressed.connect(func(): _group = g; _build())
		groups.add_child(gb)
	var facts = Save.achievement_facts()
	for id in AchievementDB.of_group(_group):
		right.add_child(_logro_row(id, id in owned, facts))


func _mission_card(m: Dictionary, i: int) -> Control:
	var done = AchievementDB.mission_done(m)
	var panel = PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UITheme.box(UITheme.PANEL, UITheme.GOLD if done else UITheme.BORDER, 10, 2, 10))
	var vb = VBoxContainer.new()
	vb.add_theme_constant_override("separation", 3)
	panel.add_child(vb)
	var names := {}
	for id in PlayerDB.ids():
		names[id] = tr(PlayerDB.info(id).name)
	var t = UITheme.label(AchievementDB.mission_text(m, names), 15, UITheme.TEXT, true)
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	t.custom_minimum_size = Vector2(MISSION_W - 24, 0)
	vb.add_child(t)
	var line = HBoxContainer.new()
	vb.add_child(line)
	var shown = mini(int(m.progress), int(m.target))
	var pl = UITheme.label(tr("Progreso: %d / %d") % [shown, int(m.target)], 13, UITheme.GOOD if done else UITheme.MUTED)
	if String(m.kind) == "floor_char":
		pl.text = tr("Mejor piso: %d / %d") % [shown, int(m.target)]
	elif String(m.kind) == "win_seal":
		pl.text = tr("Mejor sello ganado: %d / %d") % [shown, int(m.target)]
	pl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line.add_child(pl)
	var res = String(m.resource)
	var reward = "+%d %s" % [int(m.reward), VillageDB.resource_name(res).to_lower()]
	if done:
		var b = Button.new()
		b.text = tr("Cobrar  %s") % reward
		b.custom_minimum_size = Vector2(160, 28)
		b.add_theme_font_size_override("font_size", 13)
		b.disabled = Save.read_only
		b.pressed.connect(func():
			if Save.claim_mission(i) > 0:
				Sfx.play("coin", 0.03)
				_build())
		line.add_child(b)
	else:
		var rl = UITheme.label(reward, 13, VillageDB.resource_color(res), true)
		rl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		line.add_child(rl)
	return panel


func _logro_row(id: String, owned: bool, facts: Dictionary) -> Control:
	var a = AchievementDB.info(id)
	var on = Save.title_id() == id
	var panel = PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UITheme.box(UITheme.PANEL if owned else Color("12142a"), UITheme.GOLD if on else (UITheme.BORDER if owned else UITheme.BORDER.darkened(0.4)), 8, 2 if on else 1, 4))
	var hb = HBoxContainer.new()
	hb.add_theme_constant_override("separation", 10)
	panel.add_child(hb)
	var vb = VBoxContainer.new()
	vb.add_theme_constant_override("separation", 0)
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(vb)
	var mark = "✓ " if owned else "🔒 "
	var name_l = UITheme.label(mark + tr(a.name) + ("   ◆ " + tr("Nuevo") if id in _fresh else ""), 14, UITheme.GOLD if owned else UITheme.MUTED, true)
	vb.add_child(name_l)
	var pr = AchievementDB.progress(id, facts)
	var sub = tr(a.desc)
	if not owned and int(pr[1]) > 1:
		sub += "  (%d / %d)" % [int(pr[0]), int(pr[1])]
	var extra = AchievementDB.extra_text(id)
	var tail = tr("Título «%s»") % tr(a.title)
	if extra != "":
		tail += "  ·  " + (tr(extra) if not a.has("adorno") else tr("Adorno: %s") % tr(AchievementDB.ADORNOS[a.adorno]))
	vb.add_child(UITheme.label(sub + "   ·   " + tail, 12, UITheme.TEXT if owned else UITheme.MUTED))
	if owned:
		var b = Button.new()
		b.text = tr("En uso") if on else tr("Usar título")
		b.disabled = on or Save.read_only
		b.custom_minimum_size = Vector2(104, 24)
		b.add_theme_font_size_override("font_size", 12)
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		b.pressed.connect(func(): Save.set_title(id); Sfx.play("click", 0.05); _build())
		hb.add_child(b)
	return panel


# --- Dojo --------------------------------------------------------------------------------

func _dojo() -> void:
	var cfg = Save.dojo_config()
	var chosen := {}
	for e in cfg.skills:
		chosen[e.id] = int(e.lvl)
	var desc = UITheme.label(tr("Prueba jutsus, sinergias y daño contra muñecos que no atacan. Llevas siempre tu equipo de la herrería."), 14, UITheme.MUTED)
	desc.custom_minimum_size = Vector2(COL_W * 3 + 48, 0)
	_root.add_child(desc)
	_root.add_child(UITheme.label(tr("Jutsus elegidos: %d / %d  (pulsa para elegir; «Nv» cambia el nivel)") % [chosen.size(), SkillDB.MAX_SKILLS], 14, UITheme.TEXT, true))

	# B-010: con los jutsus de la 0.5 la lista no cabe y empujaba fuera las opciones de abajo:
	# ahora se desplaza (unas 6 filas a la vista) y conserva la posición al elegir.
	var scroll = ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.custom_minimum_size = Vector2(4 * (176 + 4 + 48) + 3 * 10 + 16, 6 * 32 + 5 * 5 + 30)
	_root.add_child(scroll)
	scroll.get_v_scroll_bar().value_changed.connect(func(v): _dojo_scroll = int(v))
	_restore_scroll.call_deferred(scroll, _dojo_scroll)
	var grid = GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 5)
	scroll.add_child(grid)
	for id in VillageDB.dojo_skills(Save.unlocked_skills()):
		var s = SkillDB.SKILLS[id]
		var cell = HBoxContainer.new()
		cell.add_theme_constant_override("separation", 4)
		grid.add_child(cell)
		var b = Button.new()
		b.text = tr(s.name)
		b.toggle_mode = true
		b.button_pressed = chosen.has(id)
		b.clip_text = true
		b.custom_minimum_size = Vector2(176, 32)
		b.add_theme_font_size_override("font_size", 13)
		var col = SkillDB.element_color(s.element)
		for k in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color"]:
			b.add_theme_color_override(k, col.lightened(0.2) if chosen.has(id) else col.darkened(0.15))
		b.tooltip_text = tr(s.desc)
		b.disabled = not chosen.has(id) and chosen.size() >= SkillDB.MAX_SKILLS
		b.pressed.connect(_dojo_toggle.bind(id))
		cell.add_child(b)
		var lv = Button.new()
		lv.custom_minimum_size = Vector2(48, 32)
		lv.add_theme_font_size_override("font_size", 12)
		lv.text = tr("Nv %d") % int(chosen.get(id, 1))
		lv.disabled = not chosen.has(id) or VillageDB.dojo_max_level(id) <= 1
		lv.pressed.connect(_dojo_level.bind(id))
		cell.add_child(lv)

	# Equipo extra y muñecos
	var row = HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	_root.add_child(row)
	row.add_child(_mid_label(tr("Trofeo completo:")))
	var tro = OptionButton.new()
	tro.custom_minimum_size = Vector2(200, 32)
	tro.add_item(tr("Ninguno"))
	tro.set_item_metadata(0, "")
	for lid in Save.owned_trophies():
		tro.add_item(tr(ItemDB.LEGENDARIES[lid].name))
		tro.set_item_metadata(tro.item_count - 1, lid)
		if lid == cfg.trophy:
			tro.select(tro.item_count - 1)
	tro.item_selected.connect(func(i): _dojo_set("trophy", String(tro.get_item_metadata(i))))
	row.add_child(tro)
	row.add_child(_mid_label(tr("Efecto de prueba:")))
	var fx = OptionButton.new()
	fx.custom_minimum_size = Vector2(270, 32)
	fx.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	fx.clip_text = true
	fx.add_item(tr("Ninguno"))
	fx.set_item_metadata(0, "")
	for eid in ItemDB.EFFECTS:
		var e = ItemDB.EFFECTS[eid]
		var sample = VillageDB.test_item(eid, "…" if e.has("params") else "")   # «Jutsus de …: +21% de daño»
		var text = ItemDB.effect_text(sample)
		fx.add_item(text)
		fx.set_item_metadata(fx.item_count - 1, eid)
		if eid == cfg.effect:
			fx.select(fx.item_count - 1)
	fx.item_selected.connect(func(i): _dojo_set("effect", String(fx.get_item_metadata(i))))
	row.add_child(fx)
	if cfg.effect != "" and ItemDB.EFFECTS[cfg.effect].has("params"):
		var pm = OptionButton.new()
		pm.custom_minimum_size = Vector2(120, 32)
		for p in ItemDB.EFFECTS[cfg.effect].params:
			pm.add_item(_param_name(p))
			pm.set_item_metadata(pm.item_count - 1, p)
			if p == cfg.param:
				pm.select(pm.item_count - 1)
		pm.item_selected.connect(func(i): _dojo_set("param", String(pm.get_item_metadata(i))))
		row.add_child(pm)

	if Save.read_only:
		_root.add_child(UITheme.label(Save.notice, 13, Color("ff8a8a")))
	var go = HBoxContainer.new()
	go.add_theme_constant_override("separation", 10)
	_root.add_child(go)
	var back = Button.new()
	back.text = tr("Volver")
	back.custom_minimum_size = Vector2(200, 40)
	back.pressed.connect(func(): back_pressed.emit())
	go.add_child(back)
	var sp0 = Control.new()
	sp0.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	go.add_child(sp0)
	go.add_child(_mid_label(tr("Muñecos:")))
	for n in [1, 3]:
		var nb = Button.new()
		nb.text = str(n)
		nb.toggle_mode = true
		nb.button_pressed = int(cfg.count) == n
		nb.custom_minimum_size = Vector2(44, 36)
		nb.pressed.connect(_dojo_set.bind("count", n))
		go.add_child(nb)
	var sp = Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	go.add_child(sp)
	var train = Button.new()
	train.text = tr("Entrenar")
	train.custom_minimum_size = Vector2(260, 40)
	train.add_theme_font_size_override("font_size", 18)
	train.pressed.connect(func(): dojo_pressed.emit())
	go.add_child(train)


func _mid_label(text: String) -> Label:
	var l = UITheme.label(text, 14, UITheme.MUTED)
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return l


func _param_name(p: String) -> String:
	if SkillDB.STATUSES.has(p):
		return tr(SkillDB.STATUSES[p].name)
	if SkillDB.ELEMENTS.has(p):
		return tr(SkillDB.ELEMENTS[p].name)
	return p


func _dojo_toggle(id: String) -> void:
	var cfg = Save.dojo_config()
	var idx = -1
	for i in cfg.skills.size():
		if cfg.skills[i].id == id:
			idx = i
	if idx >= 0:
		if cfg.skills.size() > 1:   # al menos un jutsu
			cfg.skills.remove_at(idx)
	elif cfg.skills.size() < SkillDB.MAX_SKILLS:
		cfg.skills.append({"id": id, "lvl": 1})
	Save.set_dojo_config(cfg)
	_build()


func _dojo_level(id: String) -> void:
	var cfg = Save.dojo_config()
	for e in cfg.skills:
		if e.id == id:
			e.lvl = int(e.lvl) % VillageDB.dojo_max_level(id) + 1
	Save.set_dojo_config(cfg)
	_build()


func _dojo_set(key: String, value) -> void:
	var cfg = Save.dojo_config()
	cfg[key] = value
	if key == "effect":
		cfg.param = ""
	Save.set_dojo_config(cfg)
	_build()
