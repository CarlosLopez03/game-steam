extends SceneTree
## Jutsus de la 0.5: veneno y niebla del jugador, golpes múltiples, combos entre elementos,
## definitivos (sorteo, uno a la vez) y los ajustes de H-7.
## Uso:  godot --headless --path . -s res://tests/skills_check.gd
const CombatManager = preload("res://scripts/combat/combat_manager.gd")
const PlayerDB = preload("res://scripts/data/player_db.gd")
const SkillDB = preload("res://scripts/data/skill_db.gd")
const EnemyDB = preload("res://scripts/data/enemy_db.gd")
const TagDB = preload("res://scripts/data/tag_db.gd")
const RunState = preload("res://scripts/run_state.gd")
const ShopDB = preload("res://scripts/data/shop_db.gd")
var fails := 0


func _check(n, ok):
	print(("  ok   " if ok else "  FALLO ") + n)
	if not ok: fails += 1


## Combate de prueba contra un muñeco (999 de vida, sin esquiva), sin críticos.
func _fight(skills: Array):
	var p = PlayerDB.create_player()
	p.skills = skills.duplicate()
	p.crit_chance = 0.0
	var m = CombatManager.new()
	m.fixed_seed = 7
	m.setup(p, [EnemyDB.DUMMY], 0)
	p.chakra = 999
	m.enemies[0].crit_chance = 0.0
	return m


## Daño que hace el jugador con un jutsu (sin pasar turno: no cuenta recargas).
func _use(m, id: String) -> int:
	var e = m.enemies[0]
	var before = e.hp
	m.player.cooldowns.clear()
	m.player.chakra = 999
	m.player_use(id, e)
	return before - e.hp


