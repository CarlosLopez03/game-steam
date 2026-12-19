extends SceneTree
## Prueba de juego simulada: 60 «jugadores» de 10 perfiles distintos juegan 10 incursiones
## seguidas cada uno, con su perfil guardado y su progreso en la aldea (herrería, academia,
## trofeos, enciclopedia). Usa la lógica real del juego (RunState, SaveSystem, eventos,
## tienda, botín) y decide como lo haría cada tipo de jugador. Al final imprime un informe.
##
## Uso:  godot --headless --path . -s res://tests/playtest_sim.gd [-- --players=6 --runs=10 --seed=1]
##   --only=Táctica,Novata      solo esos perfiles
##   --set=village:nada,carry:nunca   cambia decisiones de todos los perfiles (experimentos)
##   --character=ID             todos juegan con ese personaje (kaito, akane, daigo; sin mirar si está desbloqueado)
##   --maxed                    empiezan con la aldea al máximo (herrería 5/5/5 y academia completa)
##   --seals                    tras ganar, suben al Sello siguiente (como haría quien busca reto)
## Desde la 0.5 también cobran misiones, compran espíritus y llevan uno; el informe de economía
## dice cuándo se acaba lo que se puede comprar en la aldea y en qué se va el ryō.
## No toca tus datos: los perfiles van a user://playtest_sim/ y se borran al terminar.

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

## Perfiles de jugador. Campos:
##   fight   novata (al azar) | tactica | agresiva (máximo daño) | cauta (cura y se protege)
##   path    azar | segura | elites | tiendas | eventos | izquierda
##   reward  azar | nuevos | mejorar | potente | saltar | fuego | viento
##   event   azar | segura | arriesgada
##   rest    azar | curar | entrenar | normal (cura si < 60%)
##   loot    novata | puntuacion | dejar | desmantelar
##   shop    nada | azar | normal | cauta
##   village nada | azar | herreria | academia | equilibrada
##   carry   nunca | siempre | tras_ganar
##   forest  tras vencer a Kurogane: siempre | nunca | sano (sigue si le queda ≥ 50% de vida)
const PERSONAS := {
	"Novata": {"fight": "novata", "path": "azar", "reward": "azar", "event": "azar", "rest": "azar",
		"loot": "novata", "shop": "azar", "village": "azar", "carry": "nunca", "forest": "siempre",
		"desc": "Primera vez: pulsa jutsus y caminos casi al azar"},
	"Táctica": {"fight": "tactica", "path": "segura", "reward": "potente", "event": "azar", "rest": "normal",
		"loot": "puntuacion", "shop": "normal", "village": "equilibrada", "carry": "tras_ganar", "forest": "sano",
		"desc": "Juega con cabeza y usa toda la aldea"},
	"Agresiva": {"fight": "agresiva", "path": "elites", "reward": "potente", "event": "arriesgada", "rest": "entrenar",
		"loot": "puntuacion", "shop": "normal", "village": "herreria", "carry": "siempre", "forest": "siempre",
		"desc": "Busca élites, siempre el golpe más fuerte, lleva trofeo"},
	"Cauta": {"fight": "cauta", "path": "segura", "reward": "mejorar", "event": "segura", "rest": "curar",
		"loot": "puntuacion", "shop": "cauta", "village": "herreria", "carry": "nunca", "forest": "nunca",
		"desc": "Evita riesgos, cura pronto, nunca lleva trofeo"},
	"Coleccionista": {"fight": "tactica", "path": "eventos", "reward": "nuevos", "event": "arriesgada", "rest": "normal",
		"loot": "puntuacion", "shop": "normal", "village": "academia", "carry": "nunca", "forest": "siempre",
		"desc": "Quiere verlo todo: muchos jutsus, eventos, academia"},
	"Pirómana": {"fight": "tactica", "path": "azar", "reward": "fuego", "event": "azar", "rest": "entrenar",
		"loot": "puntuacion", "shop": "normal", "village": "equilibrada", "carry": "tras_ganar", "forest": "sano",
		"desc": "Mazo de fuego y quemaduras"},
	"Tormenta": {"fight": "tactica", "path": "azar", "reward": "viento", "event": "azar", "rest": "normal",
		"loot": "puntuacion", "shop": "normal", "village": "equilibrada", "carry": "tras_ganar", "forest": "sano",
		"desc": "Viento, rayo y sangrado"},
	"Mercader": {"fight": "tactica", "path": "tiendas", "reward": "potente", "event": "segura", "rest": "normal",
		"loot": "desmantelar", "shop": "normal", "village": "herreria", "carry": "tras_ganar", "forest": "sano",
		"desc": "Vive de la tienda y desmantela todo lo que sobra"},
	"Prisas": {"fight": "agresiva", "path": "izquierda", "reward": "saltar", "event": "segura", "rest": "curar",
		"loot": "dejar", "shop": "nada", "village": "nada", "carry": "nunca", "forest": "nunca",
		"desc": "Pasa de todo: no aprende, no equipa, no usa la aldea"},
	"Apostadora": {"fight": "tactica", "path": "eventos", "reward": "azar", "event": "arriesgada", "rest": "azar",
		"loot": "puntuacion", "shop": "azar", "village": "azar", "carry": "siempre", "forest": "siempre",
		"desc": "Siempre la opción arriesgada y siempre con trofeo"},
}

const RUN_LIMIT_TURNS := 200
const SEC_PER_TURN := 6.0     # tiempo real estimado por turno de combate
const SEC_PER_SCREEN := 12.0  # mapa, recompensas, tienda, eventos…

var players_per := 6
var runs_per := 10
var errors: Array = []        # incoherencias encontradas (texto)
var rng := RandomNumberGenerator.new()
var run: Node
var overrides := {}
var maxed := false
var character := "kaito"
var seal := 0
var seals_up := false         # --seals: suben de Sello al ganar
var S: Dictionary = {}        # estadísticas por perfil
var _cur := ""                # perfil que está jugando


