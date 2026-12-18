extends RefCounted
## Lógica pura del combate por turnos, sin interfaz.
## Cada acción devuelve una lista de "eventos" (diccionarios) que la interfaz
## anima en orden. Así la lógica se puede probar sin abrir el juego (tests/sim_combat.gd).
##
## Orden de una ronda:
##   1. begin_player_turn(): recargas -1, +chakra, daño de estados, ¿aturdido?
##   2. player_use(jutsu, objetivo)
##   3. run_enemy_phase(): cada enemigo vivo hace su intención; luego eligen la siguiente.

const SkillDB = preload("res://scripts/data/skill_db.gd")
const EnemyDB = preload("res://scripts/data/enemy_db.gd")

const MAX_ENEMIES := 3
const ENRAGE_AT := 0.4       # el jefe entra en furia con esta fracción de vida
const ENRAGE_POWER := 1.2    # multiplicador de daño en furia

var player
var enemies: Array = []
var floor_idx := 0
var turn := 1
var finished := false
var won := false
var kills := 0
var player_can_act := true
var rng := RandomNumberGenerator.new()
## Si es >= 0, el combate usa este azar fijo (la incursión guardada lo repite igual al continuar).
var fixed_seed := -1
var _events: Array = []
## Efectos del equipo del jugador: [{"id", "param", "value", "item"}]
var _fx: Array = []
var _free_jutsu := false   # efecto first_free aún sin gastar
var _opening_done := false
var enemy_mods: Dictionary = {}
## Modo entrenamiento (dojo): los muñecos no actúan, no caen y recuperan la vida cada turno.
var training := false


## mods: dificultad extra de la incursión (VillageDB.run_mods): enemy_hp, enemy_power.
func setup(p, enemy_ids: Array, p_floor: int, mods := {}) -> void:
	if fixed_seed >= 0:
		rng.seed = fixed_seed
	else:
		rng.randomize()
	enemy_mods = mods
	player = p
	floor_idx = p_floor
	player.reset_for_combat()
	for slot in player.equipment:
		var it: Dictionary = player.equipment[slot]
		if it.has("effect"):
			var fx: Dictionary = it.effect.duplicate()
			fx["item"] = it.name
			_fx.append(fx)
	_free_jutsu = fx_total("first_free") > 0
	for id in enemy_ids:
		enemies.append(_spawn(id))
	for e in enemies:
		_choose_intent(e)


## Crea un enemigo aplicando la dificultad extra de la incursión.
func _spawn(id: String):
	var e = EnemyDB.create(id, floor_idx)
	var hp_k = float(enemy_mods.get("enemy_hp", 0.0))
	if hp_k != 0.0:
		e.max_hp = maxi(1, int(round(e.max_hp * (1.0 + hp_k))))
		e.hp = e.max_hp
	e.power *= 1.0 + float(enemy_mods.get("enemy_power", 0.0))
	return e


func alive_enemies() -> Array:
	return enemies.filter(func(e): return e.alive())


## Suma de los valores de un efecto del equipo (param "" = cualquiera).
func fx_total(id: String, param := "") -> float:
	var total := 0.0
	for fx in _fx:
		if fx.id == id and (param == "" or fx.param == param):
			total += float(fx.value)
	return total


func _fx_item(id: String) -> String:
	for fx in _fx:
		if fx.id == id:
			return tr(fx.item)
	return ""


## Coste real de un jutsu para el jugador ahora mismo.
func cost_of(skill_id: String) -> int:
	var s = SkillDB.SKILLS[skill_id]
	if _free_jutsu and s.cost > 0:
		return 0
	return int(s.cost)


# --- Turno del jugador -------------------------------------------------------

func begin_player_turn() -> Array:
	_events = []
	for k in player.cooldowns.keys():
		player.cooldowns[k] = maxi(0, int(player.cooldowns[k]) - 1)
	player.chakra = mini(player.max_chakra, player.chakra + player.chakra_regen)
	if training:
		for e in enemies:
			e.hp = e.max_hp
	player_can_act = _start_turn(player)
	if not _opening_done:
		_opening_done = true
		if fx_total("start_guard") > 0 and player.alive():
			_log(tr("%s te protege.") % _fx_item("start_guard"))
			_apply(player, "guard", 1)
		if _free_jutsu:
			_log(tr("%s: tu primer jutsu no cuesta chakra.") % _fx_item("first_free"))
	if not player_can_act and player.alive():
		_end_turn(player)
	_check_end()
	return _flush()


