extends Control
## Tras ganar un combate: elegir un pergamino (jutsu nuevo o mejora) o seguir sin él.
## (Descansar se hace ahora en los santuarios del mapa.)

signal finished

const SkillDB = preload("res://scripts/data/skill_db.gd")
const UITheme = preload("res://scripts/ui/ui_theme.gd")
const ArenaBG = preload("res://scripts/ui/arena_bg.gd")

var healed := 0
var gold := 0
var auto_pick := false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bg = ArenaBG.new()
	add_child(bg)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var dim = ColorRect.new()
	dim.color = Color(0.02, 0.02, 0.06, 0.7)
	add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var center = CenterContainer.new()
	add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var vb = VBoxContainer.new()
	vb.add_theme_constant_override("separation", 14)
	center.add_child(vb)

	var title = UITheme.label("Elige un pergamino", 40, UITheme.GOLD, true)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(title)
	var p = Run.player
	var sub = "Vida %d / %d (+%d de respiro)  ·  Jutsus %d / %d  ·  Piso %d de %d superado" % [
		p.hp, p.max_hp, healed, p.skills.size(), SkillDB.MAX_SKILLS, Run.floor_idx + 1, Run.total_floors()]
	var subl = UITheme.label(sub, 15, UITheme.MUTED)
	subl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(subl)
	if gold > 0:
		var gl = UITheme.label("+%d ryō  (tienes %d)" % [gold, p.gold], 18, UITheme.GOLD, true)
		gl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		vb.add_child(gl)
		Sfx.play("coin", 0.03, -3.0)

	var cards = HBoxContainer.new()
	cards.alignment = BoxContainer.ALIGNMENT_CENTER
	cards.add_theme_constant_override("separation", 16)
	vb.add_child(cards)
	var options = Run.reward_options()
	for id in options:
		cards.add_child(_card(id))
	if options.is_empty():
		var none = UITheme.label("Ya dominas todos tus jutsus.", 16, UITheme.MUTED)
		cards.add_child(none)

	var skip = Button.new()
	skip.text = "Seguir sin pergamino"
	skip.custom_minimum_size = Vector2(300, 42)
	skip.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	skip.pressed.connect(_on_skip)
	vb.add_child(skip)

	if auto_pick:
		await get_tree().create_timer(0.8).timeout
		if options.size() > 0:
			_on_pick(options[0])
		else:
			_on_skip()


func _card(id: String) -> Control:
	var s = SkillDB.SKILLS[id]
	var owned = id in Run.player.skills
	var next_lvl = int(Run.player.skill_levels.get(id, 1)) + 1
	var col = SkillDB.element_color(s.element)

	var panel = PanelContainer.new()
	panel.custom_minimum_size = Vector2(250, 300)
	panel.add_theme_stylebox_override("panel", UITheme.box(UITheme.PANEL, col.darkened(0.2), 12, 2, 16))
	var vb = VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	panel.add_child(vb)

	var tag = UITheme.label("MEJORA → Nv %d" % next_lvl if owned else "NUEVO JUTSU", 12,
		UITheme.GOOD if owned else UITheme.GOLD, true)
	vb.add_child(tag)
	var name_l = UITheme.label(s.name, 22, col.lightened(0.15), true)
	name_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb.add_child(name_l)
	var cost = "Gratis" if s.cost == 0 else "%d chakra" % s.cost
	vb.add_child(UITheme.label("%s · %s · Recarga %d" % [SkillDB.ELEMENTS[s.element].name, cost, s.cd], 13, UITheme.MUTED))
	var sep = HSeparator.new()
	vb.add_child(sep)
	var desc = UITheme.label(s.desc, 15)
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.custom_minimum_size = Vector2(218, 0)
	desc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(desc)
	if owned:
		var up = UITheme.label("+30% de daño/curación y +1 a sus estados.", 13, UITheme.GOOD)
		up.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		vb.add_child(up)
	var b = Button.new()
	b.text = "Mejorar" if owned else "Aprender"
	b.custom_minimum_size = Vector2(0, 42)
	b.pressed.connect(_on_pick.bind(id))
	vb.add_child(b)
	return panel


func _on_pick(id: String) -> void:
	Run.apply_reward(id)
	finished.emit()


func _on_skip() -> void:
	finished.emit()
