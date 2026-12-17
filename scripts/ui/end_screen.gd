extends Control
## Pantalla de fin de incursión (victoria o derrota) con estadísticas.

signal retry_pressed
signal menu_pressed

const SkillDB = preload("res://scripts/data/skill_db.gd")
const UITheme = preload("res://scripts/ui/ui_theme.gd")
const ArenaBG = preload("res://scripts/ui/arena_bg.gd")
const ItemView = preload("res://scripts/ui/item_view.gd")

var won := false
var record := false    # nuevo récord de piso
var counted := false   # la incursión se guardó en las estadísticas
var new_trophy := false   # primera vez que consigues este legendario
var abandoned := false   # el jugador abandonó desde la pausa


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
	var floors = Run.floor_idx + (1 if won else 0)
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

	if won and not Run.trophy.is_empty():
		var tl = UITheme.label(tr("Trofeo de Kurogane") + ("  ·  " + tr("¡nuevo en tu colección!") if new_trophy else ""), 15, UITheme.GOLD, true)
		tl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		vb.add_child(tl)
		var card = ItemView.card(Run.trophy, 320)
		card.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		vb.add_child(card)

	var gap = Control.new()
	gap.custom_minimum_size = Vector2(0, 16)
	vb.add_child(gap)
	var retry = Button.new()
	retry.text = tr("Nueva incursión")
	retry.custom_minimum_size = Vector2(300, 50)
	retry.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	retry.pressed.connect(func(): retry_pressed.emit())
	vb.add_child(retry)
	var menu = Button.new()
	menu.text = tr("Menú principal")
	menu.custom_minimum_size = Vector2(300, 42)
	menu.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	menu.pressed.connect(func(): menu_pressed.emit())
	vb.add_child(menu)
