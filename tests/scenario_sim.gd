extends SceneTree
## Prueba de escenarios: N jugadores simulados (500 por defecto), cada uno con un perfil de
## partida distinto (nuevo, a medias, veterano, con Sellos, antiguo de la 0.3/0.4, con datos
## raros, de una versión más nueva, dañado o con una incursión guardada) y una forma de jugar
## al azar. Juegan de 1 a 5 incursiones con la lógica real del juego y siguen los mismos pasos
## que main.gd: semillas (práctica), espíritus, skins, Sellos, trofeo llevado, guardar y
## continuar a mitad de incursión, abandonar, cerrar el juego y volver, y en la aldea la
## herrería, la academia, los espíritus, el tablón (misiones y títulos) y los Sellos.
## Tras cada paso comprueba que el perfil y la incursión siguen siendo coherentes.
##
## Uso:  godot --headless --path . -s res://tests/scenario_sim.gd [-- --n=500 --seed=1 --only=KIND]
## No toca tus datos: los perfiles van a user://scenario_sim/ y se borran al terminar.

const CombatManager = preload("res://scripts/combat/combat_manager.gd")
const RunState = preload("res://scripts/run_state.gd")
const SaveSystem = preload("res://scripts/save/save_system.gd")
const SkillDB = preload("res://scripts/data/skill_db.gd")
const EnemyDB = preload("res://scripts/data/enemy_db.gd")
const EventDB = preload("res://scripts/data/event_db.gd")
const ShopDB = preload("res://scripts/data/shop_db.gd")
const ItemDB = preload("res://scripts/data/item_db.gd")
const VillageDB = preload("res://scripts/data/village_db.gd")
const CodexDB = preload("res://scripts/data/codex_db.gd")
const PlayerDB = preload("res://scripts/data/player_db.gd")
const CompanionDB = preload("res://scripts/data/companion_db.gd")
const SkinDB = preload("res://scripts/data/skin_db.gd")
const SealDB = preload("res://scripts/data/seal_db.gd")
const SeedDB = preload("res://scripts/data/seed_db.gd")
const AchievementDB = preload("res://scripts/data/achievement_db.gd")
const ZoneDB = preload("res://scripts/data/zone_db.gd")

const KINDS := ["nuevo", "medio", "veterano", "sellos", "antiguo_04", "antiguo_03", "raro",
	"version_nueva", "danado", "guardada"]
const TURN_LIMIT := 200
var ROOT := "user://scenario_sim"   # + "_<semilla>": dos tandas a la vez no se pisan

var N := 500
var base_seed := 1
var only := ""
var rng := RandomNumberGenerator.new()    # decisiones fuera de la incursión
var drng := RandomNumberGenerator.new()   # decisiones dentro de la incursión (repetibles)
var run
var save
var tag := ""                              # escenario actual, para los mensajes
var errors := {}                           # mensaje -> veces
var examples := {}                         # mensaje -> primer escenario donde salió
var C := {}                                # contadores
var _abandon_at := -1                      # pantalla en la que este jugador abandona (-1 = nunca)
var _screens := 0


func _init() -> void:
	var args := {}
	for a in OS.get_cmdline_user_args():
		var kv = a.trim_prefix("--").split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else "1"
	N = int(args.get("n", 500))
	base_seed = int(args.get("seed", 1))
	only = String(args.get("only", ""))
	ROOT = "user://scenario_sim_%d" % base_seed
	var t0 = Time.get_ticks_msec()
	_clean_dir(ROOT)
	for i in N:
		_scenario(i)
	_report(Time.get_ticks_msec() - t0)
	_clean_dir(ROOT)
	quit()


func _err(msg: String) -> void:
	errors[msg] = int(errors.get(msg, 0)) + 1
	if not examples.has(msg):
		examples[msg] = tag


func _count(k: String, n := 1) -> void:
	C[k] = int(C.get(k, 0)) + n


# --- Escenario ---------------------------------------------------------------------------

func _scenario(i: int) -> void:
	var kind: String = KINDS[i % KINDS.size()]
	if only != "" and kind != only:
		return
	rng.seed = base_seed * 1000003 + i
	seed(rng.seed)
	var P = _persona()
	tag = "esc %d · %s · %s" % [i, kind, P.name]
	_count("escenarios")
	_count("tipo " + kind)
	var dir = ROOT.path_join(str(i))
	_clean_dir(dir)
	_prepare(dir, kind)
	save = SaveSystem.new()
	save.dir = dir
	save.load_profile()
	_check_load(kind, dir)
	var file_before = _read_text(dir.path_join("profile.json")) if save.read_only else ""
	save.check_achievements()   # como al abrir la aldea
	_check_profile("al cargar")
	if save.has_run():
		_count("guardadas al empezar")
		if rng.randf() < 0.5:
			_continue_saved(P)
		else:
			_abandon_saved()
		_check_profile("tras la guardada")
	var runs = rng.randi_range(1, 5)
	for r in runs:
		_village(P)
		_check_profile("tras la aldea")
		_one_run(P)
		_check_profile("tras la incursión %d" % (r + 1))
		if rng.randf() < 0.4:   # cierra el juego y vuelve: perfil leído del disco (números como float)
			_reload()
	if save.read_only and _read_text(dir.path_join("profile.json")) != file_before:
		_err("Perfil de versión nueva (solo lectura) modificado en disco")
	if run:
		run.free()
		run = null
	save.free()
	_clean_dir(dir)


## Forma de jugar al azar.
func _persona() -> Dictionary:
	var pick = func(arr: Array): return arr[rng.randi_range(0, arr.size() - 1)]
	var P := {
		"fight": pick.call(["novata", "tactica", "tactica", "agresiva"]),
		"path": pick.call(["azar", "segura", "elites", "tiendas", "eventos"]),
		"reward": pick.call(["azar", "potente", "potente", "nuevos", "saltar"]),
		"event": pick.call(["azar", "segura", "arriesgada"]),
		"rest": pick.call(["azar", "curar", "entrenar"]),
		"loot": pick.call(["novata", "puntuacion", "puntuacion", "dejar", "desmantelar"]),
		"shop": pick.call(["nada", "azar", "normal", "normal"]),
		"forest": pick.call(["siempre", "nunca", "sano"]),
		"village": pick.call(["nada", "azar", "mucho"]),
		"practice": pick.call([0.0, 0.0, 0.15, 0.5]),
		"quit": pick.call([0.0, 0.03, 0.1]),        # cerrar y continuar en una pantalla
		"abandon": pick.call([0.0, 0.0, 0.0, 0.15]),  # abandonar alguna incursión
	}
	P.name = "%s/%s/%s" % [P.fight, P.path, P.village]
	return P


# --- Perfiles de partida -----------------------------------------------------------------

