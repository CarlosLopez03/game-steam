extends Control
## Botín: muestra cada objeto de Run.loot junto al que llevas en esa ranura, y eliges
## equiparlo (el anterior pasa a la bolsa si cabe), guardarlo en la bolsa, desmantelarlo (acero
## para la aldea) o dejarlo.
## Emite `finished` al acabar la cola.

signal finished

const ItemDB = preload("res://scripts/data/item_db.gd")
const VillageDB = preload("res://scripts/data/village_db.gd")
const UITheme = preload("res://scripts/ui/ui_theme.gd")
const ArenaBG = preload("res://scripts/ui/arena_bg.gd")
const ItemView = preload("res://scripts/ui/item_view.gd")

var auto_pick := false
var _box: VBoxContainer


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bg = ArenaBG.new()
	bg.zone = Run.zone
	add_child(bg)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var dim = ColorRect.new()
	dim.color = Color(0.02, 0.02, 0.06, 0.7)
	add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center = CenterContainer.new()
	add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_box = VBoxContainer.new()
	_box.add_theme_constant_override("separation", 16)
	center.add_child(_box)
	_show_next()


func _show_next() -> void:
	for c in _box.get_children():
		c.queue_free()
	if Run.loot.is_empty():
		finished.emit()
		return
	var item: Dictionary = Run.loot[0]
	var col = ItemDB.rarity_color(item)
	Sfx.play("coin" if item.rarity == "comun" else "pick", 0.03)

	var title = UITheme.label(tr("¡Botín!"), 40, UITheme.GOLD, true)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_box.add_child(title)
	var sub = UITheme.label(tr("Has encontrado: %s") % tr(item.name), 18, col.lightened(0.1))
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_box.add_child(sub)

	var row = HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 24)
	_box.add_child(row)
	var current: Dictionary = Run.player.equipment.get(item.slot, {})
	row.add_child(ItemView.card(item, 290, tr("NUEVO"), Run.player, current))
	var arrow = UITheme.label("vs", 26, UITheme.MUTED, true)
	arrow.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(arrow)
	var cur_card = ItemView.card(current, 290, tr("EQUIPADO"), Run.player)
	cur_card.modulate = Color(1, 1, 1, 0.85)
	row.add_child(cur_card)

	var full = ItemDB.bag_full(Run.player)
	var note_text: String
	if current.is_empty():
		note_text = tr("La ranura está vacía: equiparlo no tiene coste.")
	elif full:
		note_text = tr("Tu bolsa está llena: si lo equipas, el objeto que llevas se pierde.")
	else:
		note_text = tr("Si lo equipas, el que llevas pasa a la bolsa.")
	note_text += "   " + tr("Bolsa: %d / %d") % [Run.player.bag.size(), ItemDB.BAG_SIZE]
	if Run.salvage > 0:
		note_text += "   " + tr("Desmantelado en esta incursión: %d de acero") % Run.salvage
	var note = UITheme.label(note_text, 13, UITheme.MUTED)
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_box.add_child(note)

	var buttons = HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override("separation", 16)
	_box.add_child(buttons)
	var equip = Button.new()
	equip.text = tr("Equipar")
	equip.custom_minimum_size = Vector2(200, 48)
	equip.pressed.connect(_on_equip)
	buttons.add_child(equip)
	var stash = Button.new()
	stash.text = tr("Guardar en la bolsa")
	stash.custom_minimum_size = Vector2(200, 48)
	stash.disabled = full
	if full:
		stash.tooltip_text = tr("La bolsa está llena. Puedes tirar objetos desde Equipo y bolsa, en el mapa.")
	stash.pressed.connect(_on_stash)
	buttons.add_child(stash)
	var value = VillageDB.salvage_value(item)
	var salv = Button.new()
	salv.text = tr("Desmantelar  ·  +%d de acero") % value
	salv.custom_minimum_size = Vector2(240, 48)
	salv.add_theme_color_override("font_color", VillageDB.resource_color("acero"))
	salv.tooltip_text = tr("El acero se suma a lo que ganas en la incursión (si caes, conservas la mitad).")
	salv.disabled = value <= 0
	salv.pressed.connect(_on_salvage)
	buttons.add_child(salv)
	var leave = Button.new()
	leave.text = tr("Dejarlo")
	leave.custom_minimum_size = Vector2(160, 48)
	leave.pressed.connect(_on_leave)
	buttons.add_child(leave)

	if auto_pick:
		await get_tree().create_timer(0.6).timeout
		if is_inside_tree():
			if ItemDB.score(item) > ItemDB.score(current):
				_on_equip()
			elif value > 0:
				_on_salvage()
			else:
				_on_leave()


func _on_equip() -> void:
	if Run.loot.is_empty():
		return
	var item = Run.loot.pop_front()
	ItemDB.equip_keep_old(Run.player, item)
	Sfx.play("guard", 0.03)
	_show_next()


func _on_stash() -> void:
	if Run.loot.is_empty() or ItemDB.bag_full(Run.player):
		return
	ItemDB.stash(Run.player, Run.loot.pop_front())
	Sfx.play("pick", 0.03)
	_show_next()


func _on_salvage() -> void:
	if Run.loot.is_empty() or VillageDB.salvage_value(Run.loot[0]) <= 0:
		return
	Run.salvage_item(Run.loot.pop_front())
	Sfx.play("coin", 0.03)
	_show_next()


func _on_leave() -> void:
	if Run.loot.is_empty():
		return
	Run.loot.pop_front()
	_show_next()
