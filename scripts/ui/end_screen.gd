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


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bg = ArenaBG.new()
	add_child(bg)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var dim = ColorRect.new()
	dim.color = Color(0.02, 0.02, 0.06, 0.72)
	add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var center = CenterContainer.new()
	add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var vb = VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	center.add_child(vb)

	var title_text = tr("¡Has derrotado a Kurogane!") if won else tr("Has caído en el piso %d") % (Run.floor_idx + 1)
	if abandoned:
		title_text = tr("Abandonaste en el piso %d") % (Run.floor_idx + 1)
	var title = UITheme.label(title_text, 48, UITheme.GOLD if won else UITheme.ACCENT, true)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(title)
	var floors = Run.floors_cleared(won)
	var stats = UITheme.label(tr("Pisos superados: %d / %d   ·   Enemigos derrotados: %d") % [floors, Run.total_floors(), Run.kills], 18)
	stats.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(stats)
	if record:
		var rec = UITheme.label(tr("¡Nuevo récord! Nunca habías llegado tan lejos."), 20, UITheme.GOLD, true)
		rec.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		vb.add_child(rec)
	if counted:
		var s = Save.stats()
		var tot = UITheme.label(tr("Total: %d incursiones · %d victorias · mejor piso %d") % [int(s.runs), int(s.wins), int(s.best_floor)], 14, UITheme.MUTED)
		tot.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		vb.add_child(tot)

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
	if won and not Run.trophy.is_empty():
		var tv = VBoxContainer.new()
		tv.add_theme_constant_override("separation", 6)
		row.add_child(tv)
		var tl = UITheme.label(tr("Trofeo de Kurogane") + ("  ·  " + tr("¡nuevo en tu colección!") if new_trophy else ""), 15, UITheme.GOLD, true)
		tl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		tv.add_child(tl)
		tv.add_child(ItemView.card(Run.trophy, 320))
	if not rewards.is_empty():
		row.add_child(_resources_panel())

	var gap = Control.new()
	gap.custom_minimum_size = Vector2(0, 16)
	vb.add_child(gap)
	var retry = Button.new()
	retry.text = tr("Nueva incursión")
	retry.custom_minimum_size = Vector2(300, 50)
	retry.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	retry.pressed.connect(func(): retry_pressed.emit())
	vb.add_child(retry)
	var village = Button.new()
	village.text = tr("Ir a la aldea")
	village.custom_minimum_size = Vector2(300, 42)
	village.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	village.pressed.connect(func(): village_pressed.emit())
	vb.add_child(village)
	var menu = Button.new()
	menu.text = tr("Menú principal")
	menu.custom_minimum_size = Vector2(300, 42)
	menu.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	menu.pressed.connect(func(): menu_pressed.emit())
	vb.add_child(menu)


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