func _init() -> void:
	var args = {}
	for a in OS.get_cmdline_user_args():
		var kv = a.trim_prefix("--").split("=")
		args[kv[0]] = kv[1] if kv.size() > 1 else "1"
	players_per = int(args.get("players", 6))
	runs_per = int(args.get("runs", 10))
	rng.seed = int(args.get("seed", 1))
	seed(int(args.get("seed", 1)))
	run = RunState.new()
	maxed = args.has("maxed")
	character = String(args.get("character", "kaito"))
	seal = int(args.get("seal", 0))   # --seal=N: todas las incursiones con el Sello N
	seals_up = args.has("seals")
	if args.has("set"):
		for pair in String(args.set).split(","):
			overrides[pair.get_slice(":", 0)] = pair.get_slice(":", 1)
	var only = String(args.get("only", "")).split(",", false)
	var t0 = Time.get_ticks_msec()
	for pname in PERSONAS:
		if not only.is_empty() and not pname in only:
			continue
		S[pname] = _new_stats()
		_cur = pname
		for i in players_per:
			_career(pname, i)
	_report(Time.get_ticks_msec() - t0)
	run.free()
	_clean_dir("user://playtest_sim")
	quit()


func _new_stats() -> Dictionary:
	return {"runs": 0, "wins": 0, "wins_by_run": [], "runs_by_run": [], "first_win": [], "never_won": 0,
		"deaths": {}, "death_floor": {}, "turns": 0, "combats": 0, "long_combats": 0, "max_turns": 0,
		"boss_reached": 0, "boss_hp": 0.0, "acero": 0, "tinta": 0, "forge_end": 0, "academy_end": 0, "trophies_end": 0,
		"codex_end": 0.0, "gold_left": 0, "bought": 0, "salvage": 0, "elites": 0, "stuck": 0, "secs": 0.0,
		"loss_streak3": 0, "skills_end": {}, "skills_win": {}, "effects_end": {}, "effects_win": {},
		"event_picks": {}, "carry_runs": 0, "carry_wins": 0, "skills_count": 0, "hp_lost_events": 0,
		"killers": {}, "resources_end": {"acero": 0, "tinta": 0},
		"forest": 0, "wins2": 0, "boss2_reached": 0, "boss2_hp": 0.0, "forest_hp": 0.0,
		# Economía (H-4 y H-5)
		"gold_earned": 0, "gold_spent": {}, "shop_visits": 0, "shop_gold": 0, "shop_poor": 0, "gold_at_boss": 0,
		"mission_income": {"acero": 0, "tinta": 0}, "missions": 0, "spirits": 0, "seal_end": 0,
		"done_academy": [], "done_forge": [], "done_all": [], "idle_income": {"acero": 0, "tinta": 0}, "idle_runs": 0,
		"earned_by_run": []}


# --- Carrera de un jugador -------------------------------------------------------------

func _career(pname: String, idx: int) -> void:
	var P: Dictionary = PERSONAS[pname].duplicate()
	P.merge(overrides, true)
	var st: Dictionary = S[pname]
	var save = SaveSystem.new()
	save.dir = "user://playtest_sim/%s_%d" % [pname.to_utf8_buffer().hex_encode(), idx]
	_clean_dir(save.dir)
	save.load_profile()
	if maxed:
		save.add_resources({"acero": 2000, "tinta": 2000})
		for slot in ["arma", "armadura", "accesorio"]:
			for k in 4:
				save.forge_upgrade(slot)
		for id in SkillDB.academy_skills():
			save.academy_unlock(id)
		save.data.village.resources = {"acero": 0, "tinta": 0}
	var first_win := -1
	var marks := {}   # incursión en la que se completa academia / herrería / todo
	var streak := {}   # piso -> derrotas seguidas
	for r in runs_per:
		while st.wins_by_run.size() <= r:
			st.wins_by_run.append(0)
			st.runs_by_run.append(0)
		var all_done_before = _village_done(save).all
		var res0 = {"acero": int(save.resources().acero), "tinta": int(save.resources().tinta)}
		var result = _play_run(P, st, save)
		while st.earned_by_run.size() <= r:
			st.earned_by_run.append(0)
		st.earned_by_run[r] += int(save.resources().acero) - res0.acero + int(save.resources().tinta) - res0.tinta
		if all_done_before:   # todo comprado: lo que entra ya no tiene en qué gastarse
			st.idle_runs += 1
			for id in ["acero", "tinta"]:
				st.idle_income[id] += int(save.resources()[id]) - res0[id]
		if seals_up and result.won:
			save.set_seal(character, save.seal_open(character))
		st.runs += 1
		st.runs_by_run[r] += 1
		if result.won:
			st.wins += 1
			st.wins_by_run[r] += 1
			if first_win < 0:
				first_win = r + 1
			streak.clear()
		else:
			var f = int(result.floor)
			streak[f] = int(streak.get(f, 0)) + 1
			if streak[f] == 3:
				st.loss_streak3 += 1
		_spend(P, save)
		_pick_spirit(save)
		_choose_carry(P, save, result.won)
		var dn = _village_done(save)
		for k in ["academy", "forge", "all"]:
			if dn[k] and not marks.has(k):
				marks[k] = r + 1
	for k in ["academy", "forge", "all"]:
		if marks.has(k):
			st["done_" + k].append(marks[k])
	st.seal_end += save.seal_open(character)
	st.spirits += save.owned_companions().size()
	if first_win > 0:
		st.first_win.append(first_win)
	else:
		st.never_won += 1
	st.forge_end += VillageDB.FORGE.keys().reduce(func(a, k): return a + int(save.forge_levels()[k]), 0)
	st.academy_end += save.unlocked_skills().size()
	st.trophies_end += save.owned_trophies().size()
	st.codex_end += float(save.codex_seen().keys().filter(func(k): return CodexDB.is_entry(k)).size()) / CodexDB.all_entries().size()
	for id in VillageDB.ORDER:
		st.resources_end[id] += int(save.resources().get(id, 0))
	save.free()