func _prepare(dir: String, kind: String) -> void:
	var d := {}
	var lids = ItemDB.LEGENDARIES.keys()
	match kind:
		"nuevo":
			return
		"medio":
			d = {"version": 1, "stats": {"runs": 6, "wins": 1, "best_floor": 9, "kills": 70,
				"by_character": {"kaito": {"runs": 6, "wins": 1, "best_floor": 9, "best_seal": 0}}},
				"trophies": [{"base": lids[0], "name": "x", "date": "2026-01-01"}],
				"village": {"resources": {"acero": 150, "tinta": 120}, "forge": {"arma": 2, "armadura": 1, "accesorio": 2}}}
		"veterano":
			var tro: Array = []
			for l in lids:
				tro.append({"base": l, "name": "x", "date": "2026-01-01"})
			var bc := {}
			for id in PlayerDB.ids():
				bc[id] = {"runs": 20, "wins": 8, "best_floor": 18, "best_seal": rng.randi_range(0, 3), "boss2": rng.randi_range(0, 2)}
			d = {"version": 1, "stats": {"runs": 60, "wins": 24, "best_floor": 18, "kills": 1400, "boss2": 3, "elites": 40, "by_character": bc},
				"trophies": tro, "codex": {"seen": CodexDB.all_entries().slice(0, rng.randi_range(40, CodexDB.all_entries().size())), "kills": {}},
				"village": {"resources": {"acero": rng.randi_range(0, 900), "tinta": rng.randi_range(0, 900)},
					"forge": {"arma": 5, "armadura": rng.randi_range(3, 5), "accesorio": 4},
					"academy": SkillDB.academy_skills().slice(0, rng.randi_range(2, SkillDB.academy_skills().size())),
					"companions": ["tanuki"], "skins": ["kaito_brasa", "akane_orquidea"]}}
		"sellos":
			var bc := {}
			for id in PlayerDB.ids():
				bc[id] = {"runs": 30, "wins": 15, "best_floor": 18, "best_seal": rng.randi_range(-1, 10)}
			d = {"version": 1, "stats": {"runs": 90, "wins": 45, "best_floor": 18, "kills": 2000, "by_character": bc},
				"trophies": [{"base": lids[1], "name": "x", "date": "2026-01-01"}],
				"village": {"seal": {"kaito": rng.randi_range(0, 10), "akane": rng.randi_range(0, 10), "daigo": rng.randi_range(0, 10)}}}
		"antiguo_04":   # 0.4: sin tablón, sin sellos, sin espíritus ni skins, by_character sin best_seal
			d = {"version": 1, "game_version": "0.4.0", "settings": {"sound": false},
				"stats": {"runs": 14, "wins": 3, "best_floor": 9, "kills": 160, "deaths_by_floor": {"4": 5, "9": 6}, "loss_streak": 2,
					"by_character": {"kaito": {"runs": 14, "wins": 3, "best_floor": 9}}},
				"character": "kaito", "trophies": [{"base": lids[2], "name": "x", "date": "2026-01-01"}, {"base": lids[2], "name": "x", "date": "2026-01-02"}],
				"village": {"resources": {"acero": 80, "tinta": 300}, "earned_total": {"acero": 500, "tinta": 600},
					"forge": {"arma": 3, "armadura": 2, "accesorio": 1}, "academy": [SkillDB.academy_skills()[0]], "carry": lids[2],
					"dojo": {"skills": [], "trophy": "", "effect": "", "param": "", "count": 1}},
				"codex": {"seen": ["enemy:" + EnemyDB.ENEMIES.keys()[0]], "kills": {}}, "hints": {}}
		"antiguo_03":   # 0.3: ni personajes ni enciclopedia ni dojo
			d = {"version": 1, "stats": {"runs": 5, "wins": 0, "best_floor": 6, "kills": 40, "deaths_by_floor": {"6": 5}},
				"trophies": [], "village": {"resources": {"acero": 20, "tinta": 0}, "forge": {"arma": 1, "armadura": 1, "accesorio": 1}}}
		"raro":   # datos con valores imposibles o de tipo equivocado
			d = {"version": 1, "character": "ninja_x",
				"stats": {"runs": 3, "wins": 5, "best_floor": 40, "kills": -4, "elites": "muchos",
					"by_character": {"kaito": {"runs": 3, "wins": 1, "best_seal": 99}, "fantasma": {"runs": 1}}},
				"trophies": ["texto", {"base": "no_existe"}, {"base": lids[0], "name": "x"}],
				"village": {"resources": {"acero": -50, "tinta": 10.7}, "forge": {"arma": 9, "armadura": 0, "accesorio": "x"},
					"academy": ["no_existe", 5], "carry": "no_existe", "companion": "dragon", "companions": ["dragon", "tanuki"],
					"skins": ["fake", "kaito_brasa", "kaito_brasa"], "skin": {"kaito": "akane_luna", "akane": 4},
					"seal": {"kaito": 99, "akane": -3}, "achievements": ["fake", "primera_victoria", "primera_victoria"],
					"title": "no_existe",
					"missions": [{}, {"kind": "nope", "target": 3}, {"kind": "kills", "target": "x", "progress": -2, "reward": 40, "resource": "oro"}, {"kind": "kills"}]},
				"codex": {"seen": [1, "enemy:nada"], "kills": {"x": "y"}}}
			if rng.randf() < 0.5:   # misiones de tipo equivocado
				d.village.missions = 5
		"version_nueva":
			d = {"version": 99, "stats": {"runs": 3, "wins": 1, "best_floor": 9, "kills": 30}, "futuro": {"x": 1}}
		"danado":
			DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir))
			_write_text(dir.path_join("profile.json"), "{\"version\": 1, \"stats\": {\"runs\": 3,,,")
			_write_text(dir.path_join("profile.json.bak"), JSON.stringify({"version": 1, "stats": {"runs": 2, "wins": 1, "best_floor": 9, "kills": 25,
				"by_character": {"kaito": {"runs": 2, "wins": 1, "best_floor": 9}}}, "trophies": [{"base": lids[3], "name": "x", "date": "2026-01-01"}]}))
			return
		"guardada":   # perfil a medias con una incursión guardada a mitad
			var s = SaveSystem.new()
			s.dir = dir
			s.load_profile()
			s.add_resources({"acero": 100, "tinta": 100})
			s.record_run(true, 9, 30, false, "kaito", 0)
			var r = RunState.new()
			r.next_seed = SeedDB.random_value(rng) if rng.randf() < 0.3 else 0
			r.new_run(SealDB.mods(rng.randi_range(0, 1)), s.owned_trophies(), [], {}, "kaito")
			VillageDB.equip_forge(r.player, s.forge_levels())
			# avanza unos nodos sin pelear (como si hubiera jugado un rato)
			for k in rng.randi_range(0, 4):
				var opts = r.reachable()
				if opts.is_empty():
					break
				var id = opts[0]
				for o in opts:
					if String(r.node(o).kind) != "boss":
						id = o
				r.enter(id)
				r.node_cleared = true
				r.kills += 2
			var snap = r.snapshot("map")
			snap["counts"] = true
			if rng.randf() < 0.25:   # guardada de antes de la 0.5: sin los campos nuevos
				for k in RunState.RUN_FIELDS_OPT:
					snap.erase(k)
				for k in RunState.PLAYER_FIELDS_OPT:
					snap.player.erase(k)
			if rng.randf() < 0.1:   # guardada de otra versión que ya no encaja
				snap.player.skills.append("jutsu_que_no_existe")
			s.save_run(snap)
			r.free()
			s.free()
			return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir))
	_write_text(dir.path_join("profile.json"), JSON.stringify(d, "\t"))


func _check_load(kind: String, dir: String) -> void:
	match kind:
		"version_nueva":
			if not save.read_only:
				_err("Perfil de versión nueva no queda en solo lectura")
		"danado":
			if save.loaded_from != "copia":
				_err("Perfil dañado: no se recuperó la copia (%s)" % save.loaded_from)
			elif int(save.stats().runs) != 2:
				_err("Perfil dañado: la copia recuperada no tiene sus datos")


# --- Incursión guardada al empezar (como el título: Continuar o Nueva incursión) -----------

