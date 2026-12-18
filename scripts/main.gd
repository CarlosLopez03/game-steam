extends Control
## Raíz del juego: cambia entre pantallas (título → combate → recompensa → … → final).
##
## Argumentos para pruebas (después de "--" en la línea de comandos):
##   --screen=map|combat|reward|rest|event|shop|loot|equipment|end|village   abre directamente esa pantalla
##                                (village usa tu perfil: combínalo con --save_dir para no tocarlo;
##                                 --tab=trophies abre la sala de trofeos)
##   --event=ID                   con --screen=event: qué evento (ver event_db.gd)
##   --gold=N                     con --screen=shop: ryō con los que entras (120 por defecto)
##   --screen=loot --rarities=comun,epico [--equipped]   botín de prueba (con arma ya equipada)
##   --screen=end [--won]         pantalla final (con trofeo si --won) y recursos de la aldea
##       [--floor=N --kills=N --elites=N --events=N]   logros de la incursión de prueba
##   --screen=combat --effect=ID[:param]   combate con un efecto de equipo (ids en item_db.gd)
##   --screen=codex               la enciclopedia (--section=enemies|skills|items|events)
##   --screen=dojo                el dojo con lo elegido en tu perfil (usa --save_dir para no tocarlo)
##   --fps                        contador de rendimiento (también con F3 en cualquier momento)
##   --lang=prueba                idioma de prueba: los textos preparados para traducir salen entre ‹ ›
##   --pause                      abre la pausa sobre la pantalla elegida (mapa o combate)
##   --screen=equipment --bag=N   equipo puesto y N objetos en la bolsa (4 por defecto)
##   --floor=N                    fila del mapa (0 = primera, 8 = jefe)
##   --autoplay                   juega solo (elige jutsus y recompensas)
##   --speed=N                    acelera el juego (Engine.time_scale)
##   --shot=RUTA.png --delay=S    guarda una captura a los S segundos y sale
##   --mute                       sin sonido (no cambia el ajuste guardado)
##   --save_dir=RUTA              guarda en otra carpeta; con --autoplay, la partida cuenta en las estadísticas

const UITheme = preload("res://scripts/ui/ui_theme.gd")
const TitleScreen = preload("res://scripts/ui/title_screen.gd")
const CombatScreen = preload("res://scripts/ui/combat_screen.gd")
const RewardScreen = preload("res://scripts/ui/reward_screen.gd")
const EndScreen = preload("res://scripts/ui/end_screen.gd")
const MapScreen = preload("res://scripts/ui/map_screen.gd")
const RestScreen = preload("res://scripts/ui/rest_screen.gd")
const EventScreen = preload("res://scripts/ui/event_screen.gd")
const ShopScreen = preload("res://scripts/ui/shop_screen.gd")
const LootScreen = preload("res://scripts/ui/loot_screen.gd")
const EquipmentScreen = preload("res://scripts/ui/equipment_screen.gd")
const PauseScreen = preload("res://scripts/ui/pause_screen.gd")
const TestLocale = preload("res://scripts/i18n/test_locale.gd")
const VillageDB = preload("res://scripts/data/village_db.gd")
const CodexScreen = preload("res://scripts/ui/codex_screen.gd")
const VillageScreen = preload("res://scripts/ui/village_screen.gd")

var current: Control = null
var args: Dictionary = {}
var autoplay := false
var _last_heal := 0
var _last_gold := 0
var _counts := false   # esta incursión cuenta para las estadísticas guardadas
var _saving := false         # la incursión actual se guarda (no en pruebas, autoplay sin --save_dir ni dojo)
var _pause: Control = null


