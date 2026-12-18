extends RefCounted
## Enemigos, sus movimientos y los encuentros de una incursión.
##
## Cada movimiento usa los mismos campos que un jutsu (ver skill_db.gd) más:
##   intent      lo que se muestra sobre su cabeza: attack, debuff, defend, buff, summon, charge
##   weight      probabilidad relativa de elegirlo (0 = solo si se fuerza con "then")
##   no_repeat   no lo usa dos turnos seguidos
##   cond        ally_hurt (algún aliado herido) | few_allies (hay hueco para invocar)
##   then        movimiento forzado para el turno siguiente
##   summon      id del enemigo que invoca

const Combatant = preload("res://scripts/combat/combatant.gd")
const SkillDB = preload("res://scripts/data/skill_db.gd")

## Cuánto crecen los enemigos comunes por cada fila del mapa (0 = primera).
const HP_PER_FLOOR := 0.035
const POWER_PER_FLOOR := 0.02
## Desde la fila LATE_FROM crecen más deprisa: los primeros pisos sirven para aprender.
const LATE_FROM := 3
const LATE_HP := 0.11
const LATE_POWER := 0.07
## Multiplicadores del élite y del jefe sobre sus valores base.
const ELITE_HP := 1.2
const ELITE_POWER := 1.1
const BOSS_HP := 1.25
const BOSS_POWER := 1.15

const ENEMIES = {
	"bandido": {"name": "Bandido rōnin", "hp": 44, "dodge": 0.05, "crit": 0.08, "look": "ronin", "color": "8a6b4e",
		"moves": [
			{"id": "tajo", "name": "Tajo", "intent": "attack", "weight": 3, "power": 7, "target": "enemy", "melee": true},
			{"id": "corte", "name": "Corte profundo", "intent": "attack", "weight": 2, "power": 5, "target": "enemy",
				"melee": true, "apply": {"bleed": 2}},
		]},
	"renegado": {"name": "Ninja renegado", "hp": 38, "dodge": 0.15, "crit": 0.12, "look": "ninja", "color": "4b5a7a",
		"moves": [
			{"id": "lluvia", "name": "Lluvia de kunai", "intent": "attack", "weight": 3, "power": 6, "target": "enemy"},
			{"id": "humo", "name": "Bomba de humo", "intent": "debuff", "weight": 1, "no_repeat": true, "target": "enemy",
				"apply": {"weak": 2}, "self_apply": {"guard": 1}},
		]},
	"monje": {"name": "Monje del sello", "hp": 48, "dodge": 0.03, "crit": 0.05, "look": "monk", "color": "a3473f",
		"moves": [
			{"id": "sello", "name": "Sello de chakra", "intent": "debuff", "weight": 2, "no_repeat": true, "power": 3,
				"target": "enemy", "element": "sombra", "apply": {"seal": 1}},
			{"id": "baston", "name": "Bastonazo", "intent": "attack", "weight": 2, "power": 7, "target": "enemy", "melee": true},
			{"id": "plegaria", "name": "Plegaria", "intent": "buff", "weight": 2, "no_repeat": true, "cond": "ally_hurt",
				"target": "allies", "heal": 12, "element": "agua"},
		]},
	"lobo": {"name": "Lobo sombrío", "hp": 30, "dodge": 0.12, "crit": 0.1, "look": "wolf", "color": "3d3a52",
		"moves": [
			{"id": "mordida", "name": "Mordida", "intent": "attack", "weight": 3, "power": 6, "target": "enemy",
				"melee": true, "apply": {"bleed": 1}},
			{"id": "desgarrar", "name": "Desgarrar", "intent": "attack", "weight": 1, "power": 9, "target": "enemy", "melee": true},
		]},
	"samurai": {"name": "Samurái de hierro", "elite": true, "hp": 140, "dodge": 0.02, "crit": 0.1, "look": "samurai",
		"color": "6e7480",
		"moves": [
			{"id": "iaido", "name": "Corte iaido", "intent": "attack", "weight": 2, "power": 15, "target": "enemy", "melee": true},
			{"id": "postura", "name": "Postura de hierro", "intent": "defend", "weight": 1, "no_repeat": true, "target": "self",
				"self_apply": {"guard": 2}},
			{"id": "guarda", "name": "Golpe de guarda", "intent": "attack", "weight": 1, "no_repeat": true, "power": 9,
				"target": "enemy", "melee": true, "stun_chance": 0.4},
		]},
	"oni": {"name": "Kurogane, el Oni", "boss": true, "stun_immune": true, "enrage": true, "hp": 170, "dodge": 0.0,
		"crit": 0.08, "look": "oni", "color": "8c2f39",
		"moves": [
			{"id": "aplastar", "name": "Aplastar", "intent": "attack", "weight": 3, "power": 12, "target": "enemy", "melee": true},
			{"id": "rugido", "name": "Rugido infernal", "intent": "debuff", "weight": 1, "no_repeat": true, "target": "enemy",
				"element": "fuego", "apply": {"weak": 2}, "self_apply": {"guard": 1}},
			{"id": "invocar", "name": "Invocar lobo", "intent": "summon", "weight": 1, "no_repeat": true, "cond": "few_allies",
				"target": "self", "summon": "lobo"},
			{"id": "preparar", "name": "Concentra su furia", "intent": "charge", "weight": 1, "no_repeat": true,
				"target": "self", "then": "golpe_oni"},
			{"id": "golpe_oni", "name": "Golpe del Oni", "intent": "attack", "weight": 0, "power": 28, "target": "enemy",
				"melee": true, "element": "fuego", "apply": {"burn": 3}},
		]},
	"muneco": {"name": "Muñeco de entrenamiento", "dummy": true, "hp": 999, "dodge": 0.0, "crit": 0.0,
		"look": "dummy", "color": "c9a46a",
		"moves": [
			{"id": "quieto", "name": "Quieto", "intent": "wait", "weight": 1, "target": "self"},
		]},
}

