extends RefCounted
## Enemigos, sus movimientos y los encuentros de una incursión.
##
## Cada movimiento usa los mismos campos que un jutsu (ver skill_db.gd) más:
##   intent      lo que se muestra sobre su cabeza: attack, debuff, defend, buff, summon, charge
##   weight      probabilidad relativa de elegirlo (0 = solo si se fuerza con "then")
##   no_repeat   no lo usa dos turnos seguidos
##   cond        ally_hurt (algún aliado herido) | few_allies (hay hueco para invocar)
##   then        movimiento forzado para el turno siguiente
##   summon      id del enemigo que invoca (summon_count: cuántos, si caben)
##   hits        golpes seguidos del mismo ataque
## Y cada enemigo puede tener: zone (1 = bosque: escala con ZONE_*), regen (vida por turno),
## death_burst ({"power", "apply"}: estalla al morir contra el jugador),
## phases (jefes: [{"at", "name", "moves"}], al bajar de esa fracción de vida cambia de movimientos)
## y awaken (élites: una fase igual, solo si es el élite despertado del mapa).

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
## Enemigos del bosque (zona 1): parten de algo menos que un común del valle en su último piso
## y crecen con la fila dentro de la zona (0-8). Ajustado con playtest_sim (--maxed --set=forest:siempre):
## los buenos perfiles vencen a Sayo en un 35-45% de las entradas.
const ZONE_HP := 0.6
const ZONE_POWER := 0.4
const ZONE_HP_PER_ROW := 0.07
const ZONE_POWER_PER_ROW := 0.04
const ZONE_ELITE_HP := 1.15
const ZONE_ELITE_POWER := 1.05
const ZONE_BOSS_HP := 1.75
const ZONE_BOSS_POWER := 1.45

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
		],
		"awaken": {"at": 0.5, "name": "Desenvaina la segunda espada", "moves": [
			{"id": "iaido", "name": "Corte iaido", "intent": "attack", "weight": 2, "power": 15, "target": "enemy", "melee": true},
			{"id": "dos_filos", "name": "Danza de dos filos", "intent": "attack", "weight": 2, "power": 7, "hits": 2,
				"target": "enemy", "melee": true},
			{"id": "guarda", "name": "Golpe de guarda", "intent": "attack", "weight": 1, "no_repeat": true, "power": 9,
				"target": "enemy", "melee": true, "stun_chance": 0.4},
		]}},
	"oni": {"name": "Kurogane, el Oni", "boss": true, "stun_immune": true, "hp": 170, "dodge": 0.0,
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
		],
		"phases": [
			{"at": 0.5, "name": "¡El valle arde!", "moves": [
				{"id": "aplastar_ardiente", "name": "Aplastar ardiente", "intent": "attack", "weight": 3, "power": 12,
					"target": "enemy", "melee": true, "element": "fuego", "apply": {"burn": 1}},
				{"id": "pisoton", "name": "Pisotón sísmico", "intent": "attack", "weight": 1, "no_repeat": true, "power": 9,
					"target": "enemy", "melee": true, "stun_chance": 0.3},
				{"id": "manada", "name": "Llamar a la manada", "intent": "summon", "weight": 1, "no_repeat": true,
					"cond": "few_allies", "target": "self", "summon": "lobo", "summon_count": 2},
				{"id": "preparar", "name": "Concentra su furia", "intent": "charge", "weight": 2, "no_repeat": true,
					"target": "self", "then": "golpe_oni"},
				{"id": "golpe_oni", "name": "Golpe del Oni", "intent": "attack", "weight": 0, "power": 28, "target": "enemy",
					"melee": true, "element": "fuego", "apply": {"burn": 3}},
			]},
		]},
	# --- Bosque de bambú (zona 1) ---
	"zorro": {"name": "Zorro de niebla", "zone": 1, "hp": 34, "dodge": 0.18, "crit": 0.12, "look": "fox", "color": "d98a4a",
		"moves": [
			{"id": "zarpazo", "name": "Zarpazo", "intent": "attack", "weight": 3, "power": 6, "target": "enemy", "melee": true},
			{"id": "velo", "name": "Velo de niebla", "intent": "fog", "weight": 1, "no_repeat": true, "target": "allies",
				"apply": {"fog": 1}},
		]},
	"cuervo": {"name": "Cuervo tengu", "zone": 1, "hp": 32, "dodge": 0.14, "crit": 0.15, "look": "tengu", "color": "2e2a3a",
		"moves": [
			{"id": "picotazo", "name": "Picotazo doble", "intent": "attack", "weight": 3, "power": 4, "hits": 2, "target": "enemy",
				"melee": true},
			{"id": "ojo", "name": "Ojo del tengu", "intent": "debuff", "weight": 1, "no_repeat": true, "power": 3,
				"target": "enemy", "element": "viento", "apply": {"mark": 1}},
		]},
	"arana": {"name": "Araña tejedora", "zone": 1, "hp": 36, "dodge": 0.08, "crit": 0.08, "look": "spider", "color": "5a4a6a",
		"moves": [
			{"id": "colmillo", "name": "Colmillo venenoso", "intent": "attack", "weight": 3, "power": 4, "target": "enemy",
				"melee": true, "apply": {"poison": 2}},
			{"id": "telarana", "name": "Telaraña", "intent": "debuff", "weight": 1, "no_repeat": true, "power": 3,
				"target": "enemy", "apply": {"weak": 1}},
		]},
	"rana": {"name": "Rana del pantano", "zone": 1, "hp": 46, "dodge": 0.04, "crit": 0.06, "look": "frog", "color": "5f8a4a",
		"moves": [
			{"id": "lengua", "name": "Latigazo de lengua", "intent": "attack", "weight": 2, "power": 7, "target": "enemy"},
			{"id": "nube", "name": "Nube tóxica", "intent": "debuff", "weight": 2, "no_repeat": true, "power": 2,
				"target": "enemy", "element": "agua", "apply": {"poison": 3}},
		]},
	"farol": {"name": "Farol errante", "zone": 1, "hp": 28, "dodge": 0.1, "crit": 0.08, "look": "lantern", "color": "f2a03a",
		"death_burst": {"power": 6, "apply": {"burn": 2}},
		"moves": [
			{"id": "llama", "name": "Llama fatua", "intent": "attack", "weight": 3, "power": 5, "target": "enemy",
				"element": "fuego", "apply": {"burn": 2}},
			{"id": "destello", "name": "Destello", "intent": "attack", "weight": 1, "power": 8, "target": "enemy", "element": "fuego"},
		]},
	"bambu": {"name": "Espíritu del bambú", "zone": 1, "hp": 40, "dodge": 0.06, "crit": 0.05, "look": "bamboo", "color": "7fb86a",
		"moves": [
			{"id": "rama", "name": "Varazo", "intent": "attack", "weight": 2, "power": 6, "target": "enemy", "melee": true},
			{"id": "savia", "name": "Savia curativa", "intent": "buff", "weight": 2, "no_repeat": true, "cond": "ally_hurt",
				"target": "allies", "heal": 10, "element": "agua"},
			{"id": "muro", "name": "Muro de bambú", "intent": "defend", "weight": 1, "no_repeat": true, "target": "allies",
				"apply": {"guard": 1}},
		]},
	"raices": {"name": "Guardián de raíces", "zone": 1, "elite": true, "hp": 150, "dodge": 0.0, "crit": 0.08, "regen": 6,
		"look": "treant", "color": "6b5a3a",
		"moves": [
			{"id": "raiz", "name": "Golpe de raíz", "intent": "attack", "weight": 2, "power": 13, "target": "enemy", "melee": true},
			{"id": "atrapar", "name": "Raíces atrapantes", "intent": "attack", "weight": 1, "no_repeat": true, "power": 7,
				"target": "enemy", "stun_chance": 0.35},
			{"id": "corteza", "name": "Corteza de hierro", "intent": "defend", "weight": 1, "no_repeat": true, "target": "self",
				"self_apply": {"guard": 2}},
		],
		"awaken": {"at": 0.5, "name": "Brotan espinas", "moves": [
			{"id": "raiz", "name": "Golpe de raíz", "intent": "attack", "weight": 2, "power": 13, "target": "enemy", "melee": true},
			{"id": "espinas", "name": "Lluvia de espinas", "intent": "attack", "weight": 2, "no_repeat": true, "power": 6,
				"target": "enemy", "apply": {"bleed": 2}},
			{"id": "atrapar", "name": "Raíces atrapantes", "intent": "attack", "weight": 1, "no_repeat": true, "power": 7,
				"target": "enemy", "stun_chance": 0.35},
		]}},
	"reina": {"name": "Reina tejedora", "zone": 1, "elite": true, "hp": 120, "dodge": 0.06, "crit": 0.1, "look": "spider_queen",
		"color": "7a3a6a",
		"moves": [
			{"id": "mordida_reina", "name": "Mordida de la reina", "intent": "attack", "weight": 2, "power": 9, "target": "enemy",
				"melee": true, "apply": {"poison": 3}},
			{"id": "crias", "name": "Llamar a las crías", "intent": "summon", "weight": 1, "no_repeat": true, "cond": "few_allies",
				"target": "self", "summon": "arana"},
			{"id": "capullo", "name": "Capullo de seda", "intent": "debuff", "weight": 1, "no_repeat": true, "power": 4,
				"target": "enemy", "apply": {"weak": 2, "seal": 1}},
		],
		"awaken": {"at": 0.5, "name": "Enjambre", "moves": [
			{"id": "mordida_reina", "name": "Mordida de la reina", "intent": "attack", "weight": 2, "power": 9, "target": "enemy",
				"melee": true, "apply": {"poison": 3}},
			{"id": "crias", "name": "Llamar a las crías", "intent": "summon", "weight": 2, "no_repeat": true, "cond": "few_allies",
				"target": "self", "summon": "arana"},
			{"id": "seda_toxica", "name": "Seda tóxica", "intent": "debuff", "weight": 1, "no_repeat": true, "power": 3,
				"target": "enemy", "apply": {"poison": 4}},
		]}},
	"sayo": {"name": "Sayo, la Dama de la Niebla", "zone": 1, "boss": true, "stun_immune": true, "hp": 190,
		"dodge": 0.08, "crit": 0.08, "look": "priestess", "color": "b9c3e6",
		"moves": [
			{"id": "abanico", "name": "Abanico helado", "intent": "attack", "weight": 3, "power": 11, "target": "enemy",
				"element": "agua"},
			{"id": "santuario", "name": "Niebla del santuario", "intent": "fog", "weight": 1, "no_repeat": true,
				"target": "allies", "apply": {"fog": 1}},
			{"id": "zorros", "name": "Llamar zorros", "intent": "summon", "weight": 1, "no_repeat": true, "cond": "few_allies",
				"target": "self", "summon": "zorro"},
		],
		"phases": [
			{"at": 0.66, "name": "La niebla se espesa", "moves": [
				{"id": "abanico", "name": "Abanico helado", "intent": "attack", "weight": 2, "power": 11, "target": "enemy",
					"element": "agua"},
				{"id": "agujas", "name": "Agujas de hielo", "intent": "attack", "weight": 2, "power": 4, "hits": 3,
					"target": "enemy", "element": "agua", "apply": {"poison": 1}},
				{"id": "espejismo", "name": "Espejismo", "intent": "fog", "weight": 1, "no_repeat": true, "cond": "few_allies",
					"target": "self", "self_apply": {"fog": 1}, "summon": "zorro"},
				{"id": "reunir", "name": "Reúne la niebla", "intent": "charge", "weight": 1, "no_repeat": true,
					"target": "self", "then": "lamento"},
				{"id": "lamento", "name": "Lamento de la Dama", "intent": "attack", "weight": 0, "power": 26, "target": "enemy",
					"element": "agua", "apply": {"poison": 3}},
			]},
			{"at": 0.33, "name": "Luna roja", "moves": [
				{"id": "tormenta", "name": "Tormenta de hojas", "intent": "attack", "weight": 3, "power": 7, "hits": 2,
					"target": "enemy", "element": "viento", "apply": {"poison": 2}},
				{"id": "velo_eterno", "name": "Velo eterno", "intent": "fog", "weight": 1, "no_repeat": true,
					"target": "allies", "apply": {"fog": 1}},
				{"id": "reunir", "name": "Reúne la niebla", "intent": "charge", "weight": 2, "no_repeat": true,
					"target": "self", "then": "lamento"},
				{"id": "lamento", "name": "Lamento de la Dama", "intent": "attack", "weight": 0, "power": 26, "target": "enemy",
					"element": "agua", "apply": {"poison": 3}},
			]},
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

## Grupos de las zonas siguientes (zona -> mismos niveles que POOLS).
const ZONE_POOLS = {
	1: {
		"easy": [["zorro", "arana"], ["cuervo", "farol"], ["rana", "zorro"]],
		"mid": [["arana", "bambu", "cuervo"], ["farol", "farol", "zorro"], ["rana", "cuervo"],
			["zorro", "bambu", "arana"], ["cuervo", "rana", "farol"]],
		"hard": [["rana", "bambu", "cuervo"], ["zorro", "zorro", "bambu"], ["arana", "rana", "farol"],
			["cuervo", "cuervo", "bambu"], ["farol", "bambu", "zorro"]],
		"elite": [["raices"], ["reina"]],
		"boss": [["sayo"]],
	},
}

const INTENT_COLORS = {
	"attack": "e0525f", "debuff": "b36bd6", "defend": "4a8fd9",
	"buff": "4ab38a", "summon": "d39a45", "charge": "ff5a2a", "wait": "8a8f9e",
	"fog": "c9d6e3",
}


## awakened: élite despertado del mapa (tiene la fase "awaken").
static func create(id: String, floor_idx: int, awakened := false):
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
	var zone = int(d.get("zone", 0))
	if zone > 0:
		# Bosque: base de zona + crecimiento por fila dentro de ella (floor_idx es el piso real)
		var local = maxi(0, floor_idx - 9 * zone)
		hp_k = ZONE_HP + ZONE_HP_PER_ROW * local
		pow_k = ZONE_POWER + ZONE_POWER_PER_ROW * local
		if d.get("elite", false):
			hp_m = ZONE_ELITE_HP
			pow_m = ZONE_ELITE_POWER
		elif d.get("boss", false):
			hp_k = 0.0
			pow_k = 0.0
			hp_m = ZONE_BOSS_HP
			pow_m = ZONE_BOSS_POWER
	elif d.get("elite", false):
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
	c.moves = d.moves
	c.phases = phases_of(id, awakened)
	c.awakened = awakened and d.has("awaken")
	c.regen = int(round(float(d.get("regen", 0)) * (1.0 + hp_k) * hp_m))
	c.death_burst = d.get("death_burst", {})
	return c


## Fases de un enemigo, en orden: las del jefe y, si está despertado, la del élite.
static func phases_of(id: String, awakened := false) -> Array:
	var d = ENEMIES[id]
	var out: Array = d.get("phases", []).duplicate()
	if awakened and d.has("awaken"):
		out.append(d.awaken)
	return out


## Todos los movimientos que puede usar un enemigo (los de todas sus fases, sin repetir).
static func all_moves(id: String) -> Array:
	var out: Array = []
	var seen := {}
	var lists: Array = [ENEMIES[id].moves]
	for ph in phases_of(id, true):
		lists.append(ph.moves)
	for lst in lists:
		for m in lst:
			if not seen.has(m.id):
				seen[m.id] = true
				out.append(m)
	return out


## Encuentro para un nodo del mapa: tipo (combat/elite/boss) y fila (0 = primera).
## zone elige los grupos (POOLS para el valle, ZONE_POOLS para las siguientes).
static func encounter_for(kind: String, row: int, rng: RandomNumberGenerator, zone := 0) -> Dictionary:
	var tier = kind
	if kind == "combat":
		tier = "easy" if row <= 1 else ("mid" if row <= 4 else "hard")
	var pools: Dictionary = POOLS if zone <= 0 else ZONE_POOLS.get(zone, POOLS)
	var pool: Array = pools[tier]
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
			if int(m.get("hits", 1)) > 1:
				text += " ×%d" % int(m.hits)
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
		"fog":
			text = TranslationServer.translate("Niebla")
		"buff":
			text = TranslationServer.translate("Apoyo")
		"summon":
			text = TranslationServer.translate("Invocación")
		"charge":
			text = TranslationServer.translate("¡Cargando golpe!")
		"wait":
			text = TranslationServer.translate("No ataca")
	return {"text": text, "kind": kind, "color": INTENT_COLORS.get(kind, "ffffff"), "move": m.name}
