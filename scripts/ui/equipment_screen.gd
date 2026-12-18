extends Control
## Equipo y bolsa: ver las 3 ranuras, cambiar objetos con la bolsa, guardar, desmantelar o tirar.
## Se abre desde el mapa (botón o tecla E). Emite `closed` al volver.
##
## Diseño en tres columnas que cabe entero en pantalla:
##   ranuras (filas compactas) + estadísticas · detalle del objeto elegido · bolsa (filas compactas)
## Al hacer clic en una fila, su tarjeta completa (con la comparativa) sale en el centro.

signal closed

const ItemDB = preload("res://scripts/data/item_db.gd")
const VillageDB = preload("res://scripts/data/village_db.gd")
const UITheme = preload("res://scripts/ui/ui_theme.gd")
const ItemView = preload("res://scripts/ui/item_view.gd")
const TagDB = preload("res://scripts/data/tag_db.gd")

const ROW_W := 320.0
const ROW_H := 64.0

var _root: HBoxContainer
var _sel_kind := ""        # "slot", "bag" o "" (nada elegido)
var _sel_key = null        # nombre de la ranura o índice de la bolsa
var _confirm_drop := false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var bg = ColorRect.new()
	bg.color = Color("0d0b17")
	add_child(bg)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var margin = MarginContainer.new()
	add_child(margin)
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 28)
	var vb = VBoxContainer.new()
	vb.add_theme_constant_override("separation", 14)
	margin.add_child(vb)

	var head = HBoxContainer.new()
	vb.add_child(head)
	var title = UITheme.label(tr("Equipo y bolsa"), 30, UITheme.GOLD, true)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	var back = Button.new()
	back.text = tr("Volver al mapa  (E)")
	back.custom_minimum_size = Vector2(220, 42)
	back.pressed.connect(_close)
	head.add_child(back)

	_root = HBoxContainer.new()
	_root.add_theme_constant_override("separation", 22)
	_root.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(_root)
	_select_default()
	_rebuild()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_E, KEY_ESCAPE]:
		get_viewport().set_input_as_handled()
		_close()


func _close() -> void:
	closed.emit()


# --- Selección --------------------------------------------------------------------

func _selected_item() -> Dictionary:
	var p = Run.player
	if _sel_kind == "bag" and int(_sel_key) < p.bag.size():
		return p.bag[int(_sel_key)]
	if _sel_kind == "slot":
		return p.equipment.get(_sel_key, {})
	return {}


## Primero lo de la bolsa (es lo que vienes a cambiar); si está vacía, la primera ranura con algo.
func _select_default() -> void:
	var p = Run.player
	_confirm_drop = false
	if p.bag.size() > 0:
		_sel_kind = "bag"
		_sel_key = 0
		return
	for slot in ItemDB.SLOTS:
		if not p.equipment.get(slot, {}).is_empty():
			_sel_kind = "slot"
			_sel_key = slot
			return
	_sel_kind = ""
	_sel_key = null


func _select(kind: String, key) -> void:
	_sel_kind = kind
	_sel_key = key
	_confirm_drop = false
	Sfx.play("pick", 0.05, -8.0)
	_rebuild()


# --- Construcción -------------------------------------------------------------------

func _rebuild() -> void:
	for c in _root.get_children():
		c.queue_free()
	var p = Run.player

	# Columna 1: ranuras + estadísticas
	var left = VBoxContainer.new()
	left.add_theme_constant_override("separation", 8)
	left.custom_minimum_size = Vector2(ROW_W, 0)
	_root.add_child(left)
	left.add_child(UITheme.label(tr("Equipado"), 17, UITheme.TEXT, true))
	for slot in ItemDB.SLOTS:
		var it: Dictionary = p.equipment.get(slot, {})
		left.add_child(_row(it, tr(ItemDB.SLOT_NAMES[slot]), _sel_kind == "slot" and _sel_key == slot,
			_select.bind("slot", slot), {}))
	var gap = Control.new()
	gap.custom_minimum_size = Vector2(0, 6)
	left.add_child(gap)
	left.add_child(_stats_panel())

	# Columna 2: detalle
	var mid = VBoxContainer.new()
	mid.add_theme_constant_override("separation", 10)
	mid.custom_minimum_size = Vector2(390, 0)
	_root.add_child(mid)
	_build_detail(mid)

	# Columna 3: bolsa
	var right = VBoxContainer.new()
	right.add_theme_constant_override("separation", 8)
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_root.add_child(right)
	right.add_child(UITheme.label(tr("Bolsa  (%d / %d)") % [p.bag.size(), ItemDB.BAG_SIZE], 17, UITheme.TEXT, true))
	for i in ItemDB.BAG_SIZE:
		if i < p.bag.size():
			var it: Dictionary = p.bag[i]
			right.add_child(_row(it, "", _sel_kind == "bag" and _sel_key == i, _select.bind("bag", i),
				p.equipment.get(it.slot, {})))
		else:
			right.add_child(_empty_row())


