extends SceneTree
## Simulación sin interfaz: juega muchas incursiones con una IA sencilla
## para detectar errores de lógica y ver el equilibrio de dificultad.
##
## Uso:  godot --headless --path . -s res://tests/sim_combat.gd

const CombatManager = preload("res://scripts/combat/combat_manager.gd")
const PlayerDB = preload("res://scripts/data/player_db.gd")
const EnemyDB = preload("res://scripts/data/enemy_db.gd")
const SkillDB = preload("res://scripts/data/skill_db.gd")

const RUNS := 300


func _init() -> void:
	var rng = RandomNumberGenerator.new()
	rng.seed = 12345
	var deaths_by_floor: Dictionary = {}
	var turns_by_floor: Dictionary = {}
	var combats_by_floor: Dictionary = {}
	var wins = 0
	var stuck = 0

	for r in RUNS:
		var p = PlayerDB.create_player()
		var encs = EnemyDB.generate_run(rng)
		var died = false
		for f in encs.size():
			var m = CombatManager.new()
			m.setup(p, encs[f].enemies, f)
			var guard = 0
			while not m.finished and guard < 200:
				guard += 1
				m.begin_player_turn()
				if m.finished:
					break
				if m.player_can_act:
					var choice = _pick_skill(p, m, rng)
					var alive = m.alive_enemies()
					alive.sort_custom(func(a, b): return a.hp < b.hp)
					m.player_use(choice, alive[0])
					if m.finished:
						break
				m.run_enemy_phase()
			if guard >= 200:
				stuck += 1
			turns_by_floor[f] = turns_by_floor.get(f, 0) + m.turn
			combats_by_floor[f] = combats_by_floor.get(f, 0) + 1
			if not m.won:
				deaths_by_floor[f] = deaths_by_floor.get(f, 0) + 1
				died = true
				break
			p.heal(int(p.max_hp * 0.25))
			# Recompensa: si la vida está baja descansa, si no coge un jutsu al azar
			var opts = SkillDB.reward_options(p, 3)
			if p.hp < p.max_hp * 0.45 or opts.is_empty():
				p.heal(int(p.max_hp * 0.3))
			else:
				var pick = opts[rng.randi_range(0, opts.size() - 1)]
				if pick in p.skills:
					p.skill_levels[pick] += 1
				else:
					p.skills.append(pick)
					p.skill_levels[pick] = 1
		if not died:
			wins += 1

	print("=== Simulación: %d incursiones ===" % RUNS)
	print("Victorias: %d (%.0f%%)" % [wins, 100.0 * wins / RUNS])
	for f in EnemyDB.ENCOUNTERS.size():
		var c = combats_by_floor.get(f, 0)
		var avg = float(turns_by_floor.get(f, 0)) / max(c, 1)
		print("Piso %d (%s): combates %d, muertes %d, turnos medios %.1f" % [
			f + 1, EnemyDB.ENCOUNTERS[f].kind, c, deaths_by_floor.get(f, 0), avg])
	print("Combates atascados: %d" % stuck)
	quit()


## IA sencilla: medita si le falta chakra; si no, usa el jutsu más caro disponible.
func _pick_skill(p, m, rng: RandomNumberGenerator) -> String:
	var usable = p.skills.filter(func(id): return m.can_use(id) == "")
	if p.chakra < 25 and "meditar" in usable:
		return "meditar"
	if p.hp < p.max_hp * 0.4:
		for heal_id in ["ola_curativa", "piel_piedra"]:
			if heal_id in usable:
				return heal_id
	usable.sort_custom(func(a, b): return SkillDB.SKILLS[a].cost > SkillDB.SKILLS[b].cost)
	var top = usable.slice(0, 2)
	return top[rng.randi_range(0, top.size() - 1)]