func _continue_saved(P: Dictionary) -> void:
	var d = save.load_run()
	var r = RunState.new()
	if d.is_empty() or not r.restore(d):
		r.free()
		save.clear_run()   # main: «no se pudo cargar» y vuelve al título
		_count("guardadas que no cargan")
		return
	_count("guardadas continuadas")
	if run:
		run.free()
	run = r
	_play(P, String(d.phase), false)


func _abandon_saved() -> void:
	_count("guardadas abandonadas al empezar otra")
	var d = save.load_run()
	save.clear_run()
	var r = RunState.new()
	if not d.is_empty() and String(d.get("phase", "")) == "crossroads" and r.restore(d):
		# como main: Kurogane ya vencido, cuenta como volver a la aldea
		_count("cruce cerrado: cuenta como volver")
		var keep = run
		run = r
		_end(true, false, false)
		run = keep
		r.free()
		return
	if not d.is_empty() and bool(d.get("counts", true)) and r.restore(d):
		var before = _snap_profile()
		var rewards = VillageDB.run_rewards(r.run_summary(false), false, save.loss_streak())
		save.add_codex(r.codex_new, r.codex_kills)
		save.record_run(false, r.floor_num(), r.kills, true, r.player.character, int(r.mods.get("seal", 0)), r.seeded)
		if not r.seeded:
			save.add_resources(rewards.total)
			save.record_board(_board_run(r, false))
			_check_resources(before, rewards.total, "abandonar la guardada")
		else:
			_check_practice(before, "abandonar la guardada de práctica")
			save.check_achievements()
		if int(save.stats().loss_streak) != int(before.loss_streak):
			_err("Abandonar la guardada cambia las derrotas seguidas")
	r.free()


# --- Aldea ---------------------------------------------------------------------------------

func _village(P: Dictionary) -> void:
	var n = 0
	match String(P.village):
		"nada":
			n = rng.randi_range(0, 1)
		"azar":
			n = rng.randi_range(1, 6)
		"mucho":
			n = rng.randi_range(6, 16)
	for k in n:
		match rng.randi_range(0, 11):
			0, 1: _v_forge()
			2: _v_forge_reset()
			3, 4: _v_academy()
			5: _v_companion()
			6: _v_character()
			7: _v_skin()
			8: _v_seal()
			9: _v_title()
			10: _v_missions()
			11: _v_carry()
	_v_missions()   # cobra lo que esté listo


func _v_forge() -> void:
	var slot = ["arma", "armadura", "accesorio"][rng.randi_range(0, 2)]
	var lvl = int(save.forge_levels()[slot])
	var cost = VillageDB.forge_cost(lvl)
	var acero = int(save.resources().acero)
	var ok = save.forge_upgrade(slot)
	_count("herrería: intentos")
	var can = not save.read_only and cost > 0 and acero >= cost
	if ok != can:
		_err("Herrería: forge_upgrade dio %s y debía dar %s (nivel %d, coste %d, acero %d)" % [ok, can, lvl, cost, acero])
	if ok:
		_count("herrería: mejoras")
		save.check_achievements()   # como la aldea
		if int(save.resources().acero) != acero - cost or int(save.forge_levels()[slot]) != lvl + 1:
			_err("Herrería: el acero o el nivel no cuadran tras mejorar")


func _v_forge_reset() -> void:
	var slot = ["arma", "armadura", "accesorio"][rng.randi_range(0, 2)]
	var lvl = int(save.forge_levels()[slot])
	var acero = int(save.resources().acero)
	var got = save.forge_reset(slot)
	if not save.read_only and got != VillageDB.forge_refund(lvl):
		_err("Herrería: reiniciar devolvió %d y debía %d" % [got, VillageDB.forge_refund(lvl)])
	if got > 0 and (int(save.resources().acero) != acero + got or int(save.forge_levels()[slot]) != 1):
		_err("Herrería: tras reiniciar el acero o el nivel no cuadran")


func _v_academy() -> void:
	var locked = SkillDB.academy_skills().filter(func(id): return not id in save.unlocked_skills())
	if locked.is_empty():
		if rng.randf() < 0.3:
			var n = save.unlocked_skills().size()
			var t = int(save.resources().tinta)
			var got = save.academy_reset()
			if not save.read_only and (got != VillageDB.academy_refund(n) or int(save.resources().tinta) != t + got):
				_err("Academia: reiniciar no devuelve la tinta correcta")
		return
	var id = locked[rng.randi_range(0, locked.size() - 1)]
	var cost = VillageDB.academy_cost(save.unlocked_skills().size())
	var t = int(save.resources().tinta)
	var ok = save.academy_unlock(id)
	_count("academia: intentos")
	if ok != (not save.read_only and t >= cost):
		_err("Academia: academy_unlock dio %s con %d de tinta y coste %d" % [ok, t, cost])
	if ok:
		_count("academia: desbloqueos")
		save.check_achievements()
		if int(save.resources().tinta) != t - cost or not id in save.unlocked_skills():
			_err("Academia: la tinta o el jutsu no cuadran tras desbloquear")


func _v_companion() -> void:
	var ids = CompanionDB.ids() + ["", "dragon"]
	var id = ids[rng.randi_range(0, ids.size() - 1)]
	if id != "" and CompanionDB.COMPANIONS.has(id) and String(CompanionDB.info(id).unlock.kind) == "buy" and not save.companion_owned(id):
		var u = CompanionDB.info(id).unlock
		var have = int(save.resources().get(String(u.resource), 0))
		var ok = save.buy_companion(id)
		if ok != (not save.read_only and have >= int(u.value)):
			_err("Espíritus: buy_companion(%s) dio %s con %d" % [id, ok, have])
		if ok:
			_count("espíritus comprados")
			save.check_achievements()
			if int(save.resources()[String(u.resource)]) != have - int(u.value):
				_err("Espíritus: el coste no se descontó bien")
	# Ofrenda (sube de nivel un espíritu tuyo con acero y tinta)
	if id != "" and CompanionDB.COMPANIONS.has(id) and rng.randf() < 0.5:
		var lvl = save.spirit_level(id)
		var cost = CompanionDB.offering_cost(lvl)
		var res0 = save.resources().duplicate()
		var can = not save.read_only and save.companion_owned(id) and not cost.is_empty() \
			and cost.keys().all(func(r): return int(res0.get(r, 0)) >= int(cost[r]))
		var ok3 = save.offer_spirit(id)
		if ok3 != can:
			_err("Espíritus: offer_spirit(%s) dio %s y debía %s (nivel %d)" % [id, ok3, can, lvl])
		if ok3:
			_count("ofrendas a espíritus")
			if save.spirit_level(id) != lvl + 1:
				_err("Espíritus: tras la ofrenda %s sigue a nivel %d" % [id, save.spirit_level(id)])
			for r in cost:
				if int(save.resources()[r]) != int(res0[r]) - int(cost[r]):
					_err("Espíritus: la ofrenda no descontó bien el %s" % r)
	var ok2 = save.set_companion(id)
	var should = not save.read_only and (id == "" or save.companion_owned(id))
	if ok2 != should:
		_err("Espíritus: set_companion(%s) dio %s y debía %s" % [id, ok2, should])
	if ok2 and save.selected_companion() != id:
		_err("Espíritus: elegido %s pero selected_companion da %s" % [id, save.selected_companion()])


func _v_character() -> void:
	var ids = PlayerDB.ids() + ["ninja_x"]
	var id = ids[rng.randi_range(0, ids.size() - 1)]
	var ok = save.set_character(id)
	if ok != (not save.read_only and save.character_unlocked(id)):
		_err("Personajes: set_character(%s) dio %s" % [id, ok])
	if not save.character_unlocked(save.selected_character()):
		_err("Personajes: el elegido no está desbloqueado")


