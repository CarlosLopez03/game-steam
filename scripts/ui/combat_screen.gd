extends Control
## Pantalla de combate: construye la interfaz y anima los eventos del CombatManager.

signal combat_finished(won: bool, kills: int)
signal dojo_exit                     # modo entrenamiento: salir al dojo
signal dojo_restart(count: int)      # modo entrenamiento: empezar de nuevo con 1 o 3 muñecos

const CombatManager = preload("res://scripts/combat/combat_manager.gd")
const SkillDB = preload("res://scripts/data/skill_db.gd")
const UITheme = preload("res://scripts/ui/ui_theme.gd")
const FighterView = preload("res://scripts/ui/fighter_view.gd")
const ArenaBG = preload("res://scripts/ui/arena_bg.gd")
const FxNode = preload("res://scripts/ui/fx_node.gd")
const TagDB = preload("res://scripts/data/tag_db.gd")
const TagView = preload("res://scripts/ui/tag_view.gd")

const KIND_NAMES = {"combat": "Combate", "elite": "Élite", "boss": "Jefe", "dojo": "Dojo"}  # i18n

var encounter: Dictionary = {}
var autoplay := false
var debug_phase := 0   # prueba: --phase=N (1 = normal, 2 = segunda fase…; los enemigos con fases empiezan en ella)
## Dojo: contra muñecos que no atacan; el registro se cambia por un medidor de daño.
var training := false
var _dojo_label: RichTextLabel
var _cur_source := ""          # jutsu que está haciendo daño ahora
var _dmg_turn := 0
var _dmg_last := 0
var _dmg_best := 0
var _dmg_total := 0
var _turns_done := 0
var _dmg_by: Dictionary = {}     # fuente (jutsu o estado) → daño

var manager
var player_view
var enemy_views: Array = []
var view_of: Dictionary = {}
var selected_target = null
var busy := true

var arena: Control
var fighters_layer: Control
var fx_layer: Control
var skills_grid: GridContainer
var skill_buttons: Dictionary = {}
var desc_label: RichTextLabel
var log_label: RichTextLabel
var floor_label: Label
var turn_label: Label
var _hint_panel: PanelContainer   # pista de combate para quien empieza (ver _check_hint)
var _hint_label: Label


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	manager = CombatManager.new()
	if not training and Run.room_seed > 0:
		manager.fixed_seed = Run.room_seed
	manager.setup(Run.player, encounter.enemies, Run.depth(), Run.mods, bool(encounter.get("awakened", false)))
	manager.training = training
	# Prueba (--phase=N): empiezan ya en la fase N (1 = la normal), sin el aviso
	var skip = debug_phase - 1
	if skip > 0:
		for e in manager.enemies:
			if e.phases.size() >= skip:
				e.hp = int(floor(e.max_hp * float(e.phases[skip - 1].at)))
				manager._check_phase(e)
		manager._flush()
	_build_ui()
	if skip > 0 and String(encounter.get("kind", "")) == "boss":
		arena.phase = skip
		arena.mood = skip
	_create_views()
	resized.connect(_layout)
	_layout()
	if not training:
		_log_line("[color=#e8b04a]— %s —[/color]" % (tr("Piso %d: %s") % [Run.floor_num(), tr(KIND_NAMES.get(encounter.kind, ""))]))
	await _wait(0.5)
	_start_player_turn()


# --- Construcción de la interfaz ---------------------------------------------

