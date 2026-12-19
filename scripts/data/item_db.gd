extends RefCounted
## Objetos de equipo: rarezas, bases por ranura, generación aleatoria y equipar/quitar.
##
## Un objeto es un diccionario (fácil de guardar en JSON más adelante):
##   {"base": id, "slot": "arma"|"armadura"|"accesorio", "rarity": "comun"|"raro"|"epico"|"legendario",
##    "name": texto, "stats": {stat: valor}}
##
## Estadísticas posibles (se suman al ninja al equipar y se restan al quitar):
##   power (daño, fracción), max_hp, crit (fracción), dodge (fracción), max_chakra, chakra_regen

const SkillDB = preload("res://scripts/data/skill_db.gd")

const SLOTS := ["arma", "armadura", "accesorio"]
const BAG_SIZE := 6
const SLOT_NAMES := {"arma": "Arma", "armadura": "Armadura", "accesorio": "Accesorio"}  # i18n

const RARITIES := {
	"comun": {"name": "Común", "color": "b8b6c8", "weight": 60.0, "mult": 1.0, "lines": 1, "price": 35},
	"raro": {"name": "Raro", "color": "4ab3ff", "weight": 28.0, "mult": 1.35, "lines": 2, "price": 60},
	"epico": {"name": "Épico", "color": "b36bd6", "weight": 10.0, "mult": 1.7, "lines": 2, "price": 95},
	"legendario": {"name": "Legendario", "color": "ff9a3d", "weight": 2.0, "mult": 2.1, "lines": 3, "price": 160},
}
const RARITY_ORDER := ["comun", "raro", "epico", "legendario"]

## Valor base de cada estadística en un objeto común (se multiplica por la rareza).
const STAT_BASE := {
	"power": 0.03, "max_hp": 7.0, "crit": 0.02, "dodge": 0.015, "max_chakra": 8.0, "chakra_regen": 2.0,
}
const STAT_NAMES := {
	"power": "daño", "max_hp": "vida máxima", "crit": "crítico", "dodge": "esquiva",  # i18n
	"max_chakra": "chakra máximo", "chakra_regen": "chakra por turno",  # i18n
}
## Peso aproximado de cada estadística para comparar objetos (IA y modo automático).
const STAT_SCORE := {"power": 200.0, "max_hp": 1.0, "crit": 150.0, "dodge": 170.0, "max_chakra": 0.5, "chakra_regen": 2.5}

## Efectos especiales: se combinan con los jutsus. Los aplica combat_manager.gd (solo al jugador).
## Un objeto puede llevar uno: "effect": {"id", "param" (elemento, estado o ""), "value"}.
##   text    descripción; {p} = parámetro, {v} = valor (en % si pct)
##   slots   ranuras donde puede salir · params: valores posibles del parámetro
##   base    valor en un raro (el épico lo multiplica por EFFECT_EPIC); sin base = sin valor
const EFFECTS := {
	"element_dmg": {"text": "Jutsus de {p}: +{v}% de daño", "slots": ["arma", "accesorio"],
		"params": ["fuego", "viento", "rayo", "tierra", "sombra"], "base": 0.15, "pct": true},
	"melee_dmg": {"text": "Ataques cuerpo a cuerpo: +{v}% de daño", "slots": ["arma"], "base": 0.2, "pct": true},
	"aoe_dmg": {"text": "Jutsus que golpean a todos: +{v}% de daño", "slots": ["arma", "accesorio"], "base": 0.15, "pct": true},
	"vs_status": {"text": "+{v}% de daño a enemigos con {p}", "slots": ["arma"],
		"params": ["burn", "bleed", "poison"], "base": 0.2, "pct": true},
	"extra_status": {"text": "Al aplicar {p}: +{v} de acumulación", "slots": ["arma", "accesorio"],
		"params": ["burn", "bleed", "poison"], "base": 1},
	"dot_bonus": {"text": "{p} en enemigos: +{v} de daño por acumulación", "slots": ["accesorio", "armadura"],
		"params": ["burn", "bleed", "poison"], "base": 1},
	"crit_mark": {"text": "Tus críticos dejan Marca de sombra", "slots": ["arma"]},
	"kill_heal": {"text": "Al derrotar a un enemigo: +{v} de vida", "slots": ["armadura"], "base": 6},
	"kill_chakra": {"text": "Al derrotar a un enemigo: +{v} de chakra", "slots": ["accesorio", "armadura"], "base": 18},
	"start_guard": {"text": "Empiezas cada combate con Guardia durante 2 turnos", "slots": ["armadura"]},
	"heal_bonus": {"text": "Tus curaciones: +{v}%", "slots": ["armadura", "accesorio"], "base": 0.3, "pct": true},
	"meditate_bonus": {"text": "Meditar: +{v} de chakra", "slots": ["accesorio", "armadura"], "base": 10},
	"element_chakra": {"text": "Al usar un jutsu de {p}: +{v} de chakra", "slots": ["accesorio", "armadura"],
		"params": ["fuego", "viento", "rayo", "tierra", "agua", "sombra"], "base": 5},
	"first_free": {"text": "Tu primer jutsu de cada combate no cuesta chakra", "slots": ["accesorio"]},
}
const EFFECT_EPIC := 1.4
## Probabilidad de que un objeto lleve efecto según su rareza.
const EFFECT_CHANCE := {"comun": 0.0, "raro": 0.4, "epico": 1.0, "legendario": 1.0}
## Lo que suma un efecto al comparar objetos con score().
const EFFECT_SCORE := 9.0