func _ready() -> void:
	theme = UITheme.build()
	args = _parse_args()
	autoplay = args.has("autoplay")
	Sfx.enabled = bool(Save.get_setting("sound", true))
	if args.has("mute"):
		Sfx.enabled = false
	get_tree().node_added.connect(_on_node_added)
	if args.get("lang", "") == "prueba":
		print("Idioma de prueba: %d textos marcados entre ‹ ›" % TestLocale.install())
	if args.has("fps"):
		_toggle_fps()
	if args.has("speed"):
		Engine.time_scale = float(args.speed)
	if args.has("shot"):
		_take_screenshot(String(args.shot), float(args.get("delay", "2.0")))
	match String(args.get("screen", "title")):
		"combat":
			Run.new_run()
			Run.debug_jump(int(args.get("floor", "0")))
			if args.has("effect"):
				# Accesorio de prueba con el efecto pedido, p. ej. --effect=first_free o --effect=element_dmg:fuego
				var parts = String(args.effect).split(":")
				var rng = RandomNumberGenerator.new()
				var fx = Run.ItemDB.roll_effect("arma", "epico", rng)
				var e = Run.ItemDB.EFFECTS.get(parts[0], {})
				fx.id = parts[0]
				fx.param = parts[1] if parts.size() > 1 else (e.params[0] if e.has("params") else "")
				fx.value = float(e.get("base", 1)) * Run.ItemDB.EFFECT_EPIC if e.has("base") else 1.0
				if e.has("base") and not e.get("pct", false):
					fx.value = round(fx.value)
				Run.ItemDB.equip(Run.player, {"base": "prueba", "slot": "accesorio", "rarity": "epico",
					"name": "Talismán de prueba", "stats": {}, "effect": fx})  # notr (solo pruebas)
				print("Efecto de prueba: " + Run.ItemDB.effect_text(Run.player.equipment.accesorio))
			_show_combat()
		"reward":
			Run.new_run()
			Run.debug_jump(0)
			_show_reward()
		"map":
			Run.new_run()
			for i in int(args.get("floor", "0")):
				Run.enter(Run.reachable()[0])
			if args.has("equipped"):
				for slot in Run.ItemDB.SLOTS:
					Run.ItemDB.equip(Run.player, Run.ItemDB.generate(4, Run.rng, slot))
			_show_map()
		"rest":
			Run.new_run()
			_show_rest()
		"shop":
			Run.new_run()
			Run.player.gold = int(args.get("gold", "120"))
			Run.floor_idx = 3
			Run.shop = Run.ShopDB.generate(Run.player, 3, Run.rng)
			if args.has("rarities"):
				for it in Run.shop:
					if it.type == "item":
						it.item = Run.ItemDB.generate(3, Run.rng, "arma", String(args.rarities).split(",")[0])
			if args.has("equipped"):
				Run.ItemDB.equip(Run.player, Run.ItemDB.generate(3, Run.rng, "arma", "raro"))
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
			Run.floor_idx = int(args.get("floor", "8" if args.has("won") else "4"))
			Run.kills = int(args.get("kills", str(Run.floor_idx * 2)))
			Run.elites = int(args.get("elites", "1"))
			for i in int(args.get("events", "2")):
				Run.seen_events.append(Run.EventDB.EVENTS.keys()[i % Run.EventDB.EVENTS.size()])
			if args.has("won"):
				Run.trophy = Run.ItemDB.generate(8, Run.rng, "", "legendario")
			_show_end(args.has("won"))
		"equipment":
			Run.new_run()
			for slot in Run.ItemDB.SLOTS:
				Run.ItemDB.equip(Run.player, Run.ItemDB.generate(4, Run.rng, slot))
			for i in int(args.get("bag", "4")):
				Run.ItemDB.stash(Run.player, Run.ItemDB.generate(5, Run.rng))
			_show_equipment()
		"loot":
			Run.new_run()
			var row = int(args.get("floor", "4"))
			if args.has("equipped"):
				Run.ItemDB.equip(Run.player, Run.ItemDB.generate(row, Run.rng, "arma", "comun"))
			for r in String(args.get("rarities", "raro")).split(","):
				Run.loot.append(Run.ItemDB.generate(row, Run.rng, "arma" if args.has("equipped") else "", r))
			_show_loot_or_map()
		"dojo":
			_start_dojo()
		"codex":   # --section=enemies | skills | items | events
			_show_codex(_show_title, String(args.get("section", "")))
		"village":
			_show_village()
			if args.has("tab"):   # --tab=trophies | academy
				current.tab = String(args.tab)
				current._build()
		_:
			if autoplay:
				_start_run()
			else:
				_show_title()
	if args.has("pause"):
		_open_pause.call_deferred()


