extends Control
## Pausa (Esc en el mapa y en el combate): detiene el juego y muestra el resumen de la build:
## jutsus con sus etiquetas, equipo con sus bonos y efectos, y las sinergias activas.
## Emite `resumed` al continuar y `abandoned` si se abandona la incursión (tras confirmar).

signal resumed
signal abandoned
signal quit_to_title   # salir al título: la incursión queda guardada

const SkillDB = preload("res://scripts/data/skill_db.gd")
const ItemDB = preload("res://scripts/data/item_db.gd")
const TagDB = preload("res://scripts/data/tag_db.gd")
const UITheme = preload("res://scripts/ui/ui_theme.gd")
const TagView = preload("res://scripts/ui/tag_view.gd")
const VillageDB = preload("res://scripts/data/village_db.gd")

var _sound_btn: Button
var _hints_btn: Button
var _abandon_btn: Button
var _confirm_abandon := false
var on_map := false   # abierta sobre el mapa (el piso actual ya está superado)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS   # sigue funcionando con el juego en pausa
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var dim = ColorRect.new()
	dim.color = Color("0d0b17")
	add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var margin = MarginContainer.new()
	add_child(margin)
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right"]:
		margin.add_theme_constant_override("margin_" + side, 40)
	for side in ["top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 30)
	var vb = VBoxContainer.new()
	vb.add_theme_constant_override("separation", 14)
	margin.add_child(vb)

	var p = Run.player
	var head = HBoxContainer.new()
	vb.add_child(head)
	var title = UITheme.label(tr("Pausa"), 34, UITheme.GOLD, true)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	var fl = Run.depth() + (1 if Run.current >= 0 else 0) if on_map else Run.floor_num()
	var floor_tpl = tr("Pisos superados %d / %d") if on_map else tr("Piso %d / %d")
	var info = UITheme.label((floor_tpl % [fl, Run.total_floors()]) + "  ·  " + tr("Vida %d / %d  ·  %d ryō  ·  Derrotados %d") % [p.hp, p.max_hp, p.gold, Run.kills], 15, UITheme.MUTED)
	info.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(info)
	if Run.mods.has("trophy"):
		vb.add_child(UITheme.label(tr("Llevas un trofeo: %s. %s.") % [VillageDB.cost_text().to_lower(), VillageDB.reward_text()], 14, Color("ff8a8a")))

	var cols = HBoxContainer.new()
	cols.add_theme_constant_override("separation", 18)
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(cols)
	cols.add_child(_column(tr("Jutsus  (%d / %d)") % [p.skills.size(), SkillDB.MAX_SKILLS], _skills_list(), 380))
	cols.add_child(_column(tr("Equipo"), _gear_list(), 360))
	cols.add_child(_column(tr("Sinergias activas"), _synergy_list(), 0))

	var buttons = HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override("separation", 14)
	vb.add_child(buttons)
	var resume = Button.new()
	resume.text = tr("Continuar  (Esc)")
	resume.custom_minimum_size = Vector2(200, 46)
	resume.pressed.connect(_resume)
	buttons.add_child(resume)
	_sound_btn = Button.new()
	_sound_btn.custom_minimum_size = Vector2(180, 46)
	_sound_btn.pressed.connect(_toggle_sound)
	buttons.add_child(_sound_btn)
	_hints_btn = Button.new()
	_hints_btn.custom_minimum_size = Vector2(160, 46)
	_hints_btn.tooltip_text = tr("Avisos en combate para aprender. Se apagan solos tras tu primera victoria.")
	_hints_btn.pressed.connect(_toggle_hints)
	buttons.add_child(_hints_btn)
	var save_quit = Button.new()
	save_quit.text = tr("Guardar y salir al título")
	save_quit.custom_minimum_size = Vector2(240, 46)
	save_quit.tooltip_text = tr("Podrás continuar desde el título. Un combate a medias vuelve a empezar desde el principio.") if not on_map else tr("Podrás continuar desde el título.")
	save_quit.pressed.connect(func(): quit_to_title.emit())
	buttons.add_child(save_quit)
	_abandon_btn = Button.new()
	_abandon_btn.custom_minimum_size = Vector2(240, 46)
	_abandon_btn.pressed.connect(_on_abandon)
	buttons.add_child(_abandon_btn)
	_refresh_buttons()
	resume.grab_focus.call_deferred()


func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey) or not event.pressed or event.echo:
		return
	if event.keycode in [KEY_ESCAPE, KEY_P]:
		get_viewport().set_input_as_handled()
		_resume()
	elif event.keycode == KEY_M:
		get_viewport().set_input_as_handled()
		_toggle_sound()


func _resume() -> void:
	resumed.emit()


func _toggle_sound() -> void:
	Sfx.enabled = not Sfx.enabled
	Save.set_setting("sound", Sfx.enabled)
	_refresh_buttons()


func _toggle_hints() -> void:
	Save.set_setting("hints", not bool(Save.get_setting("hints", true)))
	_refresh_buttons()


func _on_abandon() -> void:
	if _confirm_abandon:
		abandoned.emit()
		return
	_confirm_abandon = true
	_refresh_buttons()