func _build_ui() -> void:
	arena = ArenaBG.new()
	arena.zone = 0 if training else Run.zone
	add_child(arena)
	arena.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	fighters_layer = Control.new()
	fighters_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(fighters_layer)
	fighters_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	# Barra superior
	var top = HBoxContainer.new()
	add_child(top)
	top.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	top.offset_left = 22
	top.offset_right = -22
	top.offset_top = 12
	top.offset_bottom = 46
	var kind = String(encounter.get("kind", "combat"))
	var kind_col = UITheme.ACCENT if kind == "boss" else (UITheme.GOLD if kind == "elite" else UITheme.TEXT)
	var kind_name = tr("Élite despertado") if encounter.get("awakened", false) else tr(KIND_NAMES.get(kind, ""))
	floor_label = UITheme.label(tr("Piso %d / %d · %s") % [Run.floor_num(), Run.total_floors(), kind_name], 20, kind_col, true)
	top.add_child(floor_label)
	if training:
		floor_label.text = tr("Dojo  ·  Muñeco de entrenamiento")
		floor_label.add_theme_color_override("font_color", UITheme.GOLD)
	var spacer = Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(spacer)
	var hint = tr("Clic en un muñeco: objetivo  ·  1-8: jutsus  ·  Tab: cambiar objetivo  ·  Esc: salir del dojo") if training else tr("Clic en un enemigo: objetivo  ·  1-8: jutsus  ·  Tab: cambiar objetivo  ·  Esc: pausa")
	top.add_child(UITheme.label(hint, 13, UITheme.MUTED))
	var spacer2 = Control.new()
	spacer2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(spacer2)
	turn_label = UITheme.label(tr("Turno %d") % 1, 20, UITheme.TEXT, true)
	top.add_child(turn_label)

	# Panel inferior: jutsus + registro
	var bottom = HBoxContainer.new()
	add_child(bottom)
	bottom.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	bottom.offset_left = 12
	bottom.offset_right = -12
	bottom.offset_top = -198
	bottom.offset_bottom = -12
	bottom.add_theme_constant_override("separation", 12)

	var skills_panel = PanelContainer.new()
	skills_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	skills_panel.size_flags_stretch_ratio = 2.3
	bottom.add_child(skills_panel)
	var vb = VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	skills_panel.add_child(vb)
	desc_label = RichTextLabel.new()
	desc_label.bbcode_enabled = true
	desc_label.scroll_active = false
	desc_label.custom_minimum_size = Vector2(0, 42)
	desc_label.add_theme_font_size_override("normal_font_size", 14)
	desc_label.add_theme_font_size_override("bold_font_size", 15)
	vb.add_child(desc_label)
	skills_grid = GridContainer.new()
	skills_grid.columns = 4
	skills_grid.add_theme_constant_override("h_separation", 8)
	skills_grid.add_theme_constant_override("v_separation", 8)
	vb.add_child(skills_grid)
	_build_skill_buttons()
	_show_default_desc()

	var log_panel = PanelContainer.new()
	log_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bottom.add_child(log_panel)
	log_label = RichTextLabel.new()
	log_label.bbcode_enabled = true
	log_label.scroll_following = true
	log_label.add_theme_font_size_override("normal_font_size", 13)
	log_label.add_theme_font_size_override("bold_font_size", 13)
	if training:
		_build_dojo_panel(log_panel)
		log_label.visible = false   # el registro sigue existiendo (oculto) para liberarse con la pantalla
		add_child(log_label)
	else:
		log_panel.add_child(log_label)

	_build_hint()

	fx_layer = Control.new()
	fx_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(fx_layer)
	fx_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _build_skill_buttons() -> void:
	var skills = Run.player.skills
	for i in skills.size():
		var id = skills[i]
		var s = SkillDB.SKILLS[id]
		var lvl = int(Run.player.skill_levels.get(id, 1))
		var b = Button.new()
		b.custom_minimum_size = Vector2(0, 54)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.focus_mode = Control.FOCUS_NONE
		b.clip_contents = true

		var strip = ColorRect.new()
		strip.color = SkillDB.element_color(s.element)
		strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(strip)
		strip.set_anchors_and_offsets_preset(Control.PRESET_LEFT_WIDE)
		strip.offset_right = 5

		var syn_mark = "  ✦" if not TagDB.skill_synergies(id, Run.player).is_empty() else ""
		var title = UITheme.label("%d. %s%s%s" % [i + 1, tr(s.name), "  " + tr("Nv%d") % lvl if lvl > 1 else "", syn_mark], 14, UITheme.TEXT, true)
		title.mouse_filter = Control.MOUSE_FILTER_IGNORE
		title.position = Vector2(14, 6)
		b.add_child(title)

		var cost_txt = tr("Gratis") if s.cost == 0 else tr("%d CH") % s.cost
		var info = UITheme.label("%s · %s" % [cost_txt, tr(SkillDB.ELEMENTS[s.element].name)], 12, UITheme.MUTED)
		info.mouse_filter = Control.MOUSE_FILTER_IGNORE
		info.position = Vector2(14, 28)
		b.add_child(info)

		var cd = UITheme.label("", 22, UITheme.GOLD, true)
		cd.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cd.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		b.add_child(cd)
		cd.set_anchors_and_offsets_preset(Control.PRESET_RIGHT_WIDE)
		cd.offset_left = -40
		cd.offset_right = -10
		cd.vertical_alignment = VERTICAL_ALIGNMENT_CENTER

		# Aviso de combo: este jutsu, ahora, dispara un combo con el anterior
		var combo = UITheme.label("", 12, Color("ffd84a"), true)
		combo.mouse_filter = Control.MOUSE_FILTER_IGNORE
		combo.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		b.add_child(combo)
		combo.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
		combo.offset_left = -170
		combo.offset_right = -44
		combo.offset_top = 28
		combo.offset_bottom = 46

		if SkillDB.is_ultimate(id):
			# Definitivo: nombre en dorado y marco
			title.add_theme_color_override("font_color", UITheme.GOLD)
			var frame = Panel.new()
			frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
			var sb = StyleBoxFlat.new()
			sb.bg_color = Color(0, 0, 0, 0)
			sb.border_color = Color(UITheme.GOLD, 0.8)
			sb.set_border_width_all(2)
			sb.set_corner_radius_all(6)
			frame.add_theme_stylebox_override("panel", sb)
			b.add_child(frame)
			frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

		b.pressed.connect(_on_skill.bind(id))
		b.mouse_entered.connect(_show_desc.bind(id))
		b.mouse_exited.connect(_show_default_desc)
		skills_grid.add_child(b)
		skill_buttons[id] = {"button": b, "cd": cd, "info": info, "combo": combo, "element": tr(SkillDB.ELEMENTS[s.element].name)}


