extends Control
## Pantalla de título.

signal start_pressed

const UITheme = preload("res://scripts/ui/ui_theme.gd")
const ArenaBG = preload("res://scripts/ui/arena_bg.gd")
const MapGen = preload("res://scripts/data/map_gen.gd")


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bg = ArenaBG.new()
	add_child(bg)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var dim = ColorRect.new()
	dim.color = Color(0.02, 0.02, 0.06, 0.45)
	add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var center = CenterContainer.new()
	add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var vb = VBoxContainer.new()
	vb.add_theme_constant_override("separation", 14)
	center.add_child(vb)

	var title = UITheme.label("SENDA DE SOMBRAS", 72, Color("f3e6cf"), true)
	title.add_theme_constant_override("outline_size", 12)
	title.add_theme_color_override("font_outline_color", Color("140c18"))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(title)
	var sub = UITheme.label(tr("Roguelite ninja por turnos") + "  ·  v" + String(ProjectSettings.get_setting("application/config/version", "")), 18, UITheme.ACCENT.lightened(0.2))
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(sub)
	var gap = Control.new()
	gap.custom_minimum_size = Vector2(0, 24)
	vb.add_child(gap)

	var start = Button.new()
	start.text = tr("Nueva incursión")
	start.custom_minimum_size = Vector2(300, 54)
	start.add_theme_font_size_override("font_size", 20)
	start.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	start.pressed.connect(func(): start_pressed.emit())
	vb.add_child(start)
	var quit = Button.new()
	quit.text = tr("Salir")
	quit.custom_minimum_size = Vector2(300, 44)
	quit.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	quit.pressed.connect(func(): get_tree().quit())
	vb.add_child(quit)

	var help = UITheme.label(tr("Elige tu camino por 9 pisos y derrota a Kurogane, el Oni. Combate, arriesga en los eventos y compra en la tienda.\nCombina elementos: el fuego quema, el viento propaga las llamas, el rayo castiga el sangrado…"), 14, UITheme.MUTED)
	help.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(help)

	var s = Save.stats()
	if int(s.runs) > 0:
		var line = tr("Incursiones: %d   ·   Victorias: %d   ·   Mejor piso: %d / %d   ·   Enemigos derrotados: %d") % [
			int(s.runs), int(s.wins), int(s.best_floor), MapGen.ROWS + 1, int(s.kills)]
		if Save.data.trophies.size() > 0:
			line += tr("   ·   Trofeos: %d") % Save.data.trophies.size()
		var st = UITheme.label(line, 15, UITheme.GOLD)
		st.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		vb.add_child(st)
	if Save.notice != "":
		var warn = UITheme.label(Save.notice, 14, Color("ff8a8a"))
		warn.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		vb.add_child(warn)