func _refresh_buttons() -> void:
	_sound_btn.text = tr("Sonido: sí  (M)") if Sfx.enabled else tr("Sonido: no  (M)")
	_hints_btn.text = tr("Pistas: sí") if bool(Save.get_setting("hints", true)) else tr("Pistas: no")
	if _confirm_abandon:
		_abandon_btn.text = tr("¿Seguro? Cuenta como derrota")
		_abandon_btn.add_theme_color_override("font_color", Color("ff8a8a"))
	else:
		_abandon_btn.text = tr("Abandonar incursión")


# --- Columnas ---------------------------------------------------------------------

func _column(title: String, content: Control, width: float) -> Control:
	var panel = PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UITheme.box(Color("12142a"), UITheme.BORDER, 12, 2, 16))
	if width > 0:
		panel.custom_minimum_size = Vector2(width, 0)
	else:
		panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var vb = VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	panel.add_child(vb)
	vb.add_child(UITheme.label(title, 18, UITheme.TEXT, true))
	vb.add_child(HSeparator.new())
	vb.add_child(content)
	return panel


func _skills_list() -> Control:
	var p = Run.player
	var owned = TagDB.player_item_tags(p)
	var vb = VBoxContainer.new()
	vb.add_theme_constant_override("separation", 7)
	for id in p.skills:
		var s = SkillDB.SKILLS[id]
		var lvl = int(p.skill_levels.get(id, 1))
		var row = HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		var name_l = UITheme.label("%s%s" % [tr(s.name), "  " + tr("Nv%d") % lvl if lvl > 1 else ""], 14,
			SkillDB.element_color(s.element).lightened(0.2), true)
		name_l.custom_minimum_size = Vector2(160, 0)
		name_l.clip_text = true
		row.add_child(name_l)
		var tags = TagDB.skill_tags(id)
		var chips = TagView.chips(tags, owned)
		chips.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(chips)
		vb.add_child(row)
	return vb


func _gear_list() -> Control:
	var p = Run.player
	var owned = TagDB.player_skill_tags(p)
	var vb = VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	for slot in ItemDB.SLOTS:
		var it: Dictionary = p.equipment.get(slot, {})
		var box = VBoxContainer.new()
		box.add_theme_constant_override("separation", 2)
		vb.add_child(box)
		box.add_child(UITheme.label(tr(ItemDB.SLOT_NAMES[slot]).to_upper(), 11, UITheme.MUTED, true))
		if it.is_empty():
			box.add_child(UITheme.label("—", 15, UITheme.MUTED))
			continue
		box.add_child(UITheme.label("%s  ·  %s" % [tr(it.name), tr(ItemDB.RARITIES[it.rarity].name)], 15, ItemDB.rarity_color(it).lightened(0.1), true))
		if not it.stats.is_empty():
			var stats = UITheme.label(", ".join(ItemDB.stat_lines(it.stats)), 12, UITheme.TEXT)
			stats.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			stats.custom_minimum_size = Vector2(320, 0)
			box.add_child(stats)
		var fx = ItemDB.effect_text(it)
		if fx != "":
			var fl = UITheme.label("◆ " + fx, 12, Color("ffd27a"))
			fl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			fl.custom_minimum_size = Vector2(320, 0)
			box.add_child(fl)
			var tags = TagDB.item_tags(it)
			if not tags.is_empty():
				box.add_child(TagView.chips(tags, owned))
	vb.add_child(HSeparator.new())
	var grid = GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 3)
	vb.add_child(grid)
	for l in [
		[tr("Daño"), "%d%%" % int(round(p.power * 100))],
		[tr("Crítico"), "%d%%" % int(round(p.crit_chance * 100))],
		[tr("Esquiva"), "%d%%" % int(round(p.dodge * 100))],
		[tr("Chakra"), "%d (+%d)" % [p.max_chakra, p.chakra_regen]],
	]:
		var k = UITheme.label(l[0], 12, UITheme.MUTED)
		k.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_child(k)
		grid.add_child(UITheme.label(l[1], 13, UITheme.TEXT, true))
	return vb


func _synergy_list() -> Control:
	var vb = VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	var syn = TagDB.active_synergies(Run.player)
	if syn.is_empty():
		var hint = UITheme.label(tr("Ninguna todavía.\n\nUna sinergia se activa cuando un objeto equipado comparte etiqueta con uno de tus jutsus: por ejemplo, un objeto de Quemadura con Bola de fuego. Búscalas por el símbolo ✦ en el botín, la tienda y las recompensas."), 14, UITheme.MUTED)
		hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		hint.custom_minimum_size = Vector2(260, 0)
		vb.add_child(hint)
	for s in syn:
		var box = VBoxContainer.new()
		box.add_theme_constant_override("separation", 4)
		vb.add_child(box)
		box.add_child(TagView.chips([s.tag], [s.tag]))
		var l = UITheme.label("%s  →  %s" % [", ".join(s.items), ", ".join(s.skills)], 14, UITheme.TEXT)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size = Vector2(260, 0)
		box.add_child(l)
	# Combos entre elementos que permiten tus jutsus
	var combos = SkillDB.player_combos(Run.player)
	if not combos.is_empty():
		vb.add_child(UITheme.label(tr("Combos posibles"), 15, Color("ffd84a"), true))
		for c in combos:
			var l = UITheme.label("%s  ·  %s → %s" % [tr(c.combo.name), ", ".join(c.from), ", ".join(c.to)], 13, UITheme.TEXT)
			l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			l.custom_minimum_size = Vector2(260, 0)
			l.tooltip_text = tr(c.combo.desc)
			vb.add_child(l)
	return vb
