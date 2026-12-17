extends SceneTree
## Prueba de estrés: miles de situaciones al azar contra la lógica del juego, comprobando
## reglas que siempre deben cumplirse (invariantes). No usa la interfaz.
##
## Uso:  godot --headless --path . -s res://tests/stress_check.gd [-- --seed=N --n=MULT]
##
##   1. Equipo y bolsa: operaciones al azar; las estadísticas cuadran y no hay curas gratis.
##   2. Combates: equipos y jutsus al azar, acciones al azar (también objetivos muertos o nulos).
##   3. Eventos: todas las opciones con jugadores al límite.
##   4. Tienda: compras al azar con jugadores al límite.
##   5. Textos: plantillas sin huecos sin rellenar.

const CombatManager = preload("res://scripts/combat/combat_manager.gd")
const PlayerDB = preload("res://scripts/data/player_db.gd")
const EnemyDB = preload("res://scripts/data/enemy_db.gd")
const SkillDB = preload("res://scripts/data/skill_db.gd")
const EventDB = preload("res://scripts/data/event_db.gd")
const ShopDB = preload("res://scripts/data/shop_db.gd")
const ItemDB = preload("res://scripts/data/item_db.gd")
const RunState = preload("res://scripts/run_state.gd")

const STAT_KEYS := ["power", "crit", "dodge", "max_hp", "max_chakra", "chakra_regen"]

var rng := RandomNumberGenerator.new()
var fails: Dictionary = {}     # tipo de fallo -> {count, example}
var checks := 0


func _init() -> void:
	var args := {}
	for a in OS.get_cmdline_user_args():
		var kv = a.trim_prefix("--").split("=")
		args[kv[0]] = kv[1] if kv.size() > 1 else ""
	rng.seed = int(args.get("seed", "2026"))
	seed(rng.seed)
	var k = int(args.get("n", "1"))
	var t0 = Time.get_ticks_msec()
	_gear(400 * k)
	_combats(3000 * k)
	_events(300 * k)
	_shops(500 * k)
	_texts()
	print("=== Estrés: %d comprobaciones en %.1f s ===" % [checks, (Time.get_ticks_msec() - t0) / 1000.0])
	if fails.is_empty():
		print("=== Estrés: TODO OK ===")
	else:
		for key in fails:
			print("FALLO (%dx) %s\n    ej.: %s" % [fails[key].count, key, fails[key].example])
		print("=== Estrés: %d tipos de fallo ===" % fails.size())
	quit()


func _check(ok: bool, key: String, example := "") -> void:
	checks += 1
	if ok:
		return
	if not fails.has(key):
		fails[key] = {"count": 0, "example": example}
	fails[key].count += 1


# --- 1. Equipo y bolsa -------------------------------------------------------------------

## Estadísticas que debería tener el jugador: las base más lo equipado.
func _expected(base: Dictionary, p) -> Dictionary:
	var e = base.duplicate()
	for slot in p.equipment:
		for s in p.equipment[slot].stats:
			e[s] = float(e.get(s, 0.0)) + float(p.equipment[slot].stats[s])
	return e


func _actual(p) -> Dictionary:
	return {"power": p.power, "crit": p.crit_chance, "dodge": p.dodge, "max_hp": float(p.max_hp),
		"max_chakra": float(p.max_chakra), "chakra_regen": float(p.chakra_regen)}