## Todos los botones del juego suenan al pasar el ratón y al pulsarlos.
func _on_node_added(node: Node) -> void:
	if node is BaseButton:
		node.pressed.connect(func(): Sfx.play("click", 0.03))
		var btn: BaseButton = node
		node.mouse_entered.connect(func():
			if not btn.disabled:
				Sfx.play("hover", 0.05, -6.0)
		)


## Contador de rendimiento (F3 o --fps): imágenes por segundo, memoria de vídeo y nodos.
var _fps_layer: CanvasLayer


func _toggle_fps() -> void:
	if _fps_layer:
		_fps_layer.queue_free()
		_fps_layer = null
		return
	_fps_layer = CanvasLayer.new()
	_fps_layer.layer = 128
	_fps_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	var l = Label.new()
	l.position = Vector2(8, 696)
	l.add_theme_font_size_override("font_size", 13)
	l.add_theme_color_override("font_color", Color(0.6, 1.0, 0.6))
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 4)
	_fps_layer.add_child(l)
	add_child(_fps_layer)
	var t = Timer.new()
	t.wait_time = 0.5
	t.autostart = true
	t.timeout.connect(func():
		# Memoria de vídeo: la memoria del programa solo se mide en el editor (sale 0 en el .exe).
		l.text = "%d FPS  ·  %d MB de vídeo  ·  %d objetos" % [Engine.get_frames_per_second(),  # notr
			int(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0),
			int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))])
	_fps_layer.add_child(t)


## M: silenciar / activar sonido.  Esc o P: pausa (en el mapa y en el combate).  F3: rendimiento.
func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey) or not event.pressed or event.echo:
		return
	if event.keycode == KEY_F3:
		_toggle_fps()
	elif event.keycode == KEY_M:
		Sfx.enabled = not Sfx.enabled
		if not args.has("mute"):
			Save.set_setting("sound", Sfx.enabled)
	elif event.keycode in [KEY_ESCAPE, KEY_P] and _can_pause():
		get_viewport().set_input_as_handled()
		_open_pause()


func _can_pause() -> bool:
	return _pause == null and not autoplay and (current is MapScreen or (current is CombatScreen and not current.training))


func _open_pause() -> void:
	_pause = PauseScreen.new()
	_pause.on_map = current is MapScreen
	_pause.resumed.connect(_close_pause)
	_pause.abandoned.connect(func():
		_close_pause()
		_show_end(false, true))
	_pause.quit_to_title.connect(func():   # la incursión ya está guardada desde el inicio de la pantalla
		_close_pause()
		_show_title())
	add_child(_pause)
	get_tree().paused = true


func _close_pause() -> void:
	if _pause:
		_pause.queue_free()
		_pause = null
	get_tree().paused = false


# --- Guardado a mitad de incursión -------------------------------------------------------

## Se guarda al empezar cada pantalla de la incursión. El azar de la sala se fija aquí: al
## continuar, la misma pantalla vuelve a salir igual (mismo combate, mismos críticos, mismo botín).
func _autosave(phase: String, extra := {}, reseed := true) -> void:
	Run.scan_codex()   # enciclopedia: lo que hay a la vista en esta pantalla
	var snap = Run.snapshot(phase, extra)   # antes de sortear: al continuar se sortea lo mismo
	snap["counts"] = _counts
	if reseed:
		Run.room_seed = (Run.rng.randi() & 0x7fffffff) + 1
		seed(Run.room_seed)
	if _saving:
		Save.save_run(snap)


## Continúa la incursión guardada donde se quedó.
func _continue_run() -> void:
	var d = Save.load_run()
	if d.is_empty() or not Run.restore(d):
		Save.clear_run()
		Save.notice = tr("La incursión guardada no se pudo cargar (es de otra versión o está dañada).")
		_show_title()
		return
	_counts = bool(d.get("counts", true))
	_saving = true
	var extra: Dictionary = d.extra
	match String(d.phase):
		"combat":
			_show_combat()
		"event":
			_show_event()
		"event_result":   # ya elegiste: se sigue con lo que salió
			_on_event_done(Dictionary(extra.get("fight", {})))
		"shop":
			_show_shop()
		"rest":
			_show_rest()
		"reward":
			_last_heal = int(extra.get("heal", 0))
			_last_gold = int(extra.get("gold", 0))
			_show_reward()
		"loot":
			_show_loot_or_map()
		_:
			_show_map()


