extends SceneTree
## Espíritus acompañantes: bonos, logros, compra, elección y guardado.
## Uso:  godot --headless --path . -s res://tests/companion_check.gd
const SaveSystem = preload("res://scripts/save/save_system.gd")
const CombatManager = preload("res://scripts/combat/combat_manager.gd")
const PlayerDB = preload("res://scripts/data/player_db.gd")
const CompanionDB = preload("res://scripts/data/companion_db.gd")
const EnemyDB = preload("res://scripts/data/enemy_db.gd")
const RunState = preload("res://scripts/run_state.gd")
var fails := 0
var dir := "user://comp_test"
var _last = null


func _check(n, ok):
	print(("  ok   " if ok else "  FALLO ") + n)
	if not ok: fails += 1


func _with(id: String):
	var p = PlayerDB.create_player()
	CompanionDB.apply(p, id)
	return p


func _init() -> void:
	_check("5 espíritus: 3 por logro y 2 de compra", CompanionDB.ids().size() == 5 and
		CompanionDB.ids().filter(func(id): return String(CompanionDB.info(id).unlock.kind) == "buy").size() == 2)
	var base = PlayerDB.create_player()
	_check("sin espíritu no cambia nada", _with("").companion == "" and _with("").max_hp == base.max_hp)
	_check("Zorro: +3% de esquiva", is_equal_approx(_with("zorro").dodge, base.dodge + 0.03))
	_check("Luciérnaga: +3% de crítico", is_equal_approx(_with("luciernaga").crit_chance, base.crit_chance + 0.03))
	var tk = _with("tanuki")
	_check("Tanuki: +8 de vida máxima (y actual)", tk.max_hp == base.max_hp + 8 and tk.hp == tk.max_hp)
	var m = CombatManager.new()
	m.setup(_with("koi"), [EnemyDB.DUMMY], 0)
	var m0 = CombatManager.new()
	m0.setup(PlayerDB.create_player(), [EnemyDB.DUMMY], 0)
	_check("Koi: +10 de chakra al empezar el combate", m.player.chakra == m0.player.chakra + 10)
	_check("el bono de un tipo solo lo da su espíritu", CompanionDB.bonus("koi", "gold") == 0.0 and CompanionDB.bonus("cuervo", "gold") == 0.05)

	# Ryō del Cuervo
	var run = RunState.new()
	run.new_run({}, [], [], {}, "", "cuervo")
	run.encounter = {"kind": "combat", "enemies": ["bandido"]}
	run.rng.seed = 4
	var g1 = run.earn_combat_gold()
	run.new_run()
	run.encounter = {"kind": "combat", "enemies": ["bandido"]}
	run.rng.seed = 4
	var g0 = run.earn_combat_gold()
	_check("Cuervo: un 5%% más de ryō (%d frente a %d)" % [g1, g0], g1 == int(ceil(g0 * 1.05)) and g1 > g0)
	run.new_run({}, [], [], {}, "akane", "tanuki")
	var snap = run.snapshot("map")
	run.new_run()
	_check("continuar: vuelve con su espíritu y su bono", run.restore(snap) and run.player.companion == "tanuki" and run.player.max_hp == 108)
	run.free()

	# Logros, compra y elección
	_clean()
	var s = _fresh()
	_check("perfil nuevo: ninguno", s.owned_companions().is_empty() and s.selected_companion() == "")
	_check("no se puede llevar uno que no tienes", not s.set_companion("zorro"))
	s.record_run(false, 5, 100)
	_check("100 enemigos: Luciérnaga guía", s.companion_owned("luciernaga") and not s.companion_owned("zorro"))
	s.record_boss2()
	_check("vencer a Sayo: Zorro de niebla", s.companion_owned("zorro"))
	_check("logros: el cuervo pide 60 entradas", not s.companion_owned("cuervo"))
	_check("comprar sin recursos falla", not s.buy_companion("tanuki"))
	s.add_resources({"acero": 200, "tinta": 10})
	_check("comprar el Tanuki cuesta 150 de acero", s.buy_companion("tanuki") and int(s.resources().acero) == 50)
	_check("no se compra dos veces", not s.buy_companion("tanuki") and int(s.resources().acero) == 50)
	_check("los de logro no se compran", not s.buy_companion("zorro"))
	_check("elegir el Tanuki se guarda", s.set_companion("tanuki") and _fresh().selected_companion() == "tanuki")
	s = _fresh()
	_check("ir sin espíritu", s.set_companion("") and s.selected_companion() == "")
	_check("perfil antiguo: sin espíritu", _old_profile().selected_companion() == "" and _last.owned_companions().is_empty())
	_clean()
	if _last != null:
		_last.free()
	print("=== Espíritus: %s ===" % ("TODO OK" if fails == 0 else "%d FALLOS" % fails))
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
	f.store_string('{"version": 1, "stats": {"runs": 3, "wins": 1, "best_floor": 9, "kills": 40}}')
	f.close()
	return _fresh()


func _clean() -> void:
	if DirAccess.dir_exists_absolute(dir):
		for f in DirAccess.get_files_at(dir):
			DirAccess.remove_absolute(dir.path_join(f))