## Bases normales: ranura, nombre y estadística principal. Las secundarias salen al azar.
const BASES := {
	"tanto": {"slot": "arma", "name": "Tantō", "main": "power"},
	"kunai_acero": {"slot": "arma", "name": "Kunai de acero", "main": "power", "pref": "crit"},
	"kusarigama": {"slot": "arma", "name": "Kusarigama", "main": "power", "pref": "dodge"},
	"tessen": {"slot": "arma", "name": "Tessen de hierro", "main": "power", "pref": "max_chakra"},
	"chaleco": {"slot": "armadura", "name": "Chaleco de cuero", "main": "max_hp"},
	"kimono": {"slot": "armadura", "name": "Kimono acolchado", "main": "max_hp", "pref": "dodge"},
	"malla": {"slot": "armadura", "name": "Cota de malla ligera", "main": "max_hp", "pref": "power"},
	"haori": {"slot": "armadura", "name": "Haori de seda", "main": "max_hp", "pref": "chakra_regen"},
	"jade": {"slot": "accesorio", "name": "Amuleto de jade", "main": "max_chakra"},
	"cinta": {"slot": "accesorio", "name": "Cinta de la aldea", "main": "crit"},
	"colmillo": {"slot": "accesorio", "name": "Colgante de colmillo", "main": "power"},
	"rosario": {"slot": "accesorio", "name": "Rosario de cuentas", "main": "chakra_regen"},
	"pluma": {"slot": "accesorio", "name": "Pluma de cuervo", "main": "dodge"},
}

## Legendarios únicos: estadísticas fijas.
const LEGENDARIES := {
	"colmillo_oni": {"slot": "arma", "name": "Colmillo del Oni",
		"stats": {"power": 0.09, "crit": 0.04, "max_hp": 8},
		"effect": {"id": "crit_mark", "param": "", "value": 1}},
	"filo_tormenta": {"slot": "arma", "name": "Filo de la tormenta",
		"stats": {"power": 0.08, "dodge": 0.03, "chakra_regen": 3},
		"effect": {"id": "element_dmg", "param": "rayo", "value": 0.3}},
	"manto_luna": {"slot": "armadura", "name": "Manto de la luna",
		"stats": {"max_hp": 18, "dodge": 0.04, "chakra_regen": 2},
		"effect": {"id": "start_guard", "param": "", "value": 1}},
	"coraza_dragon": {"slot": "armadura", "name": "Coraza del dragón",
		"stats": {"max_hp": 22, "power": 0.04},
		"effect": {"id": "kill_heal", "param": "", "value": 10}},
	"ojo_zorro": {"slot": "accesorio", "name": "Ojo del zorro",
		"stats": {"crit": 0.06, "dodge": 0.03, "max_chakra": 12},
		"effect": {"id": "first_free", "param": "", "value": 1}},
	"perla_marea": {"slot": "accesorio", "name": "Perla de la marea",
		"stats": {"chakra_regen": 4, "max_chakra": 15, "max_hp": 8},
		"effect": {"id": "extra_status", "param": "burn", "value": 2}},
}


# --- Generación ------------------------------------------------------------------------

## Elige una rareza. `row` (0-8) hace más probables las rarezas altas; `min_rarity` pone un suelo.
static func roll_rarity(row: int, rng: RandomNumberGenerator, min_rarity := "comun") -> String:
	var floor_i = RARITY_ORDER.find(min_rarity)
	var weights := {}
	for i in RARITY_ORDER.size():
		if i < floor_i:
			continue
		var r = RARITY_ORDER[i]
		var w = float(RARITIES[r].weight)
		if r != "comun":
			w *= 1.0 + 0.12 * row   # cuanto más profundo, mejor botín
		weights[r] = w
	var total := 0.0
	for k in weights:
		total += weights[k]
	var x = rng.randf() * total
	for k in weights:
		x -= weights[k]
		if x <= 0.0:
			return k
	return min_rarity