func _v_skin() -> void:
	var ch = PlayerDB.ids()[rng.randi_range(0, PlayerDB.ids().size() - 1)]
	var ids = SkinDB.SKINS.keys() + ["", "fake"]
	var id = ids[rng.randi_range(0, ids.size() - 1)]
	var ok = save.set_skin(ch, id)
	var should = not save.read_only and (id == "" or (save.skin_owned(id) and String(SkinDB.info(id).get("owner", "")) == ch))
	if ok != should:
		_err("Skins: set_skin(%s, %s) dio %s y debía %s" % [ch, id, ok, should])
	for c in PlayerDB.ids():
		var s = save.selected_skin(c)
		if s != "" and (not save.skin_owned(s) or String(SkinDB.info(s).owner) != c):
			_err("Skins: selected_skin(%s) devuelve una que no vale: %s" % [c, s])


func _v_seal() -> void:
	var ch = PlayerDB.ids()[rng.randi_range(0, PlayerDB.ids().size() - 1)]
	var lv = rng.randi_range(-1, 11)
	var ok = save.set_seal(ch, lv)
	var should = not save.read_only and lv >= 0 and lv <= save.seal_open(ch)
	if ok != should:
		_err("Sellos: set_seal(%s, %d) dio %s con abierto %d" % [ch, lv, ok, save.seal_open(ch)])
	for c in PlayerDB.ids():
		if save.selected_seal(c) > save.seal_open(c) or save.selected_seal(c) < 0:
			_err("Sellos: selected_seal fuera de lo abierto")


func _v_title() -> void:
	var have: Array = save.achievements()
	var opts = have + ["", "fake", "primera_victoria"]
	var id = String(opts[rng.randi_range(0, opts.size() - 1)])
	var ok = save.set_title(id)
	var should = not save.read_only and (id == "" or id in have)
	if ok != should:
		_err("Títulos: set_title(%s) dio %s y debía %s" % [id, ok, should])
	if save.title_id() != "" and not save.title_id() in save.achievements():
		_err("Títulos: el título elegido no es de un logro conseguido")
	var _t = save.title_text()


func _v_missions() -> void:
	var ms = save.missions()
	if not save.read_only and ms.size() != 3:
		_err("Tablón: hay %d misiones (deberían ser 3)" % ms.size())
	for i in ms.size():
		var m = ms[i]
		var _txt = AchievementDB.mission_text(m, {})
		var done = AchievementDB.mission_done(m)
		var res = String(m.get("resource", ""))
		var before = int(save.resources().get(res, 0)) if res != "" else 0
		var others = ms.duplicate()
		others.remove_at(i)
		var got = save.claim_mission(i)
		if done and not save.read_only:
			if got != int(m.get("reward", 0)):
				_err("Tablón: cobrar dio %d y el premio era %s" % [got, str(m.get("reward"))])
			if int(save.resources().get(res, 0)) != before + got:
				_err("Tablón: el premio no llegó a los recursos (%s)" % res)
			_count("misiones cobradas")
			var nm = save.missions()[i]
			if others.any(func(o): return String(o.get("kind", "")) == String(nm.kind)):
				_err("Tablón: la misión nueva repite tipo con otra activa (%s)" % nm.kind)
		elif got != 0:
			_err("Tablón: se cobró una misión no cumplida")
		ms = save.missions()


func _v_carry() -> void:
	var owned = save.owned_trophies()
	var id = "" if owned.is_empty() or rng.randf() < 0.4 else owned[rng.randi_range(0, owned.size() - 1)]
	if rng.randf() < 0.1:
		id = "no_existe"
	var ok = save.set_carried_trophy(id)
	if ok != (not save.read_only and (id == "" or id in owned)):
		_err("Trofeos: set_carried_trophy(%s) dio %s" % [id, ok])


# --- Una incursión -------------------------------------------------------------------------

func _one_run(P: Dictionary) -> void:
	var carry = save.carried_trophy()
	var ch = save.selected_character()
	var seal = save.selected_seal(ch)
	var comp = save.selected_companion()
	var skin = save.selected_skin(ch)
	if run:
		run.free()
	run = RunState.new()
	var practice = rng.randf() < float(P.practice)
	if practice:
		var v = SeedDB.random_value(rng)
		var code = SeedDB.encode(v)
		var back = SeedDB.decode(code.to_lower().replace("-", " "))
		if back != v:
			_err("Semillas: %s no vuelve a su valor (%d → %d)" % [code, v, back])
		run.next_seed = v
		_count("incursiones de práctica")
	var mods = SealDB.merge(VillageDB.run_mods(carry), SealDB.mods(seal))
	var args = [mods, save.owned_trophies(), save.unlocked_skills(), save.codex_seen(), ch, comp, skin]
	var dseed = rng.randi()
	run.new_run(mods, args[1], args[2], args[3], ch, comp, skin, save.spirit_level(comp))
	run.player.skin = skin
	VillageDB.equip_forge(run.player, save.forge_levels())
	if carry != "":
		ItemDB.equip_keep_old(run.player, VillageDB.weakened_trophy(carry))
		_count("incursiones con trofeo")
	_count("incursiones")
	_count("sello %d" % seal)
	_count("personaje " + ch)
	if comp != "":
		_count("con espíritu")
	if skin != "":
		_count("con skin")
	# comprobaciones de inicio
	if run.seeded != practice:
		_err("Semillas: seeded=%s y debía ser %s" % [run.seeded, practice])
	if run.player.character != ch or run.player.companion != comp:
		_err("Inicio: personaje o espíritu equivocados")
	if int(run.mods.get("seal", 0)) != seal:
		_err("Inicio: el sello de la incursión (%s) no es el elegido (%d)" % [str(run.mods.get("seal", 0)), seal])
	var base_hp = int(PlayerDB.info(ch).hp)
	if comp == "tanuki" and seal < 9 and run.player.max_hp < base_hp + 8:
		_err("Inicio: el Tanuki no suma vida máxima")
	var seed0 = run.run_seed
	drng.seed = dseed
	_abandon_at = rng.randi_range(3, 40) if rng.randf() < float(P.abandon) else -1
	_screens = 0
	_restores = 0
	var res = _play(P, "map", false)
	# Repetición: misma semilla y mismas decisiones (sin cerrar ni abandonar) debe dar lo mismo
	if not res.is_empty() and not res.get("abandoned", false) and rng.randf() < 0.15:
		_count("repeticiones")
		var keep_run = run
		run = RunState.new()
		run.next_seed = seed0
		run.new_run(mods, args[1], args[2], args[3], ch, comp, skin, save.spirit_level(comp))
		run.player.skin = skin
		VillageDB.equip_forge(run.player, res.forge)
		if carry != "":
			ItemDB.equip_keep_old(run.player, VillageDB.weakened_trophy(carry))
		drng.seed = dseed
		_abandon_at = -1
		var P2 = P.duplicate()
		P2.quit = 0.0
		var res2 = _play(P2, "map", true)
		if OS.get_cmdline_user_args().has("--twice"):   # diagnóstico: dos repeticiones entre sí
			run.free()
			run = RunState.new()
			run.next_seed = seed0
			run.new_run(mods, args[1], args[2], args[3], ch, comp, skin, save.spirit_level(comp))
			run.player.skin = skin
			VillageDB.equip_forge(run.player, res.forge)
			if carry != "":
				ItemDB.equip_keep_old(run.player, VillageDB.weakened_trophy(carry))
			drng.seed = dseed
			var res3 = _play(P2, "map", true)
			_count("repetición doble " + ("igual" if _canon(res3) == _canon(res2) else "DISTINTA"))
		for k in ["won", "floor", "kills", "gold", "hp", "skills"]:
			if _canon(res2.get(k)) != _canon(res.get(k)):
				var why = "tras cerrar y continuar" if int(res.get("restores", 0)) > 0 else "sin cerrar"
				_err("Semillas: la misma incursión repetida no sale igual (%s, %s)" % [k, why])
				if not examples.has("detalle " + why):
					examples["detalle " + why] = "%s · %s: %s vs %s" % [tag, k, str(res.get(k)), str(res2.get(k))]
				break
		run.free()
		run = keep_run


