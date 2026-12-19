extends Control
## Pantalla de título.

signal start_pressed
signal continue_pressed
signal village_pressed
signal codex_pressed

const UITheme = preload("res://scripts/ui/ui_theme.gd")
const ArenaBG = preload("res://scripts/ui/arena_bg.gd")
const MapGen = preload("res://scripts/data/map_gen.gd")
const VillageDB = preload("res://scripts/data/village_db.gd")

var _confirm_new := false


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

	# Con una incursión guardada: «Continuar» primero y «Nueva incursión» pide confirmación,
	# porque la guardada cuenta como abandonada.
	var saved = Save.load_run() if Save.has_run() else {}
	if not saved.is_empty():
		var cont = Button.new()
		cont.text = tr("Continuar  ·  Piso %d") % (int(saved.get("zone", 0)) * Run.ZoneDB.FLOORS + int(saved.get("floor_idx", 0)) + 1)
		cont.custom_minimum_size = Vector2(300, 54)
		cont.add_theme_font_size_override("font_size", 20)
		cont.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		cont.pressed.connect(func(): continue_pressed.emit())
		vb.add_child(cont)
		var p: Dictionary = saved.get("player", {})
		var info = UITheme.label(tr("Vida %d / %d  ·  %d ryō  ·  %d enemigos derrotados") % [int(p.get("hp", 0)), int(p.get("max_hp", 0)),
			int(p.get("gold", 0)), int(saved.get("kills", 0))], 13, UITheme.MUTED)
		info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		vb.add_child(info)
		cont.grab_focus.call_deferred()
	var start = Button.new()
	start.text = tr("Nueva incursión")
	start.custom_minimum_size = Vector2(300, 44 if not saved.is_empty() else 54)
	if saved.is_empty():
		start.add_theme_font_size_override("font_size", 20)
	start.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var at_cross = String(saved.get("phase", "")) == "crossroads"   # Kurogane ya vencido: cuenta como volver
	if at_cross:
		start.tooltip_text = tr("Ya venciste a Kurogane: la incursión guardada cuenta como volver a la aldea.")
	else:
		start.tooltip_text = tr("La incursión guardada cuenta como abandonada: recibes la mitad de sus recursos.") if not saved.is_empty() else ""
	start.pressed.connect(func():
		if saved.is_empty() or _confirm_new:
			start_pressed.emit()
			return
		_confirm_new = true
		start.text = tr("¿Dejar la guardada? Cuenta como volver a la aldea") if at_cross else tr("¿Abandonar la guardada? Cuenta como derrota")
		start.add_theme_color_override("font_color", Color("ff8a8a"))
		start.custom_minimum_size = Vector2(380, 44))
	vb.add_child(start)
	var village = Button.new()
	village.text = tr("Aldea")
	village.custom_minimum_size = Vector2(300, 44)
	village.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	village.pressed.connect(func(): village_pressed.emit())
	vb.add_child(village)
	var codex = Button.new()
	codex.text = tr("Enciclopedia")
	codex.custom_minimum_size = Vector2(300, 44)
	codex.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	codex.pressed.connect(func(): codex_pressed.emit())
	vb.add_child(codex)
	var quit = Button.new()
	quit.text = tr("Salir")
	quit.custom_minimum_size = Vector2(300, 44)
	quit.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	quit.pressed.connect(func(): get_tree().quit())
	vb.add_child(quit)

	var help = UITheme.label(tr("Elige tu camino por 9 pisos y derrota a Kurogane, el Oni; después, si te atreves, el Bosque de bambú. Combate, arriesga en los eventos y compra en la tienda.\nCombina elementos: el fuego quema, el viento propaga las llamas, el rayo castiga el sangrado…"), 14, UITheme.MUTED)
	help.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(help)

	var s = Save.stats()
	if int(s.runs) > 0:
		var line = tr("Incursiones: %d   ·   Victorias: %d   ·   Mejor piso: %d / %d   ·   Enemigos derrotados: %d") % [
			int(s.runs), int(s.wins), int(s.best_floor), MapGen.ROWS + 1, int(s.kills)]
		var owned = Save.owned_trophies().size()
		if owned > 0:
			line += tr("   ·   Trofeos: %d / %d") % [owned, VillageDB.ItemDB.LEGENDARIES.size()]
		var st = UITheme.label(line, 15, UITheme.GOLD)
		st.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		vb.add_child(st)
	var res = Save.resources()
	if int(res.get("acero", 0)) > 0 or int(res.get("tinta", 0)) > 0:
		var rl = RichTextLabel.new()
		rl.bbcode_enabled = true
		rl.fit_content = true
		rl.autowrap_mode = TextServer.AUTOWRAP_OFF
		rl.scroll_active = false
		rl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		rl.add_theme_font_size_override("normal_font_size", 15)
		rl.add_theme_font_size_override("bold_font_size", 15)
		var parts: Array = []
		for id in VillageDB.ORDER:
			parts.append("[color=#%s][b]%d[/b] %s[/color]" % [VillageDB.RESOURCES[id].color, int(res.get(id, 0)), VillageDB.resource_name(id).to_lower()])
		rl.text = "[center]%s  %s[/center]" % [tr("Aldea:"), "   ·   ".join(parts)]
		rl.custom_minimum_size = Vector2(700, 0)
		rl.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		vb.add_child(rl)
	var carry = Save.carried_trophy()
	if carry != "":
		var cl = UITheme.label(tr("Llevarás %s. %s. %s.") % [tr(VillageDB.ItemDB.LEGENDARIES[carry].name), VillageDB.cost_text(), VillageDB.reward_text()], 14, Color("ff8a8a"))
		cl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		vb.add_child(cl)
	if Save.notice != "":
		var warn = UITheme.label(Save.notice, 14, Color("ff8a8a"))
		warn.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		vb.add_child(warn)
