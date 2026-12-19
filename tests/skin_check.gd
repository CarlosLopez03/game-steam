extends SceneTree
## Skins por mérito: retos, guardado, elección y que Sayo cayendo por veneno cuente.
## Uso:  godot --headless --path . -s res://tests/skin_check.gd
const SaveSystem = preload("res://scripts/save/save_system.gd")
const CombatManager = preload("res://scripts/combat/combat_manager.gd")
const PlayerDB = preload("res://scripts/data/player_db.gd")
const SkinDB = preload("res://scripts/data/skin_db.gd")
const RunState = preload("res://scripts/run_state.gd")
var fails := 0
var dir := "user://skin_test"
var _last = null


func _check(n, ok):
	print(("  ok   " if ok else "  FALLO ") + n)
	if not ok: fails += 1


func _run(ch: String, extra := {}) -> Dictionary:
	var r = {"character": ch, "won": true, "sayo": false, "bought": 3, "rested": 2, "sayo_poison": false}
	r.merge(extra, true)
	return r


func _init() -> void:
	for ch in PlayerDB.ids():
		var ids = SkinDB.of(ch)
		_check("%s: 3 skins (reto medio, difícil y de logro)" % ch, ids.size() == 3 and String(SkinDB.info(ids[0]).unlock.kind) == "win" and String(SkinDB.info(ids[2]).unlock.kind) == "logro"
			and String(SkinDB.info(ids[1]).unlock.kind) == "hard")
	_check("perder no da nada", SkinDB.earned_by(_run("kaito", {"won": false, "sayo": true, "bought": 0})).is_empty())
	_check("ganar con Kaito: Brasa", SkinDB.earned_by(_run("kaito")) == ["kaito_brasa"])
	_check("ganar con Kaito no da skins de otros", not "akane_orquidea" in SkinDB.earned_by(_run("kaito")))
	_check("Fénix: ganar sin tienda pero sin Sayo no basta", SkinDB.earned_by(_run("kaito", {"bought": 0})) == ["kaito_brasa"])
	_check("Fénix: Sayo comprando no basta", not "kaito_fenix" in SkinDB.earned_by(_run("kaito", {"sayo": true})))
	_check("Fénix: Sayo sin comprar", "kaito_fenix" in SkinDB.earned_by(_run("kaito", {"sayo": true, "bought": 0})))
	_check("Víbora: Sayo sin veneno no basta", not "akane_vibora" in SkinDB.earned_by(_run("akane", {"sayo": true})))
	_check("Víbora: Sayo rematada con veneno", "akane_vibora" in SkinDB.earned_by(_run("akane", {"sayo": true, "sayo_poison": true})))
	_check("Montaña: Sayo descansando no basta", not "daigo_montana" in SkinDB.earned_by(_run("daigo", {"sayo": true})))
	_check("Montaña: Sayo sin descansar", "daigo_montana" in SkinDB.earned_by(_run("daigo", {"sayo": true, "rested": 0})))

	# Combate: Sayo cae por el veneno al empezar su turno
	var m = CombatManager.new()
	m.setup(PlayerDB.create_player("akane"), ["sayo"], 17)
	var sayo = m.enemies[0]
	sayo.hp = 3
	sayo.statuses["poison"] = 5
	m._start_turn(sayo)
	_check("Sayo rematada por veneno se anota", not sayo.alive() and m.sayo_poison)
	var m2 = CombatManager.new()
	m2.setup(PlayerDB.create_player("akane"), ["sayo"], 17)
	m2.enemies[0].hp = 3
	m2.enemies[0].statuses["burn"] = 5
	m2._start_turn(m2.enemies[0])
	_check("Sayo por quemadura no cuenta", not m2.enemies[0].alive() and not m2.sayo_poison)

	# Contadores de la incursión y guardado a medias
	var run = RunState.new()
	run.new_run({}, [], [], {}, "daigo", "", "daigo_granito")
	_check("la skin se aplica a su personaje", run.player.skin == "daigo_granito")
	run.player.gold = 999
	run.buy({"price": 10, "type": "heal"})
	run.rest()
	run.sayo_poison = true
	var snap = run.snapshot("map")
	run.new_run({}, [], [], {}, "kaito", "", "daigo_granito")
	_check("una skin de otro personaje no se pone", run.player.skin == "")
	_check("nueva incursión: contadores a cero", run.bought == 0 and run.rested == 0 and not run.sayo_poison)
	_check("continuar conserva skin y retos", run.restore(snap) and run.player.skin == "daigo_granito"
		and run.bought == 1 and run.rested == 1 and run.sayo_poison)
	run.free()

	# Perfil
	_clean()
	var s = _fresh()
	_check("perfil nuevo: ninguna skin", not s.skin_owned("kaito_brasa") and s.selected_skin("kaito") == "")
	_check("no se elige una skin que no tienes", not s.set_skin("kaito", "kaito_brasa"))
	_check("añadir devuelve solo las nuevas", s.add_skins(["kaito_brasa"]) == ["kaito_brasa"] and s.add_skins(["kaito_brasa"]).is_empty())
	_check("no se pone a otro personaje", not s.set_skin("akane", "kaito_brasa"))
	_check("elegir se guarda", s.set_skin("kaito", "kaito_brasa") and _fresh().selected_skin("kaito") == "kaito_brasa")
	s = _fresh()
	_check("volver a la de siempre", s.set_skin("kaito", "") and s.selected_skin("kaito") == "")
	_check("perfil antiguo: sin skins", _old_profile().selected_skin("kaito") == "" and not _last.skin_owned("kaito_brasa"))
	_clean()
	if _last != null:
		_last.free()
	print("=== Skins: %s ===" % ("TODO OK" if fails == 0 else "%d FALLOS" % fails))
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
