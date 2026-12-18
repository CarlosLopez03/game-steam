extends SceneTree
## Simulación sin interfaz: juega muchas incursiones con una IA sencilla
## para detectar errores de lógica, validar los mapas y ver el equilibrio.
##
## Uso:  godot --headless --path . -s res://tests/sim_combat.gd [-- --academia]
##       --academia: con los 6 jutsus de la academia desbloqueados

const CombatManager = preload("res://scripts/combat/combat_manager.gd")
const PlayerDB = preload("res://scripts/data/player_db.gd")
const EnemyDB = preload("res://scripts/data/enemy_db.gd")
const SkillDB = preload("res://scripts/data/skill_db.gd")
const MapGen = preload("res://scripts/data/map_gen.gd")
const RunState = preload("res://scripts/run_state.gd")
const EventDB = preload("res://scripts/data/event_db.gd")
const ShopDB = preload("res://scripts/data/shop_db.gd")
const ItemDB = preload("res://scripts/data/item_db.gd")

const RUNS := 300

var min_gap := 999.0   # hueco visible más pequeño entre dos nodos conectados (px)
var boss_in_hp := 0.0      # suma de % de vida al llegar al jefe
var boss_in_skills := 0
var boss_left := 0.0       # suma de % de vida que le queda al jefe cuando gana
var items_found := 0
var items_equipped := 0
var items_bought := 0
var boss_gear := 0.0       # suma de puntuación del equipo al llegar al jefe


