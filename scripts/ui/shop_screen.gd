extends Control
## Tienda ambulante: gastar ryō en jutsus nuevos, entrenamiento, remedios u olvidar un jutsu.

signal finished

const SkillDB = preload("res://scripts/data/skill_db.gd")
const ShopDB = preload("res://scripts/data/shop_db.gd")
const ItemDB = preload("res://scripts/data/item_db.gd")
const UITheme = preload("res://scripts/ui/ui_theme.gd")
const ItemView = preload("res://scripts/ui/item_view.gd")
const TagDB = preload("res://scripts/data/tag_db.gd")
const TagView = preload("res://scripts/ui/tag_view.gd")
const EventArt = preload("res://scripts/ui/event_art.gd")

const SERVICE_INFO := {
	"train": {"name": "Entrenamiento", "desc": "Mejora un jutsu que ya tienes (a tu elección).", "col": "4ab3ff"},
	"heal": {"name": "Remedio", "desc": "Recuperas el 30% de tu vida.", "col": "6fd39a"},
	"forget": {"name": "Olvidar un jutsu", "desc": "Quita un jutsu para hacer hueco o afinar tu estilo.", "col": "b36bd6"},
}

var auto_pick := false
var _right: VBoxContainer
var _overlay: Control


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bg = ColorRect.new()
	bg.color = Color("0d0b17")
	add_child(bg)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center = CenterContainer.new()
	add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel = PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UITheme.box(UITheme.PANEL, Color("5a4a3a"), 14, 2, 16))
	center.add_child(panel)
	var hb = HBoxContainer.new()
	hb.add_theme_constant_override("separation", 22)
	panel.add_child(hb)
	var art = EventArt.new()
	art.art = "shop"
	art.custom_minimum_size = Vector2(360, 520)
	hb.add_child(art)
	_right = VBoxContainer.new()
	_right.custom_minimum_size = Vector2(700, 520)
	_right.add_theme_constant_override("separation", 6)
	hb.add_child(_right)
	_rebuild()
	if auto_pick:
		_auto_shop()


func _rebuild() -> void:
	for c in _right.get_children():
		c.queue_free()
	var p = Run.player
	var head = HBoxContainer.new()
	_right.add_child(head)
	var tv = VBoxContainer.new()
	tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(tv)
	tv.add_child(UITheme.label((tr("Tienda  ·  Piso %d") % (Run.floor_idx + 1)).to_upper(), 13, UITheme.MUTED, true))
	tv.add_child(UITheme.label(tr("El mercader ambulante"), 28, UITheme.GOLD, true))
	var money = VBoxContainer.new()
	head.add_child(money)
	var g = UITheme.label(tr("%d ryō") % p.gold, 26, UITheme.GOLD, true)
	g.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	money.add_child(g)
	var hp = UITheme.label(tr("Vida %d / %d  ·  Jutsus %d / %d") % [p.hp, p.max_hp, p.skills.size(), SkillDB.MAX_SKILLS], 13, UITheme.MUTED)
	hp.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	money.add_child(hp)

	_right.add_child(UITheme.label(tr("Pergaminos de jutsu"), 16, UITheme.TEXT, true))
	var row1 = HBoxContainer.new()
	row1.add_theme_constant_override("separation", 10)
	_right.add_child(row1)
	# "Seguir el camino" va junto al título de la segunda fila para que todo quepa en 720 px de alto.
	var row2_head = HBoxContainer.new()
	_right.add_child(row2_head)
	var row2_title = UITheme.label(tr("Equipo y servicios"), 16, UITheme.TEXT, true)
	row2_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row2_head.add_child(row2_title)
	var leave = Button.new()
	leave.text = tr("Seguir el camino")
	leave.custom_minimum_size = Vector2(220, 36)
	leave.pressed.connect(func(): finished.emit())
	row2_head.add_child(leave)
	var row2 = HBoxContainer.new()
	row2.add_theme_constant_override("separation", 10)
	_right.add_child(row2)
	for item in Run.shop:
		if item.type == "skill":
			row1.add_child(_skill_card(item))
		elif item.type == "item":
			row2.add_child(_gear_card(item))
			row2.move_child(row2.get_child(row2.get_child_count() - 1), 0)
	for item in Run.shop:
		if not (item.type in ["skill", "item"]):
			row2.add_child(_service_card(item))