func _create_views() -> void:
	player_view = FighterView.new()
	fighters_layer.add_child(player_view)
	player_view.setup(Run.player)
	view_of[Run.player] = player_view
	for e in manager.enemies:
		_add_enemy_view(e)
	_ensure_target()


func _add_enemy_view(e):
	var v = FighterView.new()
	fighters_layer.add_child(v)
	v.setup(e)
	v.clicked.connect(_on_enemy_clicked)
	enemy_views.append(v)
	view_of[e] = v
	return v


func _layout() -> void:
	if player_view == null:
		return
	var ground = size.y * ArenaBG.GROUND_RATIO
	player_view.position = Vector2(size.x * 0.14, ground - FighterView.FEET_Y)
	var alive = enemy_views.filter(func(v): return not v.is_dead)
	var n = alive.size()
	var spacing = 190.0
	var center = size.x * 0.68
	for i in n:
		alive[i].position = Vector2(center + (i - (n - 1) / 2.0) * spacing - FighterView.W * 0.5, ground - FighterView.FEET_Y)


# --- Flujo de turnos ---------------------------------------------------------

func _start_player_turn() -> void:
	busy = true
	if training and manager.turn > 1:
		_dojo_close_turn()
	turn_label.text = tr("Turno %d") % manager.turn
	_banner(tr("Tu turno"), UITheme.TEXT)
	Sfx.play("turn", 0.0)
	var ev = manager.begin_player_turn()
	await _play(ev)
	if manager.finished:
		_finish()
		return
	if not manager.player_can_act:
		await _wait(0.6)
		_enemy_phase()
		return
	_ensure_target()
	busy = false
	_refresh_skills()
	_check_hint()
	if autoplay:
		await _wait(0.35)
		_auto_move()


func _on_skill(id: String) -> void:
	if busy or manager.finished:
		return
	var reason = manager.can_use(id)
	if reason != "":
		_float_text(player_view.head_global() + Vector2(0, -30), reason, Color("ff8a8a"), 18)
		Sfx.play("error", 0.0)
		return
	busy = true
	_hide_hint()
	_refresh_skills()
	_ensure_target()
	_cur_source = tr(SkillDB.SKILLS[id].name)
	var ev = manager.player_use(id, selected_target)
	await _play(ev)
	if manager.finished:
		_finish()
		return
	await _wait(0.25)
	_enemy_phase()


func _enemy_phase() -> void:
	_banner("Turno enemigo", Color("ff8a8a"))
	Sfx.play("enemy_turn", 0.0)
	await _wait(0.45)
	var ev = manager.run_enemy_phase()
	await _play(ev)
	if manager.finished:
		_finish()
		return
	_start_player_turn()