## Juega desde la pantalla `phase` hasta el final. dry = repetición (no toca el perfil).
## Devuelve {won, floor, kills, gold, hp, skills, abandoned, forge}.
func _play(P: Dictionary, phase: String, dry: bool) -> Dictionary:
	var forge = save.forge_levels()
	_cur_quit = 0.0 if dry else float(P.quit)
	var guard := 0
	# Retoma la pantalla guardada
	match phase:
		"combat":
			var r = _fight(P, dry)
			if r.is_empty():
				return _result(false, dry, forge)
			phase = r.next
		"event":
			if not _screen("event", dry):
				return _result(false, dry, forge, true)
			var fight = _event(P)
			phase = "map"
			if not fight.is_empty():
				run.start_event_fight(fight)
				var r = _fight(P, dry)
				if r.is_empty():
					return _result(false, dry, forge)
				phase = r.next
			else:
				_loot_screen(P, dry)
		"shop":
			_screen("shop", dry)
			_shop(P)
		"rest":
			_screen("rest", dry)
			_rest(P)
		"reward":
			_screen("reward", dry)
			_reward(P)
			_loot_screen(P, dry)
		"loot":
			_loot_screen(P, dry)
		"crossroads":
			phase = "crossroads"
	while guard < 200:
		guard += 1
		if phase == "end_won":
			return _result(true, dry, forge)
		if phase == "crossroads":
			if not _screen("crossroads", dry):
				return _result(false, dry, forge, true)
			if ZoneDB.is_last(run.zone) or not _go_forest(P):
				return _result(true, dry, forge)
			if not run.trophy.is_empty() and not run.trophy_saved:
				if not dry and not run.seeded:
					save.add_trophy(run.trophy)
				run.trophy_saved = true
				run.loot.append(run.trophy.duplicate(true))
			run.enter_next_zone()
			_count("entradas al bosque")
			_invariants("bosque")
			_loot_screen(P, dry)
			phase = "map"
			continue
		run.node_cleared = run.current >= 0
		if not _screen("map", dry):
			return _result(false, dry, forge, true)
		var opts = run.reachable()
		if opts.is_empty():
			_err("Mapa sin caminos antes del jefe (piso %d)" % run.floor_num())
			return _result(false, dry, forge)
		var n = run.enter(_choose_path(P, opts))
		match String(n.kind):
			"rest":
				_screen("rest", dry)
				_rest(P)
				phase = "map"
				continue
			"shop":
				_screen("shop", dry)
				_shop(P)
				phase = "map"
				continue
			"event":
				if not _screen("event", dry):
					return _result(false, dry, forge, true)
				var fight = _event(P)
				if fight.is_empty():
					_loot_screen(P, dry)
					phase = "map"
					continue
				run.start_event_fight(fight)
		var r = _fight(P, dry)
		if r.is_empty():
			return _result(false, dry, forge)
		phase = r.next
	_err("Incursión sin terminar tras 200 pantallas")
	return _result(false, dry, forge)


## Combate y lo que viene después. Devuelve {} si caes o {"next": map|crossroads|end_won}.
func _fight(P: Dictionary, dry: bool) -> Dictionary:
	if not _screen("combat", dry):
		return {}
	var p = run.player
	var m = CombatManager.new()
	m.fixed_seed = run.room_seed   # como combat_screen
	m.setup(p, run.encounter.enemies, run.depth(), run.mods, bool(run.encounter.get("awakened", false)))
	var guard = 0
	while not m.finished and guard < TURN_LIMIT:
		guard += 1
		m.begin_player_turn()
		if m.finished:
			break
		if m.player_can_act:
			var usable = p.skills.filter(func(id): return m.can_use(id) == "")
			if usable.is_empty():
				_err("Combate: ningún jutsu usable (chakra %d)" % p.chakra)
				break
			var c = _pick(P, p, m, usable)
			m.player_use(c[0], c[1])
			if m.finished:
				break
		m.run_enemy_phase()
		_invariants("combate")
	if guard >= TURN_LIMIT:
		_err("Combate atascado: %s piso %d" % [str(run.encounter.enemies), run.floor_num()])
	_count("combates")
	if m.sayo_poison:
		run.sayo_poison = true
	run.kills += m.kills
	for e in m.enemies:
		if e.alive():
			run.discover("enemy:" + e.id)
		else:
			run.add_codex_kill(e.id)
	if m.won and String(run.encounter.get("kind", "")) == "elite" and not run.from_event:
		run.elites += 1
	if not m.won:
		_end(false, false, dry)
		return {}
	if run.is_last_floor():
		run.bosses += 1
		_count("jefes vencidos %d" % run.zone)
		run.roll_combat_loot()
		if ZoneDB.is_last(run.zone):
			return {"next": "end_won"}
		return {"next": "crossroads"}
	var hp0 = p.hp
	run.victory_heal()
	run.earn_combat_gold()
	run.roll_combat_loot()
	if p.hp < hp0:
		_err("El respiro tras el combate quita vida")
	if not _screen("reward", dry):
		return {}
	_reward(P)
	_loot_screen(P, dry)
	return {"next": "map"}


func _loot_screen(P: Dictionary, dry: bool) -> void:
	if run.loot.is_empty():
		return
	_screen("loot", dry)
	_loot(P)


## Empieza una pantalla como main._autosave: enciclopedia, guardado y azar de la sala.
## Puede cerrar el juego y continuar (se restaura del disco) o abandonar.
## Devuelve false si el jugador abandona aquí (ya registrado).
func _screen(phase: String, dry: bool) -> bool:
	run.scan_codex()
	_invariants(phase)
	_screens += 1
	if dry:
		run.room_seed = (run.rng.randi() & 0x7fffffff) + 1
		seed(run.room_seed)
		return true
	var snap = run.snapshot(phase, {})
	snap["counts"] = true
	var rs = (run.rng.randi() & 0x7fffffff) + 1
	if not save.read_only:
		save.save_run(snap)
	# Cerrar el juego aquí y continuar desde el título
	if not save.read_only and rng.randf() < _cur_quit:
		var d = save.load_run()
		var r2 = RunState.new()
		if d.is_empty() or not r2.restore(d):
			_err("Continuar: la incursión recién guardada no se puede cargar (%s)" % phase)
			r2.free()
		else:
			var diff = _diff(r2.snapshot(phase, {}).merged({"counts": true}), snap, "")
			if diff != "":
				_err("Continuar: lo restaurado no es igual a lo guardado (%s): %s" % [phase, diff])
			_restores += 1
			var rs2 = (r2.rng.randi() & 0x7fffffff) + 1
			if rs2 != rs:
				_err("Continuar: el azar de la sala cambia al continuar (%s)" % phase)
			run.free()
			run = r2
			_count("cerrar y continuar")
	run.room_seed = rs
	seed(rs)
	# Abandonar: desde la pausa (mapa o combate) o cerrando y empezando otra
	if _abandon_at >= 0 and _screens >= _abandon_at:
		_abandon_at = -1
		if phase in ["map", "combat"] and rng.randf() < 0.6:
			_count("abandonos desde la pausa")
			_end(false, true, false)
		else:
			_count("abandonos cerrando y empezando otra (%s)" % phase)
			_abandon_saved()
		_abandoned = true
		return false
	return true