## Una incursión completa. Devuelve {won, floor}.
func _play_run(P: Dictionary, st: Dictionary, save) -> Dictionary:
	var carry = save.carried_trophy()
	var lvl = save.selected_seal(character) if seals_up else seal
	run.new_run(VillageDB.SealDB.merge(VillageDB.run_mods(carry), VillageDB.SealDB.mods(lvl)), save.owned_trophies(), save.unlocked_skills(), save.codex_seen(), character, save.selected_companion(), "", save.spirit_level(save.selected_companion()))
	VillageDB.equip_forge(run.player, save.forge_levels())
	if carry != "":
		ItemDB.equip_keep_old(run.player, VillageDB.weakened_trophy(carry))
		st.carry_runs += 1
	var p = run.player
	var gold0 = p.gold
	var spent0 = _sum(st.gold_spent)
	var won := false
	var dead := false
	var secs := 0.0
	while true:
		run.node_cleared = run.current >= 0
		run.scan_codex()
		_invariants(p, "mapa")
		var opts = run.reachable()
		if opts.is_empty():
			break
		var id = _choose_path(P, opts, p)
		var n = run.enter(id)
		secs += SEC_PER_SCREEN
		run.scan_codex()
		match String(n.kind):
			"rest":
				_rest(P, p)
				continue
			"shop":
				st.bought += _shop(P, p)
				continue
			"event":
				var hp0 = p.hp
				var fight = _event(P, st, p)
				st.hp_lost_events += maxi(0, hp0 - p.hp)
				_loot(P, st)
				if fight.is_empty():
					continue
				run.start_event_fight(fight)
		# Combate
		var res = _combat(P, st, p)
		secs += res.turns * SEC_PER_TURN
		if not res.won:
			dead = true
			var key = "Piso %d · %s" % [run.floor_num(), "evento" if run.from_event else String(run.encounter.kind)]
			st.deaths[key] = int(st.deaths.get(key, 0)) + 1
			st.death_floor[run.floor_num()] = int(st.death_floor.get(run.floor_num(), 0)) + 1
			var group = ", ".join(Array(run.encounter.enemies).map(func(e): return EnemyDB.ENEMIES[e].name))
			st.killers[group] = int(st.killers.get(group, 0)) + 1
			break
		if run.is_last_floor():
			if run.zone == 0:
				st.gold_at_boss += p.gold
			run.bosses += 1
			run.roll_combat_loot()
			if run.ZoneDB.is_last(run.zone) or not _go_forest(P, p):
				won = true
				break
			# Al bosque, como main._enter_next_zone: el trofeo ya se guarda y pasa al botín
			if not run.trophy.is_empty():
				save.add_trophy(run.trophy)
				run.trophy_saved = true
				run.loot.append(run.trophy.duplicate(true))
			run.enter_next_zone()
			st.forest += 1
			st.forest_hp += float(p.hp) / p.max_hp
			_invariants(p, "bosque")
			_loot(P, st)
			continue
		run.victory_heal()
		run.earn_combat_gold()
		run.roll_combat_loot()
		_reward(P, p)
		_loot(P, st)
	run.scan_codex()
	# Fin de la incursión, como _show_end
	var rewards = VillageDB.run_rewards(run.run_summary(won), won, save.loss_streak())
	if won and not run.trophy.is_empty() and not run.trophy_saved:
		save.add_trophy(run.trophy)
	if won and run.bosses >= 2:
		st.wins2 += 1
	save.add_codex(run.codex_new, run.codex_kills)
	save.record_run(won, run.floor_num(), run.kills, false, character, lvl)
	if won and run.bosses >= 2:
		save.record_boss2()
	var board = run.run_summary(won)
	board.merge({"won": won, "character": character, "floor": run.floor_num(), "bought": run.bought, "rested": run.rested})
	save.record_board(board)
	save.add_resources(rewards.total)
	if P.village != "nada":   # cobra las misiones cumplidas al pasar por el tablón
		var i := 0
		while i < 3:
			var m = save.missions()[i]
			var got = save.claim_mission(i)
			if got > 0:
				st.missions += 1
				st.mission_income[String(m.resource)] += got
			else:
				i += 1
	st.gold_earned += p.gold - gold0 + (_sum(st.gold_spent) - spent0)
	st.acero += int(rewards.total.acero)
	st.tinta += int(rewards.total.tinta)
	st.gold_left += p.gold
	st.salvage += run.salvage
	st.elites += run.elites
	st.secs += secs
	st.skills_count += p.skills.size()
	if won and carry != "":
		st.carry_wins += 1
	for sid in p.skills:
		st.skills_end[sid] = int(st.skills_end.get(sid, 0)) + 1
		if won:
			st.skills_win[sid] = int(st.skills_win.get(sid, 0)) + 1
	for it in p.equipment.values():
		if it.has("effect"):
			var eid = String(it.effect.id)
			st.effects_end[eid] = int(st.effects_end.get(eid, 0)) + 1
			if won:
				st.effects_win[eid] = int(st.effects_win.get(eid, 0)) + 1
	return {"won": won, "floor": run.floor_num(), "dead": dead}


## ¿Sigue al bosque tras vencer a Kurogane?
func _go_forest(P: Dictionary, p) -> bool:
	match String(P.get("forest", "siempre")):
		"nunca":
			return false
		"sano":
			return p.hp >= p.max_hp * 0.5
	return true


# --- Combate ---------------------------------------------------------------------------