func _card_base(col: Color, width := 226.0) -> Array:
	var panel = PanelContainer.new()
	panel.custom_minimum_size = Vector2(width, 0)
	panel.add_theme_stylebox_override("panel", UITheme.box(Color("161a2c"), col.darkened(0.35), 10, 2, 12))
	var vb = VBoxContainer.new()
	vb.add_theme_constant_override("separation", 6)
	panel.add_child(vb)
	return [panel, vb]


func _buy_button(item: Dictionary, vb: VBoxContainer, on_press: Callable) -> void:
	var reason = ShopDB.blocked(item, Run.player)
	var gap = Control.new()
	gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(gap)
	var b = Button.new()
	b.custom_minimum_size = Vector2(0, 40)
	if item.sold:
		b.text = tr("Vendido")
	else:
		b.text = tr("%d ryō") % int(item.price)
	b.disabled = reason != ""
	if reason != "" and not item.sold:
		b.tooltip_text = reason
		var r = UITheme.label(reason, 12, Color("ff8a8a"))
		vb.add_child(r)
	b.pressed.connect(on_press)
	vb.add_child(b)


func _skill_card(item: Dictionary) -> Control:
	var s = SkillDB.SKILLS[item.id]
	var col = SkillDB.element_color(s.element)
	var base = _card_base(col)
	var vb: VBoxContainer = base[1]
	var name_l = UITheme.label(tr(s.name), 17, col.lightened(0.15), true)
	name_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb.add_child(name_l)
	var cost = tr("Gratis") if s.cost == 0 else tr("%d chakra") % s.cost
	vb.add_child(UITheme.label("%s · %s" % [tr(SkillDB.ELEMENTS[s.element].name), cost], 12, UITheme.MUTED))
	vb.add_child(TagView.chips(TagDB.skill_tags(item.id), TagDB.player_item_tags(Run.player)))
	var d = UITheme.label(tr(s.desc), 13)
	d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	d.custom_minimum_size = Vector2(200, 66)
	vb.add_child(d)
	var syn = TagView.synergy_label(TagDB.skill_synergies(item.id, Run.player), 12, 200)
	if syn:
		vb.add_child(syn)
	_buy_button(item, vb, func(): _purchase(item))
	if item.sold:
		base[0].modulate = Color(1, 1, 1, 0.5)
	return base[0]


## Objeto de equipo: al comprarlo se equipa (sustituye al de su ranura).
func _gear_card(item: Dictionary) -> Control:
	var gear: Dictionary = item.item
	var col = ItemDB.rarity_color(gear)
	var base = _card_base(col, 236)
	base[0].add_theme_stylebox_override("panel", UITheme.box(Color("161a2c").lerp(col, 0.07), col.darkened(0.15), 10, 2, 12))
	var vb: VBoxContainer = base[1]
	var name_l = UITheme.label(tr(gear.name), 16, col.lightened(0.1), true)
	name_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb.add_child(name_l)
	vb.add_child(UITheme.label("%s · %s" % [tr(ItemDB.RARITIES[gear.rarity].name), tr(ItemDB.SLOT_NAMES[gear.slot])], 12, col.darkened(0.1)))
	for row in ItemView.compare_rows(gear, Run.player.equipment.get(gear.slot, {}), 12):
		vb.add_child(row)
	var fx = ItemDB.effect_text(gear)
	if fx != "":
		vb.add_child(ItemView.effect_label(fx, 12, 210))
		vb.add_child(TagView.chips(TagDB.item_tags(gear), TagDB.player_skill_tags(Run.player)))
		var syn = TagView.synergy_label(TagDB.item_synergies(gear, Run.player), 11, 210)
		if syn:
			vb.add_child(syn)
	var cur: Dictionary = Run.player.equipment.get(gear.slot, {})
	if not item.sold:
		var rep_text = tr("Ranura vacía")
		if not cur.is_empty():
			rep_text = tr("Sustituye a: %s") % tr(cur.name)
			rep_text += " " + (tr("(pasa a la bolsa)") if not ItemDB.bag_full(Run.player) else tr("(se pierde: bolsa llena)"))
		var rep = UITheme.label(rep_text, 11, UITheme.MUTED)
		rep.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		vb.add_child(rep)
	_buy_button(item, vb, func(): _purchase(item))
	if item.sold:
		base[0].modulate = Color(1, 1, 1, 0.5)
	return base[0]


