extends RefCounted
## Fichas de etiquetas de sinergia y la línea "Combina con: …".
## Una ficha que coincide con algo que ya tienes se pinta rellena; las demás, solo con borde.

const TagDB = preload("res://scripts/data/tag_db.gd")
const UITheme = preload("res://scripts/ui/ui_theme.gd")

const SYNERGY_COLOR := Color("7fe0a0")


## Fila de fichas. `owned` = etiquetas que ya tienes (se resaltan).
static func chips(tags: Array, owned: Array = []) -> HFlowContainer:
	var row = HFlowContainer.new()
	row.add_theme_constant_override("h_separation", 5)
	row.add_theme_constant_override("v_separation", 4)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for t in tags:
		row.add_child(chip(t, t in owned))
	return row


static func chip(tag: String, lit := false) -> PanelContainer:
	var col = TagDB.tag_color(tag)
	var p = PanelContainer.new()
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb = StyleBoxFlat.new()
	sb.bg_color = col.darkened(0.35) if lit else Color(col, 0.08)
	sb.border_color = col.lightened(0.2) if lit else Color(col, 0.55)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(9)
	sb.content_margin_left = 7
	sb.content_margin_right = 7
	sb.content_margin_top = 1
	sb.content_margin_bottom = 2
	p.add_theme_stylebox_override("panel", sb)
	var text = ("✦ " if lit else "") + TagDB.tag_name(tag)
	p.add_child(UITheme.label(text, 11, Color.WHITE if lit else col.lightened(0.15), lit))
	return p


## "✦ Combina con: A, B" (o null si no hay nada).
static func synergy_label(names: Array, font_size := 12, width := 200.0) -> Label:
	if names.is_empty():
		return null
	var l = UITheme.label("✦ " + TranslationServer.translate("Combina con: %s") % ", ".join(names), font_size, SYNERGY_COLOR)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(width, 0)
	return l


## Mismo texto en BBCode, para el combate.
static func tags_bbcode(tags: Array, owned: Array = []) -> String:
	var parts: Array = []
	for t in tags:
		var c = TagDB.tag_color(t).lightened(0.15).to_html(false)
		var n = TagDB.tag_name(t)
		parts.append(("[b][color=#%s]✦ %s[/color][/b]" if t in owned else "[color=#%s]%s[/color]") % [c, n])
	return "  ".join(parts)