## Cambio de fase: el jefe muestra un rótulo a lo ancho y cambia el escenario;
## el élite despertado, un aviso sobre la cabeza.
func _phase_change(v, ev: Dictionary) -> void:
	Sfx.play("enrage", 0.0)
	v.cast(UITheme.ACCENT)
	_burst(v.center_global(), UITheme.ACCENT, 120.0)
	if not ev.boss:
		_float_text(v.head_global() + Vector2(0, -20), "¡%s!" % tr(ev.name), UITheme.ACCENT, 28)
		_shake(7.0)
		await _wait(0.7)
		return
	_shake(14.0)
	arena.set_phase(int(ev.phase))
	var band = ColorRect.new()
	band.color = Color(0, 0, 0, 0.0)
	band.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fx_layer.add_child(band)
	band.set_anchors_and_offsets_preset(Control.PRESET_HCENTER_WIDE)
	band.offset_top = -60
	band.offset_bottom = 60
	var title = UITheme.label(tr(ev.name), 48, UITheme.ACCENT, true)
	title.add_theme_constant_override("outline_size", 10)
	title.add_theme_color_override("font_outline_color", Color.BLACK)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	band.add_child(title)
	title.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	title.modulate.a = 0.0
	var tw = create_tween().set_parallel()
	tw.tween_property(band, "color:a", 0.6, 0.3)
	tw.tween_property(title, "modulate:a", 1.0, 0.3)
	await _wait(1.3)
	var out = create_tween().set_parallel()
	out.tween_property(band, "color:a", 0.0, 0.35)
	out.tween_property(title, "modulate:a", 0.0, 0.35)
	await _wait(0.35)
	band.queue_free()


func _finish() -> void:
	busy = true
	_refresh_skills()
	await _wait(0.5)
	var won = manager.won
	Sfx.play("victory" if won else "defeat", 0.0)
	var overlay = ColorRect.new()
	overlay.color = Color(0, 0, 0, 0.0)
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	fx_layer.add_child(overlay)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var title = UITheme.label(tr("¡Victoria!") if won else tr("Has caído..."), 64, UITheme.GOLD if won else UITheme.ACCENT, true)
	title.add_theme_constant_override("outline_size", 10)
	title.add_theme_color_override("font_outline_color", Color.BLACK)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	overlay.add_child(title)
	title.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	title.modulate.a = 0.0
	var tw = create_tween().set_parallel()
	tw.tween_property(overlay, "color:a", 0.55, 0.4)
	tw.tween_property(title, "modulate:a", 1.0, 0.4)
	await _wait(1.6)
	combat_finished.emit(won, manager.kills)


# --- Animación de eventos ----------------------------------------------------

func _play(evs: Array) -> void:
	for ev in evs:
		var v = view_of.get(ev.get("who"))
		match ev.type:
			"log":
				_log_line(ev.text)
			"action":
				await _anim_action(ev)
			"damage":
				v.hit(ev.amount)
				if training and ev.who != Run.player:
					_dojo_add(_cur_source if ev.kind == "hit" else tr(SkillDB.STATUSES[ev.kind].name), int(ev.amount))
				Sfx.play("crit" if ev.crit else ("hit" if ev.kind == "hit" else String(ev.kind)))
				var col = Color.WHITE
				var txt = str(ev.amount)
				var fsize = 26
				match ev.kind:
					"burn":
						col = SkillDB.status_color("burn")
					"bleed", "poison":
						col = SkillDB.status_color(String(ev.kind))
				if ev.crit:
					txt = "¡%d!" % ev.amount
					col = UITheme.GOLD
					fsize = 34
					_shake(7.0)
				_float_text(v.center_global() + Vector2(randf_range(-20, 20), -20), txt, col, fsize)
				await _wait(0.2)
			"heal":
				v.heal_fx(ev.amount)
				Sfx.play("heal")
				_float_text(v.center_global(), "+%d" % ev.amount, UITheme.GOOD, 24)
				await _wait(0.2)
			"chakra":
				Sfx.play("chakra")
				_float_text(v.center_global() + Vector2(0, 26), "+%d chakra" % ev.amount, UITheme.CHAKRA, 18)
				await _wait(0.15)
			"miss":
				Sfx.play("miss")
				_float_text(v.center_global(), tr("Esquiva"), UITheme.MUTED, 20)
				await _wait(0.15)
			"resist":
				Sfx.play("guard")
				_float_text(v.center_global(), tr("Resiste"), UITheme.MUTED, 20)
				await _wait(0.15)
			"status":
				v.sync_all(false)
				var info = SkillDB.STATUSES[ev.status]
				_status_sound(String(ev.status))
				_float_text(v.head_global() + Vector2(0, -10), tr(info.name), Color(info.color), 16)
				await _wait(0.12)
			"stunned":
				Sfx.play("stun")
				_float_text(v.head_global(), tr("Aturdido"), SkillDB.status_color("stun"), 22)
				await _wait(0.45)
			"death":
				Sfx.play("death")
				await v.play_death()
				_ensure_target()
			"summon":
				var nv = _add_enemy_view(ev.who)
				_layout()
				nv.appear()
				_burst(nv.center_global(), Color("b38cff"), 80.0)
				Sfx.play("summon", 0.0)
				await _wait(0.45)
			"phase":
				await _phase_change(v, ev)
			"combo":
				Sfx.play("crit", 0.0)
				_float_text(v.head_global() + Vector2(0, -60), tr("¡Combo! %s") % tr(ev.name), Color("ffd84a"), 30)
				_shake(5.0)
				await _wait(0.35)
	for vv in view_of.values():
		if not vv.is_dead:
			vv.sync_all(true)
	_refresh_skills()