## Crea un objeto. slot = "" para ranura al azar; rarity = "" para tirarla con roll_rarity.
static func generate(row: int, rng: RandomNumberGenerator, slot := "", rarity := "", min_rarity := "comun") -> Dictionary:
	if rarity == "":
		rarity = roll_rarity(row, rng, min_rarity)
	if slot == "":
		slot = SLOTS[rng.randi_range(0, SLOTS.size() - 1)]
	if rarity == "legendario":
		var ids = LEGENDARIES.keys().filter(func(id): return LEGENDARIES[id].slot == slot)
		var lid = ids[rng.randi_range(0, ids.size() - 1)]
		return legendary(lid)
	var bases = BASES.keys().filter(func(id): return BASES[id].slot == slot)
	var bid = bases[rng.randi_range(0, bases.size() - 1)]
	var b = BASES[bid]
	var r = RARITIES[rarity]
	var stats := {}
	var depth = 1.0 + 0.04 * row
	# Principal, un poco más fuerte que las secundarias
	stats[b.main] = _roll_value(b.main, r.mult * 1.25 * depth, rng)
	var pool = STAT_BASE.keys().filter(func(s): return s != b.main)
	SkillDB.shuffle_with(pool, rng)
	if b.has("pref"):
		pool.erase(b.pref)
		pool.push_front(b.pref)
	for i in int(r.lines) - 1:
		var s = pool[i]
		stats[s] = _roll_value(s, r.mult * depth, rng)
	var item = {"base": bid, "slot": slot, "rarity": rarity, "name": b.name, "stats": stats}
	if rng.randf() < float(EFFECT_CHANCE[rarity]):
		item["effect"] = roll_effect(slot, rarity, rng)
	return item


## Efecto al azar para una ranura.
static func roll_effect(slot: String, rarity: String, rng: RandomNumberGenerator) -> Dictionary:
	var ids = EFFECTS.keys().filter(func(id): return slot in EFFECTS[id].slots)
	var id = ids[rng.randi_range(0, ids.size() - 1)]
	var e = EFFECTS[id]
	var param = ""
	if e.has("params"):
		param = e.params[rng.randi_range(0, e.params.size() - 1)]
	var value := 1.0
	if e.has("base"):
		value = float(e.base) * (EFFECT_EPIC if rarity == "epico" else 1.0)
		value = snappedf(value, 0.01) if e.get("pct", false) else float(maxi(1, int(round(value))))
	return {"id": id, "param": param, "value": value}


static func legendary(lid: String) -> Dictionary:
	var l = LEGENDARIES[lid]
	var item = {"base": lid, "slot": l.slot, "rarity": "legendario", "name": l.name, "stats": l.stats.duplicate()}
	if l.has("effect"):
		item["effect"] = l.effect.duplicate()
	return item


static func _roll_value(stat: String, mult: float, rng: RandomNumberGenerator) -> float:
	var v = STAT_BASE[stat] * mult * rng.randf_range(0.85, 1.15)
	if stat in ["max_hp", "max_chakra", "chakra_regen"]:
		return float(maxi(1, int(round(v))))
	return snappedf(v, 0.01)


## Precio en la tienda.
static func price(item: Dictionary, row: int) -> int:
	return int(RARITIES[item.rarity].price) + row * 3


# --- Equipar ---------------------------------------------------------------------------

## Pone `item` en su ranura. Devuelve el objeto que había (o {}), que se pierde si no se guarda.
static func equip(player, item: Dictionary) -> Dictionary:
	var old: Dictionary = player.equipment.get(item.slot, {})
	if not old.is_empty():
		_apply_stats(player, old.stats, -1.0)
	player.equipment[item.slot] = item
	_apply_stats(player, item.stats, 1.0)
	return old


## Quita el objeto de una ranura (sin guardarlo). Devuelve el objeto o {}.
static func unequip(player, slot: String) -> Dictionary:
	var old: Dictionary = player.equipment.get(slot, {})
	if not old.is_empty():
		_apply_stats(player, old.stats, -1.0)
		player.equipment.erase(slot)
	return old


static func bag_full(player) -> bool:
	return player.bag.size() >= BAG_SIZE


## Guarda un objeto en la bolsa. Devuelve false si está llena.
static func stash(player, item: Dictionary) -> bool:
	if item.is_empty() or bag_full(player):
		return false
	player.bag.append(item)
	return true


## Equipa un objeto nuevo y manda el anterior a la bolsa si cabe.
## Devuelve el objeto que se perdió por falta de sitio (o {}).
static func equip_keep_old(player, item: Dictionary) -> Dictionary:
	var old = equip(player, item)
	if old.is_empty() or stash(player, old):
		return {}
	return old


## Equipa el objeto `idx` de la bolsa; el que llevabas ocupa su sitio en la bolsa.
static func equip_from_bag(player, idx: int) -> void:
	var item: Dictionary = player.bag[idx]
	player.bag.remove_at(idx)
	var old = equip(player, item)
	if not old.is_empty():
		player.bag.insert(idx, old)