var _cur_quit := 0.0
var _restores := 0
var _abandoned := false


func _result(won: bool, dry: bool, forge: Dictionary, abandoned := false) -> Dictionary:
	if abandoned or _abandoned:
		_abandoned = false
		return {"abandoned": true}
	if won and not dry:
		_end(true, false, false)
	var p = run.player
	return {"won": won, "floor": run.floor_num(), "kills": run.kills, "gold": p.gold, "hp": p.hp,
		"skills": [p.skills, p.skill_levels], "forge": forge, "restores": _restores}


# --- Final de la incursión (como main._show_end) -------------------------------------------

func _end(won: bool, abandoned: bool, dry: bool) -> void:
	if dry:
		return
	save.clear_run()
	run.scan_codex()
	var before = _snap_profile()
	var rewards = VillageDB.run_rewards(run.run_summary(won), won, save.loss_streak())
	for k in rewards.total:
		if int(rewards.total[k]) < 0:
			_err("Recursos negativos al terminar")
	var ch = run.player.character
	if run.seeded:
		save.add_codex(run.codex_new, run.codex_kills)
		save.record_run(won, run.floor_num(), run.kills, abandoned, ch, 0, true)
		_check_practice(before, "práctica")
		save.check_achievements()   # como main: la enciclopedia de la práctica cuenta
		_count("final práctica %s" % ("victoria" if won else "derrota"))
		return
	_count("final %s" % ("abandono" if abandoned else ("victoria" if won else "derrota")))
	if won:
		_count("victorias con sello %d" % int(run.mods.get("seal", 0)))
	save.add_codex(run.codex_new, run.codex_kills)
	var trophies0 = save.data.trophies.size()
	if won and not run.trophy.is_empty() and not run.trophy_saved:
		save.add_trophy(run.trophy)
	var seal = int(run.mods.get("seal", 0))
	var open0 = save.seal_open(ch)
	save.record_run(won, run.floor_num(), run.kills, abandoned, ch, seal)
	if won and seal == open0 and open0 < SealDB.MAX and save.seal_open(ch) != open0 + 1:
		_err("Sellos: ganar con el sello abierto (%d) no abre el siguiente" % open0)
	if won and run.bosses >= 2:
		save.record_boss2()
		_count("victorias contra Sayo")
	var skins = save.add_skins(SkinDB.earned_by({"character": ch, "won": won, "sayo": run.bosses >= 2,
		"bought": run.bought, "rested": run.rested, "sayo_poison": run.sayo_poison}))
	_count("skins ganadas", skins.size())
	var board = save.record_board(_board_run(run, won))
	_count("misiones cumplidas", board.missions.size())
	_count("logros", board.achievements.size())
	save.add_resources(rewards.total)
	if not save.read_only:
		_check_resources(before, rewards.total, "final")
		if won and int(save.stats().wins) != int(before.wins) + 1:
			_err("Victoria no sumada a las estadísticas")
		if won and int(save.stats().loss_streak) != 0:
			_err("Victoria no reinicia las derrotas seguidas")
		if not won and not abandoned and int(save.stats().loss_streak) != int(before.loss_streak) + 1:
			_err("Derrota no suma a las derrotas seguidas")
		if abandoned and int(save.stats().loss_streak) != int(before.loss_streak):
			_err("Abandonar cambia las derrotas seguidas")
		if won and run.bosses >= 1 and not run.trophy_saved and save.data.trophies.size() != trophies0 + 1:
			_err("Victoria contra Kurogane sin trofeo en la sala")
		for id in board.achievements:
			if not AchievementDB.LOGROS.has(id):
				_err("Logro desconocido concedido: %s" % id)


func _board_run(r, won: bool) -> Dictionary:
	var d = r.run_summary(won)
	d.merge({"won": won, "character": r.player.character, "floor": r.floor_num(), "bought": r.bought, "rested": r.rested})
	return d


# --- Comprobaciones del perfil ---------------------------------------------------------------

func _snap_profile() -> Dictionary:
	return {"res": save.resources().duplicate(), "wins": int(save.stats().wins), "best_floor": int(save.stats().best_floor),
		"trophies": save.data.trophies.size(), "loss_streak": save.loss_streak(), "ach": save.achievements().duplicate(),
		"missions": JSON.stringify(save.data.village.get("missions", [])), "skins": save.data.village.get("skins", []).duplicate(),
		"seal": JSON.stringify(save.stats().by_character), "runs": int(save.stats().runs), "elites": int(save.stats().get("elites", 0))}


func _check_resources(before: Dictionary, gained: Dictionary, where: String) -> void:
	if save.read_only:
		return
	for k in VillageDB.ORDER:
		var want = maxi(0, int(before.res.get(k, 0)) + int(gained.get(k, 0)))
		if int(save.resources().get(k, 0)) != want:
			_err("%s: %s esperado %d, hay %d" % [where, k, want, int(save.resources().get(k, 0))])


func _check_practice(before: Dictionary, where: String) -> void:
	var now = _snap_profile()
	if save.read_only:
		return
	for k in ["res", "wins", "best_floor", "trophies", "loss_streak", "ach", "missions", "skins", "elites"]:
		if str(now[k]) != str(before[k]):
			_err("%s: la incursión de práctica cambió «%s»" % [where, k])
	if now.runs != before.runs + 1:
		_err("%s: la de práctica no suma una incursión" % where)


func _check_profile(where: String) -> void:
	var d = save.data
	for k in VillageDB.ORDER:
		var v = d.village.resources.get(k, 0)
		if typeof(v) not in [TYPE_INT, TYPE_FLOAT] or int(v) < 0:
			_err("Perfil (%s): recurso %s raro: %s" % [where, k, str(v)])
	var ach: Array = save.achievements()
	var seen := {}
	for id in ach:
		if not AchievementDB.LOGROS.has(String(id)) and not save.read_only:
			_count("logros desconocidos guardados (%s)" % str(id))
		if seen.has(id):
			_err("Perfil (%s): logro repetido %s" % [where, str(id)])
		seen[id] = true
	if not save.read_only:
		for id in AchievementDB.met(save.achievement_facts()):
			if not id in ach:
				_err("Perfil (%s): logro cumplido sin conceder: %s" % [where, id])
	var f = save.achievement_facts()
	for k in ["runs", "kills", "wins"]:
		if int(f[k]) < 0:
			_err("Perfil (%s): dato de logros negativo: %s = %d" % [where, k, int(f[k])])
	var sk: Array = d.village.get("skins", [])
	var ss := {}
	for id in sk:
		if ss.has(id):
			_err("Perfil (%s): skin repetida %s" % [where, str(id)])
		ss[id] = true
	for c in PlayerDB.ids():
		if save.selected_seal(c) > save.seal_open(c):
			_err("Perfil (%s): sello elegido sin abrir" % where)
	if save.title_id() != "" and not save.title_id() in ach:
		_err("Perfil (%s): título sin logro" % where)
	if save.selected_companion() != "" and not save.companion_owned(save.selected_companion()):
		_err("Perfil (%s): espíritu elegido que no es tuyo" % where)
	if not save.character_unlocked(save.selected_character()):
		_err("Perfil (%s): personaje elegido bloqueado" % where)
	var _m = save.missions()
	for m in save.data.village.get("missions", []) if typeof(save.data.village.get("missions")) == TYPE_ARRAY else []:
		if typeof(m) != TYPE_DICTIONARY or not AchievementDB.MISSIONS.has(String(m.get("kind", ""))):
			_err("Perfil (%s): misión inválida en el tablón: %s" % [where, str(m)])
			break
		if int(m.get("target", 0)) <= 0 or int(m.get("progress", 0)) < 0:
			_err("Perfil (%s): misión con objetivo o progreso raro: %s" % [where, str(m)])
			break
		if not String(m.get("resource", "")) in AchievementDB.RESOURCES:
			_err("Perfil (%s): misión con recurso raro: %s" % [where, str(m)])
			break
	var lv = save.forge_levels()
	for slot in lv:
		if int(lv[slot]) < 1 or int(lv[slot]) > VillageDB.FORGE_MAX:
			_err("Perfil (%s): herrería fuera de rango" % where)


