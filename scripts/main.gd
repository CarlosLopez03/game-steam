extends Control
## Raíz del juego: cambia entre pantallas (título → combate → recompensa → … → final).
##
## Argumentos para pruebas (después de "--" en la línea de comandos):
##   --screen=map|combat|reward|rest|event|shop|end   abre directamente esa pantalla
##   --event=ID                   con --screen=event: qué evento (ver event_db.gd)
##   --gold=N                     con --screen=shop: ryō con los que entras (120 por defecto)
##   --floor=N                    fila del mapa (0 = primera, 8 = jefe)
##   --autoplay                   juega solo (elige jutsus y recompensas)
##   --speed=N                    acelera el juego (Engine.time_scale)
##   --shot=RUTA.png --delay=S    guarda una captura a los S segundos y sale
##   --mute                       sin sonido

const UITheme = preload("res://scripts/ui/ui_theme.gd")
const TitleScreen = preload("res://scripts/ui/title_screen.gd")
const CombatScreen = preload("res://scripts/ui/combat_screen.gd")
const RewardScreen = preload("res://scripts/ui/reward_screen.gd")
const EndScreen = preload("res://scripts/ui/end_screen.gd")
const MapScreen = preload("res://scripts/ui/map_screen.gd")
const RestScreen = preload("res://scripts/ui/rest_screen.gd")
const EventScreen = preload("res://scripts/ui/event_screen.gd")
const ShopScreen = preload("res://scripts/ui/shop_screen.gd")

var current: Control = null
var args: Dictionary = {}
var autoplay := false
var _last_heal := 0
var _last_gold := 0


func _ready() -> void:
	theme = UITheme.build()
	args = _parse_args()
	autoplay = args.has("autoplay")
	if args.has("mute"):
		Sfx.enabled = false
	get_tree().node_added.connect(_on_node_added)
	if args.has("speed"):
		Engine.time_scale = float(args.speed)
	if args.has("shot"):
		_take_screenshot(String(args.shot), float(args.get("delay", "2.0")))
	match String(args.get("screen", "title")):
		"combat":
			Run.new_run()
			Run.debug_jump(int(args.get("floor", "0")))
			_show_combat()
		"reward":
			Run.new_run()
			Run.debug_jump(0)
			_show_reward()
		"map":
			Run.new_run()
			for i in int(args.get("floor", "0")):
				Run.enter(Run.reachable()[0])
			_show_map()
		"rest":
			Run.new_run()
			_show_rest()
		"shop":
			Run.new_run()
			Run.player.gold = int(args.get("gold", "120"))
			Run.floor_idx = 3
			Run.shop = Run.ShopDB.generate(Run.player, 3, Run.rng)
			_show_shop()
		"event":
			Run.new_run()
			Run.enter(Run.reachable()[0])
			if args.has("event"):
				Run.event_id = String(args.event)
			else:
				Run.event_id = Run.EventDB.pick([], Run.rng)
			_show_event()
		"end":
			Run.new_run()
			_show_end(false)
		_:
			if autoplay:
				_start_run()
			else:
				_show_title()


## Todos los botones del juego suenan al pasar el ratón y al pulsarlos.
func _on_node_added(node: Node) -> void:
	if node is BaseButton:
		node.pressed.connect(func(): Sfx.play("click", 0.03))
		var btn: BaseButton = node
		node.mouse_entered.connect(func():
			if not btn.disabled:
				Sfx.play("hover", 0.05, -6.0)
		)


## M: silenciar / activar sonido.
func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_M:
		Sfx.enabled = not Sfx.enabled


func _swap(screen: Control) -> void:
	if current:
		current.queue_free()
	current = screen
	add_child(screen)


func _show_title() -> void:
	var s = TitleScreen.new()
	s.start_pressed.connect(_start_run)
	_swap(s)


func _start_run() -> void:
	Run.new_run()
	_show_map()


func _show_map() -> void:
	var s = MapScreen.new()
	s.auto_pick = autoplay
	s.node_chosen.connect(_on_node_chosen)
	_swap(s)


func _on_node_chosen(id: int) -> void:
	var n = Run.enter(id)
	_trace("Mapa: piso %d → %s" % [n.row + 1, n.kind])
	match n.kind:
		"rest":
			_show_rest()
		"event":
			_show_event()
		"shop":
			_show_shop()
		_:
			_show_combat()


func _show_shop() -> void:
	_trace("Tienda con %d ryō" % Run.player.gold)
	var s = ShopScreen.new()
	s.auto_pick = autoplay
	s.finished.connect(func():
		_trace("Sale de la tienda con %d ryō" % Run.player.gold)
		_show_map())
	_swap(s)


func _show_event() -> void:
	_trace("Evento: %s" % Run.event_id)
	var s = EventScreen.new()
	s.event_id = Run.event_id
	s.auto_pick = autoplay
	s.finished.connect(_on_event_done)
	_swap(s)


func _on_event_done(fight: Dictionary) -> void:
	if fight.is_empty():
		_show_map()
	else:
		Run.start_event_fight(fight)
		_show_combat()


func _show_rest() -> void:
	var s = RestScreen.new()
	s.auto_pick = autoplay
	s.finished.connect(_show_map)
	_swap(s)


func _show_combat() -> void:
	_trace("Combate piso %d (%s): %s" % [Run.floor_idx + 1, Run.encounter.kind, str(Run.encounter.enemies)])
	var s = CombatScreen.new()
	s.encounter = Run.current_encounter()
	s.autoplay = autoplay
	s.combat_finished.connect(_on_combat_finished)
	_swap(s)


func _on_combat_finished(won: bool, kills: int) -> void:
	_trace("Fin de combate: %s, vida %d" % ["victoria" if won else "derrota", Run.player.hp])
	Run.kills += kills
	if not won:
		_show_end(false)
	elif Run.is_last_floor():
		_show_end(true)
	else:
		_last_heal = Run.victory_heal()
		_last_gold = Run.earn_combat_gold()
		_show_reward()


func _show_reward() -> void:
	var s = RewardScreen.new()
	s.healed = _last_heal
	s.gold = _last_gold
	s.auto_pick = autoplay
	s.finished.connect(_on_reward_done)
	_swap(s)


func _on_reward_done() -> void:
	_show_map()


func _show_end(won: bool) -> void:
	_trace("Fin de incursión: %s" % ("victoria" if won else "derrota"))
	var s = EndScreen.new()
	s.won = won
	s.retry_pressed.connect(_start_run)
	s.menu_pressed.connect(_show_title)
	_swap(s)
	if autoplay and args.has("quit_on_end"):
		await get_tree().create_timer(1.0).timeout
		get_tree().quit()


func _trace(msg: String) -> void:
	if autoplay:
		print("[auto] ", msg)


func _parse_args() -> Dictionary:
	var out: Dictionary = {}
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--"):
			var kv = a.substr(2).split("=", true, 1)
			out[kv[0]] = kv[1] if kv.size() > 1 else "1"
	return out


func _take_screenshot(path: String, delay: float) -> void:
	await get_tree().create_timer(delay, true, false, true).timeout
	await RenderingServer.frame_post_draw
	var img = get_viewport().get_texture().get_image()
	img.save_png(path)
	print("Captura guardada: ", path)
	get_tree().quit()
