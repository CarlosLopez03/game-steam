extends Control
## Santuario: descansar (recuperar vida) o entrenar (mejorar un jutsu que ya tienes).

signal finished

const SkillDB = preload("res://scripts/data/skill_db.gd")
const UITheme = preload("res://scripts/ui/ui_theme.gd")
const ArenaBG = preload("res://scripts/ui/arena_bg.gd")

var auto_pick := false
var _vb: VBoxContainer
var _choice_row: HBoxContainer
var _train_row: HBoxContainer
var _done := false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bg = ArenaBG.new()
	bg.zone = Run.zone
	add_child(bg)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var dim = ColorRect.new()
	dim.color = Color(0.03, 0.02, 0.05, 0.66)
	add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var fire = _Campfire.new()
	add_child(fire)
	fire.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var center = CenterContainer.new()
	add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_vb = VBoxContainer.new()
	_vb.add_theme_constant_override("separation", 14)
	center.add_child(_vb)

	var title = UITheme.label(tr("Santuario"), 42, UITheme.GOLD, true)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_vb.add_child(title)
	var p = Run.player
	var sub = UITheme.label(tr("Una hoguera tranquila entre los árboles. Vida %d / %d") % [p.hp, p.max_hp], 16, UITheme.MUTED)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_vb.add_child(sub)

	_choice_row = HBoxContainer.new()
	_choice_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_choice_row.add_theme_constant_override("separation", 24)
	_vb.add_child(_choice_row)
	var heal_amount = mini(int(p.max_hp * Run.REST_HEAL), p.max_hp - p.hp)
	_choice_row.add_child(_option(tr("Descansar"), tr("Recupera el %d%% de tu vida máxima (+%d).") % [int(Run.REST_HEAL * 100), heal_amount],
		UITheme.GOOD, _on_rest, false))
	var trainable = Run.trainable_skills()
	var train_desc = tr("Mejora un jutsu que ya tienes: +30% de daño/curación y +1 a sus estados.")
	if trainable.is_empty():
		train_desc = tr("Ya dominas al máximo todos tus jutsus.")
	_choice_row.add_child(_option(tr("Entrenar"), train_desc, UITheme.CHAKRA, _on_train, trainable.is_empty()))

	if auto_pick:
		await get_tree().create_timer(0.8).timeout
		if p.hp < p.max_hp * 0.6 or trainable.is_empty():
			_on_rest()
		else:
			_upgrade(trainable[randi_range(0, trainable.size() - 1)])


func _option(title: String, desc: String, col: Color, cb: Callable, disabled: bool) -> Control:
	var panel = PanelContainer.new()
	panel.custom_minimum_size = Vector2(300, 210)
	panel.add_theme_stylebox_override("panel", UITheme.box(UITheme.PANEL, col.darkened(0.3), 12, 2, 18))
	var vb = VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	panel.add_child(vb)
	vb.add_child(UITheme.label(title, 26, col, true))
	var d = UITheme.label(desc, 15)
	d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	d.custom_minimum_size = Vector2(264, 0)
	d.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(d)
	var b = Button.new()
	b.text = title
	b.disabled = disabled
	b.custom_minimum_size = Vector2(0, 44)
	b.pressed.connect(cb)
	vb.add_child(b)
	return panel


func _on_rest() -> void:
	if _done:
		return
	_done = true
	var healed = Run.rest()
	Sfx.play("heal", 0.0)
	_flash(tr("+%d de vida") % healed, UITheme.GOOD)


## Muestra los jutsus que se pueden mejorar.
func _on_train() -> void:
	if _done or _train_row:
		return
	_choice_row.visible = false
	var lbl = UITheme.label(tr("¿Qué jutsu entrenas?"), 20, UITheme.TEXT, true)
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_vb.add_child(lbl)
	_train_row = HBoxContainer.new()
	_train_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_train_row.add_theme_constant_override("separation", 10)
	_vb.add_child(_train_row)
	for id in Run.trainable_skills():
		var s = SkillDB.SKILLS[id]
		var lvl = int(Run.player.skill_levels.get(id, 1))
		var b = Button.new()
		b.text = "%s\n%s" % [tr(s.name), tr("Nv %d → %d") % [lvl, lvl + 1]]
		b.custom_minimum_size = Vector2(170, 64)
		b.add_theme_color_override("font_color", SkillDB.element_color(s.element).lightened(0.25))
		b.pressed.connect(_upgrade.bind(id))
		_train_row.add_child(b)
	var back = Button.new()
	back.text = tr("Volver")
	back.custom_minimum_size = Vector2(160, 40)
	back.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	back.pressed.connect(func():
		lbl.queue_free()
		_train_row.queue_free()
		_train_row = null
		back.queue_free()
		_choice_row.visible = true)
	_vb.add_child(back)


func _upgrade(id: String) -> void:
	if _done:
		return
	_done = true
	Run.apply_reward(id)
	Sfx.play("chakra", 0.0)
	_flash("%s  →  Nv %d" % [SkillDB.SKILLS[id].name, Run.player.skill_levels[id]], UITheme.CHAKRA)


func _flash(text: String, col: Color) -> void:
	for c in _vb.get_children():
		if c != _vb.get_child(0):
			c.visible = false
	var l = UITheme.label(text, 30, col, true)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_vb.add_child(l)
	await get_tree().create_timer(1.1).timeout
	finished.emit()


## Hoguera animada en la parte baja de la pantalla.
class _Campfire extends Control:
	var t := 0.0

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _process(delta: float) -> void:
		t += delta
		queue_redraw()

	func _draw() -> void:
		var c = Vector2(size.x * 0.5, size.y - 70.0)
		var flicker = 1.0 + 0.06 * sin(t * 6.0)
		for i in 10:
			draw_circle(c + Vector2(0, -20), (160.0 - i * 14.0) * flicker, Color(1.0, 0.55, 0.2, 0.018))
		draw_line(c + Vector2(-40, 10), c + Vector2(40, -6), Color("4a2e1c"), 10.0, true)
		draw_line(c + Vector2(-40, -6), c + Vector2(40, 10), Color("5a3a24"), 10.0, true)
		for i in 3:
			var w = 26.0 - i * 7.0
			var h = 62.0 - i * 16.0 + sin(t * (7.0 + i) + i) * 5.0
			var col = [Color("d9452a"), Color("f28a2e"), Color("ffd35a")][i]
			draw_colored_polygon(PackedVector2Array([c + Vector2(-w, 0), c + Vector2(sin(t * 5.0 + i) * 4.0, -h), c + Vector2(w, 0)]), col)
		for i in 6:
			var ph = fmod(t * 0.6 + i / 6.0, 1.0)
			draw_circle(c + Vector2(sin(i * 2.3 + t) * 20.0, -40.0 - ph * 120.0), 2.0 * (1.0 - ph), Color(1.0, 0.7, 0.3, 1.0 - ph))