## Fila compacta: barra del color de la rareza, nombre, subtítulo y (en la bolsa) resumen ▲▼.
## `compare_to` = {} en las ranuras (sin resumen); en la bolsa, lo equipado en su ranura.
func _row(item: Dictionary, slot_label: String, selected: bool, on_click: Callable, compare_to: Dictionary) -> Control:
	var b = Button.new()
	b.custom_minimum_size = Vector2(ROW_W, ROW_H)
	b.focus_mode = Control.FOCUS_NONE
	var col = ItemDB.rarity_color(item) if not item.is_empty() else UITheme.MUTED
	var border = UITheme.GOLD if selected else col.darkened(0.35)
	var bgc = Color("1b1f36") if selected else Color("141729")
	b.add_theme_stylebox_override("normal", UITheme.box(bgc, border, 8, 2 if selected else 1, 0))
	b.add_theme_stylebox_override("hover", UITheme.box(Color("20253f"), UITheme.GOLD.darkened(0.2), 8, 2, 0))
	b.add_theme_stylebox_override("pressed", UITheme.box(Color("20253f"), UITheme.GOLD, 8, 2, 0))
	b.disabled = item.is_empty()
	b.add_theme_stylebox_override("disabled", UITheme.box(Color("101222"), UITheme.BORDER, 8, 1, 0))
	b.pressed.connect(on_click)

	var strip = ColorRect.new()
	strip.color = col
	strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(strip)
	strip.position = Vector2(0, 6)
	strip.size = Vector2(4, ROW_H - 12)

	var name_text = tr(item.name) if not item.is_empty() else "—"
	var name_l = UITheme.label(name_text, 16, col.lightened(0.1) if not item.is_empty() else UITheme.MUTED, true)
	name_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	name_l.position = Vector2(14, 9)
	b.add_child(name_l)

	var sub: Array = []
	if slot_label != "":
		sub.append(slot_label)
	if not item.is_empty():
		if slot_label == "":
			sub.append(tr(ItemDB.SLOT_NAMES[item.slot]))
		sub.append(tr(ItemDB.RARITIES[item.rarity].name))
		if item.has("effect"):
			sub.append("◆")
		if not TagDB.item_synergies(item, Run.player).is_empty():
			sub.append("✦")
	else:
		sub.append(tr("vacía"))
	var sub_l = UITheme.label("  ·  ".join(sub), 12, UITheme.MUTED)
	sub_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sub_l.position = Vector2(14, 36)
	b.add_child(sub_l)

	if slot_label == "" and not item.is_empty():
		var summary = _summary(item, compare_to)
		summary.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(summary)
		summary.set_anchors_and_offsets_preset(Control.PRESET_RIGHT_WIDE)
		summary.offset_left = -96
		summary.offset_right = -12
	return b


## "▲3 ▼1" frente a lo equipado (o "Nuevo" si la ranura está vacía).
func _summary(item: Dictionary, other: Dictionary) -> Control:
	var hb = HBoxContainer.new()
	hb.alignment = BoxContainer.ALIGNMENT_END
	hb.add_theme_constant_override("separation", 8)
	if other.is_empty():
		var l = UITheme.label(tr("Ranura libre"), 12, ItemView.UP, true)
		l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		hb.add_child(l)
		return hb
	var up := 0
	var down := 0
	for c in ItemDB.compare(item, other):
		if c.delta > 0:
			up += 1
		elif c.delta < 0:
			down += 1
	if ItemDB.lost_effect(item, other) != "":
		down += 1
	if item.has("effect") and ItemDB.lost_effect(other, item) != "":
		up += 1
	if up == 0 and down == 0:
		hb.add_child(UITheme.label("=", 15, UITheme.MUTED, true))
	if up > 0:
		hb.add_child(UITheme.label("▲%d" % up, 15, ItemView.UP, true))
	if down > 0:
		hb.add_child(UITheme.label("▼%d" % down, 15, ItemView.DOWN, true))
	for c in hb.get_children():
		c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return hb


func _empty_row() -> Control:
	var p = PanelContainer.new()
	p.custom_minimum_size = Vector2(ROW_W, ROW_H)
	var sb = UITheme.box(Color(0, 0, 0, 0), Color(UITheme.BORDER, 0.5), 8, 1, 0)
	p.add_theme_stylebox_override("panel", sb)
	var l = UITheme.label(tr("hueco libre"), 13, Color(UITheme.MUTED, 0.6))
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	p.add_child(l)
	return p