func _combat(P: Dictionary, st: Dictionary, p) -> Dictionary:
	var m = CombatManager.new()
	m.setup(p, run.encounter.enemies, run.depth(), run.mods, bool(run.encounter.get("awakened", false)))
	if String(run.encounter.kind) == "boss":
		st["boss_reached" if run.zone == 0 else "boss2_reached"] += 1
		st["boss_hp" if run.zone == 0 else "boss2_hp"] += float(p.hp) / p.max_hp
	var guard = 0
	while not m.finished and guard < RUN_LIMIT_TURNS:
		guard += 1
		m.begin_player_turn()
		if m.finished:
			break
		if m.player_can_act:
			var choice = _pick(P, p, m)
			m.player_use(choice[0], choice[1])
			if m.finished:
				break
		m.run_enemy_phase()
		_invariants(p, "combate")
	if guard >= RUN_LIMIT_TURNS:
		st.stuck += 1
		errors.append("Combate atascado: %s en el piso %d" % [str(run.encounter.enemies), run.floor_num()])
	st.combats += 1
	st.turns += m.turn
	st.max_turns = maxi(st.max_turns, m.turn)
	if m.turn > 15:
		st.long_combats += 1
	run.kills += m.kills
	if m.won and String(run.encounter.kind) == "elite" and not run.from_event:
		run.elites += 1
	for e in m.enemies:
		if e.alive():
			run.discover("enemy:" + e.id)
		else:
			run.add_codex_kill(e.id)
	return {"won": m.won, "turns": m.turn}


func _pick(P: Dictionary, p, m) -> Array:
	var usable = p.skills.filter(func(id): return m.can_use(id) == "")
	var alive = m.alive_enemies()
	var weakest = alive.duplicate()
	weakest.sort_custom(func(a, b): return a.hp < b.hp)
	var target = weakest[0]
	var charging = alive.any(func(e): return String(e.intent.get("intent", "")) == "charge")
	match String(P.fight):
		"novata":
			return [usable[rng.randi_range(0, usable.size() - 1)], alive[rng.randi_range(0, alive.size() - 1)]]
		"agresiva":
			var attacks = usable.filter(func(id): return SkillDB.SKILLS[id].has("power"))
			if attacks.is_empty():
				return [usable[0], target]
			attacks.sort_custom(func(a, b): return _dmg(a, p, m, target) > _dmg(b, p, m, target))
			return [attacks[0], target]
		"cauta":
			if p.hp < p.max_hp * 0.6:
				for h in ["ola_curativa", "piel_piedra", "llama_devoradora"]:
					if h in usable:
						return [h, target]
			if (charging or p.hp < p.max_hp * 0.35) and "meditar" in usable:
				return ["meditar", target]
	# táctica (también la base de cauta)
	if charging and "meditar" in usable:
		return ["meditar", target]
	if p.chakra < 25 and "meditar" in usable:
		return ["meditar", target]
	if p.hp < p.max_hp * 0.4:
		for h in ["ola_curativa", "piel_piedra"]:
			if h in usable:
				return [h, target]
	# Rayo conductor sobre un debilitado; ejecución sobre el más herido
	usable.sort_custom(func(a, b): return _dmg(a, p, m, target) * (2 if a == "rayo_conductor" and target.get_status("weak") > 0 else 1) \
		> _dmg(b, p, m, target) * (2 if b == "rayo_conductor" and target.get_status("weak") > 0 else 1))
	return [usable[0], target]


## Daño aproximado de un jutsu (para ordenar): potencia + estados, área cuenta doble.
## Con el combate (m) y el objetivo, cuenta también veneno, niebla y combos.
func _dmg(id: String, p, m = null, target = null) -> float:
	var s = SkillDB.SKILLS[id]
	var apply: Dictionary = s.get("apply", {})
	var v = float(s.get("power", 0)) * int(s.get("hits", 1)) + 2.0 * float(apply.get("burn", 0)) \
		+ 1.5 * float(apply.get("bleed", 0)) + 2.5 * float(apply.get("poison", 0)) + 4.0 * float(apply.get("stun", 0))
	if s.has("chakra_gain") and not s.has("power"):
		v = 6.0   # Paso en la niebla: algo mejor que nada, peor que atacar
	var special = String(s.get("special", ""))
	if target != null:
		if special == "detonate_poison":
			v += SkillDB.POISON_DETONATE * target.get_status("poison")
		if special == "detonate_burn":
			v += 8.0 * target.get_status("burn")
		if special == "double_poison":
			v += 2.5 * target.get_status("poison")
	if special == "stun_if_guard" and p.get_status("guard") > 0:
		v += 6.0
	if special == "missing_hp":
		v += (p.max_hp - p.hp) / 4.0
	if special == "from_fog" and p.fog_start:
		v *= 2.0
	if m != null:
		match String(m.combo_preview(id).get("id", "")):
			"shock": v = v * 1.5 + 6.0
			"firestorm": v += 4.0
			"mud": v += 3.0
			"lava": v *= 1.5 if target != null and target.get_status("burn") > 0 else 1.0
			"phantom": v += 2.0
	if String(s.get("target", "")) == "all_enemies":
		v *= 1.8
	return v * (1.0 + 0.3 * (int(p.skill_levels.get(id, 1)) - 1))


# --- Mapa, recompensas, eventos, tienda, santuario, botín ------------------------------

func _choose_path(P: Dictionary, opts: Array, p) -> int:
	var kinds = func(k): return opts.filter(func(id): return run.node(id).kind == k)
	var hp = float(p.hp) / p.max_hp
	match String(P.path):
		"izquierda":
			var o = opts.duplicate()
			o.sort_custom(func(a, b): return run.node(a).col < run.node(b).col)
			return o[0]
		"segura":
			if hp < 0.5 and not kinds.call("rest").is_empty():
				return kinds.call("rest")[0]
			var safe = opts.filter(func(id): return run.node(id).kind != "elite")
			if not safe.is_empty():
				return safe[rng.randi_range(0, safe.size() - 1)]
		"elites":
			if hp > 0.55 and not kinds.call("elite").is_empty():
				return kinds.call("elite")[0]
			if hp < 0.4 and not kinds.call("rest").is_empty():
				return kinds.call("rest")[0]
		"tiendas":
			if not kinds.call("shop").is_empty() and p.gold >= 40:
				return kinds.call("shop")[0]
			if hp < 0.5 and not kinds.call("rest").is_empty():
				return kinds.call("rest")[0]
		"eventos":
			if not kinds.call("event").is_empty():
				return kinds.call("event")[0]
			if hp < 0.45 and not kinds.call("rest").is_empty():
				return kinds.call("rest")[0]
	return opts[rng.randi_range(0, opts.size() - 1)]