## Devuelve "" si el jutsu se puede usar, o el motivo por el que no.
func can_use(skill_id: String) -> String:
	if finished:
		return tr("El combate terminó")
	var s = SkillDB.SKILLS[skill_id]
	var cd = int(player.cooldowns.get(skill_id, 0))
	if cd > 0:
		return tr("En recarga (%d)") % cd
	if s.cost > 0 and player.get_status("seal") > 0:
		return tr("Chakra sellado")
	if player.chakra < cost_of(skill_id):
		return tr("Chakra insuficiente")
	return ""


func player_use(skill_id: String, target) -> Array:
	_events = []
	var s = SkillDB.SKILLS[skill_id]
	var lvl = int(player.skill_levels.get(skill_id, 1))
	var cost = cost_of(skill_id)
	if cost < s.cost:
		_free_jutsu = false
		_log(tr("¡%s: %s sin gastar chakra!") % [_fx_item("first_free"), tr(s.name)])
	player.chakra -= cost
	if s.cd > 0:
		player.cooldowns[skill_id] = s.cd + 1
	_execute(player, s, lvl, target)
	var elem_gain = int(fx_total("element_chakra", String(s.element)))
	if elem_gain > 0 and player.alive():
		_gain_chakra(player, elem_gain)
	if player.alive():
		_end_turn(player)
	_check_end()
	return _flush()


# --- Turno enemigo -----------------------------------------------------------

func run_enemy_phase() -> Array:
	_events = []
	for e in enemies.duplicate():
		if finished:
			break
		if not e.alive():
			continue
		if _start_turn(e) and not training:
			_enemy_act(e)
		if e.alive():
			_end_turn(e)
		_check_end()
	if not finished:
		for e in alive_enemies():
			_choose_intent(e)
		turn += 1
	return _flush()


func _enemy_act(e) -> void:
	var m = e.intent
	if m.is_empty():
		_choose_intent(e)
		m = e.intent
	e.last_move = m.id
	_execute(e, m, 1, player)
	if m.has("then"):
		e.next_forced = m.then
	if m.has("summon"):
		if alive_enemies().size() < MAX_ENEMIES:
			var s = _spawn(m.summon)
			_choose_intent(s)
			enemies.append(s)
			_events.append({"type": "summon", "who": s})
			_log(tr("¡Aparece %s!") % _name(s))
	e.intent = {}


func _choose_intent(e) -> void:
	if e.next_forced != "":
		e.intent = e.move_by_id(e.next_forced)
		e.next_forced = ""
		return
	var options: Array = []
	for m in e.moves:
		if float(m.get("weight", 0)) <= 0.0:
			continue
		if m.get("no_repeat", false) and e.last_move == m.id:
			continue
		if m.has("cond") and not _cond_ok(e, m.cond):
			continue
		options.append(m)
	if options.is_empty():
		e.intent = e.moves[0]
		return
	var total = 0.0
	for m in options:
		total += float(m.weight)
	var r = rng.randf() * total
	for m in options:
		r -= float(m.weight)
		if r <= 0.0:
			e.intent = m
			return
	e.intent = options.back()


func _cond_ok(e, cond: String) -> bool:
	match cond:
		"ally_hurt":
			for a in alive_enemies():
				if a.hp < a.max_hp * 0.7:
					return true
			return false
		"few_allies":
			# Como mucho un aliado invocado a la vez.
			return alive_enemies().size() < 2
	return true


# --- Reglas comunes ----------------------------------------------------------

## Inicio de turno: daño por estados, la guardia baja, ¿aturdido? Devuelve si puede actuar.
func _start_turn(c) -> bool:
	# Los efectos de equipo del jugador refuerzan sus estados sobre los enemigos
	var burn_bonus = 0 if c.is_player else int(fx_total("dot_bonus", "burn"))
	var bleed_bonus = 0 if c.is_player else int(fx_total("dot_bonus", "bleed"))
	var burn = c.get_status("burn")
	if burn > 0:
		_dot(c, burn * (2 + burn_bonus), "burn")
		c.add_status("burn", -1)
	var bleed = c.get_status("bleed")
	if bleed > 0 and c.alive():
		_dot(c, bleed * (1 + bleed_bonus), "bleed")
		c.add_status("bleed", -1)
	if c.get_status("guard") > 0:
		c.add_status("guard", -1)
	if not c.alive():
		return false
	if c.get_status("stun") > 0:
		c.add_status("stun", -1)
		_events.append({"type": "stunned", "who": c})
		_log(tr("%s está aturdido y pierde el turno.") % _name(c))
		return false
	return true


func _end_turn(c) -> void:
	for k in ["weak", "seal"]:
		if c.get_status(k) > 0:
			c.add_status(k, -1)