func _gear(n: int) -> void:
	for run in n:
		var p = PlayerDB.create_player()
		var base = _actual(p)
		p.hp = rng.randi_range(1, p.max_hp)
		var max_hp_seen = p.hp
		for step in 60:
			var op = rng.randi_range(0, 5)
			match op:
				0:
					ItemDB.equip_keep_old(p, _random_item(rng.randi_range(0, 8)))
				1:
					ItemDB.stash(p, _random_item(rng.randi_range(0, 8)))
				2:
					if not p.bag.is_empty():
						ItemDB.equip_from_bag(p, rng.randi_range(0, p.bag.size() - 1))
				3:
					ItemDB.unequip_to_bag(p, ItemDB.SLOTS[rng.randi_range(0, 2)])
				4:
					if not p.bag.is_empty():
						p.bag.remove_at(rng.randi_range(0, p.bag.size() - 1))
				5:
					p.hp = rng.randi_range(1, p.max_hp)
			var exp = _expected(base, p)
			var act = _actual(p)
			for s in STAT_KEYS:
				_check(absf(float(exp[s]) - float(act[s])) < 0.001, "Equipo: la estadística %s no cuadra con lo equipado" % s,
					"esperado %s, tiene %s (op %d)" % [exp[s], act[s], op])
			_check(p.bag.size() <= ItemDB.BAG_SIZE, "Bolsa: más objetos que huecos", str(p.bag.size()))
			_check(p.hp >= 1 and p.hp <= p.max_hp, "Equipo: vida fuera de rango", "%d / %d" % [p.hp, p.max_hp])
			for slot in p.equipment:
				_check(String(p.equipment[slot].slot) == slot, "Equipo: objeto en la ranura equivocada", slot)
				for it in p.bag:
					_check(not is_same(it, p.equipment[slot]), "Equipo: el mismo objeto está equipado y en la bolsa", it.name)
			if op == 5:
				max_hp_seen = p.hp
		# Cura gratis: poner y quitar un objeto con vida máxima no debe subir la vida.
		var hp_item = {"base": "x", "slot": "armadura", "rarity": "raro", "name": "Prueba", "stats": {"max_hp": 20.0}}
		var q = PlayerDB.create_player()
		q.hp = 50
		for i in 5:
			ItemDB.equip(q, hp_item)
			ItemDB.unequip(q, "armadura")
		_check(q.hp <= 50, "Equipo: poner y quitar un objeto con vida máxima cura gratis",
			"50 de vida → %d tras 5 veces" % q.hp)


func _random_item(row: int) -> Dictionary:
	var r = ItemDB.RARITY_ORDER[rng.randi_range(0, 3)]
	return ItemDB.generate(row, rng, "", r)


# --- 2. Combates --------------------------------------------------------------------------

func _random_player():
	var p = PlayerDB.create_player()
	var ids = SkillDB.SKILLS.keys()
	ids.shuffle()
	for id in ids:
		if p.skills.size() >= rng.randi_range(4, SkillDB.MAX_SKILLS):
			break
		if not (id in p.skills) and SkillDB.SKILLS[id].get("pool", true):
			p.skills.append(id)
			p.skill_levels[id] = 1
	for id in p.skills:
		p.skill_levels[id] = rng.randi_range(1, SkillDB.MAX_LEVEL)
	for slot in ItemDB.SLOTS:
		if rng.randf() < 0.8:
			var it = _random_item(rng.randi_range(0, 8))
			while it.slot != slot:
				it = _random_item(rng.randi_range(0, 8))
			# A veces un efecto al azar de cualquier tipo para cubrirlos todos.
			if rng.randf() < 0.5:
				it["effect"] = ItemDB.roll_effect(slot, "epico", rng)
			ItemDB.equip(p, it)
	p.hp = rng.randi_range(maxi(1, p.max_hp / 4), p.max_hp)
	return p