func _reward(P: Dictionary, p) -> void:
	var opts = run.reward_options()
	if opts.is_empty() or String(P.reward) == "saltar":
		return
	var pick = opts[rng.randi_range(0, opts.size() - 1)]
	match String(P.reward):
		"nuevos":
			var nw = opts.filter(func(id): return not id in p.skills)
			if not nw.is_empty():
				pick = nw[0]
		"mejorar":
			var up = opts.filter(func(id): return id in p.skills)
			if not up.is_empty():
				pick = up[0]
		"potente":
			# El premio del élite (un nivel extra) cuenta como +30% para comparar
			var val = func(id): return _dmg(id, p) * (1.3 if id == run.reward_bonus else 1.0)
			var o = opts.duplicate()
			o.sort_custom(func(a, b): return val.call(a) > val.call(b))
			pick = o[0]
		"fuego", "viento":
			var els = ["fuego"] if P.reward == "fuego" else ["viento", "rayo"]
			var fav = opts.filter(func(id): return SkillDB.SKILLS[id].element in els)
			if not fav.is_empty():
				pick = run.reward_bonus if run.reward_bonus in fav else fav[0]
	if pick == run.reward_bonus:
		S[_cur].elite_boost = int(S[_cur].get("elite_boost", 0)) + 1
	run.claim_reward(pick)


func _event(P: Dictionary, st: Dictionary, p) -> Dictionary:
	var ev = EventDB.EVENTS[run.event_id]
	var idxs: Array = []
	for i in ev.options.size():
		if EventDB.option_blocked(ev.options[i], p) == "":
			idxs.append(i)
	if idxs.is_empty():
		errors.append("Evento sin opciones disponibles: %s" % run.event_id)
		return {}
	var choice = idxs[rng.randi_range(0, idxs.size() - 1)]
	var risk = func(i): # cuánto riesgo tiene una opción (más resultados o pelea o daño)
		var o = ev.options[i]
		var r = o.outcomes.size() - 1
		for oc in o.outcomes:
			if oc.effects.has("fight"):
				r += 2
			if oc.effects.has("damage"):
				r += 1
		return r
	match String(P.event):
		"segura":
			idxs.sort_custom(func(a, b): return risk.call(a) < risk.call(b))
			choice = idxs[0]
		"arriesgada":
			idxs.sort_custom(func(a, b): return risk.call(a) > risk.call(b))
			choice = idxs[0]
	var key = "%s: %s" % [ev.title, ev.options[choice].text]
	st.event_picks[key] = int(st.event_picks.get(key, 0)) + 1
	var opt = ev.options[choice]
	var outcome = EventDB.roll_outcome(opt, run.rng)
	for j in opt.outcomes.size():
		if String(opt.outcomes[j].text) == String(outcome.text):
			run.discover(CodexDB.outcome_key(run.event_id, choice, j))
	EventDB.apply(outcome.effects, p, run.rng, run.depth(), run.loot)
	return outcome.effects.get("fight", {})


func _shop(P: Dictionary, p) -> int:
	var n := 0
	var items: Array = run.shop
	var st: Dictionary = S[_cur]
	st.shop_visits += 1
	st.shop_gold += p.gold
	var can = func(it): return not it.sold and ShopDB.blocked(it, p) == ""
	match String(P.shop):
		"nada":
			return 0
		"azar":
			var c = items.filter(can)
			if not c.is_empty():
				n += _buy(c[rng.randi_range(0, c.size() - 1)], p)
			return n
	var heal_at = 0.8 if P.shop == "cauta" else 0.5
	for it in items:
		if it.type == "heal" and p.hp < p.max_hp * heal_at and can.call(it):
			n += _buy(it, p)
	var wanted = items.filter(func(it): return can.call(it) and (
		(it.type == "item" and ItemDB.score(it.item) > ItemDB.score(p.equipment.get(it.item.slot, {})))
		or it.type == "skill" or it.type == "train"))
	for it in wanted:
		if can.call(it):
			n += _buy(it, p)
	# ¿Se quedó con ganas de algo que no podía pagar?
	for it in items:
		if not it.sold and p.gold < int(it.price) and (it.type == "skill" or it.type == "train"
				or (it.type == "item" and ItemDB.score(it.item) > ItemDB.score(p.equipment.get(it.item.slot, {})))):
			st.shop_poor += 1
			break
	return n


func _buy(it: Dictionary, p) -> int:
	var sid := ""
	if it.type == "train":
		var tr = run.trainable_skills()
		if tr.is_empty():
			return 0
		sid = tr[0]
	elif it.type == "forget":
		var fg = ShopDB.forgettable(p)
		if fg.is_empty():
			return 0
		sid = fg[0]
	var gold0 = p.gold
	var st: Dictionary = S[_cur]
	st.gold_spent[it.type] = int(st.gold_spent.get(it.type, 0)) + int(it.price)
	run.buy(it, sid)
	if p.gold < 0:
		errors.append("Oro negativo tras comprar %s (%d → %d)" % [it.type, gold0, p.gold])
	return 1


func _rest(P: Dictionary, p) -> void:
	var tr = run.trainable_skills()
	var heal := true
	match String(P.rest):
		"azar":
			heal = rng.randf() < 0.5
		"entrenar":
			heal = p.hp < p.max_hp * 0.35
		"normal":
			heal = p.hp < p.max_hp * 0.6
	if heal or tr.is_empty():
		run.rest()
	else:
		var best = tr.duplicate()
		best.sort_custom(func(a, b): return _dmg(a, p) > _dmg(b, p))
		run.apply_reward(best[0])