func _anim_action(ev: Dictionary) -> void:
	var user_v = view_of[ev.who]
	var col = SkillDB.element_color(String(ev.element))
	_float_text(user_v.head_global() + Vector2(0, -38), ev.skill, col.lightened(0.2), 20)
	var element = String(ev.element)
	if ev.support:
		user_v.cast(col)
		Sfx.play("cast")
		_element_sound(element)
		_burst(user_v.center_global(), col, 75.0)
		await _wait(0.35)
		return
	var targets: Array = ev.targets
	if targets.is_empty():
		return
	if ev.melee and targets.size() == 1:
		var tv = view_of[targets[0]]
		Sfx.play("swing")
		await user_v.lunge_toward(tv.center_global())
		_melee_sound(ev.who, element)
		_burst(tv.center_global(), col, 55.0)
	else:
		user_v.cast(col)
		Sfx.play("cast")
		await _wait(0.12)
		if element == "neutral" or element == "viento":
			Sfx.play("throw")
		_element_sound(element)
		for t in targets:
			_projectile(user_v.center_global(), view_of[t].center_global(), col)
		await _wait(0.3)
		for t in targets:
			_burst(view_of[t].center_global(), col, 55.0)


# --- Sonido ------------------------------------------------------------------

func _element_sound(element: String) -> void:
	Sfx.play(element if Sfx.has(element) else "neutral")


## Sonido al impactar cuerpo a cuerpo: depende del arma de quien ataca.
func _melee_sound(who, element: String) -> void:
	match String(who.look):
		"ronin", "samurai":
			Sfx.play("slash")
		"oni":
			Sfx.play("heavy")
		"wolf":
			Sfx.play("bite")
		"hero", "ninja", "kunoichi":
			Sfx.play("slash", 0.1, -6.0)
	if element != "neutral":
		_element_sound(element)


func _status_sound(status: String) -> void:
	match status:
		"guard", "stun", "burn", "bleed":
			Sfx.play(status)
		_:
			Sfx.play("debuff")


# --- Efectos -----------------------------------------------------------------

func _float_text(pos: Vector2, text: String, color: Color, font_size := 22) -> void:
	var l = UITheme.label(text, font_size, color, true)
	l.add_theme_constant_override("outline_size", 6)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.size = Vector2(320, font_size + 12)
	l.position = pos - fx_layer.global_position - Vector2(160, font_size)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fx_layer.add_child(l)
	var tw = l.create_tween().set_parallel()
	tw.tween_property(l, "position:y", l.position.y - 46.0, 0.9).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.tween_property(l, "modulate:a", 0.0, 0.9).set_delay(0.35)
	tw.chain().tween_callback(l.queue_free)


func _burst(pos: Vector2, color: Color, radius: float) -> void:
	var fx = FxNode.new()
	fx.kind = "burst"
	fx.color = color
	fx.radius = radius
	fx_layer.add_child(fx)
	fx.position = pos - fx_layer.global_position
	var tw = fx.create_tween()
	tw.tween_property(fx, "progress", 1.0, 0.38)
	tw.tween_callback(fx.queue_free)


