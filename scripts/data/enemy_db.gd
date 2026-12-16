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
	"oni": {"name": "Kurogane, el Oni", "boss": true, "stun_immune": true, "enrage": true, "hp": 220, "dodge": 0.0,
		"crit": 0.08, "look": "oni", "color": "8c2f39",
		"moves": [
			{"id": "aplastar", "name": "Aplastar", "intent": "attack", "weight": 3, "power": 14, "target": "enemy", "melee": true},
			{"id": "rugido", "name": "Rugido infernal", "intent": "debuff", "weight": 1, "no_repeat": true, "target": "enemy",
				"element": "fuego", "apply": {"weak": 2}, "self_apply": {"guard": 1}},
			{"id": "invocar", "name": "Invocar lobo", "intent": "summon", "weight": 1, "no_repeat": true, "cond": "few_allies",
				"target": "self", "summon": "lobo"},
			{"id": "preparar", "name": "Concentra su furia", "intent": "charge", "weight": 1, "no_repeat": true,
				"target": "self", "then": "golpe_oni"},
			{"id": "golpe_oni", "name": "Golpe del Oni", "intent": "attack", "weight": 0, "power": 32, "target": "enemy",
				"melee": true, "element": "fuego", "apply": {"burn": 3}},
		]},
}

## Secuencia de la incursión. En cada paso se elige un grupo al azar de su "pool".
const ENCOUNTERS = [
	{"kind": "combat", "pool": [["lobo", "bandido"], ["renegado", "lobo"], ["bandido", "bandido"]]},
	{"kind": "combat", "pool": [["renegado", "monje"], ["bandido", "lobo", "lobo"], ["monje", "bandido"]]},
	{"kind": "combat", "pool": [["bandido", "renegado", "lobo"], ["monje", "renegado", "lobo"]]},
	{"kind": "elite", "pool": [["samurai"]]},
	{"kind": "combat", "pool": [["monje", "renegado", "bandido"], ["renegado", "renegado", "monje"]]},
	{"kind": "combat", "pool": [["bandido", "monje", "lobo"], ["renegado", "bandido", "lobo"]]},
	{"kind": "boss", "pool": [["oni"]]},
]

const INTENT_COLORS = {
	"attack": "e0525f", "debuff": "b36bd6", "defend": "4a8fd9",
	"buff": "4ab38a", "summon": "d39a45", "charge": "ff5a2a",
}


static func create(id: String, floor_idx: int):
	var d = ENEMIES[id]
	var c = Combatant.new()
	c.id = id
	c.display_name = d.name
	c.look = d.look
	c.color = Color(d.color)
	# Élites y jefes tienen vida fija; los comunes escalan con el piso.
	var scaling = 0 if (d.get("boss", false) or d.get("elite", false)) else floor_idx
	c.max_hp = int(round(d.hp * (1.0 + 0.05 * scaling)))
	c.hp = c.max_hp
	c.power = 1.0 + 0.03 * scaling
	c.dodge = d.get("dodge", 0.05)
	c.crit_chance = d.get("crit", 0.08)
	c.is_boss = d.get("boss", false)
	c.is_elite = d.get("elite", false)
	c.stun_immune = d.get("stun_immune", false)
	c.can_enrage = d.get("enrage", false)
	c.moves = d.moves
	return c


static func generate_run(rng: RandomNumberGenerator) -> Array:
	var out: Array = []
	for step in ENCOUNTERS:
		var pool = step.pool
		var pick = pool[rng.randi_range(0, pool.size() - 1)]
		out.append({"kind": step.kind, "enemies": pick.duplicate()})
	return out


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
			text = "Ataque %d" % int(round(float(m.get("power", 0)) * e.power * weak))
			if m.has("apply"):
				var names: Array = []
				for k in m.apply:
					names.append(SkillDB.STATUSES[k].name)
				text += " + " + ", ".join(names)
			if m.has("stun_chance"):
				text += " + Aturdir?"
		"debuff":
			text = "Maldición"
		"defend":
			text = "Defensa"
		"buff":
			text = "Apoyo"
		"summon":
			text = "Invocación"
		"charge":
			text = "¡Cargando golpe!"
	return {"text": text, "kind": kind, "color": INTENT_COLORS.get(kind, "ffffff"), "move": m.name}