func _loot(P: Dictionary, st: Dictionary) -> void:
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
		if P.loot == "desmantelar":   # vacía la bolsa
			for b in p.bag.duplicate():
				if VillageDB.salvage_value(b) > 0:
					run.salvage_item(b)
					p.bag.erase(b)
	_invariants(p, "botín")


# --- Aldea -----------------------------------------------------------------------------

func _spend(P: Dictionary, save) -> void:
	var guard = 0
	while guard < 20:
		guard += 1
		var opts: Array = []
		for slot in ["arma", "armadura", "accesorio"]:
			var c = VillageDB.forge_cost(int(save.forge_levels()[slot]))
			if c > 0 and int(save.resources().acero) >= c:
				opts.append(["forge", slot, c])
		var locked = SkillDB.academy_skills().filter(func(id): return not id in save.unlocked_skills())
		var ac = VillageDB.academy_cost(save.unlocked_skills().size())
		if not locked.is_empty() and int(save.resources().tinta) >= ac:
			opts.append(["academy", locked[rng.randi_range(0, locked.size() - 1)], ac])
		for cid in _buyable_spirits(save):
			var u = VillageDB.CompanionDB.info(cid).unlock
			if int(save.resources()[String(u.resource)]) >= int(u.value):
				opts.append(["spirit", cid, int(u.value)])
		# Ofrendas: primero al espíritu que lleva, luego a los demás
		var mine = save.owned_companions()
		mine.sort_custom(func(a, b): return a == save.selected_companion() and b != save.selected_companion())
		for cid in mine:
			var oc = VillageDB.CompanionDB.offering_cost(save.spirit_level(cid))
			if not oc.is_empty() and oc.keys().all(func(r): return int(save.resources()[r]) >= int(oc[r])):
				opts.append(["offer", cid, oc.values().reduce(func(a, b): return a + int(b), 0)])
		match String(P.village):
			"nada":
				return
			"herreria":
				opts = opts.filter(func(o): return o[0] == "forge") + opts.filter(func(o): return o[0] != "forge")
			"academia":
				opts = opts.filter(func(o): return o[0] == "academy") + opts.filter(func(o): return o[0] != "academy")
			"azar":
				opts.shuffle()
			"equilibrada":
				opts.sort_custom(func(a, b): return a[2] < b[2])
		if opts.is_empty():
			return
		var o = opts[0]
		var ok = false
		match o[0]:
			"forge":
				ok = save.forge_upgrade(o[1])
			"academy":
				ok = save.academy_unlock(o[1])
			"spirit":
				ok = save.buy_companion(o[1])
			"offer":
				ok = save.offer_spirit(o[1])
				if ok:
					S[_cur].offerings = int(S[_cur].get("offerings", 0)) + 1
		if not ok:
			errors.append("La aldea rechazó una mejora que parecía asequible: %s" % str(o))
			return


## Lleva un espíritu en cuanto tiene alguno (el primero que consiguió).
func _pick_spirit(save) -> void:
	if save.selected_companion() == "" and not save.owned_companions().is_empty():
		save.set_companion(save.owned_companions()[0])


func _buyable_spirits(save) -> Array:
	return VillageDB.CompanionDB.ids().filter(func(id):
		return String(VillageDB.CompanionDB.info(id).unlock.kind) == "buy" and not save.companion_owned(id))


## ¿Qué está ya completo en la aldea? (academia, herrería y todo lo comprable)
func _village_done(save) -> Dictionary:
	var aca = SkillDB.academy_skills().all(func(id): return id in save.unlocked_skills())
	var forge = VillageDB.FORGE.keys().all(func(k): return int(save.forge_levels()[k]) >= VillageDB.FORGE_MAX)
	var spirits = _buyable_spirits(save).is_empty() and save.owned_companions().all(func(id): return save.spirit_level(id) >= VillageDB.CompanionDB.MAX_LEVEL)
	return {"academy": aca, "forge": forge, "all": aca and forge and spirits}


func _sum(d: Dictionary) -> int:
	return d.values().reduce(func(a, b): return a + int(b), 0)


func _avg(a: Array) -> String:
	return "%.1f" % (a.reduce(func(x, y): return x + y, 0) / float(a.size())) if not a.is_empty() else "—"


func _choose_carry(P: Dictionary, save, won: bool) -> void:
	var owned = save.owned_trophies()
	match String(P.carry):
		"siempre":
			if not owned.is_empty():
				save.set_carried_trophy(owned[rng.randi_range(0, owned.size() - 1)])
		"tras_ganar":
			save.set_carried_trophy(owned[0] if won and not owned.is_empty() else "")
		_:
			save.set_carried_trophy("")


# --- Comprobaciones --------------------------------------------------------------------

func _invariants(p, where: String) -> void:
	if p.hp > p.max_hp or p.hp < 0:
		errors.append("%s: vida fuera de rango (%d / %d)" % [where, p.hp, p.max_hp])
	if p.chakra > p.max_chakra or p.chakra < 0:
		errors.append("%s: chakra fuera de rango (%d / %d)" % [where, p.chakra, p.max_chakra])
	if p.gold < 0:
		errors.append("%s: ryō negativo (%d)" % [where, p.gold])
	if p.bag.size() > ItemDB.BAG_SIZE:
		errors.append("%s: bolsa con %d objetos" % [where, p.bag.size()])
	if p.skills.size() > SkillDB.MAX_SKILLS:
		errors.append("%s: %d jutsus" % [where, p.skills.size()])
	for id in p.skills:
		var l = int(p.skill_levels.get(id, 0))
		if l < 1 or l > SkillDB.MAX_LEVEL:
			errors.append("%s: %s a nivel %d" % [where, id, l])


# --- Informe ---------------------------------------------------------------------------