func _projectile(from: Vector2, to: Vector2, color: Color) -> void:
	var fx = FxNode.new()
	fx.kind = "orb"
	fx.color = color
	fx.radius = 8.0
	fx_layer.add_child(fx)
	fx.position = from - fx_layer.global_position
	var tw = fx.create_tween()
	tw.tween_property(fx, "position", to - fx_layer.global_position, 0.3).set_trans(Tween.TRANS_SINE)
	tw.tween_callback(fx.queue_free)


func _shake(amount: float) -> void:
	var tw = create_tween()
	for i in 5:
		var off = Vector2(randf_range(-amount, amount), randf_range(-amount, amount)) * (1.0 - i / 5.0)
		tw.tween_property(fighters_layer, "position", off, 0.035)
	tw.tween_property(fighters_layer, "position", Vector2.ZERO, 0.05)


func _banner(text: String, color: Color) -> void:
	var l = UITheme.label(text, 30, color, true)
	l.add_theme_constant_override("outline_size", 8)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.size = Vector2(size.x, 44)
	l.position = Vector2(0, 64)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.modulate.a = 0.0
	fx_layer.add_child(l)
	var tw = l.create_tween()
	tw.tween_property(l, "modulate:a", 1.0, 0.18)
	tw.tween_interval(0.6)
	tw.tween_property(l, "modulate:a", 0.0, 0.3)
	tw.tween_callback(l.queue_free)


# --- Pistas para quien empieza ----------------------------------------------

func _build_hint() -> void:
	_hint_panel = PanelContainer.new()
	_hint_panel.add_theme_stylebox_override("panel", UITheme.box(Color(0.07, 0.06, 0.1, 0.94), UITheme.GOLD.darkened(0.2), 8, 2, 8))
	_hint_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hint_panel.visible = false
	add_child(_hint_panel)
	var hb = HBoxContainer.new()
	hb.add_theme_constant_override("separation", 10)
	_hint_panel.add_child(hb)
	hb.add_child(UITheme.label(tr("Pista"), 15, UITheme.GOLD, true))
	_hint_label = UITheme.label("", 15)
	hb.add_child(_hint_label)


## Elige la pista más útil para este turno (como mucho una) y la muestra hasta que actúes.
func _check_hint() -> void:
	if training or autoplay or not Save.hints_active():
		return
	var p = Run.player
	var alive = manager.alive_enemies()
	var hint := ""
	var text := ""
	var charger = alive.filter(func(e): return String(e.intent.get("intent", "")) == "charge")
	var heals = p.skills.filter(func(id): return SkillDB.SKILLS[id].has("heal") and manager.can_use(id) == "")
	var needs_chakra = p.skills.any(func(id): return int(SkillDB.SKILLS[id].get("cost", 0)) > p.chakra)
	if not charger.is_empty() and Save.hint_left("charge"):
		hint = "charge"
		text = tr("%s prepara un golpe muy fuerte: Meditar te da Guardia (la mitad de daño), o derríbalo antes.") % tr(charger[0].display_name)
	elif needs_chakra and p.chakra < 25 and manager.can_use("meditar") == "" and Save.hint_left("chakra"):
		hint = "chakra"
		text = tr("Te queda poco chakra: Meditar recupera 40 y además te protege hasta tu próximo turno.")
	elif p.hp < p.max_hp * 0.4 and not heals.is_empty() and Save.hint_left("heal"):
		hint = "heal"
		text = tr("Tienes poca vida: %s te cura.") % tr(SkillDB.SKILLS[heals[0]].name)
	elif manager.turn == 1 and Save.hint_left("intents"):
		hint = "intents"
		text = tr("Sobre cada enemigo ves su intención: lo que hará en su turno. Úsala para decidir.")
	elif manager.turn == 2 and alive.size() >= 2 and Save.hint_left("focus"):
		hint = "focus"
		text = tr("Céntrate en un enemigo hasta derribarlo: cada uno que cae es un ataque menos. Clic para elegirlo.")
	if hint == "":
		return
	Save.mark_hint(hint)
	_hint_label.text = text
	_hint_panel.reset_size()
	# En el hueco entre las barras de vida y el panel de jutsus (no tapa nada)
	_hint_panel.position = Vector2((size.x - _hint_panel.size.x) / 2.0, size.y - 204 - _hint_panel.size.y)
	_hint_panel.modulate.a = 0.0
	_hint_panel.visible = true
	_hint_panel.create_tween().tween_property(_hint_panel, "modulate:a", 1.0, 0.25)


