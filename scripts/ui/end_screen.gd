extends Control
## Pantalla de fin de incursión (victoria o derrota) con estadísticas.

signal retry_pressed
signal menu_pressed
signal village_pressed

const SkillDB = preload("res://scripts/data/skill_db.gd")
const UITheme = preload("res://scripts/ui/ui_theme.gd")
const ArenaBG = preload("res://scripts/ui/arena_bg.gd")
const ItemView = preload("res://scripts/ui/item_view.gd")
const VillageDB = preload("res://scripts/data/village_db.gd")

var won := false
var record := false    # nuevo récord de piso
var counted := false   # la incursión se guardó en las estadísticas
var new_trophy := false   # primera vez que consigues este legendario
var abandoned := false   # el jugador abandonó desde la pausa
var codex_new := 0   # entradas nuevas en la enciclopedia
var rewards: Dictionary = {}   # recursos de la aldea ganados (VillageDB.run_rewards)
var new_characters: Array = []   # personajes desbloqueados en esta incursión
var new_companions: Array = []   # espíritus conseguidos en esta incursión
var new_skins: Array = []        # skins ganadas en esta incursión
var new_achievements: Array = [] # logros del tablón conseguidos al terminar
var new_missions: Array = []     # misiones del tablón cumplidas (se cobran en la aldea)
const BUTTONS_H := 78   # alto de la fila de botones del pie