## Cierra el juego y lo vuelve a abrir: el perfil se lee del disco.
func _reload() -> void:
	if save.read_only:
		return
	var a = JSON.parse_string(JSON.stringify(save.data))
	var s2 = SaveSystem.new()
	s2.dir = save.dir
	s2.load_profile()
	var b = JSON.parse_string(JSON.stringify(s2.data))
	b.erase("game_version")
	a.erase("game_version")
	if JSON.stringify(a) != JSON.stringify(b):
		_err("Perfil: lo leído del disco no es igual a lo que había en memoria")
	save.free()
	save = s2
	_count("cerrar el juego y volver")
	save.check_achievements()


# --- Decisiones dentro de la incursión (con drng: repetibles) --------------------------------

func _invariants(where: String) -> void:
	var p = run.player
	if p.hp > p.max_hp or p.hp < 0:
		_err("%s: vida fuera de rango (%d / %d)" % [where, p.hp, p.max_hp])
	if p.chakra > p.max_chakra or p.chakra < 0:
		_err("%s: chakra fuera de rango (%d / %d)" % [where, p.chakra, p.max_chakra])
	if p.gold < 0:
		_err("%s: ryō negativo" % where)
	if p.bag.size() > ItemDB.BAG_SIZE:
		_err("%s: bolsa con %d objetos" % [where, p.bag.size()])
	if p.skills.size() > SkillDB.MAX_SKILLS:
		_err("%s: %d jutsus" % [where, p.skills.size()])
	for id in p.skills:
		var l = int(p.skill_levels.get(id, 0))
		if l < 1 or l > SkillDB.MAX_LEVEL:
			_err("%s: %s a nivel %d" % [where, id, l])


func _go_forest(P: Dictionary) -> bool:
	match String(P.forest):
		"nunca": return false
		"sano": return run.player.hp >= run.player.max_hp * 0.5
	return true


func _pick(P: Dictionary, p, m, usable: Array) -> Array:
	var alive = m.alive_enemies()
	var weakest = alive.duplicate()
	weakest.sort_custom(func(a, b): return a.hp < b.hp)
	var target = weakest[0]
	if String(P.fight) == "novata":
		return [usable[drng.randi_range(0, usable.size() - 1)], alive[drng.randi_range(0, alive.size() - 1)]]
	var charging = alive.any(func(e): return String(e.intent.get("intent", "")) == "charge")
	if String(P.fight) == "tactica":
		if (charging or p.chakra < 25) and "meditar" in usable:
			return ["meditar", target]
		if p.hp < p.max_hp * 0.4:
			for h in ["ola_curativa", "piel_piedra"]:
				if h in usable:
					return [h, target]
	var u = usable.duplicate()
	u.sort_custom(func(a, b): return _dmg(a, p) > _dmg(b, p))
	return [u[0], target]


func _dmg(id: String, p) -> float:
	var s = SkillDB.SKILLS[id]
	var apply: Dictionary = s.get("apply", {})
	var v = float(s.get("power", 0)) * int(s.get("hits", 1)) + 2.0 * float(apply.get("burn", 0)) \
		+ 1.5 * float(apply.get("bleed", 0)) + 2.5 * float(apply.get("poison", 0)) + 4.0 * float(apply.get("stun", 0))
	if String(s.get("target", "")) == "all_enemies":
		v *= 1.8
	return v * (1.0 + 0.3 * (int(p.skill_levels.get(id, 1)) - 1))


func _choose_path(P: Dictionary, opts: Array) -> int:
	var p = run.player
	var kinds = func(k): return opts.filter(func(id): return run.node(id).kind == k)
	var hp = float(p.hp) / p.max_hp
	match String(P.path):
		"segura":
			if hp < 0.5 and not kinds.call("rest").is_empty():
				return kinds.call("rest")[0]
			var safe = opts.filter(func(id): return run.node(id).kind != "elite")
			if not safe.is_empty():
				return safe[drng.randi_range(0, safe.size() - 1)]
		"elites":
			if hp > 0.55 and not kinds.call("elite").is_empty():
				return kinds.call("elite")[0]
		"tiendas":
			if not kinds.call("shop").is_empty() and p.gold >= 40:
				return kinds.call("shop")[0]
		"eventos":
			if not kinds.call("event").is_empty():
				return kinds.call("event")[0]
	return opts[drng.randi_range(0, opts.size() - 1)]


func _reward(P: Dictionary) -> void:
	var p = run.player
	var opts = run.reward_options()
	for id in opts:
		if not SkillDB.SKILLS.has(id):
			_err("Recompensa con un jutsu que no existe: %s" % id)
			return
	if opts.is_empty() or String(P.reward) == "saltar":
		return
	var pick = opts[drng.randi_range(0, opts.size() - 1)]
	match String(P.reward):
		"nuevos":
			var nw = opts.filter(func(id): return not id in p.skills)
			if not nw.is_empty():
				pick = nw[0]
		"potente":
			var o = opts.duplicate()
			o.sort_custom(func(a, b): return _dmg(a, p) > _dmg(b, p))
			pick = o[0]
	if pick in p.skills and int(p.skill_levels.get(pick, 1)) >= SkillDB.MAX_LEVEL:
		_err("Recompensa ofrece mejorar un jutsu ya al máximo: %s" % pick)
		return
	if not pick in p.skills and p.skills.size() >= SkillDB.MAX_SKILLS:
		_err("Recompensa ofrece un jutsu nuevo con %d ya aprendidos" % p.skills.size())
		return
	var lvl0 = int(p.skill_levels.get(pick, 0)) if pick in p.skills else 0
	var boosted = pick == run.reward_bonus
	run.claim_reward(pick)
	var want = mini(lvl0 + (2 if boosted else 1), SkillDB.MAX_LEVEL)
	if int(p.skill_levels.get(pick, 0)) != want:
		_err("Recompensa: %s quedó a nivel %d (esperado %d, premio de élite: %s)" % [pick, int(p.skill_levels.get(pick, 0)), want, boosted])