func _combats(n: int) -> void:
	var kinds = ["combat", "combat", "elite", "boss", "event"]
	var stuck = 0
	for f in n:
		var p = _random_player()
		var row = rng.randi_range(0, 8)
		var kind = kinds[rng.randi_range(0, kinds.size() - 1)]
		var enemies: Array
		if kind == "event":
			enemies = [["lobo", "lobo"], ["renegado"], ["bandido", "bandido"]][rng.randi_range(0, 2)]
		else:
			enemies = EnemyDB.encounter_for(kind, row, rng).enemies
		var m = CombatManager.new()
		m.setup(p, enemies, row)
		var rounds = 0
		while not m.finished and rounds < 300:
			rounds += 1
			_combat_events(m.begin_player_turn(), m)
			_combat_state(m)
			if m.finished:
				break
			if m.player_can_act:
				var usable = p.skills.filter(func(id): return m.can_use(id) == "")
				_check(not usable.is_empty() or p.get_status("seal") > 0 or p.chakra < 0,
					"Combate: el jugador puede actuar pero no tiene ningún jutsu usable (ni Kunai)",
					"chakra %d, recargas %s, estados %s" % [p.chakra, str(p.cooldowns), str(p.statuses)])
				if usable.is_empty():
					usable = ["kunai"]
				var sid = usable[rng.randi_range(0, usable.size() - 1)]
				var target = null
				var pick = rng.randf()
				if pick < 0.8 and not m.alive_enemies().is_empty():
					var al = m.alive_enemies()
					target = al[rng.randi_range(0, al.size() - 1)]
				elif pick < 0.9:
					var dead = m.enemies.filter(func(e): return not e.alive())
					target = dead[0] if not dead.is_empty() else null
				var chakra_before = p.chakra
				var cost = m.cost_of(sid)
				_combat_events(m.player_use(sid, target), m)
				_check(p.chakra >= 0, "Combate: chakra negativo tras usar un jutsu", "%s: %d → %d" % [sid, chakra_before, p.chakra])
				_combat_state(m)
				if m.finished:
					break
			else:
				_check(p.get_status("stun") >= 0, "Combate: no puede actuar sin estar aturdido", str(p.statuses))
			_combat_events(m.run_enemy_phase(), m)
			_combat_state(m)
		if rounds >= 300:
			stuck += 1
		_check(m.finished, "Combate: no termina en 300 rondas", "%s piso %d contra %s" % [kind, row, str(enemies)])
		if m.finished:
			_check(m.won == p.alive(), "Combate: el resultado no coincide con quién sigue vivo",
				"won=%s vida jugador %d" % [m.won, p.hp])
			_check(not m.won or m.alive_enemies().is_empty(), "Combate: victoria con enemigos vivos", "")


func _combat_state(m) -> void:
	for c in [m.player] + m.enemies:
		_check(c.hp >= 0 and c.hp <= c.max_hp, "Combate: vida fuera de rango", "%s %d/%d" % [c.display_name, c.hp, c.max_hp])
		for k in c.statuses:
			_check(SkillDB.STATUSES.has(k), "Combate: estado desconocido", k)
			_check(int(c.statuses[k]) > 0, "Combate: estado con valor 0 o negativo guardado", "%s %s" % [k, c.statuses[k]])
		if not c.alive():
			continue
		_check(c.is_player or not c.intent.is_empty() or m.finished, "Combate: enemigo vivo sin intención al acabar la fase",
			c.display_name)
	var p = m.player
	_check(p.chakra >= 0 and p.chakra <= p.max_chakra, "Combate: chakra fuera de rango", "%d / %d" % [p.chakra, p.max_chakra])
	for k in p.cooldowns:
		_check(int(p.cooldowns[k]) >= 0, "Combate: recarga negativa", "%s %d" % [k, p.cooldowns[k]])
	_check(m.alive_enemies().size() <= CombatManager.MAX_ENEMIES, "Combate: más enemigos vivos que el máximo",
		str(m.alive_enemies().size()))


func _combat_events(evs: Array, m) -> void:
	for ev in evs:
		_check(ev.has("type"), "Combate: evento sin tipo", str(ev))
		match String(ev.get("type", "")):
			"log":
				var t = String(ev.text)
				_check(not ("%s" in t or "%d" in t or "{" in t), "Combate: texto del registro sin rellenar", t)
			"damage":
				_check(int(ev.amount) > 0, "Combate: daño de 0 o negativo mostrado", str(ev.amount))
			"heal":
				_check(int(ev.amount) > 0, "Combate: curación de 0 mostrada", str(ev.amount))
			"status":
				_check(SkillDB.STATUSES.has(ev.status), "Combate: estado sin datos para mostrarlo", str(ev.status))
		if ev.get("who") != null and ev.type in ["damage", "heal", "status", "death"]:
			_check(ev.who == m.player or ev.who in m.enemies, "Combate: evento sobre alguien que no está en el combate", ev.type)
	for e in m.enemies:
		if e.alive():
			var info = EnemyDB.intent_info(e)
			_check(info.is_empty() or (not "%" in String(info.text) and String(info.text) != ""),
				"Combate: intención sin texto", "%s %s" % [e.display_name, str(e.intent.get("id", ""))])