func _pct(a, b) -> String:
	return "%d%%" % int(round(100.0 * float(a) / maxf(1.0, float(b))))


func _report(ms: int) -> void:
	var total_runs := 0
	var total_wins := 0
	print("\n================ PRUEBA DE JUEGO SIMULADA ================")
	print("%d perfiles × %d jugadores × %d incursiones  (%.1f s)\n" % [PERSONAS.size(), players_per, runs_per, ms / 1000.0])
	print("%-14s %6s %7s %8s %8s %7s %7s %7s %6s %7s %8s" % ["Perfil", "Gana", "1ª vic.", "Nunca", "Turnos", ">15t", "Jefe", "Vida J.", "Élit.", "Min/inc", "Enciclo."])
	for pn in S:
		var st = S[pn]
		total_runs += st.runs
		total_wins += st.wins
		var fw = "%.1f" % (st.first_win.reduce(func(a, b): return a + b, 0) / float(st.first_win.size())) if not st.first_win.is_empty() else "—"
		print("%-14s %6s %7s %5d/%d %8.1f %7s %7s %7s %6.1f %7.0f %8s" % [pn, _pct(st.wins, st.runs), fw, st.never_won, players_per,
			float(st.turns) / maxi(1, st.combats), _pct(st.long_combats, st.combats), _pct(st.boss_reached, st.runs),
			_pct(st.boss_hp, st.boss_reached), float(st.elites) / st.runs, st.secs / 60.0 / st.runs, _pct(st.codex_end, players_per)])
	print("\nTotal: %d incursiones, %s de victorias" % [total_runs, _pct(total_wins, total_runs)])

	print("\n--- Bosque de bambú (tras vencer a Kurogane) ---")
	print("%-14s %9s %8s %9s %8s %8s" % ["Perfil", "Kurogane", "Entra", "Vida ent.", "Sayo", "Vence"])
	for pn in S:
		var st = S[pn]
		var beat = st.wins + st.forest - st.wins2   # victorias con vuelta + entradas al bosque
		print("%-14s %9s %8s %9s %8s %8s" % [pn, _pct(beat, st.runs), _pct(st.forest, beat), _pct(st.forest_hp, st.forest),
			_pct(st.boss2_reached, st.forest), _pct(st.wins2, st.forest)])

	print("\n--- Victorias por número de incursión (efecto de la aldea) ---")
	var line = "%-14s" % "Perfil"
	for r in runs_per:
		line += " %4d" % (r + 1)
	print(line)
	for pn in S:
		var st = S[pn]
		line = "%-14s" % pn
		for r in runs_per:
			line += " %4s" % _pct(st.wins_by_run[r], st.runs_by_run[r])
		print(line)

	print("\n--- Aldea al terminar las %d incursiones (media por jugador) ---" % runs_per)
	print("%-14s %8s %8s %9s %9s %9s %8s %8s %8s %7s" % ["Perfil", "Acero/i", "Tinta/i", "Herrería", "Academia", "Trofeos", "Acero", "Tinta", "Desmant.", "Ryō fin"])
	for pn in S:
		var st = S[pn]
		print("%-14s %8.0f %8.0f %6.1f/15 %6.1f/%-2d %7.1f/6 %8.0f %8.0f %8.1f %7.0f" % [pn, float(st.acero) / st.runs, float(st.tinta) / st.runs,
			float(st.forge_end) / players_per, float(st.academy_end) / players_per, SkillDB.academy_skills().size(), float(st.trophies_end) / players_per,
			float(st.resources_end.acero) / players_per, float(st.resources_end.tinta) / players_per, float(st.salvage) / st.runs, float(st.gold_left) / st.runs])

	print("\n--- Economía de la aldea (H-4): cuándo se acaba lo que se puede comprar ---")
	print("%-14s %11s %11s %11s %6s %8s %8s %8s %6s %8s" % ["Perfil", "Academia", "Herrería", "Todo", "Espír", "Misión/i", "M.acero", "M.tinta", "Sello", "Sobra/i"])
	for pn in S:
		var st = S[pn]
		var cnt = func(a): return "%s (%d/%d)" % [_avg(a), a.size(), players_per]
		print("%-14s %11s %11s %11s %6.1f %8.1f %8.0f %8.0f %6.1f %8s" % [pn, cnt.call(st.done_academy), cnt.call(st.done_forge), cnt.call(st.done_all),
			float(st.spirits) / players_per, float(st.missions) / st.runs, float(st.mission_income.acero) / st.runs, float(st.mission_income.tinta) / st.runs,
			float(st.seal_end) / players_per, ("%.0f" % (float(_sum(st.idle_income)) / st.idle_runs)) if st.idle_runs > 0 else "—"])
	print("  Academia/Herrería/Todo: incursión media en que se completa (jugadores que lo completan). Todo = academia, herrería, los 2 espíritus de compra y ofrendas al máximo a todos los tuyos.")
	var ofr = "  Ofrendas por jugador:"
	for pn in S:
		ofr += "  %s %.1f" % [pn, float(S[pn].get("offerings", 0)) / players_per]
	print(ofr)
	print("  Sobra/i: acero + tinta que entra por incursión cuando ya no queda nada que comprar.")
	var line2 = "%-14s" % "Acero+tinta/i"
	for r in runs_per:
		line2 += " %4d" % (r + 1)
	print(line2)
	for pn in S:
		var st = S[pn]
		line2 = "%-14s" % pn
		for r in runs_per:
			line2 += " %4.0f" % (float(st.earned_by_run[r]) / maxi(1, st.runs_by_run[r]))
		print(line2)

	print("\n--- Ryō (H-5): cuánto se gana y en qué se va (media por incursión) ---")
	print("%-14s %6s %6s %6s %6s %6s %6s %6s %6s %8s %8s %8s" % ["Perfil", "Gana", "Gasta", "Sobra", "Jutsu", "Objeto", "Mejora", "Cura", "Tienda", "Ryō al t.", "Sin pagar", "Ryō jefe"])
	for pn in S:
		var st = S[pn]
		var gs = st.gold_spent
		print("%-14s %6.0f %6.0f %6.0f %6.0f %6.0f %6.0f %6.0f %6.1f %8.0f %8s %8.0f" % [pn, float(st.gold_earned) / st.runs, float(_sum(gs)) / st.runs, float(st.gold_left) / st.runs,
			float(gs.get("skill", 0)) / st.runs, float(gs.get("item", 0)) / st.runs, float(gs.get("train", 0)) / st.runs, float(gs.get("heal", 0) + gs.get("forget", 0)) / st.runs,
			float(st.shop_visits) / st.runs, float(st.shop_gold) / maxi(1, st.shop_visits), _pct(st.shop_poor, st.shop_visits), float(st.gold_at_boss) / maxi(1, st.boss_reached)])
	print("  Ryō al t.: ryō medio al entrar en una tienda. Sin pagar: tiendas donde no pudo pagar algo que quería. Ryō jefe: el que lleva al llegar a Kurogane (ya no se puede gastar).")

	print("\n--- Dónde se cae (todas las derrotas) ---")
	var deaths := {}
	var floors := {}
	var killers := {}
	var losses := 0
	for pn in S:
		for k in S[pn].deaths:
			deaths[k] = int(deaths.get(k, 0)) + S[pn].deaths[k]
			losses += S[pn].deaths[k]
		for f in S[pn].death_floor:
			floors[f] = int(floors.get(f, 0)) + S[pn].death_floor[f]
		for k in S[pn].killers:
			killers[k] = int(killers.get(k, 0)) + S[pn].killers[k]
	var fl = floors.keys()
	fl.sort()
	line = "Por piso:"
	for f in fl:
		line += "  %d: %s" % [f, _pct(floors[f], losses)]
	print(line)
	_top("Nodo", deaths, losses, 8)
	_top("Grupo que te derrota", killers, losses, 8)

	print("\n--- Jutsus: los que más se llevan y cuánto se gana con ellos ---")
	var held := {}
	var heldw := {}
	var runs_all := 0
	for pn in S:
		runs_all += S[pn].runs
		for k in S[pn].skills_end:
			held[k] = int(held.get(k, 0)) + S[pn].skills_end[k]
		for k in S[pn].skills_win:
			heldw[k] = int(heldw.get(k, 0)) + S[pn].skills_win[k]
	var ks = held.keys()
	ks.sort_custom(func(a, b): return float(heldw.get(a, 0)) / held[a] > float(heldw.get(b, 0)) / held[b])
	for k in ks:
		if not SkillDB.SKILLS[k].get("pool", true):
			continue
		print("  %-22s en %4s de las incursiones · ganas con él el %s" % [SkillDB.SKILLS[k].name, _pct(held[k], runs_all), _pct(heldw.get(k, 0), held[k])])
	var never = SkillDB.SKILLS.keys().filter(func(k): return not held.has(k))
	if not never.is_empty():
		print("  Nunca elegidos: %s" % ", ".join(never))

	print("\n--- Efectos de equipo al final (con cuál se gana más) ---")
	var eh := {}
	var ew := {}
	for pn in S:
		for k in S[pn].effects_end:
			eh[k] = int(eh.get(k, 0)) + S[pn].effects_end[k]
		for k in S[pn].effects_win:
			ew[k] = int(ew.get(k, 0)) + S[pn].effects_win[k]
	var ek = eh.keys()
	ek.sort_custom(func(a, b): return float(ew.get(a, 0)) / eh[a] > float(ew.get(b, 0)) / eh[b])
	for k in ek:
		print("  %-16s llevado %4d veces · ganas el %s" % [k, eh[k], _pct(ew.get(k, 0), eh[k])])

	print("\n--- Trofeo llevado (más difícil) ---")
	for pn in S:
		var st = S[pn]
		if st.carry_runs > 0:
			print("  %-14s %3d incursiones con trofeo · gana el %s (sin trofeo: %s)" % [pn, st.carry_runs, _pct(st.carry_wins, st.carry_runs),
				_pct(st.wins - st.carry_wins, st.runs - st.carry_runs)])

	print("\n--- Eventos: opciones más elegidas ---")
	var ep := {}
	for pn in S:
		for k in S[pn].event_picks:
			ep[k] = int(ep.get(k, 0)) + S[pn].event_picks[k]
	_top("Opción", ep, ep.values().reduce(func(a, b): return a + b, 0), 30)

	print("\n--- Frustración ---")
	for pn in S:
		var st = S[pn]
		print("  %-14s 3 derrotas seguidas en el mismo piso: %d veces · combate más largo: %d turnos · atascados: %d" % [pn, st.loss_streak3, st.max_turns, st.stuck])

	print("\n--- Errores e incoherencias: %d ---" % errors.size())
	var uniq := {}
	for e in errors:
		uniq[e] = int(uniq.get(e, 0)) + 1
	for e in uniq:
		print("  [%d×] %s" % [uniq[e], e])
	print("\n=== Prueba de juego: %s ===" % ("SIN ERRORES" if errors.is_empty() else "%d ERRORES" % errors.size()))


func _top(title: String, d: Dictionary, total: int, n: int) -> void:
	var ks = d.keys()
	ks.sort_custom(func(a, b): return d[a] > d[b])
	print("%s:" % title)
	for k in ks.slice(0, n):
		print("  %-60s %4d  (%s)" % [k, d[k], _pct(d[k], total)])


func _clean_dir(path: String) -> void:
	var abs = ProjectSettings.globalize_path(path)
	if not DirAccess.dir_exists_absolute(abs):
		return
	for f in DirAccess.get_files_at(abs):
		DirAccess.remove_absolute(abs.path_join(f))
	for d in DirAccess.get_directories_at(abs):
		_clean_dir(path.path_join(d))
	DirAccess.remove_absolute(abs)