var practice := false   # semilla elegida: no da recursos, trofeos ni desbloqueos
var new_seal := 0                # sello que se acaba de abrir para el personaje (0 = ninguno)


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bg = ArenaBG.new()
	bg.zone = Run.zone
	add_child(bg)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var dim = ColorRect.new()
	dim.color = Color(0.02, 0.02, 0.06, 0.72)
	add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	# Contenido con desplazamiento (por si hay muchos avisos) y botones fijos abajo, siempre visibles.
	var scroll = ScrollContainer.new()
	add_child(scroll)
	scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scroll.offset_top = 12
	scroll.offset_bottom = -BUTTONS_H
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var center = CenterContainer.new()
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.add_child(center)
	var vb = VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	center.add_child(vb)

	var title_text = tr("Has caído en el piso %d") % Run.floor_num()
	if won:
		title_text = tr("¡Has derrotado a Sayo, la Dama de la Niebla!") if Run.bosses >= 2 else tr("¡Has derrotado a Kurogane!")
	if abandoned:
		title_text = tr("Abandonaste en el piso %d") % Run.floor_num()
	var title = UITheme.label(title_text, 42, UITheme.GOLD if won else UITheme.ACCENT, true)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(title)
	var floors = Run.floors_cleared(won)
	var stats = UITheme.label(tr("Pisos superados: %d / %d   ·   Enemigos derrotados: %d") % [floors, Run.total_floors(), Run.kills], 18)
	stats.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(stats)
	vb.add_child(_seed_row())
	if practice:
		var pr = UITheme.label(tr("Semilla elegida: incursión de práctica. Cuenta para las estadísticas y la enciclopedia, pero no da recursos, trofeos ni desbloqueos."), 14, Color("ffb86b"))
		pr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		pr.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		pr.custom_minimum_size = Vector2(760, 0)
		vb.add_child(pr)
	if record:
		var rec = UITheme.label(tr("¡Nuevo récord! Nunca habías llegado tan lejos."), 20, UITheme.GOLD, true)
		rec.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		vb.add_child(rec)
	if counted:
		var s = Save.stats()
		var tot = UITheme.label(tr("Total: %d incursiones · %d victorias · mejor piso %d") % [int(s.runs), int(s.wins), int(s.best_floor)], 14, UITheme.MUTED)
		tot.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		vb.add_child(tot)
	# Novedades desbloqueadas, juntas y en letra algo menor
	var news = VBoxContainer.new()
	news.add_theme_constant_override("separation", 2)
	vb.add_child(news)
	for cid in new_characters:
		var c = VillageDB.PlayerDB.info(cid)
		var nc = UITheme.label(tr("¡Nuevo personaje: %s, %s! Elígelo al empezar la próxima incursión.") % [tr(c.name), tr(c.title).to_lower()], 16, Color("7fe0a0"), true)
		nc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		news.add_child(nc)
	if new_seal > 0:
		var who = tr(VillageDB.PlayerDB.info(Run.player.character).name)
		var txt = tr("¡Se abre el Sello %d para %s! Elígelo al escoger personaje.") % [new_seal, who]
		if new_seal == 1:
			txt = tr("¡Se abren los Sellos para %s! Más dificultad y más recursos: elige el Sello 1 al escoger personaje.") % who
		var ns = UITheme.label(txt, 16, Color("ff8a8a"), true)
		ns.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		news.add_child(ns)
	for sid in new_skins:
		var sk = VillageDB.SkinDB.info(sid)
		var sl = UITheme.label(tr("¡Nueva skin para %s: %s! Elígela al escoger personaje.") % [tr(VillageDB.PlayerDB.info(sk.owner).name), tr(sk.name)], 16, Color("f0c674"), true)
		sl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		news.add_child(sl)
	for aid in new_achievements:
		var a = VillageDB.AchievementDB.info(aid)
		var txt = tr("¡Logro: %s! Título «%s».") % [tr(a.name), tr(a.title)]
		if a.has("adorno"):
			txt += " " + tr("Adorno nuevo en la aldea: %s.") % tr(VillageDB.AchievementDB.ADORNOS[a.adorno])
		var al = UITheme.label(txt, 16, Color("f0c674"), true)
		al.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		news.add_child(al)
	for m in new_missions:
		var ml = UITheme.label(tr("¡Misión cumplida: %s! Cóbrala en el tablón de la aldea.") % _mission_text(m), 16, Color("7fe0a0"), true)
		ml.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		news.add_child(ml)
	for cid in new_companions:
		var nl = UITheme.label(tr("¡Nuevo espíritu acompañante: %s! Llévalo desde la aldea.") % tr(VillageDB.CompanionDB.info(cid).name), 16, Color("9fd8ff"), true)
		nl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		news.add_child(nl)

	var names: Array = []
	for id in Run.player.skills:
		var lvl = int(Run.player.skill_levels.get(id, 1))
		names.append(tr(SkillDB.SKILLS[id].name) + (" " + tr("Nv%d") % lvl if lvl > 1 else ""))
	var build = UITheme.label(tr("Tus jutsus: %s") % ", ".join(names), 15, UITheme.MUTED)
	build.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	build.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	build.custom_minimum_size = Vector2(700, 0)
	vb.add_child(build)

	# Trofeo (si ganaste) y recursos para la aldea, uno al lado del otro
	var row = HBoxContainer.new()
	row.add_theme_constant_override("separation", 24)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_child(row)
	if (won or Run.trophy_saved) and not Run.trophy.is_empty() and not practice:   # en práctica no se guarda
		var tv = VBoxContainer.new()
		tv.add_theme_constant_override("separation", 6)
		row.add_child(tv)
		var tl = UITheme.label(tr("Trofeo de Kurogane") + ("  ·  " + tr("¡nuevo en tu colección!") if new_trophy else ""), 15, UITheme.GOLD, true)
		tl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		tv.add_child(tl)
		tv.add_child(ItemView.card(Run.trophy, 320))
	if not rewards.is_empty() and not practice:
		row.add_child(_resources_panel())

	# Botones en una fila fija al pie de la pantalla
	var bar = HBoxContainer.new()
	add_child(bar)
	bar.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	bar.offset_top = -BUTTONS_H + 8
	bar.offset_bottom = -16
	bar.alignment = BoxContainer.ALIGNMENT_CENTER
	bar.add_theme_constant_override("separation", 16)
	var menu = Button.new()
	menu.text = tr("Menú principal")
	menu.custom_minimum_size = Vector2(220, 46)
	menu.pressed.connect(func(): menu_pressed.emit())
	bar.add_child(menu)
	var village = Button.new()
	village.text = tr("Ir a la aldea")
	village.custom_minimum_size = Vector2(220, 46)
	village.pressed.connect(func(): village_pressed.emit())
	bar.add_child(village)
	var retry = Button.new()
	retry.text = tr("Nueva incursión")
	retry.custom_minimum_size = Vector2(280, 46)
	retry.pressed.connect(func(): retry_pressed.emit())
	bar.add_child(retry)
	retry.grab_focus.call_deferred()

func _mission_text(m: Dictionary) -> String:
	var names := {}
	for id in VillageDB.PlayerDB.ids():
		names[id] = tr(VillageDB.PlayerDB.info(id).name)
	return VillageDB.AchievementDB.mission_text(m, names)


