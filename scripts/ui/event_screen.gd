extends Control
## Pantalla de evento: ilustración, historia y decisiones.
## Al terminar emite finished(fight): fight es {} o el encuentro que hay que luchar.

signal finished(fight: Dictionary)
signal chosen(fight: Dictionary)   # ya aplicado el resultado (se guarda: cerrar no deja elegir otra vez)

const EventDB = preload("res://scripts/data/event_db.gd")
const UITheme = preload("res://scripts/ui/ui_theme.gd")
const EventArt = preload("res://scripts/ui/event_art.gd")

var event_id := ""
var auto_pick := false

var _ev: Dictionary
var _text: RichTextLabel
var _options_box: VBoxContainer
var _fight: Dictionary = {}
var _hp_label: Label
var _chosen := false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_ev = EventDB.EVENTS[event_id]
	var bg = ColorRect.new()
	bg.color = Color("0d0b17")
	add_child(bg)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var center = CenterContainer.new()
	add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel = PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UITheme.box(UITheme.PANEL, Color("5a4a3a"), 14, 2, 22))
	center.add_child(panel)
	var hb = HBoxContainer.new()
	hb.add_theme_constant_override("separation", 26)
	panel.add_child(hb)

	var art = EventArt.new()
	art.art = String(_ev.art)
	art.custom_minimum_size = Vector2(440, 480)
	hb.add_child(art)

	var vb = VBoxContainer.new()
	vb.custom_minimum_size = Vector2(520, 480)
	vb.add_theme_constant_override("separation", 12)
	hb.add_child(vb)
	vb.add_child(UITheme.label((tr("Evento  ·  Piso %d") % (Run.floor_idx + 1)).to_upper(), 13, UITheme.MUTED, true))
	vb.add_child(UITheme.label(tr(String(_ev.title)), 32, UITheme.GOLD, true))
	_text = RichTextLabel.new()
	_text.bbcode_enabled = true
	_text.fit_content = true
	_text.scroll_active = false
	_text.add_theme_font_size_override("normal_font_size", 17)
	_text.add_theme_font_size_override("italics_font_size", 17)
	_text.text = tr(String(_ev.text))
	vb.add_child(_text)
	var p = Run.player
	_hp_label = UITheme.label(tr("Vida %d / %d") % [p.hp, p.max_hp], 14, UITheme.MUTED)
	vb.add_child(_hp_label)
	var gap = Control.new()
	gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(gap)
	_options_box = VBoxContainer.new()
	_options_box.add_theme_constant_override("separation", 10)
	vb.add_child(_options_box)
	var enabled: Array = []
	for i in _ev.options.size():
		var opt = _ev.options[i]
		var blocked = EventDB.option_blocked(opt, p)
		_options_box.add_child(_option_button(opt, blocked, i))
		if blocked == "":
			enabled.append(i)

	if auto_pick:
		await get_tree().create_timer(0.8).timeout
		_choose(enabled[randi_range(0, enabled.size() - 1)])


func _option_button(opt: Dictionary, blocked: String, idx: int) -> Control:
	var b = Button.new()
	b.custom_minimum_size = Vector2(520, 62)
	b.disabled = blocked != ""
	b.pressed.connect(_choose.bind(idx))
	var t = UITheme.label(tr(String(opt.text)), 17, UITheme.TEXT, true)
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	t.position = Vector2(16, 8)
	b.add_child(t)
	var hint = blocked if blocked != "" else tr(String(opt.hint))
	var h = UITheme.label(hint, 13, Color("ff8a8a") if blocked != "" else UITheme.MUTED)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.position = Vector2(16, 34)
	b.add_child(h)
	return b


func _choose(idx: int) -> void:
	if _chosen:
		return
	_chosen = true
	var opt = _ev.options[idx]
	var outcome = EventDB.roll_outcome(opt, Run.rng)
	for i in opt.outcomes.size():   # enciclopedia: este resultado ya lo has visto
		if String(opt.outcomes[i].text) == String(outcome.text):
			Run.discover(Run.CodexDB.outcome_key(event_id, idx, i))
	var effects: Dictionary = outcome.effects
	var lines = EventDB.apply(effects, Run.player, Run.rng, Run.floor_idx, Run.loot)
	_fight = effects.get("fight", {})
	chosen.emit(_fight)
	for c in _options_box.get_children():
		c.queue_free()

	var txt = "[i]%s[/i]\n\n[color=#e8b04a]» %s[/color]\n\n%s" % [tr(String(opt.text)), tr(String(outcome.text)), _effects_bbcode(lines)]
	_text.text = txt
	_hp_label.text = tr("Vida %d / %d") % [Run.player.hp, Run.player.max_hp]
	_play_sound(effects)

	var cont = Button.new()
	cont.text = tr("¡A luchar!") if not _fight.is_empty() else tr("Continuar")
	cont.custom_minimum_size = Vector2(240, 48)
	cont.size_flags_horizontal = Control.SIZE_SHRINK_END
	cont.pressed.connect(func(): finished.emit(_fight))
	_options_box.add_child(cont)
	if auto_pick:
		await get_tree().create_timer(0.8).timeout
		finished.emit(_fight)


func _effects_bbcode(lines: Array) -> String:
	var out: Array = []
	for l in lines:
		var col = "#ff8a8a" if String(l).begins_with("-") else "#6fd39a"
		out.append("[color=%s]%s[/color]" % [col, l])
	return "\n".join(out)


func _play_sound(effects: Dictionary) -> void:
	if effects.has("fight"):
		Sfx.play("enemy_turn", 0.0)
	elif effects.has("damage") and not (effects.has("learn") or effects.has("upgrade") or effects.has("max_hp")):
		Sfx.play("hit", 0.0)
	elif effects.has("heal_pct"):
		Sfx.play("heal", 0.0)
	elif effects.is_empty():
		Sfx.play("click", 0.0)
	else:
		Sfx.play("chakra", 0.0)