func _execute(user, s: Dictionary, lvl: int, target) -> void:
	var mult = 1.0 + 0.3 * (lvl - 1)
	var target_kind = String(s.get("target", "enemy"))
	var targets: Array = []
	match target_kind:
		"enemy":
			var opp = _opponents(user)
			if opp.is_empty():
				return
			if target != null and target in opp:
				targets = [target]
			else:
				targets = [opp[0]]
		"all_enemies":
			targets = _opponents(user)
		"allies":
			targets = _allies(user)
		_:
			targets = [user]

	var hostile = target_kind in ["enemy", "all_enemies"]
	var special = String(s.get("special", ""))
	# Efectos de equipo que dependen del jutsu (solo el jugador lleva equipo)
	var gear_mult := 1.0
	if user.is_player:
		gear_mult += fx_total("element_dmg", String(s.get("element", "")))
		if s.get("melee", false):
			gear_mult += fx_total("melee_dmg")
		if target_kind == "all_enemies":
			gear_mult += fx_total("aoe_dmg")
	_log(tr("%s usa [b]%s[/b].") % [_name(user), tr(s.name)])
	_events.append({
		"type": "action", "who": user, "skill": s.name,
		"element": s.get("element", "neutral"), "targets": targets,
		"melee": bool(s.get("melee", false)), "support": not hostile,
	})

	for t in targets:
		if hostile:
			var landed = true
			if s.get("power", 0) > 0:
				var base = float(s.power) * mult * gear_mult
				if user.is_player:
					for st in ["burn", "bleed"]:
						if t.get_status(st) > 0:
							base *= 1.0 + fx_total("vs_status", st)
				if special == "bonus_vs_bleed" and t.get_status("bleed") > 0:
					base *= 2.0
					_log(tr("¡El rayo aprovecha el sangrado!"))
				if special == "bonus_vs_weak" and t.get_status("weak") > 0:
					base *= 2.0
					_log(tr("¡El rayo atraviesa al debilitado!"))
				if special == "execute" and t.hp < t.max_hp * 0.3:
					base *= 2.5
					_log(tr("¡Ejecución!"))
				if special == "detonate_burn" and t.get_status("burn") > 0:
					base += t.get_status("burn") * 6
					t.statuses.erase("burn")
					_log(tr("¡Las quemaduras detonan!"))
				landed = _hit(user, t, base)
			if landed and t.alive():
				var apply = s.get("apply", {})
				for k in apply:
					var amount = int(apply[k])
					if k in ["burn", "bleed"]:
						amount += lvl - 1
						if user.is_player:
							amount += int(fx_total("extra_status", k))
					_apply(t, k, amount)
				if s.has("stun_chance") and rng.randf() < float(s.stun_chance):
					_apply(t, "stun", 1)
			if landed and s.has("heal"):
				# Jutsu de ataque que además cura a quien lo usa (Llama devoradora)
				var heal_mult = 1.0 + (fx_total("heal_bonus") if user.is_player else 0.0)
				var drained = user.heal(int(round(float(s.heal) * mult * heal_mult)))
				if drained > 0:
					_events.append({"type": "heal", "who": user, "amount": drained})
					_log(tr("%s recupera [color=#7fe0a0]%d[/color] de vida.") % [_name(user), drained])
		elif s.has("heal"):
			var heal_mult = 1.0 + (fx_total("heal_bonus") if user.is_player else 0.0)
			var healed = t.heal(int(round(float(s.heal) * mult * heal_mult)))
			if healed > 0:
				_events.append({"type": "heal", "who": t, "amount": healed})
				_log(tr("%s recupera [color=#7fe0a0]%d[/color] de vida.") % [_name(t), healed])

	# Efectos sobre quien lo usa
	if s.has("chakra_gain") and user.max_chakra > 0:
		var bonus = int(fx_total("meditate_bonus")) if user.is_player else 0
		_gain_chakra(user, int(s.chakra_gain) + bonus)
	var self_apply = s.get("self_apply", {})
	for k in self_apply:
		_apply(user, k, int(self_apply[k]))
	if special == "cleanse":
		for k in ["burn", "bleed", "weak", "seal"]:
			user.statuses.erase(k)
		_log(tr("%s se purifica.") % _name(user))
	if special == "spread_burn":
		var opp = _opponents(user)
		var max_burn = 0
		for o in opp:
			max_burn = maxi(max_burn, o.get_status("burn"))
		if max_burn > 0:
			_log(tr("¡El viento propaga las llamas!"))
			for o in opp:
				_apply(o, "burn", int(ceil(max_burn / 2.0)))


