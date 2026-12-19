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
	# Ofrendas (niveles 2 y 3)
	s = _fresh()
	_check("un espíritu empieza a nivel 1", s.spirit_level("tanuki") == 1)
	_check("los que no tienes no reciben ofrendas", not s.offer_spirit("koi") and s.spirit_level("koi") == 1)
	_check("ofrenda sin recursos falla", not s.offer_spirit("tanuki") and s.spirit_level("tanuki") == 1)
	s.add_resources({"acero": 200, "tinta": 200})
	var ac0 = int(s.resources().acero)
	_check("ofrenda a nivel 2: 60 de acero y 60 de tinta", s.offer_spirit("tanuki") and s.spirit_level("tanuki") == 2
		and int(s.resources().acero) == ac0 - 60 and int(s.resources().tinta) == 210 - 60)
	_check("nivel 3: 120 de cada uno", s.offer_spirit("tanuki") and s.spirit_level("tanuki") == 3 and int(s.resources().tinta) == 30)
	_check("no pasa del nivel 3", not s.offer_spirit("tanuki") and s.spirit_level("tanuki") == 3)
	_check("el nivel se guarda", _fresh().spirit_level("tanuki") == 3)
	var p3 = PlayerDB.create_player()
	CompanionDB.apply(p3, "tanuki", 3)
	_check("Tanuki a nivel 3: +16 de vida", p3.max_hp == base.max_hp + 16 and p3.companion_level == 3)
	var p2 = PlayerDB.create_player()
	CompanionDB.apply(p2, "zorro", 2)
	_check("Zorro a nivel 2: +4,5% de esquiva", is_equal_approx(p2.dodge, base.dodge + 0.045))
	_check("Cuervo a nivel 3: +10% de ryō", is_equal_approx(CompanionDB.bonus("cuervo", "gold", 3), 0.10))
	var m3 = CombatManager.new()
	var pk = PlayerDB.create_player()
	CompanionDB.apply(pk, "koi", 2)
	m3.setup(pk, [EnemyDB.DUMMY], 0)
	_check("Koi a nivel 2: +15 de chakra al empezar", m3.player.chakra == m0.player.chakra + 15)
	var run2 = RunState.new()
	run2.new_run({}, [], [], {}, "", "tanuki", "", 3)
	var snap2 = run2.snapshot("map")
	run2.new_run()
	_check("continuar conserva el nivel del espíritu", run2.restore(snap2) and run2.player.companion_level == 3 and run2.player.max_hp == base.max_hp + 16)
	run2.free()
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