func _init() -> void:
	if "--academia" in OS.get_cmdline_user_args():
		SkillDB.unlocked = SkillDB.academy_skills()
		print("Con los jutsus de la academia desbloqueados")
	var rng = RandomNumberGenerator.new()
	rng.seed = 12345
	var deaths: Dictionary = {}       # "fila tipo" -> muertes
	var fights: Dictionary = {}
	var turns: Dictionary = {}
	var wins = 0
	var stuck = 0
	var map_errors = 0
	var total_fights = 0
	var total_rests = 0
	var total_events = 0
	var event_fights = 0
	var kinds_count: Dictionary = {}
	var total_shops = 0
	var gold_at_shop = 0
	var gold_earned = 0
	var bought = 0

	for r in RUNS:
		var map = MapGen.generate(rng)
		map_errors += _validate(map)
		for n in map.nodes:
			kinds_count[n.kind] = kinds_count.get(n.kind, 0) + 1
		var p = PlayerDB.create_player()
		var current = -1
		var died = false
		var seen: Array = []
		while true:
			var opts = MapGen.reachable(map, current)
			if opts.is_empty():
				break
			current = _choose(map, opts, p, rng)
			var n = map.nodes[current]
			if n.kind == "rest":
				total_rests += 1
				var trainable = p.skills.filter(func(id): return SkillDB.SKILLS[id].get("upgradable", true) and p.skill_levels[id] < SkillDB.MAX_LEVEL)
				if p.hp < p.max_hp * 0.6 or trainable.is_empty():
					p.heal(int(p.max_hp * RunState.REST_HEAL))
				else:
					p.skill_levels[trainable[rng.randi_range(0, trainable.size() - 1)]] += 1
				continue
			if n.kind == "shop":
				total_shops += 1
				gold_at_shop += p.gold
				bought += _shop(p, n.row, rng)
				continue
			var enc: Dictionary
			var from_event = false
			if n.kind == "event":
				total_events += 1
				var ev_id = EventDB.pick(seen, rng)
				seen.append(ev_id)
				var opts_e = EventDB.EVENTS[ev_id].options.filter(func(o): return EventDB.option_blocked(o, p) == "")
				var outcome = EventDB.roll_outcome(opts_e[rng.randi_range(0, opts_e.size() - 1)], rng)
				var ev_loot: Array = []
				EventDB.apply(outcome.effects, p, rng, n.row, ev_loot)
				for it in ev_loot:
					items_found += 1
					_auto_equip(p, it)
				if not outcome.effects.has("fight"):
					continue
				event_fights += 1
				from_event = true
				enc = {"kind": "combat", "enemies": outcome.effects.fight.enemies}
			else:
				enc = EnemyDB.encounter_for(n.kind, n.row, rng)
			var key = "%d %s" % [n.row + 1, n.kind]
			var m = CombatManager.new()
			if n.kind == "boss":
				boss_in_hp += float(p.hp) / p.max_hp
				boss_in_skills += p.skills.size()
				boss_gear += p.equipment.size()
			m.setup(p, enc.enemies, n.row)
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
			total_fights += 1
			fights[key] = fights.get(key, 0) + 1
			turns[key] = turns.get(key, 0) + m.turn
			if not m.won:
				if n.kind == "boss":
					var oni = m.enemies.filter(func(e): return e.is_boss)
					if oni.size() > 0:
						boss_left += float(oni[0].hp) / oni[0].max_hp
				deaths[key] = deaths.get(key, 0) + 1
				died = true
				break
			if n.kind == "boss":
				break
			p.heal(int(p.max_hp * RunState.VICTORY_HEAL))
			var lk = "event" if from_event else String(enc.get("kind", n.kind))
			if rng.randf() < float(RunState.LOOT_CHANCE.get(lk, 0.0)):
				var drop = ItemDB.generate(n.row, rng, "", "", "raro" if lk == "elite" else "comun")
				items_found += 1
				_auto_equip(p, drop)
			var g = ShopDB.gold_for(lk, n.row, rng)
			p.gold += g
			gold_earned += g
			var opts_r = SkillDB.reward_options(p, 4 if n.kind == "elite" else 3)
			if not opts_r.is_empty():
				var pick = opts_r[rng.randi_range(0, opts_r.size() - 1)]
				if pick in p.skills:
					p.skill_levels[pick] += 1
				else:
					p.skills.append(pick)
					p.skill_levels[pick] = 1
		if not died:
			wins += 1

	print("=== Simulación: %d incursiones ===" % RUNS)
	print("Victorias: %d (%.0f%%)" % [wins, 100.0 * wins / RUNS])
	print("Combates por incursión: %.1f  ·  Santuarios: %.1f" % [float(total_fights) / RUNS, float(total_rests) / RUNS])
	print("Eventos por incursión: %.1f  (terminan en pelea: %d de %d)" % [float(total_events) / RUNS, event_fights, total_events])
	print("Tiendas por incursión: %.1f  ·  ryō medio al entrar: %.0f  ·  compras por tienda: %.1f  ·  ryō ganado por incursión: %.0f" % [
		float(total_shops) / RUNS, float(gold_at_shop) / maxi(1, total_shops), float(bought) / maxi(1, total_shops), float(gold_earned) / RUNS])
	print("Nodos generados por tipo: %s" % str(kinds_count))
	var keys = fights.keys()
	keys.sort_custom(func(a, b): return int(a.split(" ")[0]) * 10 + a.length() < int(b.split(" ")[0]) * 10 + b.length())
	for k in keys:
		print("Piso %-10s combates %3d, muertes %3d, turnos medios %.1f" % [k, fights[k], deaths.get(k, 0), float(turns[k]) / fights[k]])
	var bf = maxi(1, fights.get("9 boss", 0))
	print("Jefe: llegas con %.0f%% de vida y %.1f jutsus · cuando pierdes, al jefe le queda %.0f%%" % [
		100.0 * boss_in_hp / bf, float(boss_in_skills) / bf, 100.0 * boss_left / maxi(1, deaths.get("9 boss", 0))])
	print("Objetos: encontrados %.1f por incursión, equipados %.1f, comprados %.2f · al jefe llegas con %.1f ranuras ocupadas" % [
		float(items_found) / RUNS, float(items_equipped) / RUNS, float(items_bought) / RUNS, boss_gear / bf])
	print("Combates atascados: %d" % stuck)
	print("Errores de mapa: %d" % map_errors)
	print("Hueco mínimo entre nodos conectados: %.1f px" % min_gap)
	quit()


func _worth_buying(p, i: Dictionary) -> bool:
	if i.type == "item":
		return ItemDB.score(i.item) > ItemDB.score(p.equipment.get(i.item.slot, {}))
	return i.type in ["skill", "train"]


## Igual que el modo automático del botín: equipa si es mejor que lo que lleva.
func _auto_equip(p, item: Dictionary) -> void:
	if ItemDB.score(item) > ItemDB.score(p.equipment.get(item.slot, {})):
		ItemDB.equip(p, item)
		items_equipped += 1


