extends Control
## Raíz del juego: cambia entre pantallas (título → combate → recompensa → … → final).
##
## Argumentos para pruebas (después de "--" en la línea de comandos):
##   --screen=combat|reward|end   abre directamente esa pantalla
##   --floor=N                    piso inicial (0 = primero)
##   --autoplay                   juega solo (elige jutsus y recompensas)
##   --speed=N                    acelera el juego (Engine.time_scale)
##   --shot=RUTA.png --delay=S    guarda una captura a los S segundos y sale
##   --mute                       sin sonido

const UITheme = preload("res://scripts/ui/ui_theme.gd")
const TitleScreen = preload("res://scripts/ui/title_screen.gd")
const CombatScreen = preload("res://scripts/ui/combat_screen.gd")
const RewardScreen = preload("res://scripts/ui/reward_screen.gd")
const EndScreen = preload("res://scripts/ui/end_screen.gd")

var current: Control = null
var args: Dictionary = {}
var autoplay := false
var _last_heal := 0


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
			Run.floor_idx = int(args.get("floor", "0"))
			_show_combat()
		"reward":
			Run.new_run()
			_show_reward()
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
	_show_combat()


func _show_combat() -> void:
	_trace("Combate piso %d: %s" % [Run.floor_idx + 1, str(Run.current_encounter().enemies)])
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
		_show_reward()


func _show_reward() -> void:
	var s = RewardScreen.new()
	s.healed = _last_heal
	s.auto_pick = autoplay
	s.finished.connect(_on_reward_done)
	_swap(s)


func _on_reward_done() -> void:
	Run.floor_idx += 1
	_show_combat()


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