## «Semilla K7QM-2XRA · Kaito · Sello 3  [Copiar]»: para compartir la incursión.
func _seed_row() -> Control:
	var row = HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 10)
	var code = VillageDB.SeedDB.encode(Run.run_seed)
	var who = tr(VillageDB.PlayerDB.info(Run.player.character).name)
	if Save.title_text() != "":
		who += " «%s»" % Save.title_text()
	var parts = [tr("Semilla %s") % code, who]
	var seal = int(Run.mods.get("seal", 0))
	if seal > 0:
		parts.append(tr("Sello %d") % seal)
	var l = UITheme.label("  ·  ".join(parts), 15, UITheme.TEXT)
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	l.tooltip_text = tr("Con la misma semilla, personaje y sello, y las mismas decisiones, sale la misma incursión.")
	l.mouse_filter = Control.MOUSE_FILTER_STOP
	row.add_child(l)
	var copy = Button.new()
	copy.text = tr("Copiar")
	copy.custom_minimum_size = Vector2(90, 30)
	copy.add_theme_font_size_override("font_size", 13)
	copy.pressed.connect(func():
		DisplayServer.clipboard_set(code)
		copy.text = tr("¡Copiada!"))
	row.add_child(copy)
	return row


## Tabla con lo ganado para la aldea: cada logro, lo que se pierde al caer y el total.
func _resources_panel() -> Control:
	var panel = PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UITheme.box(Color(0.07, 0.07, 0.12, 0.92), Color("4a4560"), 10, 2, 14))
	panel.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	var box = VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	panel.add_child(box)
	box.add_child(UITheme.label(tr("Recursos para la aldea"), 17, UITheme.GOLD, true))
	var grid = GridContainer.new()
	grid.columns = 1 + VillageDB.ORDER.size()
	grid.add_theme_constant_override("h_separation", 22)
	grid.add_theme_constant_override("v_separation", 4)
	box.add_child(grid)
	grid.add_child(Control.new())
	for id in VillageDB.ORDER:
		grid.add_child(_cell(VillageDB.resource_name(id), VillageDB.resource_color(id), true, 14))
	for line in rewards.lines:
		var text = tr(line.text)
		if line.key == "streak":
			text = tr("Apoyo de la aldea (+%d%%)") % int(line.pct)
		elif line.key == "carried":
			text = tr("Trofeo llevado (+%d%%)") % int(line.pct)
		elif not line.key in ["boss", "salvage"]:
			text = "%s (%d)" % [text, line.count]
		var row_l = UITheme.label(text, 14, UITheme.GOOD if line.key == "streak" else (UITheme.GOLD if line.key == "carried" else UITheme.TEXT))
		if line.key == "streak":
			row_l.tooltip_text = (tr("%d derrota seguida: la aldea te ayuda con más recursos. Se reinicia al ganar.") if int(line.count) == 1 else tr("%d derrotas seguidas: la aldea te ayuda con más recursos. Se reinicia al ganar.")) % int(line.count)
			row_l.mouse_filter = Control.MOUSE_FILTER_STOP
		grid.add_child(row_l)
		for id in VillageDB.ORDER:
			grid.add_child(_cell(_amount(int(line[id])), UITheme.TEXT if int(line[id]) > 0 else UITheme.MUTED, false, 14))
	if rewards.kept_pct < 1.0:
		var why = tr("Abandonaste: conservas la mitad") if abandoned else tr("Has caído: conservas la mitad")
		grid.add_child(UITheme.label(why, 14, Color("ff8a8a")))
		for id in VillageDB.ORDER:
			var lost = int(rewards.lost[id])
			grid.add_child(_cell("−%d" % lost if lost > 0 else "—", Color("ff8a8a") if lost > 0 else UITheme.MUTED, false, 14))
	grid.add_child(UITheme.label(tr("Total"), 15, UITheme.TEXT, true))
	for id in VillageDB.ORDER:
		grid.add_child(_cell(_amount(int(rewards.total[id])), VillageDB.resource_color(id), true, 16))
	var foot: Label
	if counted:
		var have = Save.resources()
		foot = UITheme.label(tr("En la aldea: %d de acero · %d de tinta") % [int(have.get("acero", 0)), int(have.get("tinta", 0))], 13, UITheme.MUTED)
	else:
		foot = UITheme.label(tr("Partida de prueba: no se guarda"), 13, UITheme.MUTED)
	box.add_child(foot)
	return panel


func _amount(v: int) -> String:
	return "+%d" % v if v > 0 else "—"


func _cell(text: String, color: Color, bold: bool, size: int) -> Label:
	var l = UITheme.label(text, size, color, bold)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	l.custom_minimum_size = Vector2(56, 0)
	return l