## Misma lógica que el modo automático de la tienda. Devuelve cuántas compras hizo.
func _shop(p, row: int, rng: RandomNumberGenerator) -> int:
	var items = ShopDB.generate(p, row, rng)
	var n = 0
	for item in items:
		if item.type == "heal" and p.hp < p.max_hp * 0.5 and ShopDB.blocked(item, p) == "":
			p.gold -= int(item.price)
			item.sold = true
			p.heal(int(p.max_hp * ShopDB.HEAL_PCT))
			n += 1
	var opts = items.filter(func(i): return _worth_buying(p, i))
	opts.shuffle()
	for item in opts:
		if ShopDB.blocked(item, p) != "":
			continue
		p.gold -= int(item.price)
		item.sold = true
		n += 1
		if item.type == "item":
			ItemDB.equip(p, item.item)
			items_bought += 1
		elif item.type == "skill":
			p.skills.append(item.id)
			p.skill_levels[item.id] = 1
		else:
			var tr = SkillDB.trainable(p)
			p.skill_levels[tr[0]] += 1
	return n


## Misma lógica que el modo automático del mapa.
func _choose(map, opts: Array, p, rng: RandomNumberGenerator) -> int:
	var rests = opts.filter(func(id): return map.nodes[id].kind == "rest")
	if p.hp < p.max_hp * 0.5 and rests.size() > 0:
		return rests[0]
	if p.hp < p.max_hp * 0.65:
		var safe = opts.filter(func(id): return map.nodes[id].kind != "elite")
		if safe.size() > 0:
			opts = safe
	return opts[rng.randi_range(0, opts.size() - 1)]


## Comprueba que el mapa sea jugable: todo nodo alcanzable, sin callejones sin salida
## y sin caminos que se crucen.
func _validate(map) -> int:
	var errors = 0
	var nodes: Array = map.nodes
	var reached: Dictionary = {}
	var frontier = MapGen.reachable(map, -1)
	if frontier.size() < 2:
		errors += 1
	while frontier.size() > 0:
		var id = frontier.pop_back()
		if reached.has(id):
			continue
		reached[id] = true
		frontier.append_array(nodes[id].next)
	if reached.size() != nodes.size():
		errors += 1
	for n in nodes:
		if n.kind != "boss" and n.next.is_empty():
			errors += 1
		for b in n.next:
			if nodes[b].row != n.row + 1:
				errors += 1
	# Hueco visible entre nodos conectados (misma geometría que map_screen a 1280x720:
	# 64.75 px entre filas, 122.5 px entre columnas, radio 21 + 4 de margen).
	for n in nodes:
		for b in n.next:
			var m = nodes[b]
			if m.kind == "boss":
				continue
			var pa = Vector2(n.col * 122.5 + n.ox, -n.row * 64.75 + n.oy)
			var pb = Vector2(m.col * 122.5 + m.ox, -m.row * 64.75 + m.oy)
			min_gap = minf(min_gap, pa.distance_to(pb) - 50.0)
	# Cruces entre aristas de filas consecutivas
	for a in nodes:
		for b in nodes:
			if a.row != b.row or a.id >= b.id or a.kind == "boss":
				continue
			for na in a.next:
				for nb in b.next:
					var ca = a.col - b.col
					var cn = nodes[na].col - nodes[nb].col
					if ca * cn < 0:
						errors += 1
	return errors


## IA sencilla: medita si le falta chakra; si no, usa el jutsu más caro disponible.
func _pick_skill(p, m, rng: RandomNumberGenerator) -> String:
	var usable = p.skills.filter(func(id): return m.can_use(id) == "")
	# Si un enemigo está cargando un golpe fuerte, se protege (Meditar da Guardia).
	var charging = m.alive_enemies().any(func(e): return e.intent != null and String(e.intent.get("intent", "")) == "charge")
	if charging and "meditar" in usable:
		return "meditar"
	if p.chakra < 25 and "meditar" in usable:
		return "meditar"
	if p.hp < p.max_hp * 0.4:
		for heal_id in ["ola_curativa", "piel_piedra"]:
			if heal_id in usable:
				return heal_id
	usable.sort_custom(func(a, b): return SkillDB.SKILLS[a].cost > SkillDB.SKILLS[b].cost)
	var top = usable.slice(0, 2)
	return top[rng.randi_range(0, top.size() - 1)]