func _service_card(item: Dictionary) -> Control:
	var info = SERVICE_INFO[item.type]
	var col = Color(info.col)
	var base = _card_base(col, 144)
	var vb: VBoxContainer = base[1]
	var title = UITheme.label(tr(info.name), 15, col, true)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb.add_child(title)
	var d = UITheme.label(tr(info.desc), 12)
	d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	d.custom_minimum_size = Vector2(118, 54)
	vb.add_child(d)
	var cb: Callable
	match String(item.type):
		"train":
			cb = func(): _pick_skill(item, tr("¿Qué jutsu entrenas?"), Run.trainable_skills())
		"forget":
			cb = func(): _pick_skill(item, tr("¿Qué jutsu olvidas?"), ShopDB.forgettable(Run.player))
		_:
			cb = func(): _purchase(item)
	_buy_button(item, vb, cb)
	if item.sold:
		base[0].modulate = Color(1, 1, 1, 0.5)
	return base[0]


func _purchase(item: Dictionary, skill_id := "") -> void:
	Run.buy(item, skill_id)
	Sfx.play("coin", 0.03)
	if item.type == "heal":
		Sfx.play("heal", 0.0)
	_close_overlay()
	_rebuild()


## Ventana para elegir el jutsu a entrenar u olvidar.
func _pick_skill(item: Dictionary, title: String, ids: Array) -> void:
	_close_overlay()
	_overlay = ColorRect.new()
	_overlay.color = Color(0, 0, 0, 0.6)
	add_child(_overlay)
	_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center = CenterContainer.new()
	_overlay.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel = PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UITheme.box(Color("12142a"), UITheme.GOLD.darkened(0.3), 12, 2, 18))
	center.add_child(panel)
	var vb = VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	panel.add_child(vb)
	vb.add_child(UITheme.label(title, 22, UITheme.GOLD, true))
	var grid = GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	vb.add_child(grid)
	for id in ids:
		var s = SkillDB.SKILLS[id]
		var lvl = int(Run.player.skill_levels.get(id, 1))
		var b = Button.new()
		b.text = "%s\n%s" % [tr(s.name), tr("Nv %d → %d") % [lvl, lvl + 1]] if item.type == "train" else "%s\n%s" % [tr(s.name), tr("Nv %d") % lvl]
		b.custom_minimum_size = Vector2(170, 60)
		b.add_theme_color_override("font_color", SkillDB.element_color(s.element).lightened(0.25))
		b.pressed.connect(func(): _purchase(item, id))
		grid.add_child(b)
	var cancel = Button.new()
	cancel.text = tr("Cancelar")
	cancel.custom_minimum_size = Vector2(160, 40)
	cancel.size_flags_horizontal = Control.SIZE_SHRINK_END
	cancel.pressed.connect(_close_overlay)
	vb.add_child(cancel)


func _close_overlay() -> void:
	if _overlay:
		_overlay.queue_free()
		_overlay = null


func _worth_buying(i: Dictionary) -> bool:
	if i.type == "item":
		return ItemDB.score(i.item) > ItemDB.score(Run.player.equipment.get(i.item.slot, {}))
	return i.type in ["skill", "train"]


## Modo automático: cura si va mal de vida, luego compra lo que pueda y se va.
func _auto_shop() -> void:
	await get_tree().create_timer(0.8).timeout
	var p = Run.player
	for item in Run.shop:
		if item.type == "heal" and p.hp < p.max_hp * 0.5 and ShopDB.blocked(item, p) == "":
			_purchase(item)
	var options = Run.shop.filter(func(i): return ShopDB.blocked(i, p) == "" and _worth_buying(i))
	options.shuffle()
	for item in options:
		if ShopDB.blocked(item, p) != "":
			continue
		var trainable = Run.trainable_skills()
		_purchase(item, trainable[0] if item.type == "train" and trainable.size() > 0 else "")
		await get_tree().create_timer(0.4).timeout
	await get_tree().create_timer(0.6).timeout
	finished.emit()
