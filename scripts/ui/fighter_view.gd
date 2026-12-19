extends Control
## Vista de un luchador: personaje, nombre, barras de vida/chakra, estados e intención.
## Muestra valores "visibles" (shown_*) que la pantalla de combate actualiza al ritmo
## de las animaciones, no al instante en que la lógica los calcula.

signal clicked(view)

const SkillDB = preload("res://scripts/data/skill_db.gd")
const EnemyDB = preload("res://scripts/data/enemy_db.gd")
const UITheme = preload("res://scripts/ui/ui_theme.gd")
const SpriteScript = preload("res://scripts/ui/ninja_sprite.gd")
const CompanionSprite = preload("res://scripts/ui/companion_sprite.gd")
const SkinDB = preload("res://scripts/data/skin_db.gd")

const W := 180.0
const FEET_Y := 250.0
const H := 350.0

var model
var sprite
var shown_hp := 0
var shown_hp_f := 0.0
var shown_statuses: Dictionary = {}
var shown_intent: Dictionary = {}
var selected := false
var hovered := false
var is_dead := false
var t := 0.0


func setup(m) -> void:
	model = m
	size = Vector2(W, H)
	sprite = SpriteScript.new()
	sprite.look = m.look
	sprite.base_color = m.color
	sprite.facing = 1.0 if m.is_player else -1.0
	if m.is_player and String(m.skin) != "":
		SkinDB.apply(sprite, m.skin, m.color)
	sprite.size = Vector2(W, FEET_Y)
	if m.is_player and String(m.companion) != "":
		# Espíritu acompañante, detrás del ninja (a su espalda)
		var comp = CompanionSprite.new()
		comp.kind = m.companion
		comp.size = Vector2(70, 90)
		comp.position = Vector2(-28, FEET_Y - 90)
		add_child(comp)
	add_child(sprite)
	shown_hp = m.hp
	shown_hp_f = m.hp
	mouse_filter = Control.MOUSE_FILTER_PASS if m.is_player else Control.MOUSE_FILTER_STOP
	if not m.is_player:
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	mouse_entered.connect(func(): hovered = true)
	mouse_exited.connect(func(): hovered = false)
	sync_all()


func center_global() -> Vector2:
	return global_position + Vector2(W * 0.5, FEET_Y - sprite.get_height() * 0.5)


func head_global() -> Vector2:
	return global_position + Vector2(W * 0.5, FEET_Y - sprite.get_height())


func sync_all(include_hp := true) -> void:
	if include_hp:
		shown_hp = model.hp
	shown_statuses = model.statuses.duplicate()
	shown_intent = {} if model.is_player else EnemyDB.intent_info(model)
	tooltip_text = _tooltip()


# --- Animaciones -------------------------------------------------------------

func hit(amount: int) -> void:
	shown_hp = maxi(0, shown_hp - amount)
	sprite.play_pose("hurt", 0.12)
	var tw = create_tween()
	tw.tween_property(sprite, "flash", 1.0, 0.04)
	tw.tween_property(sprite, "flash", 0.0, 0.22)
	var dir = -1.0 if model.is_player else 1.0
	var tw2 = create_tween()
	tw2.tween_property(sprite, "position:x", 10.0 * dir, 0.05)
	tw2.tween_property(sprite, "position:x", -5.0 * dir, 0.06)
	tw2.tween_property(sprite, "position:x", 0.0, 0.08)


## Pose de sello de manos (jutsus a distancia y de apoyo).
func cast(color: Color) -> void:
	sprite.chakra_color = color
	sprite.play_pose("cast", 0.3)


func heal_fx(amount: int) -> void:
	shown_hp = mini(model.max_hp, shown_hp + amount)