## Muñeco del dojo (solo en el modo entrenamiento: no ataca y no cae; ver CombatManager.training).
const DUMMY := "muneco"

## Grupos de enemigos según la dificultad. El mapa elige uno al azar al entrar en cada nodo.
const POOLS = {
	"easy": [["lobo", "bandido"], ["renegado", "lobo"], ["bandido", "bandido"]],
	"mid": [["renegado", "monje"], ["bandido", "lobo", "lobo"], ["monje", "bandido"],
		["bandido", "renegado"], ["monje", "renegado", "lobo"]],
	"hard": [["monje", "renegado", "bandido"], ["renegado", "monje"], ["bandido", "monje"],
		["bandido", "monje", "lobo"], ["renegado", "bandido", "lobo"]],
	"elite": [["samurai"]],
	"boss": [["oni"]],
}

const INTENT_COLORS = {
	"attack": "e0525f", "debuff": "b36bd6", "defend": "4a8fd9",
	"buff": "4ab38a", "summon": "d39a45", "charge": "ff5a2a", "wait": "8a8f9e",
}


static func create(id: String, floor_idx: int):
	var d = ENEMIES[id]
	var c = Combatant.new()
	c.id = id
	c.display_name = d.name
	c.look = d.look
	c.color = Color(d.color)
	# El jefe es fijo. Los comunes escalan con el piso; el élite, desde su primer piso posible.
	var hp_k := 0.0
	var pow_k := 0.0
	var hp_m := 1.0
	var pow_m := 1.0
	var late = maxi(0, floor_idx - LATE_FROM + 1)
	if d.get("elite", false):
		hp_k = 0.06 * maxi(0, floor_idx - 3)
		pow_k = 0.03 * maxi(0, floor_idx - 3)
		hp_m = ELITE_HP
		pow_m = ELITE_POWER
	elif d.get("boss", false):
		hp_m = BOSS_HP
		pow_m = BOSS_POWER
	elif not d.get("dummy", false):
		hp_k = HP_PER_FLOOR * floor_idx + LATE_HP * late
		pow_k = POWER_PER_FLOOR * floor_idx + LATE_POWER * late
	c.max_hp = int(round(d.hp * (1.0 + hp_k) * hp_m))
	c.hp = c.max_hp
	c.power = (1.0 + pow_k) * pow_m
	c.dodge = d.get("dodge", 0.05)
	c.crit_chance = d.get("crit", 0.08)
	c.is_boss = d.get("boss", false)
	c.is_elite = d.get("elite", false)
	c.stun_immune = d.get("stun_immune", false)
	c.can_enrage = d.get("enrage", false)
	c.moves = d.moves
	return c


## Encuentro para un nodo del mapa: tipo (combat/elite/boss) y fila (0 = primera).
static func encounter_for(kind: String, row: int, rng: RandomNumberGenerator) -> Dictionary:
	var tier = kind
	if kind == "combat":
		tier = "easy" if row <= 1 else ("mid" if row <= 4 else "hard")
	var pool: Array = POOLS[tier]
	return {"kind": kind, "enemies": pool[rng.randi_range(0, pool.size() - 1)].duplicate()}


## Texto y color de la intención que se muestra sobre el enemigo.
static func intent_info(e) -> Dictionary:
	var m = e.intent
	if m == null or m.is_empty():
		return {}
	var kind = String(m.get("intent", "attack"))
	var text = ""
	match kind:
		"attack":
			var weak = 0.75 if e.get_status("weak") > 0 else 1.0
			text = TranslationServer.translate("Ataque %d") % int(round(float(m.get("power", 0)) * e.power * weak))
			if m.has("apply"):
				var names: Array = []
				for k in m.apply:
					names.append(TranslationServer.translate(SkillDB.STATUSES[k].name))
				text += " + " + ", ".join(names)
			if m.has("stun_chance"):
				text += " + " + TranslationServer.translate("Aturdir?")
		"debuff":
			text = TranslationServer.translate("Maldición")
		"defend":
			text = TranslationServer.translate("Defensa")
		"buff":
			text = TranslationServer.translate("Apoyo")
		"summon":
			text = TranslationServer.translate("Invocación")
		"charge":
			text = TranslationServer.translate("¡Cargando golpe!")
		"wait":
			text = TranslationServer.translate("No ataca")
	return {"text": text, "kind": kind, "color": INTENT_COLORS.get(kind, "ffffff"), "move": m.name}