# --- 3. Eventos ---------------------------------------------------------------------------

func _edge_player(kind: int):
	var p = PlayerDB.create_player()
	match kind:
		1:   # vida al mínimo y sin ryō
			p.hp = 1
			p.gold = 0
		2:   # jutsus llenos y al máximo
			for id in SkillDB.SKILLS:
				if p.skills.size() >= SkillDB.MAX_SKILLS:
					break
				if not (id in p.skills) and SkillDB.SKILLS[id].get("pool", true):
					p.skills.append(id)
			for id in p.skills:
				p.skill_levels[id] = SkillDB.MAX_LEVEL
			p.gold = 999
		3:   # bolsa llena y todo equipado
			for slot in ItemDB.SLOTS:
				var it = _random_item(3)
				while it.slot != slot:
					it = _random_item(3)
				ItemDB.equip(p, it)
			for i in ItemDB.BAG_SIZE:
				ItemDB.stash(p, _random_item(3))
			p.gold = 30
		4:   # vida justo en el límite de algunos requisitos
			p.hp = 12
			p.gold = 25
	return p


func _events(n: int) -> void:
	for i in n:
		for ev_id in EventDB.EVENTS:
			var ev = EventDB.EVENTS[ev_id]
			for opt in ev.options:
				var p = _edge_player(rng.randi_range(0, 4))
				var reason = EventDB.option_blocked(opt, p)
				if reason != "":
					continue
				var o = EventDB.roll_outcome(opt, rng)
				var gold0 = p.gold
				var loot: Array = []
				var lines = EventDB.apply(o.effects, p, rng, rng.randi_range(0, 8), loot)
				_check(p.hp >= 1 and p.hp <= p.max_hp, "Evento: vida fuera de rango", "%s / %s" % [ev_id, opt.text])
				_check(p.gold >= 0, "Evento: ryō negativo", "%s / %s" % [ev_id, opt.text])
				if o.effects.has("gold") and int(o.effects.gold) < 0:
					_check(gold0 >= -int(o.effects.gold), "Evento: se puede pagar sin tener el dinero (falta el requisito)",
						"%s / %s con %d ryō" % [ev_id, opt.text, gold0])
				_check(p.skills.size() <= SkillDB.MAX_SKILLS, "Evento: más jutsus que el máximo", ev_id)
				for id in p.skills:
					_check(int(p.skill_levels.get(id, 0)) >= 1 and int(p.skill_levels[id]) <= SkillDB.MAX_LEVEL,
						"Evento: nivel de jutsu fuera de rango", "%s %s" % [id, p.skill_levels.get(id)])
				if o.effects.get("learn", 0) > 0:
					_check(lines.size() > 0, "Evento: aprender un jutsu no dice cuál", ev_id)
				for l in lines:
					var ls = String(l)
					_check(not ("%d" in ls or "%s" in ls or "%+d" in ls or "{" in ls), "Evento: línea de resumen sin rellenar", ls)
				for opt_text in [opt.text, opt.get("hint", ""), o.text]:
					_check(String(opt_text) != "", "Evento: texto vacío", ev_id)


# --- 4. Tienda ----------------------------------------------------------------------------

