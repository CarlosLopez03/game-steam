extends Control
## Cruce tras vencer al jefe de una zona: volver a la aldea (victoria) o seguir a la zona
## siguiente (más pisos, más recursos y otro jefe; si caes allí conservas la mitad).

signal retreat    # volver a la aldea: la incursión termina en victoria
signal advance    # seguir a la zona siguiente

const UITheme = preload("res://scripts/ui/ui_theme.gd")
const ArenaBG = preload("res://scripts/ui/arena_bg.gd")
const ItemView = preload("res://scripts/ui/item_view.gd")
const ZoneDB = preload("res://scripts/data/zone_db.gd")
const VillageDB = preload("res://scripts/data/village_db.gd")

var auto_pick := false
var _done := false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bg = ArenaBG.new()
	add_child(bg)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var dim = ColorRect.new()
	dim.color = Color(0.03, 0.02, 0.05, 0.7)
	add_child(dim)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var center = CenterContainer.new()
	add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var vb = VBoxContainer.new()
	vb.add_theme_constant_override("separation", 14)
	center.add_child(vb)

	var title = UITheme.label(tr("¡Kurogane ha caído!"), 44, UITheme.GOLD, true)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(title)
	var p = Run.player
	var next = Run.zone + 1
	var sub = UITheme.label(tr("Más allá del valle empieza el %s. Vida %d / %d") % [ZoneDB.zone_name(next), p.hp, p.max_hp], 16, UITheme.MUTED)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(sub)

	var row = HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 24)
	vb.add_child(row)
	if not Run.trophy.is_empty():
		var tv = VBoxContainer.new()
		tv.add_theme_constant_override("separation", 6)
		row.add_child(tv)
		tv.add_child(UITheme.label(tr("Trofeo de Kurogane"), 15, UITheme.GOLD, true))
		tv.add_child(ItemView.card(Run.trophy, 300))

	var keep_pct = int(round(VillageDB.KEEP_ON_LOSS * 100))
	row.add_child(_option(tr("Volver a la aldea"),
		tr("La incursión termina aquí con la victoria: te llevas todo lo ganado y el trofeo."),
		UITheme.GOOD, _on_retreat))
	row.add_child(_option(tr("Adentrarse en el bosque"),
		tr("Pisos %d a %d con enemigos nuevos y Sayo, la Dama de la Niebla, al final. Recuperas el %d%% de tu vida máxima y todo el chakra. Más acero y tinta; el trofeo ya es tuyo, pero si caes conservas el %d%% de los recursos.") % [
			ZoneDB.FLOORS * next + 1, ZoneDB.FLOORS * (next + 1), int(ZoneDB.ENTER_HEAL * 100), keep_pct],
		Color("7fd49a").lerp(Color("b58cff"), 0.35), _on_advance))

	if auto_pick:
		await get_tree().create_timer(0.8).timeout
		_on_advance()


func _option(title: String, desc: String, col: Color, cb: Callable) -> Control:
	var panel = PanelContainer.new()
	panel.custom_minimum_size = Vector2(320, 260)
	panel.add_theme_stylebox_override("panel", UITheme.box(UITheme.PANEL, col.darkened(0.3), 12, 2, 18))
	var vb = VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	panel.add_child(vb)
	vb.add_child(UITheme.label(title, 24, col, true))
	var d = UITheme.label(desc, 15)
	d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	d.custom_minimum_size = Vector2(284, 0)
	d.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(d)
	var b = Button.new()
	b.text = title
	b.custom_minimum_size = Vector2(0, 44)
	b.pressed.connect(cb)
	vb.add_child(b)
	return panel


func _on_retreat() -> void:
	if _done:
		return
	_done = true
	retreat.emit()


func _on_advance() -> void:
	if _done:
		return
	_done = true
	advance.emit()