func _event(P: Dictionary) -> Dictionary:
	var p = run.player
	var ev = EventDB.EVENTS[run.event_id]
	var idxs: Array = []
	for i in ev.options.size():
		if EventDB.option_blocked(ev.options[i], p) == "":
			idxs.append(i)
	if idxs.is_empty():
		_err("Evento sin opciones disponibles: %s" % run.event_id)
		return {}
	_count("eventos")
	var choice = idxs[drng.randi_range(0, idxs.size() - 1)]
	var risk = func(i):
		var o = ev.options[i]
		var r = o.outcomes.size() - 1
		for oc in o.outcomes:
			r += 2 if oc.effects.has("fight") else 0
			r += 1 if oc.effects.has("damage") else 0
		return r
	match String(P.event):
		"segura":
			idxs.sort_custom(func(a, b): return risk.call(a) < risk.call(b))
			choice = idxs[0]
		"arriesgada":
			idxs.sort_custom(func(a, b): return risk.call(a) > risk.call(b))
			choice = idxs[0]
	var opt = ev.options[choice]
	var outcome = EventDB.roll_outcome(opt, run.rng)
	for j in opt.outcomes.size():
		if String(opt.outcomes[j].text) == String(outcome.text):
			run.discover(CodexDB.outcome_key(run.event_id, choice, j))
	EventDB.apply(outcome.effects, p, run.rng, run.depth(), run.loot)
	return outcome.effects.get("fight", {})


func _shop(P: Dictionary) -> void:
	var p = run.player
	var items: Array = run.shop
	var can = func(it): return not it.sold and ShopDB.blocked(it, p) == ""
	match String(P.shop):
		"nada":
			return
		"azar":
			var c = items.filter(can)
			if not c.is_empty():
				_buy(c[drng.randi_range(0, c.size() - 1)])
			return
	for it in items:
		if it.type == "heal" and p.hp < p.max_hp * 0.5 and can.call(it):
			_buy(it)
	for it in items:
		if can.call(it) and ((it.type == "item" and ItemDB.score(it.item) > ItemDB.score(p.equipment.get(it.item.slot, {})))
				or it.type == "skill" or it.type == "train"):
			_buy(it)


func _buy(it: Dictionary) -> void:
	var p = run.player
	var sid := ""
	if it.type == "train":
		var tr = run.trainable_skills()
		if tr.is_empty():
			return
		sid = tr[0]
	elif it.type == "forget":
		var fg = ShopDB.forgettable(p)
		if fg.is_empty():
			return
		sid = fg[0]
	var g0 = p.gold
	run.buy(it, sid)
	_count("compras")
	if p.gold != g0 - int(it.price):
		_err("Tienda: el precio cobrado no es el anunciado")
	if p.gold < 0:
		_err("Tienda: ryō negativo tras comprar %s" % it.type)


func _rest(P: Dictionary) -> void:
	var p = run.player
	var tr = run.trainable_skills()
	var heal := true
	match String(P.rest):
		"azar": heal = drng.randf() < 0.5
		"entrenar": heal = p.hp < p.max_hp * 0.35
	if heal or tr.is_empty():
		var r0 = run.rested
		run.rest()
		if run.rested != r0 + 1:
			_err("Santuario: el descanso no se cuenta")
	else:
		var best = tr.duplicate()
		best.sort_custom(func(a, b): return _dmg(a, p) > _dmg(b, p))
		run.apply_reward(best[0])


func _loot(P: Dictionary) -> void:
	var p = run.player
	while not run.loot.is_empty():
		var it: Dictionary = run.loot.pop_front()
		var cur: Dictionary = p.equipment.get(it.slot, {})
		match String(P.loot):
			"dejar":
				pass
			"novata":
				var rk = ItemDB.RARITIES.keys()
				if cur.is_empty() or rk.find(it.rarity) > rk.find(cur.get("rarity", "comun")):
					ItemDB.equip_keep_old(p, it)
			_:
				if ItemDB.score(it) > ItemDB.score(cur):
					ItemDB.equip_keep_old(p, it)
				elif VillageDB.salvage_value(it) > 0:
					run.salvage_item(it)
		if P.loot == "desmantelar":
			for b in p.bag.duplicate():
				if VillageDB.salvage_value(b) > 0:
					run.salvage_item(b)
					p.bag.erase(b)


# --- Informe ---------------------------------------------------------------------------------

func _report(ms: int) -> void:
	print("\n================ PRUEBA DE ESCENARIOS ================")
	print("%d escenarios (%.1f s)\n" % [int(C.get("escenarios", 0)), ms / 1000.0])
	var ks = C.keys()
	ks.sort()
	for k in ks:
		print("  %-50s %6d" % [k, C[k]])
	var total = errors.values().reduce(func(a, b): return a + b, 0)
	print("\n--- Errores e incoherencias: %d (%d distintos) ---" % [total if total else 0, errors.size()])
	var ek = errors.keys()
	ek.sort_custom(func(a, b): return errors[a] > errors[b])
	for e in ek:
		print("  [%d×] %s\n        primera vez: %s" % [errors[e], e, examples[e]])
	print("\n=== Escenarios: %s ===" % ("SIN ERRORES" if errors.is_empty() else "%d ERRORES" % total))


## Forma canónica (claves ordenadas) para comparar sin depender del orden.
func _canon(v) -> String:
	if typeof(v) == TYPE_DICTIONARY:
		var ks = v.keys()
		ks.sort_custom(func(a, b): return str(a) < str(b))
		return "{" + ",".join(ks.map(func(k): return str(k) + ":" + _canon(v[k]))) + "}"
	if typeof(v) == TYPE_ARRAY:
		return "[" + ",".join(v.map(func(x): return _canon(x))) + "]"
	return var_to_str(v)


## Primera diferencia entre dos valores (sin mirar el orden de las claves), "" si son iguales.
func _diff(a, b, path: String) -> String:
	if typeof(a) == TYPE_DICTIONARY and typeof(b) == TYPE_DICTIONARY:
		for k in a.keys() + b.keys():
			if not a.has(k) or not b.has(k):
				return "%s.%s falta en uno" % [path, str(k)]
			var d = _diff(a[k], b[k], path + "." + str(k))
			if d != "":
				return d
		return ""
	if typeof(a) == TYPE_ARRAY and typeof(b) == TYPE_ARRAY:
		if a.size() != b.size():
			return "%s: tamaño %d vs %d" % [path, a.size(), b.size()]
		for i in a.size():
			var d = _diff(a[i], b[i], "%s[%d]" % [path, i])
			if d != "":
				return d
		return ""
	if typeof(a) == TYPE_FLOAT and typeof(b) == TYPE_FLOAT and absf(a - b) <= 1e-6 * maxf(1.0, absf(a)):
		return ""
	if var_to_str(a) != var_to_str(b):
		return "%s: %s vs %s" % [path, var_to_str(a).left(60), var_to_str(b).left(60)]
	return ""


# --- Archivos ---------------------------------------------------------------------------------

func _write_text(path: String, text: String) -> void:
	var f = FileAccess.open(path, FileAccess.WRITE)
	f.store_string(text)
	f.close()


func _read_text(path: String) -> String:
	if not FileAccess.file_exists(path):
		return ""
	var f = FileAccess.open(path, FileAccess.READ)
	var t = f.get_as_text()
	f.close()
	return t


func _clean_dir(path: String) -> void:
	var abs = ProjectSettings.globalize_path(path)
	if not DirAccess.dir_exists_absolute(abs):
		return
	for f in DirAccess.get_files_at(abs):
		DirAccess.remove_absolute(abs.path_join(f))
	for d in DirAccess.get_directories_at(abs):
		_clean_dir(path.path_join(d))
	DirAccess.remove_absolute(abs)