func _stats_panel() -> Control:
	var p = Run.player
	var panel = PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UITheme.box(Color("12142a"), UITheme.BORDER, 10, 2, 14))
	var sv = VBoxContainer.new()
	sv.add_theme_constant_override("separation", 5)
	panel.add_child(sv)
	sv.add_child(UITheme.label(tr("%s con este equipo") % p.display_name, 15, UITheme.GOLD, true))
	var grid = GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 4)
	sv.add_child(grid)
	var lines = [
		[tr("Vida"), "%d/%d" % [p.hp, p.max_hp]],
		[tr("Daño"), "%d%%" % int(round(p.power * 100))],
		[tr("Crítico"), "%d%%" % int(round(p.crit_chance * 100))],
		[tr("Esquiva"), "%d%%" % int(round(p.dodge * 100))],
		[tr("Chakra"), str(p.max_chakra)],
		[tr("Por turno"), "+%d" % p.chakra_regen],
	]
	for l in lines:
		var k = UITheme.label(l[0], 13, UITheme.MUTED)
		k.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_child(k)
		grid.add_child(UITheme.label(l[1], 14, UITheme.TEXT, true))
	return panel


func _build_detail(box: VBoxContainer) -> void:
	var p = Run.player
	var item = _selected_item()
	if item.is_empty():
		box.add_child(UITheme.label(tr("Detalle"), 17, UITheme.TEXT, true))
		var hint = UITheme.label(tr("No llevas equipo ni tienes nada en la bolsa. Los objetos se consiguen al ganar combates, en la tienda y en algunos eventos."), 14, UITheme.MUTED)
		hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		hint.custom_minimum_size = Vector2(380, 0)
		box.add_child(hint)
		return

	var from_bag = _sel_kind == "bag"
	var cur: Dictionary = p.equipment.get(item.slot, {})
	var header = tr("EN LA BOLSA") if from_bag else tr("EQUIPADO")
	box.add_child(UITheme.label(tr("Detalle"), 17, UITheme.TEXT, true))
	box.add_child(ItemView.card(item, 390, header, p, cur if from_bag else null))

	if from_bag:
		var note = tr("Frente a lo que llevas: %s") % tr(cur.name) if not cur.is_empty() else tr("Tu ranura de %s está libre.") % tr(ItemDB.SLOT_NAMES[item.slot]).to_lower()
		var nl = UITheme.label(note, 13, UITheme.MUTED)
		nl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		nl.custom_minimum_size = Vector2(380, 0)
		box.add_child(nl)

	var row = HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	box.add_child(row)
	if from_bag:
		var idx = int(_sel_key)
		var equip = Button.new()
		equip.text = tr("Equipar") if cur.is_empty() else tr("Equipar (intercambiar)")
		equip.custom_minimum_size = Vector2(0, 44)
		equip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		equip.pressed.connect(func():
			ItemDB.equip_from_bag(p, idx)
			Sfx.play("guard", 0.03)
			# el que llevabas ocupa el mismo hueco: queda elegido el objeto recién puesto
			_sel_kind = "slot"
			_sel_key = item.slot
			_confirm_drop = false
			_rebuild())
		row.add_child(equip)
		# Desmantelar da acero para la aldea; lo que no vale nada (piezas de la herrería, el trofeo
		# que llevas) solo se puede tirar. Las dos cosas piden confirmación.
		var value = VillageDB.salvage_value(item)
		var drop = Button.new()
		if value > 0:
			drop.text = tr("¿Seguro? +%d de acero") % value if _confirm_drop else tr("Desmantelar")
			drop.tooltip_text = tr("Lo deshaces por %d de acero para la aldea (si caes, conservas la mitad).") % value
		else:
			drop.text = tr("¿Seguro? Se pierde") if _confirm_drop else tr("Tirar")
		drop.custom_minimum_size = Vector2(170 if _confirm_drop else 130, 44)
		if _confirm_drop:
			drop.add_theme_color_override("font_color", VillageDB.resource_color("acero") if value > 0 else Color("ff8a8a"))
		drop.pressed.connect(func():
			if _confirm_drop:
				Run.salvage_item(p.bag[idx])
				if value > 0:
					Sfx.play("coin", 0.03)
				p.bag.remove_at(idx)
				_select_default()
			else:
				_confirm_drop = true
			_rebuild())
		row.add_child(drop)
	else:
		var stash = Button.new()
		stash.text = tr("Quitar y guardar en la bolsa")
		stash.custom_minimum_size = Vector2(0, 44)
		stash.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		stash.disabled = ItemDB.bag_full(p)
		if stash.disabled:
			stash.tooltip_text = tr("La bolsa está llena")
		stash.pressed.connect(func():
			ItemDB.unequip_to_bag(p, String(_sel_key))
			Sfx.play("pick", 0.03)
			_sel_kind = "bag"
			_sel_key = p.bag.size() - 1
			_rebuild())
		row.add_child(stash)