func _hide_hint() -> void:
	if _hint_panel:
		_hint_panel.visible = false


func _wait(seconds: float) -> void:
	# process_always = false: la animación del combate se detiene con la pausa
	await get_tree().create_timer(seconds, false).timeout


# --- Entrada y estado de la interfaz -----------------------------------------

func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey) or not event.pressed or event.echo:
		return
	if training and event.keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		dojo_exit.emit()
		return
	if event.keycode >= KEY_1 and event.keycode <= KEY_8:
		var i = event.keycode - KEY_1
		if i < Run.player.skills.size():
			_on_skill(Run.player.skills[i])
	elif event.keycode == KEY_TAB:
		var alive = manager.alive_enemies()
		if alive.size() > 0:
			var idx = alive.find(selected_target)
			_select_target(alive[(idx + 1) % alive.size()])
		get_viewport().set_input_as_handled()


func _on_enemy_clicked(v) -> void:
	if not v.is_dead and v.model.alive():
		_select_target(v.model)


func _select_target(m) -> void:
	selected_target = m
	for v in enemy_views:
		v.selected = (v.model == m)


func _ensure_target() -> void:
	if selected_target == null or not selected_target.alive():
		var alive = manager.alive_enemies()
		_select_target(alive[0] if alive.size() > 0 else null)


func _refresh_skills() -> void:
	for id in skill_buttons:
		var entry = skill_buttons[id]
		var cd = int(Run.player.cooldowns.get(id, 0))
		entry.cd.text = str(cd) if cd > 0 else ""
		var cost = manager.cost_of(id)
		var base_cost = int(SkillDB.SKILLS[id].cost)
		var cost_txt = tr("Gratis") if cost == 0 else tr("%d CH") % cost
		if cost < base_cost:
			cost_txt = tr("Gratis (equipo)")
		entry.info.text = "%s · %s" % [cost_txt, entry.element]
		entry.info.add_theme_color_override("font_color", UITheme.GOLD if cost < base_cost else UITheme.MUTED)
		var usable = manager.can_use(id) == ""
		entry.button.disabled = busy or not usable
		entry.button.modulate = Color(1, 1, 1, 1.0 if usable else 0.45)
		var combo = manager.combo_preview(id)
		entry.combo.text = ("¡%s!" % tr(combo.name)) if not combo.is_empty() and not manager.finished else ""


func _show_desc(id: String) -> void:
	var s = SkillDB.SKILLS[id]
	var lvl = int(Run.player.skill_levels.get(id, 1))
	var col = SkillDB.element_color(s.element).to_html(false)
	var meta = tr("Coste %s · Recarga %d · Nv %d") % [tr("gratis") if s.cost == 0 else str(s.cost), s.cd, lvl]
	# Solo caben dos líneas: arriba nombre, coste y etiquetas; abajo qué hace, combo y si no se puede usar
	var line1 = "[b][color=#%s]%s[/color][/b]   [color=#9a98b0]%s[/color]" % [col, tr(s.name), meta]
	var tags = TagDB.skill_tags(id)
	if not tags.is_empty():
		line1 += "   " + TagView.tags_bbcode(tags, TagDB.player_item_tags(Run.player))
		var syn = TagDB.skill_synergies(id, Run.player)
		if not syn.is_empty():
			line1 += "   [color=#7fe0a0]%s[/color]" % (tr("Combina con: %s") % ", ".join(syn))
	var line2 = tr(s.desc)
	if lvl > 1:
		line2 += " [color=#6fd39a]%s[/color]" % (tr("(+%d%% por nivel)") % ((lvl - 1) * 30))
	var combo = manager.combo_preview(id) if manager else {}
	if not combo.is_empty():
		line2 += "  [color=#ffd84a]%s[/color]" % (tr("¡Combo ahora! %s: %s") % [tr(combo.name), tr(combo.desc)])
	else:
		var after: Array = []
		for c in SkillDB.COMBOS:
			if c.to == s.element and String(s.target) in ["enemy", "all_enemies"]:
				after.append(tr("tras %s → %s") % [tr(SkillDB.ELEMENTS[c.from].name).to_lower(), tr(c.name)])
		if not after.is_empty():
			line2 += "  [color=#b8a060]%s[/color]" % (tr("Combo: %s") % ", ".join(after))
	var reason = manager.can_use(id) if manager else ""
	if reason != "":
		line2 += "  [color=#ff8a8a]%s[/color]" % reason
	desc_label.text = line1 + "\n" + line2


