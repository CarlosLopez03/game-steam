extends SceneTree
## Sellos (dificultad voluntaria): reglas acumuladas, efectos en la incursión, premio y guardado.
## Uso:  godot --headless --path . -s res://tests/seal_check.gd
const SaveSystem = preload("res://scripts/save/save_system.gd")
const CombatManager = preload("res://scripts/combat/combat_manager.gd")
const PlayerDB = preload("res://scripts/data/player_db.gd")
const SealDB = preload("res://scripts/data/seal_db.gd")
const VillageDB = preload("res://scripts/data/village_db.gd")
const EnemyDB = preload("res://scripts/data/enemy_db.gd")
const MapGen = preload("res://scripts/data/map_gen.gd")
const RunState = preload("res://scripts/run_state.gd")
var fails := 0
var dir := "user://seal_test"
var _last = null


func _check(n, ok):
	print(("  ok   " if ok else "  FALLO ") + n)
	if not ok: fails += 1


func _init() -> void:
	_check("10 sellos", SealDB.RULES.size() == SealDB.MAX and SealDB.MAX == 10)
	_check("Sello 0: sin cambios", SealDB.mods(0).is_empty())
	var m3 = SealDB.mods(3)
	_check("Sello 3: vida, élites y daño acumulados", is_equal_approx(m3.enemy_hp, 0.1) and is_equal_approx(m3.elite_weight, 1.5)
		and is_equal_approx(m3.enemy_power, 0.1) and m3.seal == 3 and not m3.has("victory_heal"))
	var m10 = SealDB.mods(10)
	_check("Sello 10: +20% de vida y de daño y todas las reglas", is_equal_approx(m10.enemy_hp, 0.2) and is_equal_approx(m10.enemy_power, 0.2)
		and m10.awakened == 2 and is_equal_approx(m10.start_hp, 0.9) and is_equal_approx(m10.boss_hp, 0.2))
	var lid = String(VillageDB.ItemDB.LEGENDARIES.keys()[0])
	var both = SealDB.merge(VillageDB.run_mods(lid), SealDB.mods(2))
	_check("trofeo + sello se suman", is_equal_approx(both.enemy_hp, 0.25) and is_equal_approx(both.elite_weight, 2.25)
		and both.trophy == lid and both.seal == 2)
	_check("se abre de uno en uno", SealDB.max_open(-1) == 0 and SealDB.max_open(0) == 1 and SealDB.max_open(4) == 5 and SealDB.max_open(10) == 10)

	# Efectos en combate
	var plain = CombatManager.new()
	plain.setup(PlayerDB.create_player(), ["bandido", "oni"], 5)
	var hard = CombatManager.new()
	hard.setup(PlayerDB.create_player(), ["bandido", "oni"], 5, SealDB.mods(7))
	_check("enemigos +10% de vida (Sello 7)", hard.enemies[0].max_hp == int(round(plain.enemies[0].max_hp * 1.1)))
	_check("jefe +30% de vida (10% + 20%)", hard.enemies[1].max_hp == int(round(plain.enemies[1].max_hp * 1.3)))
	_check("enemigos +10% de daño", is_equal_approx(hard.enemies[0].power, plain.enemies[0].power * 1.1))

	# Mapa: dos élites despertados con el Sello 8
	var two := 0
	var one := 0
	for i in 40:
		var rng = RandomNumberGenerator.new()
		rng.seed = i
		var mp = MapGen.generate(rng, 1.5, 0, 2)
		var aw = mp.nodes.filter(func(n): return n.get("awakened", false)).size()
		var el = mp.nodes.filter(func(n): return n.kind == "elite").size()
		if aw == mini(2, el):
			two += 1
		rng.seed = i
		if MapGen.generate(rng, 1.5).nodes.filter(func(n): return n.get("awakened", false)).size() == mini(1, el):
			one += 1
	_check("Sello 8: dos élites despertados por mapa (%d / 40)" % two, two == 40)
	_check("sin sello: uno por mapa (%d / 40)" % one, one == 40)

	# Incursión: curaciones, tienda, vida inicial y premio
	var run = RunState.new()
	run.new_run()
	var base_hp = run.player.max_hp
	run.player.hp = 1
	var h0 = run.victory_heal()
	run.player.hp = 1
	var r0 = run.rest()
	run.new_run(SealDB.mods(9))
	_check("Sello 9: un 10%% menos de vida máxima (%d)" % run.player.max_hp, run.player.max_hp == int(round(base_hp * 0.9)) and run.player.hp == run.player.max_hp)
	run.player.max_hp = base_hp
	run.player.hp = 1
	var h1 = run.victory_heal()
	run.player.hp = 1
	var r1 = run.rest()
	_check("respiro a la mitad (%d frente a %d)" % [h1, h0], h1 == int(base_hp * RunState.VICTORY_HEAL * 0.5))
	_check("santuario a la mitad (%d frente a %d)" % [r1, r0], r1 == int(base_hp * RunState.REST_HEAL * 0.5))
	# Tienda: la curación cuesta siempre 25 ryō; con el Sello 5, un 25% más (redondeando arriba)
	var heal_price := [0, 0]
	for k in 2:
		run.new_run(SealDB.mods(5) if k == 1 else {})
		var nid = int(run.reachable()[0])
		run.map.nodes[nid].kind = "shop"
		run.enter(nid)
		for it in run.shop:
			if String(it.type) == "heal":
				heal_price[k] = int(it.price)
	_check("tienda un 25%% más cara (curación %d frente a %d)" % [heal_price[1], heal_price[0]], heal_price[0] == 25 and heal_price[1] == 32)
	run.new_run(SealDB.mods(4))
	_check("el resumen lleva el sello", run.run_summary(true).seal == 4)
	var sum = {"floors": 9, "kills": 20, "elites": 1, "boss": 1, "seal": 4}
	var rw = VillageDB.run_rewards(sum, true, 0)
	var rw0 = VillageDB.run_rewards({"floors": 9, "kills": 20, "elites": 1, "boss": 1}, true, 0)
	_check("premio: +40%% de recursos (%d frente a %d)" % [rw.total.acero, rw0.total.acero], rw.total.acero == rw0.total.acero + int(ceil(rw0.total.acero * 0.4)))
	run.free()

	# Perfil
	_clean()
	var s = _fresh()
	_check("perfil nuevo: sin sellos", s.seal_open("kaito") == 0 and s.selected_seal("kaito") == 0 and not s.set_seal("kaito", 1))
	s.record_run(false, 5, 10, false, "kaito", 0)
	_check("perder no abre sellos", s.seal_open("kaito") == 0)
	s.record_run(true, 9, 20, false, "kaito", 0)
	_check("primera victoria abre el Sello 1", s.seal_open("kaito") == 1 and s.seal_open("akane") == 0)
	_check("elegir el Sello 1 se guarda", s.set_seal("kaito", 1) and _fresh().selected_seal("kaito") == 1)
	s = _fresh()
	_check("no se salta al Sello 3", not s.set_seal("kaito", 3))
	s.record_run(true, 9, 20, false, "kaito", 1)
	_check("ganar en el Sello 1 abre el 2", s.seal_open("kaito") == 2 and s.character_stats("kaito").best_seal == 1)
	s.record_run(true, 9, 20, false, "kaito", 0)
	_check("ganar más bajo no lo rebaja", s.seal_open("kaito") == 2)
	s.record_run(true, 9, 20, false, "kaito", 10)
	_check("el tope es el 10", s.seal_open("kaito") == 10)
	_check("perfil antiguo con victorias: Sello 1 abierto", _old_profile().seal_open("kaito") == 1 and _last.seal_open("akane") == 0)
	_clean()
	if _last != null:
		_last.free()
	print("=== Sellos: %s ===" % ("TODO OK" if fails == 0 else "%d FALLOS" % fails))
	quit()


func _fresh():
	if _last != null:
		_last.free()
	var s = SaveSystem.new()
	_last = s
	s.dir = dir
	s.load_profile()
	return s


func _old_profile():
	_clean()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir))
	var f = FileAccess.open(dir.path_join("profile.json"), FileAccess.WRITE)
	f.store_string('{"version": 1, "stats": {"runs": 3, "wins": 1, "best_floor": 9, "kills": 40, "by_character": {"kaito": {"runs": 3, "wins": 1, "best_floor": 9}}}}')
	f.close()
	return _fresh()


func _clean() -> void:
	if DirAccess.dir_exists_absolute(dir):
		for f in DirAccess.get_files_at(dir):
			DirAccess.remove_absolute(dir.path_join(f))