## Empezar otra incursión con una guardada: la guardada cuenta como abandonada (derrota,
## mitad de los recursos), igual que rendirse desde la pausa.
func _new_run_from_menu() -> void:
	var d = Save.load_run()
	Save.clear_run()
	if not d.is_empty() and bool(d.get("counts", true)) and Run.restore(d):
		var rewards = VillageDB.run_rewards(Run.run_summary(false), false, Save.loss_streak())
		Save.add_codex(Run.codex_new, Run.codex_kills)
		Save.record_run(false, Run.floor_idx + 1, Run.kills, true)
		Save.add_resources(rewards.total)
	_start_run()


func _swap(screen: Control) -> void:
	if current:
		current.queue_free()
	current = screen
	add_child(screen)


func _show_title() -> void:
	var s = TitleScreen.new()
	_saving = false
	s.start_pressed.connect(_new_run_from_menu)
	s.continue_pressed.connect(_continue_run)
	s.village_pressed.connect(_show_village)
	s.codex_pressed.connect(func(): _show_codex(_show_title))
	_swap(s)


## Dojo: combate de práctica contra muñecos con lo elegido en la aldea (count = 1 o 3 muñecos).
func _start_dojo(count := 0) -> void:
	var cfg = Save.dojo_config()
	if count > 0 and count != int(cfg.count):
		cfg.count = count
		Save.set_dojo_config(cfg)
	Run.new_run()
	Run.player = VillageDB.dojo_player(cfg, Save.forge_levels())
	var dummies: Array = []
	for i in int(cfg.count):
		dummies.append(Run.EnemyDB.DUMMY)
	Run.encounter = {"kind": "dojo", "enemies": dummies}
	_counts = false
	_saving = false
	var s = CombatScreen.new()
	s.encounter = Run.encounter
	s.training = true
	s.dojo_exit.connect(func(): _show_village("dojo"))
	s.dojo_restart.connect(_start_dojo)
	_swap(s)

## Enciclopedia; al cerrarla se vuelve a donde estabas.
func _show_codex(back: Callable, section := "") -> void:
	_saving = false
	var s = CodexScreen.new()
	if section != "":
		s.section = section
	s.closed.connect(back)
	_swap(s)


func _show_village(tab := "") -> void:
	var s = VillageScreen.new()
	if tab != "":
		s.tab = tab
	_saving = false
	s.dojo_pressed.connect(_start_dojo)
	s.codex_pressed.connect(func(): _show_codex(_show_village.bind(s.tab)))
	s.back_pressed.connect(_show_title)
	s.start_pressed.connect(_new_run_from_menu)
	s.continue_pressed.connect(_continue_run)
	_swap(s)


func _start_run() -> void:
	var carry = Save.carried_trophy()
	Run.new_run(VillageDB.run_mods(carry), Save.owned_trophies(), Save.unlocked_skills(), Save.codex_seen())
	VillageDB.equip_forge(Run.player, Save.forge_levels())   # equipo de la herrería
	if carry != "":
		# El trofeo va a su ranura; la pieza de la herrería pasa a la bolsa.
		Run.ItemDB.equip_keep_old(Run.player, VillageDB.weakened_trophy(carry))
	# Solo cuentan para las estadísticas las incursiones jugadas de verdad
	# (no el modo automático ni las pantallas de prueba).
	_counts = not autoplay or args.has("save_dir")
	_saving = _counts
	_show_map()


func _show_map() -> void:
	Run.node_cleared = Run.current >= 0
	_autosave("map")
	var s = MapScreen.new()
	s.auto_pick = autoplay
	s.node_chosen.connect(_on_node_chosen)
	s.equipment_requested.connect(_show_equipment)
	_swap(s)