func _show_default_desc() -> void:
	desc_label.text = "[color=#9a98b0]%s[/color]" % tr("Pasa el ratón sobre un jutsu para ver qué hace. Pasa el ratón sobre un enemigo para ver sus estados y su próxima acción.")


func _log_line(text: String) -> void:
	log_label.append_text(text + "\n")


func _auto_move() -> void:
	var usable = Run.player.skills.filter(func(id): return manager.can_use(id) == "")
	print("[auto]   turno %d: usables %s, chakra %d" % [manager.turn, str(usable), Run.player.chakra])
	if usable.is_empty():
		return
	usable.sort_custom(func(a, b): return SkillDB.SKILLS[a].cost > SkillDB.SKILLS[b].cost)
	var alive = manager.alive_enemies()
	if alive.size() > 0:
		_select_target(alive[randi() % alive.size()])
	_on_skill(usable[0])


# --- Dojo: medidor de daño ---------------------------------------------------

func _build_dojo_panel(parent: Control) -> void:
	var vb = VBoxContainer.new()
	vb.add_theme_constant_override("separation", 6)
	parent.add_child(vb)
	_dojo_label = RichTextLabel.new()
	_dojo_label.bbcode_enabled = true
	_dojo_label.scroll_active = false
	_dojo_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_dojo_label.add_theme_font_size_override("normal_font_size", 13)
	_dojo_label.add_theme_font_size_override("bold_font_size", 14)
	vb.add_child(_dojo_label)
	var row = HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	vb.add_child(row)
	var count = encounter.enemies.size()
	for b in [[tr("Reiniciar"), func(): dojo_restart.emit(count)],
			[tr("3 muñecos") if count == 1 else tr("1 muñeco"), func(): dojo_restart.emit(3 if count == 1 else 1)],
			[tr("Salir"), func(): dojo_exit.emit()]]:
		var btn = Button.new()
		btn.text = b[0]
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.custom_minimum_size = Vector2(0, 32)
		btn.pressed.connect(b[1])
		row.add_child(btn)
	_dojo_refresh()


func _dojo_add(source: String, amount: int) -> void:
	_dmg_turn += amount
	_dmg_total += amount
	_dmg_by[source] = int(_dmg_by.get(source, 0)) + amount
	_dojo_refresh()


func _dojo_close_turn() -> void:
	_turns_done += 1
	_dmg_last = _dmg_turn
	_dmg_best = maxi(_dmg_best, _dmg_turn)
	_dmg_turn = 0
	_dojo_refresh()


func _dojo_refresh() -> void:
	if _dojo_label == null:
		return
	var avg = float(_dmg_total) / maxi(1, _turns_done) if _turns_done > 0 else 0.0
	var lines: Array = []
	lines.append("[b]%s[/b]  [color=#f0c674][b]%d[/b][/color]" % [tr("Daño este turno:"), _dmg_turn])
	lines.append(tr("Último turno: %d  ·  Mejor turno: %d") % [_dmg_last, _dmg_best])
	lines.append(tr("Total: %d en %d turnos  ·  Media: %.1f por turno") % [_dmg_total, _turns_done, avg])
	var keys = _dmg_by.keys()
	keys.sort_custom(func(a, b): return _dmg_by[a] > _dmg_by[b])
	var parts: Array = []
	for k in keys.slice(0, 6):
		parts.append("%s [b]%d[/b] [color=#8a8f9e](%d%%)[/color]" % [k, _dmg_by[k], int(round(100.0 * _dmg_by[k] / maxi(1, _dmg_total)))])
	lines.append("[color=#a59fb8]%s[/color] %s" % [tr("Por fuente:"), "  ·  ".join(parts) if not parts.is_empty() else "—"])
	_dojo_label.text = "\n".join(lines)