## Quita el objeto de una ranura y lo guarda en la bolsa. Devuelve false si no cabe.
static func unequip_to_bag(player, slot: String) -> bool:
	if bag_full(player) or player.equipment.get(slot, {}).is_empty():
		return false
	player.bag.append(unequip(player, slot))
	return true


static func _apply_stats(player, stats: Dictionary, sign: float) -> void:
	for s in stats:
		var v = float(stats[s]) * sign
		match s:
			"power":
				player.power += v
			"crit":
				player.crit_chance += v
			"dodge":
				player.dodge += v
			"max_hp":
				# La vida sube y baja con la vida máxima (se conserva la vida que te falta).
				# Así poner y quitar un objeto no cura gratis. Nunca te deja por debajo de 1.
				player.max_hp = maxi(1, player.max_hp + int(v))
				player.hp = clampi(player.hp + int(v), 1, player.max_hp)
			"max_chakra":
				player.max_chakra = maxi(0, player.max_chakra + int(v))
				player.chakra = mini(player.chakra, player.max_chakra)
			"chakra_regen":
				player.chakra_regen = maxi(0, player.chakra_regen + int(v))


# --- Textos y comparación ---------------------------------------------------------------

static func rarity_color(item: Dictionary) -> Color:
	return Color(RARITIES[item.rarity].color)


## Una línea por estadística: "+8% de daño", "+12 de vida máxima"...
static func stat_lines(stats: Dictionary) -> Array:
	var out: Array = []
	for s in STAT_BASE.keys():
		if stats.has(s):
			out.append(stat_text(s, float(stats[s])))
	return out


## "+8% de daño" / "−9 de vida máxima".
static func stat_text(stat: String, v: float) -> String:
	return TranslationServer.translate("{a} de {s}").format({"a": stat_amount(stat, v), "s": TranslationServer.translate(STAT_NAMES[stat])})


## Solo la cantidad con signo: "+8%", "−9".
static func stat_amount(stat: String, v: float) -> String:
	var sign = "+" if v >= 0 else "−"
	if stat in ["power", "crit", "dodge"]:
		return "%s%d%%" % [sign, absi(int(round(v * 100)))]
	return "%s%d" % [sign, absi(int(round(v)))]


## Diferencias de `item` frente a `other` (lo equipado), estadística por estadística.
## Devuelve [{"stat", "value" (del nuevo, 0 si no la tiene), "delta"}] en orden fijo.
## Las diferencias de menos de medio punto se consideran iguales (delta 0).
static func compare(item: Dictionary, other: Dictionary) -> Array:
	var a: Dictionary = item.get("stats", {})
	var b: Dictionary = other.get("stats", {})
	var out: Array = []
	for s in STAT_BASE.keys():
		if not a.has(s) and not b.has(s):
			continue
		var d = float(a.get(s, 0.0)) - float(b.get(s, 0.0))
		var pct = s in ["power", "crit", "dodge"]
		if absf(d * 100.0 if pct else d) < 0.5:
			d = 0.0
		out.append({"stat": s, "value": float(a.get(s, 0.0)), "delta": d})
	return out


## Efecto que se pierde al cambiar `other` por `item` ("" si no se pierde ninguno).
static func lost_effect(item: Dictionary, other: Dictionary) -> String:
	if not other.has("effect"):
		return ""
	if item.has("effect") and item.effect.id == other.effect.id and item.effect.get("param", "") == other.effect.get("param", "") \
			and float(item.effect.value) >= float(other.effect.value):
		return ""
	return effect_text(other)


## Texto del efecto especial de un objeto ("" si no tiene).
static func effect_text(item: Dictionary) -> String:
	if not item.has("effect"):
		return ""
	var fx: Dictionary = item.effect
	var e = EFFECTS.get(fx.id)
	if e == null:
		return ""
	var p = String(fx.get("param", ""))
	if SkillDB.STATUSES.has(p):
		p = TranslationServer.translate(SkillDB.STATUSES[p].name)
	elif SkillDB.ELEMENTS.has(p):
		p = TranslationServer.translate(SkillDB.ELEMENTS[p].name).to_lower()
	var v = float(fx.get("value", 1))
	var vs = str(int(round(v * 100))) if e.get("pct", false) else str(int(v))
	return TranslationServer.translate(e.text).format({"p": p, "v": vs})


## Valor aproximado de un objeto para decidir si es mejor que otro.
static func score(item: Dictionary) -> float:
	if item.is_empty():
		return 0.0
	var total := EFFECT_SCORE if item.has("effect") else 0.0
	for s in item.stats:
		total += float(item.stats[s]) * float(STAT_SCORE.get(s, 1.0))
	return total