func _init() -> void:
	# --- Jutsus nuevos ---
	var m = _fight(["senbon"])
	_use(m, "senbon")
	_check("senbon: aplica 3 de Veneno", m.enemies[0].get_status("poison") == 3)
	m.player.skill_levels["senbon"] = 3
	_use(m, "senbon")
	_check("senbon Nv3: +2 de Veneno más (3+5 = 8)", m.enemies[0].get_status("poison") == 8)

	m = _fight(["fuego_toxico"])
	var plain = _use(m, "fuego_toxico")
	m.enemies[0].statuses["poison"] = 5
	var boosted = _use(m, "fuego_toxico")
	_check("fuego tóxico: +4 por cada Veneno (%d → %d)" % [plain, boosted], abs(boosted - plain - 5 * SkillDB.POISON_DETONATE * m.player.power) <= 1)
	_check("fuego tóxico: el veneno se queda", m.enemies[0].get_status("poison") == 5)

	m = _fight(["emboscada", "paso_niebla"])
	var normal = _use(m, "emboscada")
	_use(m, "paso_niebla")
	_check("paso en la niebla: te da Niebla y no ataca", m.player.get_status("fog") == 1)
	m._start_turn(m.player)
	_check("niebla: se va al empezar tu turno, pero lo recuerda", m.player.get_status("fog") == 0 and m.player.fog_start)
	var fog_hit = _use(m, "emboscada")
	_check("emboscada: doble si empezaste el turno en la Niebla (%d → %d)" % [normal, fog_hit], fog_hit == normal * 2)

	m = _fight(["golpe_relampago"])
	var hits = m.player_use("golpe_relampago", m.enemies[0]).filter(func(ev): return ev.type == "damage").size()
	_check("golpe relámpago: dos golpes", hits == 2)

	m = _fight(["lluvia_acida"])
	m.enemies.append(m._spawn(EnemyDB.DUMMY))
	_use(m, "lluvia_acida")
	_check("lluvia ácida: envenena a todos", m.enemies.all(func(e): return e.get_status("poison") == 2))

	# --- Combos ---
	m = _fight(["paso_niebla", "golpe_relampago", "kunai"])
	_check("combo: sin jutsu previo no hay combo", m.combo_preview("golpe_relampago").is_empty())
	_use(m, "paso_niebla")
	_check("combo: agua → rayo anuncia Electrocutar", m.combo_preview("golpe_relampago").get("id", "") == "shock")
	_check("combo: un jutsu de apoyo no dispara combo", m.combo_preview("paso_niebla").is_empty())
	var hp_before = m.enemies[0].hp
	m.player.cooldowns.clear()
	var shock_evs = m.player_use("golpe_relampago", m.enemies[0])
	var shock = hp_before - m.enemies[0].hp
	_check("electrocutar: aturde al objetivo", m.enemies[0].get_status("stun") > 0)
	_check("electrocutar: sale el aviso de combo", shock_evs.any(func(ev): return ev.type == "combo"))
	m.enemies[0].statuses.clear()
	var no_combo = _use(m, "golpe_relampago")
	_check("electrocutar: +50%% de daño (%d frente a %d)" % [shock, no_combo], shock == int(round(no_combo * 1.5)) or abs(shock - no_combo * 1.5) <= 2)
	_use(m, "paso_niebla")
	_use(m, "kunai")
	_check("combo: un jutsu neutral en medio lo rompe", m.combo_preview("golpe_relampago").is_empty())

	m = _fight(["hoja_viento", "bola_fuego"])
	_use(m, "hoja_viento")
	_use(m, "bola_fuego")
	_check("tormenta ígnea: viento → fuego da +2 de Quemadura (2+2)", m.enemies[0].get_status("burn") == 4)

	m = _fight(["puno_roca", "torrente"])
	_use(m, "puno_roca")
	m.enemies[0].statuses.clear()
	_use(m, "torrente")
	_check("barro: tierra → agua Debilita uno más (2+1)", m.enemies[0].get_status("weak") == 3)

	m = _fight(["bola_fuego", "puno_roca"])
	m.enemies[0].stun_immune = true
	var rock = _use(m, "puno_roca")
	m.enemies[0].statuses["burn"] = 3
	_use(m, "bola_fuego")
	var lava = _use(m, "puno_roca")
	_check("lava: fuego → tierra +50%% contra quien arde (%d → %d)" % [rock, lava], abs(lava - rock * 1.5) <= 2)

	m = _fight(["marca_sombra", "hoja_viento"])
	m.enemies[0].dodge = 1.0
	_use(m, "marca_sombra")
	var ph = _use(m, "hoja_viento")
	_check("corte fantasma: sombra → viento no puede fallar (esquiva 100%)", ph > 0)
	var missed = _use(m, "hoja_viento")
	_check("sin combo, con esquiva 100% falla", missed == 0)

	# --- Definitivos ---
	var ults = SkillDB.ultimate_skills()
	_check("definitivos: 6, uno por elemento", ults.size() == 6 and ults.map(func(id): return SkillDB.SKILLS[id].element).size() == 6)
	_check("definitivos: no salen en tienda, eventos ni santuario", ults.all(func(id): return not SkillDB.in_pool(id)))
	_check("definitivos: no se mejoran", ults.all(func(id): return not SkillDB.SKILLS[id].get("upgradable", true)))
	var p = PlayerDB.create_player()
	var early := 0
	var late := 0
	var never_two := true
	seed(11)
	for i in 1000:
		if SkillDB.reward_options(p, 3, 0).any(func(id): return SkillDB.is_ultimate(id)): early += 1
		if SkillDB.reward_options(p, 3, SkillDB.ULTIMATE_FROM_DEPTH).any(func(id): return SkillDB.is_ultimate(id)): late += 1
	_check("definitivos: nunca antes del piso 6", early == 0)
	_check("definitivos: desde el piso 6, ~35%% de las recompensas (%d/1000)" % late, late > 280 and late < 420)
	p.skills.append("fenix")
	for i in 500:
		if SkillDB.reward_options(p, 3, 8).any(func(id): return SkillDB.is_ultimate(id)): never_two = false
	_check("definitivos: solo uno a la vez", never_two)
	var full = PlayerDB.create_player()
	full.skills = ["kunai", "meditar", "bola_fuego", "shuriken", "llamarada", "hoja_viento", "puno_roca", "lanza_rayo"]
	var full_ok := true
	for i in 300:
		if SkillDB.reward_options(full, 3, 8).any(func(id): return SkillDB.is_ultimate(id)): full_ok = false
	_check("definitivos: no salen sin hueco (8 jutsus)", full_ok)
	m = _fight(["juicio_trueno"])
	_use(m, "juicio_trueno")
	_check("juicio del trueno: aturde seguro", m.enemies[0].get_status("stun") > 0)
	m = _fight(["diluvio"])
	m.enemies.append(m._spawn(EnemyDB.DUMMY))
	m.player.hp = 50
	m.player.statuses["poison"] = 4
	_use(m, "diluvio")
	_check("diluvio: cura 12 por enemigo y purifica", m.player.hp == 74 and m.player.get_status("poison") == 0)

	# --- Etiquetas, combos de la pausa y H-7 ---
	_check("etiquetas: senbon y fuego tóxico llevan Veneno", "poison" in TagDB.skill_tags("senbon") and "poison" in TagDB.skill_tags("fuego_toxico"))
	_check("etiquetas: emboscada y paso en la niebla llevan Niebla", "fog" in TagDB.skill_tags("emboscada") and "fog" in TagDB.skill_tags("paso_niebla"))
	var cp = PlayerDB.create_player()
	cp.skills = ["paso_niebla", "lanza_rayo", "kunai"]
	var combos = SkillDB.player_combos(cp)
	_check("pausa: con agua y rayo aparece Electrocutar", combos.size() == 1 and combos[0].combo.id == "shock")
	_check("H-7: Prisión de agua más barata y fuerte", SkillDB.SKILLS.prision_agua.cost == 25 and SkillDB.SKILLS.prision_agua.power == 13)
	_check("H-7: Torrente más barato y fuerte", SkillDB.SKILLS.torrente.cost == 25 and SkillDB.SKILLS.torrente.power == 11)
	m = _fight(["kunai_explosivo"])
	var ke = _use(m, "kunai_explosivo")
	m.enemies[0].statuses["burn"] = 2
	var ke2 = _use(m, "kunai_explosivo")
	_check("H-7: Kunai explosivo +8 por Quemadura (%d → %d)" % [ke, ke2], abs(ke2 - ke - 16 * m.player.power) <= 1)

	# --- H-5: premio del élite (una opción con un nivel extra) y ryō más escaso ---
	var run = RunState.new()
	var n_boosted := 0
	var normal_bonus := 0
	for k in 60:
		run.new_run()
		run.encounter = {"kind": "elite" if k % 2 == 0 else "combat", "enemies": ["bandido"]}
		var opts = run.reward_options()
		if k % 2 == 0:
			if run.reward_bonus != "":
				n_boosted += 1
				if not run.reward_bonus in opts or not run.can_boost(run.reward_bonus):
					fails += 1
					print("  FALLO opción mejorada no válida: ", run.reward_bonus)
		elif run.reward_bonus != "":
			normal_bonus += 1
	_check("tras un élite casi siempre hay opción mejorada (%d de 30)" % n_boosted, n_boosted >= 28)
	_check("tras un combate normal no hay opción mejorada", normal_bonus == 0)
	run.new_run()
	run.encounter = {"kind": "elite", "enemies": ["bandido"]}
	var o2 = run.reward_options()
	var bid = run.reward_bonus
	var owned = bid in run.player.skills
	var l0 = int(run.player.skill_levels.get(bid, 0))
	run.claim_reward(bid)
	_check("elegir la mejorada da dos niveles (%s %d → %d)" % [bid, l0, int(run.player.skill_levels[bid])],
		int(run.player.skill_levels[bid]) == (l0 + 2 if owned else 2) and run.reward_bonus == "")
	var other = o2.filter(func(id): return id != bid)
	if not other.is_empty():
		var oid = other[0]
		var ol = int(run.player.skill_levels.get(oid, 0))
		run.claim_reward(oid)
		_check("las demás dan un nivel", int(run.player.skill_levels[oid]) == ol + 1)
	var rng = RandomNumberGenerator.new()
	var tot := 0
	for k in 200:
		tot += ShopDB.gold_for("combat", 4, rng)
	_check("H-5: un combate normal en la fila 4 da unos 17 ryō (%.1f)" % (tot / 200.0), abs(tot / 200.0 - 17.0) < 1.0)
	_check("H-5: los élites dan 40-50", ShopDB.gold_for("elite", 4, rng) >= 40 and ShopDB.gold_for("elite", 4, rng) <= 50)
	run.free()
	print("=== Jutsus: %s ===" % ("TODO OK" if fails == 0 else "%d FALLOS" % fails))
	quit()
