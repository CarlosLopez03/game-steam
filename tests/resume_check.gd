extends Node
## Prueba de continuar la incursión: cerrar a mitad y continuar debe dar exactamente lo mismo.
## Necesita los autoloads, así que es una escena. Usa SIEMPRE una carpeta temporal:
##   godot --path . res://tests/resume_check.tscn -- --mute --save_dir=C:/temp/prueba_continuar

var fails := 0


func _check(name: String, ok: bool) -> void:
	print(("  ok   " if ok else "  FALLO ") + name)
	if not ok:
		fails += 1


func _ready() -> void:
	if not "--save_dir" in " ".join(OS.get_cmdline_user_args()):
		print("Falta --save_dir=CARPETA_TEMPORAL (esta prueba escribe en el perfil)")
		get_tree().quit(1)
		return
	get_tree().create_timer(60.0).timeout.connect(func(): print("TIEMPO AGOTADO"); get_tree().quit())
	var main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await get_tree().process_frame
	Save.clear_run()
	main._start_run()
	await get_tree().process_frame
	_check("al empezar se guarda (mapa)", Save.has_run() and Save.load_run().phase == "map")

	# Entrar en un combate del primer piso
	var first = Run.reachable().filter(func(id): return Run.node(id).kind == "combat")
	main._on_node_chosen(first[0])
	await get_tree().process_frame
	var d = Save.load_run()
	_check("al entrar en un combate se guarda la fase combate", d.phase == "combat" and d.encounter.enemies == Run.encounter.enemies)
	var a = await _play_combat(main)

	# «Cerrar el juego»: al título y continuar
	main._show_title()
	await get_tree().process_frame
	_check("el título ofrece continuar", main.current.find_children("*", "Button", true, false).any(func(b): return b.text.begins_with("Continuar")))
	main._continue_run()
	await get_tree().process_frame
	_check("continuar vuelve al combate", main.current.get_script() == CombatScreen)
	var b = await _play_combat(main)
	_check("mismos enemigos, vida e intenciones", a.start == b.start)
	_check("mismos golpes, daños y críticos (" + str(a.events.size()) + " sucesos)", a.events == b.events and a.events.size() > 0)

	# Tipos conservados en el archivo
	var p = Save.load_run().player
	_check("tipos conservados (enteros, color, equipo)", typeof(p.max_hp) == TYPE_INT and typeof(p.color) == TYPE_COLOR
		and typeof(p.equipment) == TYPE_DICTIONARY and p.equipment.size() == Run.player.equipment.size())

	# Recompensa: las mismas opciones al continuar
	Run.loot = [{"base": "x", "slot": "arma", "rarity": "raro", "name": "Prueba", "stats": {"power": 0.03}}]
	main._last_heal = 7
	main._last_gold = 21
	main._show_reward()
	await get_tree().process_frame
	var opts1 = _reward_texts(main.current)
	main._show_title()
	await get_tree().process_frame
	main._continue_run()
	await get_tree().process_frame
	var opts2 = _reward_texts(main.current)
	_check("recompensa: mismas opciones, vida y ryō al continuar", opts1 == opts2 and not opts1.is_empty()
		and main.current.healed == 7 and main.current.gold == 21)
	_check("recompensa: el botín pendiente se conserva", Run.loot.size() == 1 and Run.loot[0].name == "Prueba")

	# Nueva incursión con una guardada: cuenta como abandonada (derrota, mitad de recursos)
	Run.kills = 6
	Run.salvage = 9
	main._show_map()
	await get_tree().process_frame
	var runs0 = int(Save.stats().runs)
	var acero0 = int(Save.resources().acero)
	var expect = VillageDB.run_rewards(Run.run_summary(false), false).total.acero
	main._new_run_from_menu()
	await get_tree().process_frame
	_check("nueva incursión: la guardada cuenta como derrota", int(Save.stats().runs) == runs0 + 1)
	_check("nueva incursión: mitad de sus recursos (" + str(expect) + " de acero)", int(Save.resources().acero) - acero0 == expect and expect > 0)
	_check("nueva incursión: empieza otra y se guarda", Save.has_run() and Run.kills == 0 and Run.current == -1)

	# Evento: tras elegir, cerrar no deja elegir otra vez
	Run.event_id = "kitsune" if Run.EventDB.EVENTS.has("kitsune") else Run.EventDB.EVENTS.keys()[0]
	main._show_event()
	await get_tree().process_frame
	var ev_scr = main.current
	var ev_script = ev_scr.get_script()   # la pantalla se libera al cambiar: no usarla después
	var gold0 = Run.player.gold
	ev_scr._choose(0)
	await get_tree().process_frame
	var after = Save.load_run()
	_check("evento: al elegir se guarda el resultado", after.phase == "event_result")
	var gold1 = Run.player.gold
	main._show_title()
	await get_tree().process_frame
	main._continue_run()
	await get_tree().process_frame
	var ok_ev = main.current.get_script() != ev_script and Run.player.gold == gold1
	if not ok_ev:
		print("    detalle: pantalla ", main.current.get_script().resource_path.get_file(), " · ryō antes ", gold0, " tras elegir ", gold1, " ahora ", Run.player.gold, " · evento ", Run.event_id, " · aviso '", Save.notice, "'")
	_check("evento: al continuar no vuelve a la elección", ok_ev)

	# Enciclopedia: lo descubierto en la incursión guardada sale como pendiente
	Run.discover("enemy:samurai")
	Run.add_codex_kill("samurai")
	Run.add_codex_kill("samurai")
	main._show_map()
	await get_tree().process_frame
	main._show_title()
	await get_tree().process_frame
	var seen_before = Save.codex_seen().has("enemy:samurai")
	main._show_codex(main._show_title, "enemies")
	await get_tree().process_frame
	var cx = main.current
	_check("enciclopedia: lo de la incursión guardada sale como pendiente", not seen_before and cx.pending.has("enemy:samurai")
		and cx._known("enemy:samurai") and int(cx.pending_kills.get("samurai", 0)) == 2)
	_check("enciclopedia: marcado con ● en la lista", cx.find_children("*", "Button", true, false).any(func(b): return b.text.begins_with("● ") and "Samur" in b.text))
	if OS.get_cmdline_user_args().has("--shot_codex"):
		cx.selected = "enemy:samurai"
		cx._build()
		await get_tree().create_timer(0.4).timeout
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(OS.get_user_data_dir().path_join("codex_pendiente.png"))
	cx.closed.emit()
	await get_tree().process_frame
	main._continue_run()
	await get_tree().process_frame

	# Fin de la incursión: se borra
	main._show_end(false)
	await get_tree().process_frame
	_check("al terminar la incursión se borra el guardado", not Save.has_run())
	_check("enciclopedia: al terminar, lo pendiente pasa al perfil", Save.codex_seen().has("enemy:samurai") and int(Save.codex_kills().get("samurai", 0)) >= 2)

	# Archivo dañado o de otra versión: no se carga y se avisa
	Save.save_run({"format": 99})
	main._continue_run()
	await get_tree().process_frame
	_check("guardado inválido: se descarta y se avisa", not Save.has_run() and Save.notice != "")
	Save.notice = ""
	var bad = Run.snapshot("map")
	bad.player.skills = ["no_existe"]
	_check("guardado con jutsus que no existen: no se restaura", not Run.restore(bad))

	# El dojo no toca la incursión guardada
	main._start_run()
	await get_tree().process_frame
	var before = Save.load_run()
	main._start_dojo()
	await get_tree().process_frame
	main.current.dojo_exit.emit()
	await get_tree().process_frame
	_check("el dojo no cambia la incursión guardada", var_to_str(Save.load_run()) == var_to_str(before))
	Save.clear_run()
	print("=== Continuar: %s ===" % ("TODO OK" if fails == 0 else "%d FALLOS" % fails))
	get_tree().quit(1 if fails > 0 else 0)


const VillageDB = preload("res://scripts/data/village_db.gd")
const CombatScreen = preload("res://scripts/ui/combat_screen.gd")


## Juega 6 acciones fijas en el combate actual y devuelve lo que pasó.
func _play_combat(main) -> Dictionary:
	var scr = main.current
	await get_tree().process_frame
	var m = scr.manager
	var start = m.enemies.map(func(e): return [e.id, e.hp, e.max_hp, e.intent.get("id", "")])
	var events: Array = []
	for i in 6:
		if m.finished:
			break
		var target = m.alive_enemies()[0]
		var sk = "kunai" if i % 2 == 0 else "bola_fuego"
		if m.can_use(sk) != "":
			sk = "kunai"
		for ev in m.player_use(sk, target):
			if ev.type == "damage":
				events.append([ev.who.id, ev.amount, ev.crit])
		if m.finished:
			break
		for ev in m.run_enemy_phase():
			if ev.type == "damage":
				events.append([ev.who.id, ev.amount, ev.crit])
		m.begin_player_turn()
	return {"start": start, "events": events}


func _reward_texts(scr) -> Array:
	return scr.find_children("*", "Button", true, false).map(func(b): return b.text)