func _show_equipment() -> void:
	var s = EquipmentScreen.new()
	s.closed.connect(_show_map)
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
	_autosave("shop")
	var s = ShopScreen.new()
	s.auto_pick = autoplay
	s.finished.connect(func():
		_trace("Sale de la tienda con %d ryō" % Run.player.gold)
		_show_map())
	_swap(s)


func _show_event() -> void:
	_trace("Evento: %s" % Run.event_id)
	_autosave("event")
	var s = EventScreen.new()
	s.event_id = Run.event_id
	s.auto_pick = autoplay
	s.finished.connect(_on_event_done)
	s.chosen.connect(func(fight): _autosave("event_result", {"fight": fight}, false))
	_swap(s)


func _on_event_done(fight: Dictionary) -> void:
	if fight.is_empty():
		_show_loot_or_map()
	else:
		Run.start_event_fight(fight)
		_show_combat()


func _show_rest() -> void:
	_autosave("rest")
	var s = RestScreen.new()
	s.auto_pick = autoplay
	s.finished.connect(_show_map)
	_swap(s)


func _show_combat() -> void:
	_trace("Combate piso %d (%s): %s" % [Run.floor_idx + 1, Run.encounter.kind, str(Run.encounter.enemies)])
	_autosave("combat")
	var s = CombatScreen.new()
	s.encounter = Run.current_encounter()
	s.autoplay = autoplay
	s.combat_finished.connect(_on_combat_finished)
	_swap(s)


func _on_combat_finished(won: bool, kills: int) -> void:
	_trace("Fin de combate: %s, vida %d" % ["victoria" if won else "derrota", Run.player.hp])
	Run.kills += kills
	if current is CombatScreen and current.manager:   # enciclopedia: vencidos e invocados
		for e in current.manager.enemies:
			if e.alive():
				Run.discover("enemy:" + e.id)
			else:
				Run.add_codex_kill(e.id)
	if won and String(Run.encounter.get("kind", "")) == "elite" and not Run.from_event:
		Run.elites += 1
	if not won:
		_show_end(false)
	elif Run.is_last_floor():
		Run.roll_combat_loot()   # trofeo legendario del jefe
		_show_end(true)
	else:
		_last_heal = Run.victory_heal()
		_last_gold = Run.earn_combat_gold()
		var drop = Run.roll_combat_loot()
		if not drop.is_empty():
			_trace("Botín: %s (%s)" % [drop.name, drop.rarity])
		_show_reward()


func _show_reward() -> void:
	_autosave("reward", {"heal": _last_heal, "gold": _last_gold})
	var s = RewardScreen.new()
	s.healed = _last_heal
	s.gold = _last_gold
	s.auto_pick = autoplay
	s.finished.connect(_on_reward_done)
	_swap(s)


func _on_reward_done() -> void:
	_show_loot_or_map()


## Si hay objetos pendientes, primero se decide qué hacer con ellos.
func _show_loot_or_map() -> void:
	if Run.loot.is_empty():
		_show_map()
		return
	_autosave("loot")
	var s = LootScreen.new()
	s.auto_pick = autoplay
	s.finished.connect(func():
		_trace("Equipo: %s" % ", ".join(Run.player.equipment.values().map(func(i): return "%s (%s)" % [i.name, i.rarity])))
		_show_map())
	_swap(s)


func _show_end(won: bool, abandoned := false) -> void:
	_trace("Fin de incursión: %s" % ("victoria" if won else "derrota"))
	if _saving:
		_saving = false
		Save.clear_run()
	var s = EndScreen.new()
	s.won = won
	s.abandoned = abandoned
	Run.scan_codex()
	s.rewards = VillageDB.run_rewards(Run.run_summary(won), won, Save.loss_streak() if _counts else 0)
	if _counts:
		_counts = false
		s.codex_new = Save.add_codex(Run.codex_new, Run.codex_kills)
		if won and not Run.trophy.is_empty():
			s.new_trophy = Save.add_trophy(Run.trophy)
		s.record = Save.record_run(won, Run.floor_idx + 1, Run.kills, abandoned)
		Save.add_resources(s.rewards.total)
		s.counted = true
	s.retry_pressed.connect(_start_run)
	s.menu_pressed.connect(_show_title)
	s.village_pressed.connect(_show_village)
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