func lunge_toward(target: Vector2) -> void:
	var dir = 1.0 if model.is_player else -1.0
	var dx = (target.x - center_global().x) - 95.0 * dir
	sprite.play_pose("attack", 0.22)
	var tw = create_tween()
	tw.tween_property(sprite, "position:x", dx, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	await tw.finished
	var back = create_tween()
	back.tween_property(sprite, "position:x", 0.0, 0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)


func play_death() -> void:
	is_dead = true
	selected = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tw = create_tween().set_parallel()
	tw.tween_property(self, "modulate:a", 0.0, 0.55)
	tw.tween_property(sprite, "position:y", 18.0, 0.55)
	await tw.finished
	visible = false


func appear() -> void:
	modulate.a = 0.0
	var tw = create_tween()
	tw.tween_property(self, "modulate:a", 1.0, 0.35)


# --- Dibujo ------------------------------------------------------------------

func _process(delta: float) -> void:
	t += delta
	shown_hp_f = lerpf(shown_hp_f, float(shown_hp), minf(1.0, delta * 8.0))
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		clicked.emit(self)


func _draw() -> void:
	if is_dead:
		return
	var f = get_theme_default_font()
	var cx = W * 0.5

	# Anillo de objetivo bajo los pies
	if selected or (hovered and not model.is_player):
		var col = UITheme.GOLD if selected else Color(1, 1, 1, 0.35)
		var pulse = 1.0 + (sin(t * 5.0) * 0.06 if selected else 0.0)
		draw_set_transform(Vector2(cx, FEET_Y), 0.0, Vector2(1.0, 0.32))
		draw_arc(Vector2.ZERO, 62.0 * pulse * sprite.scale_factor(), 0, TAU, 48, col, 3.0)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	# Intención del enemigo
	if not shown_intent.is_empty():
		var y = FEET_Y - sprite.get_height() - 22.0 + sin(t * 3.0) * 2.0
		var txt = String(shown_intent.text)
		var tw = f.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x + 20.0
		var kc = Color(shown_intent.color)
		UITheme.box(Color(0.05, 0.05, 0.1, 0.88), kc, 10, 2, 0).draw(get_canvas_item(), Rect2(cx - tw * 0.5, y - 17, tw, 24))
		draw_string(f, Vector2(cx - tw * 0.5, y), txt, HORIZONTAL_ALIGNMENT_CENTER, tw, 13, kc.lightened(0.25))

	# Nombre
	var y0 = FEET_Y + 20.0
	var name_col = UITheme.GOLD if (model.is_boss or selected) else UITheme.TEXT
	# Un nombre largo (o traducido) se achica hasta 12 para caber; si aun así no cabe, se sale
	# por los lados centrado en vez de cortarse.
	var nm = tr(model.display_name)
	var ns := 15
	while ns > 12 and f.get_string_size(nm, HORIZONTAL_ALIGNMENT_LEFT, -1, ns).x > W - 4:
		ns -= 1
	var nw = maxf(W, f.get_string_size(nm, HORIZONTAL_ALIGNMENT_LEFT, -1, ns).x + 2)
	draw_string(f, Vector2(cx - nw * 0.5, y0), nm, HORIZONTAL_ALIGNMENT_CENTER, nw, ns, name_col)

	# Vida
	var bar = Rect2(12, y0 + 7, W - 24, 15)
	draw_rect(bar, Color(0, 0, 0, 0.65))
	var ratio = clampf(shown_hp_f / float(model.max_hp), 0.0, 1.0)
	var hp_col = Color("5fcf7d").lerp(Color("e0525f"), 1.0 - ratio) if ratio < 0.5 else Color("5fcf7d")
	draw_rect(Rect2(bar.position, Vector2(bar.size.x * ratio, bar.size.y)), hp_col)
	draw_rect(bar, Color(1, 1, 1, 0.25), false, 1.0)
	draw_string(f, Vector2(bar.position.x, bar.position.y + 12), "%d / %d" % [shown_hp, model.max_hp],
		HORIZONTAL_ALIGNMENT_CENTER, bar.size.x, 12, Color.WHITE)
	var y = bar.end.y + 4.0

	# Chakra (solo jugador)
	if model.is_player:
		var cbar = Rect2(12, y, W - 24, 11)
		draw_rect(cbar, Color(0, 0, 0, 0.65))
		var cr = clampf(float(model.chakra) / float(model.max_chakra), 0.0, 1.0)
		draw_rect(Rect2(cbar.position, Vector2(cbar.size.x * cr, cbar.size.y)), UITheme.CHAKRA)
		draw_rect(cbar, Color(1, 1, 1, 0.25), false, 1.0)
		draw_string(f, Vector2(cbar.position.x, cbar.position.y + 10), tr("Chakra %d") % model.chakra,
			HORIZONTAL_ALIGNMENT_CENTER, cbar.size.x, 10, Color.WHITE)
		y = cbar.end.y + 4.0

	# Estados
	var x = 12.0
	for k in shown_statuses:
		var info = SkillDB.STATUSES[k]
		var txt = "%s %d" % [tr(info.short), shown_statuses[k]]
		var cw = f.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x + 10.0
		if x + cw > W - 8.0:
			x = 12.0
			y += 20.0
		var sc = Color(info.color)
		UITheme.box(Color(sc.r, sc.g, sc.b, 0.22), sc, 4, 1, 0).draw(get_canvas_item(), Rect2(x, y, cw, 17))
		draw_string(f, Vector2(x, y + 13), txt, HORIZONTAL_ALIGNMENT_CENTER, cw, 11, sc.lightened(0.35))
		x += cw + 4.0


func _tooltip() -> String:
	var lines: Array = [tr(model.display_name)]
	if not shown_intent.is_empty():
		lines.append(tr("Próxima acción: %s (%s)") % [tr(shown_intent.move), tr(shown_intent.text)])
	for k in shown_statuses:
		var info = SkillDB.STATUSES[k]
		lines.append("%s %d: %s" % [tr(info.name), shown_statuses[k], tr(info.desc)])
	return "\n".join(lines)
