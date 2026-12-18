extends RefCounted
## Tarjeta de un objeto de equipo (nombre con el color de su rareza, ranura y bonos).

const ItemDB = preload("res://scripts/data/item_db.gd")
const UITheme = preload("res://scripts/ui/ui_theme.gd")
const TagDB = preload("res://scripts/data/tag_db.gd")
const TagView = preload("res://scripts/ui/tag_view.gd")

const UP := Color("6fe08f")
const DOWN := Color("ff7a7a")


## `header` es un rótulo opcional encima (p. ej. "NUEVO" o "EQUIPADO").
## Con `player`, muestra las etiquetas resaltando las que combinan con sus jutsus.
## Con `compare_to` (lo que llevas equipado; {} = ranura vacía), cada bono lleva una flecha
## verde ▲ o roja ▼ con la diferencia, y se listan los bonos y el efecto que perderías.
static func card(item: Dictionary, width := 260.0, header := "", player = null, compare_to = null) -> PanelContainer:
	var panel = PanelContainer.new()
	panel.custom_minimum_size = Vector2(width, 0)
	var vb = VBoxContainer.new()
	vb.add_theme_constant_override("separation", 6)
	panel.add_child(vb)
	if header != "":
		vb.add_child(UITheme.label(header, 12, UITheme.MUTED, true))
	if item.is_empty():
		panel.add_theme_stylebox_override("panel", UITheme.box(Color("12142a"), UITheme.BORDER, 10, 2, 14))
		vb.add_child(UITheme.label(TranslationServer.translate("Ranura vacía"), 17, UITheme.MUTED, true))
		var hint = UITheme.label(TranslationServer.translate("No llevas nada en esta ranura."), 13, UITheme.MUTED)
		hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		vb.add_child(hint)
		return panel
	var col = ItemDB.rarity_color(item)
	var bg = Color("161a2c").lerp(col, 0.07)
	var border_w = 3 if item.rarity == "legendario" else 2
	panel.add_theme_stylebox_override("panel", UITheme.box(bg, col.darkened(0.15), 10, border_w, 14))
	var name_l = UITheme.label(TranslationServer.translate(item.name), 19, col.lightened(0.1), true)
	name_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb.add_child(name_l)
	var sub = "%s  ·  %s" % [TranslationServer.translate(ItemDB.RARITIES[item.rarity].name),
		TranslationServer.translate(ItemDB.SLOT_NAMES[item.slot])]
	if item.has("forge"):
		sub += "  ·  " + TranslationServer.translate("Herrería Nv %d") % int(item.forge)
	if item.get("carried", false):
		sub += "  ·  " + TranslationServer.translate("Trofeo a la mitad")
	vb.add_child(UITheme.label(sub, 13, col.darkened(0.1)))
	var sep = HSeparator.new()
	vb.add_child(sep)
	if compare_to == null:
		for line in ItemDB.stat_lines(item.stats):
			vb.add_child(UITheme.label(line, 15, UITheme.TEXT))
	else:
		for row in compare_rows(item, compare_to, 15):
			vb.add_child(row)
	var fx = ItemDB.effect_text(item)
	if fx != "":
		vb.add_child(effect_label(fx, 14, width - 30))
	if compare_to != null:
		var lost = ItemDB.lost_effect(item, compare_to)
		if lost != "":
			var ll = UITheme.label("▼ " + TranslationServer.translate("Pierdes: %s") % lost, 13, DOWN)
			ll.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			ll.custom_minimum_size = Vector2(width - 30, 0)
			vb.add_child(ll)
	var tags = TagDB.item_tags(item)
	if not tags.is_empty():
		var owned = TagDB.player_skill_tags(player) if player != null else []
		vb.add_child(TagView.chips(tags, owned))
		if player != null:
			var syn = TagView.synergy_label(TagDB.item_synergies(item, player), 13, width - 30)
			if syn:
				vb.add_child(syn)
	return panel


## Filas "bono  ▲ +4%" comparando con `other`. Los bonos que solo tiene `other` salen en rojo.
static func compare_rows(item: Dictionary, other: Dictionary, font_size := 15) -> Array:
	var rows: Array = []
	for c in ItemDB.compare(item, other):
		var row = HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		var has_it = item.stats.has(c.stat)
		var text = ItemDB.stat_text(c.stat, c.value) if has_it else ItemDB.stat_text(c.stat, c.delta)
		var main = UITheme.label(text, font_size, UITheme.TEXT if has_it else DOWN)
		main.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(main)
		var d: float = c.delta
		var tag: Label
		if d > 0.0:
			tag = UITheme.label("▲ " + ItemDB.stat_amount(c.stat, d), font_size - 2, UP, true)
		elif d < 0.0:
			tag = UITheme.label("▼ " + ItemDB.stat_amount(c.stat, d), font_size - 2, DOWN, true)
		else:
			tag = UITheme.label("=", font_size - 2, UITheme.MUTED, true)
		tag.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(tag)
		rows.append(row)
	return rows


## Línea del efecto especial: dorada, con un rombo delante.
static func effect_label(text: String, font_size := 14, width := 230.0) -> Label:
	var l = UITheme.label("◆ " + text, font_size, Color("ffd27a"))
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(width, 0)
	return l
