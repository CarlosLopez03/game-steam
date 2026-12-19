extends SceneTree
## Semillas: códigos, misma semilla = misma incursión, práctica sin premios y guardado.
## Uso:  godot --headless --path . -s res://tests/seed_check.gd
const SaveSystem = preload("res://scripts/save/save_system.gd")
const SeedDB = preload("res://scripts/data/seed_db.gd")
const SealDB = preload("res://scripts/data/seal_db.gd")
const RunState = preload("res://scripts/run_state.gd")
var fails := 0
var dir := "user://seed_test"
var _last = null


func _check(n, ok):
	print(("  ok   " if ok else "  FALLO ") + n)
	if not ok: fails += 1


## Como main._autosave: al abrir cada pantalla se sortea la semilla de la sala con el azar de la incursión
## y con ella el azar global (jutsus de recompensa y de tienda, combate...).
func _reseed(run) -> void:
	run.room_seed = (run.rng.randi() & 0x7fffffff) + 1
	seed(run.room_seed)


## Recorre la incursión eligiendo siempre el primer camino y anota lo que sale en cada sala.
func _trace(run, steps := 9) -> Array:
	var out: Array = [var_to_str(run.map)]
	for i in steps:
		var opts = run.reachable()
		if opts.is_empty():
			break
		_reseed(run)   # pantalla del mapa
		run.enter(int(opts[0]))
		_reseed(run)   # pantalla de la sala
		out.append([run.current_node().kind, var_to_str(run.encounter), run.event_id,
			var_to_str(run.shop.map(func(it): return [it.type, it.id, it.price]))])
		if run.current_node().kind in ["combat", "elite"]:
			out.append(run.earn_combat_gold())
			out.append(var_to_str(run.roll_combat_loot()))
			out.append(run.reward_options())
	return out


func _init() -> void:
	var rng = RandomNumberGenerator.new()
	rng.seed = 3
	var ok_round := true
	for i in 200:
		var v = SeedDB.random_value(rng)
		if v <= 0 or v >= SeedDB.count() or SeedDB.decode(SeedDB.encode(v)) != v:
			ok_round = false
	_check("200 semillas: código y vuelta sin pérdidas", ok_round)
	var code = SeedDB.encode(123456789)
	_check("formato XXXX-XXXX sin letras confusas (%s)" % code, code.length() == 9 and code[4] == "-"
		and not ("0" in code or "O" in code or "1" in code or "I" in code or "L" in code))
	_check("se aceptan minúsculas, espacios y sin guion", SeedDB.decode(code.to_lower()) == 123456789
		and SeedDB.decode(code.replace("-", " ")) == 123456789 and SeedDB.decode(code.replace("-", "")) == 123456789)
	_check("códigos no válidos", SeedDB.decode("") == -1 and SeedDB.decode("ABC") == -1 and SeedDB.decode("K7QM-2XR0") == -1
		and SeedDB.decode("K7QM-2XRAA") == -1 and SeedDB.decode("2222-2222") == -1)

	# Misma semilla = misma incursión
	var run = RunState.new()
	run.next_seed = SeedDB.decode("K7QM-2XRA")
	run.new_run({}, [], [], {}, "akane")
	_check("la semilla elegida se usa y marca práctica", run.run_seed == SeedDB.decode("K7QM-2XRA") and run.seeded and run.next_seed == 0)
	var a = _trace(run)
	run.next_seed = SeedDB.decode("K7QM-2XRA")
	run.new_run({}, [], [], {}, "akane")
	var b = _trace(run)
	_check("misma semilla y decisiones: mismo mapa, salas, ryō, botín y recompensas (%d datos)" % a.size(), a == b and a.size() > 10)
	run.next_seed = SeedDB.decode("K7QM-2XRB")
	run.new_run({}, [], [], {}, "akane")
	_check("otra semilla: otra incursión", _trace(run) != a)
	run.new_run({}, [], [], {}, "akane")
	var r1 = run.run_seed
	_check("sin semilla elegida: al azar y no es práctica", not run.seeded and r1 > 0)
	run.new_run({}, [], [], {}, "akane")
	_check("dos incursiones al azar tienen semillas distintas", run.run_seed != r1)
	# Al azar también es repetible: jugar la semilla que salió reproduce la incursión
	var c = _trace(run)
	var again = run.run_seed
	run.next_seed = again
	run.new_run({}, [], [], {}, "akane")
	_check("la semilla de una incursión al azar la reproduce", _trace(run) == c)
	# El sello cambia el mapa (más élites): por eso se comparte junto al código
	run.next_seed = 777
	run.new_run(SealDB.mods(8), [], [], {}, "akane")
	var sealed = var_to_str(run.map)
	run.next_seed = 777
	run.new_run({}, [], [], {}, "akane")
	_check("el mismo código con otro sello da otro mapa", var_to_str(run.map) != sealed)
	# Guardado a mitad
	run.next_seed = 4242
	run.new_run({}, [], [], {}, "kaito")
	var snap = run.snapshot("map")
	run.new_run()
	_check("continuar conserva semilla y práctica", run.restore(snap) and run.run_seed == 4242 and run.seeded)
	run.free()

	# Perfil: la de práctica solo cuenta la incursión y los enemigos
	_clean()
	var s = _fresh()
	s.record_run(true, 18, 30, false, "kaito", 3, true)
	var st = s.stats()
	_check("práctica: suma incursión y enemigos", int(st.runs) == 1 and int(st.kills) == 30 and s.character_stats("kaito").runs == 1)
	_check("práctica: sin victorias, récord ni sellos", int(st.wins) == 0 and int(st.best_floor) == 0 and s.seal_open("kaito") == 0
		and s.character_stats("kaito").wins == 0 and int(st.get("loss_streak", 0)) == 0)
	_check("práctica: no desbloquea a Daigo (piso 13)", not s.character_unlocked("daigo"))
	_clean()
	if _last != null:
		_last.free()
	print("=== Semillas: %s ===" % ("TODO OK" if fails == 0 else "%d FALLOS" % fails))
	quit()


func _fresh():
	if _last != null:
		_last.free()
	var s = SaveSystem.new()
	_last = s
	s.dir = dir
	s.load_profile()
	return s


func _clean() -> void:
	if DirAccess.dir_exists_absolute(dir):
		for f in DirAccess.get_files_at(dir):
			DirAccess.remove_absolute(dir.path_join(f))