func _hit(attacker, t, base: float) -> bool:
	if rng.randf() < t.dodge:
		_events.append({"type": "miss", "who": t})
		_log(tr("%s esquiva el ataque.") % _name(t))
		return false
	var dmg = base * attacker.power
	if attacker.get_status("weak") > 0:
		dmg *= 0.75
	var marked = t.get_status("mark") > 0
	if marked:
		dmg *= 1.6
		t.statuses.erase("mark")
	var crit = rng.randf() < attacker.crit_chance
	if crit:
		dmg *= 1.5
	if t.get_status("guard") > 0:
		dmg *= 0.5
	var final = maxi(1, int(round(dmg)))
	t.take_damage(final)
	_events.append({"type": "damage", "who": t, "amount": final, "crit": crit, "kind": "hit"})
	_log(tr("%s recibe [color=#ff8080]%d[/color] de daño%s.") % [_name(t), final, " " + tr("(¡crítico!)") if crit else ""])
	_after_damage(t)
	if crit and attacker.is_player and t.alive() and fx_total("crit_mark") > 0:
		_apply(t, "mark", 1)
	return true


func _gain_chakra(c, amount: int) -> void:
	var gain = mini(amount, c.max_chakra - c.chakra)
	if gain <= 0:
		return
	c.chakra += gain
	_events.append({"type": "chakra", "who": c, "amount": gain})


func _dot(c, amount: int, kind: String) -> void:
	c.take_damage(amount)
	_events.append({"type": "damage", "who": c, "amount": amount, "crit": false, "kind": kind})
	_log(tr("%s sufre %d por %s.") % [_name(c), amount, tr(SkillDB.STATUSES[kind].name)])
	_after_damage(c)


func _after_damage(c) -> void:
	if training and not c.is_player:
		c.hp = maxi(1, c.hp)   # el muñeco no cae
		return
	if not c.alive():
		_events.append({"type": "death", "who": c})
		_log("[color=#a0a0a0]%s[/color]" % (tr("%s cae.") % tr(c.display_name)))
		if not c.is_player:
			kills += 1
			_on_kill()
		return
	if c.can_enrage and not c.enraged and c.hp <= c.max_hp * ENRAGE_AT:
		c.enraged = true
		c.power *= ENRAGE_POWER
		_events.append({"type": "enrage", "who": c})
		_log("[color=#ff5050]%s[/color]" % (tr("¡%s entra en furia! Su daño aumenta.") % tr(c.display_name)))


## Efectos de equipo al derrotar a un enemigo.
func _on_kill() -> void:
	if not player.alive():
		return
	var hp = int(fx_total("kill_heal"))
	if hp > 0:
		var healed = player.heal(hp)
		if healed > 0:
			_events.append({"type": "heal", "who": player, "amount": healed})
			_log(tr("%s: recuperas [color=#7fe0a0]%d[/color] de vida.") % [_fx_item("kill_heal"), healed])
	var ch = int(fx_total("kill_chakra"))
	if ch > 0:
		_gain_chakra(player, ch)


func _apply(t, key: String, amount: int) -> void:
	if not t.alive() or amount <= 0:
		return
	if key == "stun" and t.stun_immune:
		_events.append({"type": "resist", "who": t})
		_log(tr("%s resiste el aturdimiento.") % _name(t))
		return
	match key:
		"stun", "mark":
			t.statuses[key] = 1
		"guard":
			t.statuses[key] = maxi(t.get_status(key), amount)
		_:
			t.add_status(key, amount)
	_events.append({"type": "status", "who": t, "status": key, "amount": amount})
	var info = SkillDB.STATUSES[key]
	_log("%s: [color=#%s]%s[/color] x%d." % [_name(t), info.color, tr(info.name), amount])


func _check_end() -> void:
	if finished:
		return
	if not player.alive():
		finished = true
		won = false
		_log("[color=#ff5050]%s[/color]" % tr("Has caído..."))
	elif alive_enemies().is_empty():
		finished = true
		won = true
		_log("[color=#ffd84a]%s[/color]" % tr("¡Victoria!"))


func _opponents(c) -> Array:
	if c.is_player:
		return alive_enemies()
	return [player] if player.alive() else []


func _allies(c) -> Array:
	if c.is_player:
		return [player]
	return alive_enemies()


func _name(c) -> String:
	var col = "7fc8ff" if c.is_player else "ff9a8a"
	return "[color=#%s]%s[/color]" % [col, tr(c.display_name)]


func _log(text: String) -> void:
	_events.append({"type": "log", "text": text})


func _flush() -> Array:
	var out = _events
	_events = []
	return out