func _shops(n: int) -> void:
	var run = RunState.new()
	for i in n:
		var p = _edge_player(rng.randi_range(0, 4))
		p.gold += rng.randi_range(0, 300)
		run.player = p
		run.rng = rng
		var row = rng.randi_range(0, 8)
		var shop = ShopDB.generate(p, row, rng)
		_check(shop.filter(func(it): return it.type == "skill").size() == 3, "Tienda: no ofrece 3 jutsus", str(p.skills.size()))
		var ids = shop.filter(func(it): return it.type == "skill").map(func(it): return it.id)
		for id in ids:
			_check(not (id in p.skills), "Tienda: ofrece un jutsu que ya tienes", id)
			_check(ids.count(id) == 1, "Tienda: jutsu repetido en el surtido", id)
		for attempt in 8:
			var it = shop[rng.randi_range(0, shop.size() - 1)]
			var reason = ShopDB.blocked(it, p)
			if reason != "":
				continue
			var skill_id = ""
			if it.type == "train":
				var tr = SkillDB.trainable(p)
				_check(not tr.is_empty(), "Tienda: entrenar disponible sin nada que mejorar", "")
				skill_id = tr[0] if not tr.is_empty() else ""
			elif it.type == "forget":
				var fg = ShopDB.forgettable(p)
				skill_id = fg[rng.randi_range(0, fg.size() - 1)]
			var gold0 = p.gold
			run.buy(it, skill_id)
			_check(p.gold >= 0, "Tienda: ryō negativo tras comprar", "%s a %d con %d" % [it.type, it.price, gold0])
			_check(it.sold, "Tienda: el artículo no queda vendido", it.type)
			_check(ShopDB.blocked(it, p) != "", "Tienda: se puede comprar dos veces", it.type)
			_check(p.skills.size() <= SkillDB.MAX_SKILLS and p.skills.size() >= ShopDB.MIN_SKILLS,
				"Tienda: número de jutsus fuera de rango", "%d tras %s" % [p.skills.size(), it.type])
			for k in ShopDB.KEEP:
				_check(k in p.skills, "Tienda: se olvidó un jutsu básico", k)
			for id in p.skills:
				_check(int(p.skill_levels.get(id, 0)) <= SkillDB.MAX_LEVEL, "Tienda: nivel por encima del máximo", id)
			_check(p.bag.size() <= ItemDB.BAG_SIZE, "Tienda: la bolsa se pasa del máximo", str(p.bag.size()))
	run.free()


# --- 5. Textos ----------------------------------------------------------------------------

func _texts() -> void:
	for id in ItemDB.EFFECTS:
		var e = ItemDB.EFFECTS[id]
		for param in e.get("params", [""]):
			var fx = {"id": id, "param": param, "value": float(e.get("base", 1))}
			var t = ItemDB.effect_text({"effect": fx})
			_check(t != "" and not "{" in t, "Textos: efecto sin rellenar", "%s(%s): %s" % [id, param, t])
	for lid in ItemDB.LEGENDARIES:
		var it = ItemDB.legendary(lid)
		_check(it.has("effect") and ItemDB.effect_text(it) != "", "Textos: legendario sin efecto", lid)
		_check(ItemDB.EFFECTS.has(it.effect.id), "Textos: legendario con efecto inexistente", lid)
		var slot_ok = it.slot in ItemDB.EFFECTS[it.effect.id].slots
		_check(slot_ok, "Datos: legendario con un efecto que no es de su ranura", "%s (%s): %s" % [lid, it.slot, it.effect.id])
	for id in EnemyDB.ENEMIES:
		var e = EnemyDB.create(id, 4)
		for mv in e.moves:
			e.intent = mv
			var info = EnemyDB.intent_info(e)
			_check(info.text != "" and not "%" in info.text, "Textos: intención vacía", "%s/%s" % [id, mv.id])
			for k in mv.get("apply", {}):
				_check(SkillDB.STATUSES.has(k), "Datos: movimiento aplica un estado desconocido", "%s/%s: %s" % [id, mv.id, k])
			if mv.has("then"):
				_check(not e.move_by_id(mv.then).is_empty(), "Datos: movimiento forzado inexistente", "%s/%s" % [id, mv.then])
			if mv.has("summon"):
				_check(EnemyDB.ENEMIES.has(mv.summon), "Datos: invoca a un enemigo inexistente", mv.summon)
	for id in SkillDB.SKILLS:
		var s = SkillDB.SKILLS[id]
		for k in s.get("apply", {}):
			_check(SkillDB.STATUSES.has(k), "Datos: jutsu aplica un estado desconocido", "%s: %s" % [id, k])
		_check(SkillDB.ELEMENTS.has(s.get("element", "neutral")), "Datos: jutsu con elemento desconocido", id)
	for k in SkillDB.STATUSES:
		var st = SkillDB.STATUSES[k]
		for f in ["name", "short", "color", "desc"]:
			_check(st.has(f), "Datos: estado sin campo %s" % f, k)
