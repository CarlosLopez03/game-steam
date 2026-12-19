extends RefCounted
const SkillDB = preload("res://scripts/data/skill_db.gd")
const ItemDB = preload("res://scripts/data/item_db.gd")
## La aldea: recursos permanentes que se conservan entre incursiones.
##
##   acero  → herrería (mejorar el equipo inicial, ver FORGE)
##   tinta  → academia (desbloquear jutsus, ver Academia)
##
## Se ganan al terminar la incursión según lo conseguido (ver REWARDS). Si caes o
## abandonas, conservas una parte (KEEP_ON_LOSS). Lo ganado se guarda en el perfil
## (Save.data.village.resources), que es lo que se gastará en la aldea.

const RESOURCES := {
	"acero": {"name": "Acero", "color": "9fc3d9",
		"desc": "Metal de las armas enemigas. Se usa en la herrería para mejorar tu equipo."},
	"tinta": {"name": "Tinta", "color": "c39bff",
		"desc": "Tinta de pergaminos y secretos. Se usa en la academia para aprender jutsus nuevos."},
}
const ORDER := ["acero", "tinta"]

## Lo que da cada logro de la incursión (por unidad).
const REWARDS := [
	{"key": "floors", "text": "Pisos superados", "acero": 3, "tinta": 1},
	{"key": "kills", "text": "Enemigos derrotados", "acero": 1, "tinta": 0},
	{"key": "elites", "text": "Élites vencidos", "acero": 10, "tinta": 5},
	{"key": "events", "text": "Eventos", "acero": 0, "tinta": 4},
	{"key": "boss", "text": "Kurogane vencido", "acero": 25, "tinta": 25},
	{"key": "boss2", "text": "Sayo vencida", "acero": 40, "tinta": 40},
	{"key": "repeat", "text": "Trofeo repetido", "acero": 25, "tinta": 25},
	{"key": "salvage", "text": "Botín desmantelado", "acero": 1, "tinta": 0},   # la cuenta ya es el acero
	{"key": "codex", "text": "Entradas nuevas en la enciclopedia", "acero": 0, "tinta": 3},   # = CodexDB.TINTA_PER_ENTRY
]

## Acero por desmantelar un objeto durante la incursión, según su rareza. Las piezas de la
## herrería y el trofeo que llevas no se desmantelan (vuelves a tenerlos en cada incursión).
const SALVAGE := {"comun": 3, "raro": 6, "epico": 12, "legendario": 20}


static func salvage_value(item: Dictionary) -> int:
	if item.is_empty() or item.has("forge") or item.get("carried", false):
		return 0
	return int(SALVAGE.get(item.get("rarity", ""), 0))

## Parte que conservas si caes o abandonas.
const KEEP_ON_LOSS := 0.5

## Apoyo de la aldea: cada derrota seguida (caer en combate; abandonar no cuenta) sube lo que
## ganas en la siguiente incursión. Al ganar vuelve a 0.
const STREAK_BONUS := 0.25
const STREAK_MAX := 1.0


static func streak_bonus(streak: int) -> float:
	return minf(STREAK_BONUS * maxi(0, streak), STREAK_MAX)


static func resource_name(id: String) -> String:
	return TranslationServer.translate(RESOURCES[id].name)


static func resource_color(id: String) -> Color:
	return Color(RESOURCES[id].color)


## Recursos ganados en una incursión.
## summary: {"floors", "kills", "elites", "events", "boss", "repeat"} (boss = 1 si venciste a Kurogane;
## repeat = 1 si ya tenías los 6 trofeos y el jefe soltó uno repetido).
## streak: derrotas seguidas ANTES de esta incursión (Apoyo de la aldea, ver STREAK_BONUS).
## summary.carried = 1 si llevabas un trofeo: al ganar suma TROPHY_REWARD.
## Los dos extras se calculan sobre lo ganado en la incursión (no uno sobre el otro).
## Devuelve {"lines": [{"key", "text", "count", "acero", "tinta"}], "earned": {...}, "lost": {...},
##           "total": {...}, "kept_pct": 1.0 o KEEP_ON_LOSS}
static func run_rewards(summary: Dictionary, won: bool, streak := 0) -> Dictionary:
	var lines: Array = []
	var earned := {}
	for id in ORDER:
		earned[id] = 0
	for r in REWARDS:
		var count = int(summary.get(r.key, 0))
		if count <= 0:
			continue
		var line = {"key": r.key, "text": r.text, "count": count}
		for id in ORDER:
			line[id] = int(r[id]) * count
			earned[id] += line[id]
		lines.append(line)
	var base = earned.duplicate()
	var extras: Array = []
	if won and int(summary.get("carried", 0)) > 0:
		extras.append({"key": "carried", "text": "Trofeo llevado", "count": 1, "bonus": TROPHY_REWARD})
	var seal = int(summary.get("seal", 0))
	if seal > 0:   # jugar con sello: +10% por nivel, ganes o no
		extras.append({"key": "seal", "text": "Sello", "count": seal, "bonus": SealDB.reward(seal)})
	var bonus = streak_bonus(streak)
	if bonus > 0.0:
		extras.append({"key": "streak", "text": "Apoyo de la aldea", "count": streak, "bonus": bonus})
	if base.acero > 0 or base.tinta > 0:
		for line in extras:
			line["pct"] = int(round(line.bonus * 100))
			for id in ORDER:
				line[id] = int(ceil(base[id] * line.bonus))
				earned[id] += line[id]
			lines.append(line)
	var keep = 1.0 if won else KEEP_ON_LOSS
	var total := {}
	var lost := {}
	for id in ORDER:
		total[id] = int(ceil(earned[id] * keep))   # se redondea a tu favor
		lost[id] = earned[id] - total[id]
	return {"lines": lines, "earned": earned, "lost": lost, "total": total, "kept_pct": keep}


# --- Herrería ---------------------------------------------------------------------------
## Equipo propio de la aldea: empiezas cada incursión con estas tres piezas al nivel que
## tengas en la herrería. Durante la incursión son objetos normales (puedes cambiarlos o
## perderlos), pero en la siguiente vuelves a empezar con ellas.

const FORGE_MAX := 5
## Coste en acero de subir AL nivel indicado (el nivel 1 es gratis).
const FORGE_COST := {2: 30, 3: 60, 4: 110, 5: 180}
## Cada nivel: rareza y multiplicador de las estadísticas (sobre STAT_BASE de item_db.gd).
## "second" = con estadística secundaria; "effect" = con el efecto especial de la pieza.
const FORGE_LEVELS := {
	1: {"rarity": "comun", "mult": 0.8, "second": false, "effect": false},
	2: {"rarity": "comun", "mult": 1.1, "second": true, "effect": false},
	3: {"rarity": "raro", "mult": 1.4, "second": true, "effect": false},
	4: {"rarity": "raro", "mult": 1.6, "second": true, "effect": true},
	5: {"rarity": "epico", "mult": 1.9, "second": true, "effect": true},
}
## Las tres piezas: estadística principal, secundaria y efecto (id de ItemDB.EFFECTS).
const FORGE := {
	"arma": {"name": "Tantō de la herrería", "main": "power", "second": "crit", "effect": "melee_dmg"},
	"armadura": {"name": "Chaleco de la herrería", "main": "max_hp", "second": "dodge", "effect": "kill_heal"},
	"accesorio": {"name": "Amuleto de la herrería", "main": "max_chakra", "second": "chakra_regen", "effect": "meditate_bonus"},
}


## Coste de subir una pieza desde `level` (0 si ya está al máximo).
static func forge_cost(level: int) -> int:
	return int(FORGE_COST.get(level + 1, 0))


## Acero gastado en subir una pieza hasta su nivel (lo que devuelve reiniciarla).
static func forge_refund(level: int) -> int:
	var total := 0
	for l in range(2, level + 1):
		total += int(FORGE_COST.get(l, 0))
	return total


## La pieza de la herrería de una ranura a un nivel (siempre igual, sin azar).
static func forge_item(slot: String, level: int) -> Dictionary:
	level = clampi(level, 1, FORGE_MAX)
	var f = FORGE[slot]
	var lv = FORGE_LEVELS[level]
	var stats := {}
	stats[f.main] = _forge_value(f.main, lv.mult * 1.25)
	if lv.second:
		stats[f.second] = _forge_value(f.second, lv.mult)
	var item = {"base": "herreria_" + slot, "slot": slot, "rarity": lv.rarity, "name": f.name,
		"stats": stats, "forge": level}
	if lv.effect:
		var e = ItemDB.EFFECTS[f.effect]
		var v = float(e.get("base", 1)) * (ItemDB.EFFECT_EPIC if lv.rarity == "epico" else 1.0)
		v = snappedf(v, 0.01) if e.get("pct", false) else float(maxi(1, int(round(v))))
		item["effect"] = {"id": f.effect, "param": "", "value": v}
	return item


static func _forge_value(stat: String, mult: float) -> float:
	var v = float(ItemDB.STAT_BASE[stat]) * mult
	if stat in ["max_hp", "max_chakra", "chakra_regen"]:
		return float(maxi(1, int(round(v))))
	return snappedf(v, 0.01)


## Equipa al ninja las piezas de la herrería según `levels` ({"arma": n, ...}).
static func equip_forge(player, levels: Dictionary) -> void:
	for slot in ItemDB.SLOTS:
		ItemDB.equip(player, forge_item(slot, int(levels.get(slot, 1))))


# --- Sala de trofeos --------------------------------------------------------------------
## Los legendarios de Kurogane (ItemDB.LEGENDARIES) se exponen en la aldea. El jefe solo
## suelta los que aún no tienes; con los 6, suelta uno repetido y da recursos extra.
## Puedes llevar uno al empezar la incursión: con la mitad de sus estadísticas (el efecto
## entero) y a cambio de una incursión más difícil (TROPHY_COST).

const TROPHY_STAT_MULT := 0.5
## Precio de llevar un trofeo: vida y daño extra de los enemigos y más élites en el mapa.
const TROPHY_COST := {"enemy_hp": 0.15, "enemy_power": 0.15, "elite_weight": 1.5}
## Premio: si vences a Kurogane llevando un trofeo, ganas este extra de acero y tinta.
const TROPHY_REWARD := 1.0


## Ids de los legendarios que tienes (sin repetir y solo los que existen).
static func owned_trophies(trophies: Array) -> Array:
	var out: Array = []
	for t in trophies:
		if typeof(t) != TYPE_DICTIONARY:
			continue
		var id = String(t.get("base", ""))
		if ItemDB.LEGENDARIES.has(id) and not id in out:
			out.append(id)
	return out


## El trofeo que suelta el jefe: {"item", "repeat"}. Primero los que no tienes.
static func boss_trophy(owned: Array, rng: RandomNumberGenerator) -> Dictionary:
	var missing = ItemDB.LEGENDARIES.keys().filter(func(id): return not id in owned)
	if missing.is_empty():
		var all = ItemDB.LEGENDARIES.keys()
		return {"item": ItemDB.legendary(all[rng.randi_range(0, all.size() - 1)]), "repeat": true}
	return {"item": ItemDB.legendary(missing[rng.randi_range(0, missing.size() - 1)]), "repeat": false}


## El trofeo tal como lo llevas al empezar: estadísticas a la mitad, efecto entero.
static func weakened_trophy(lid: String) -> Dictionary:
	var item = ItemDB.legendary(lid)
	for s in item.stats:
		var v = float(item.stats[s]) * TROPHY_STAT_MULT
		if s in ["max_hp", "max_chakra", "chakra_regen"]:
			item.stats[s] = float(maxi(1, int(round(v))))
		else:
			item.stats[s] = snappedf(v, 0.01)
	item["carried"] = true
	return item


## Modificadores de la incursión: {} sin trofeo; con trofeo, TROPHY_COST y "trophy": id.
static func run_mods(carry: String) -> Dictionary:
	if carry == "" or not ItemDB.LEGENDARIES.has(carry):
		return {}
	var m = TROPHY_COST.duplicate()
	m["trophy"] = carry
	return m


## "+15% de vida y daño enemigos, más élites" (para avisos).
static func cost_text() -> String:
	return TranslationServer.translate("Enemigos con +%d%% de vida y +%d%% de daño, y más élites en el mapa") % [
		int(round(TROPHY_COST.enemy_hp * 100)), int(round(TROPHY_COST.enemy_power * 100))]


## "si vences a Kurogane, +50% de acero y tinta" (para avisos).
static func reward_text() -> String:
	return TranslationServer.translate("Si vences a Kurogane, +%d%% de acero y tinta") % int(round(TROPHY_REWARD * 100))


# --- Academia ---------------------------------------------------------------------------
## Desbloquea con tinta los jutsus nuevos de la academia (SkillDB, "academy": true) para que
## puedan salir en recompensas, tiendas y eventos. Cada desbloqueo cuesta más que el anterior.

const ACADEMY_BASE_COST := 40
const ACADEMY_STEP := 15


## Coste en tinta del siguiente desbloqueo, si ya tienes `unlocked_count`.
static func academy_cost(unlocked_count: int) -> int:
	return ACADEMY_BASE_COST + ACADEMY_STEP * unlocked_count


## Tinta gastada en la academia con tantos jutsus aprendidos (lo que devuelve reiniciarla).
static func academy_refund(unlocked_count: int) -> int:
	var total := 0
	for i in unlocked_count:
		total += academy_cost(i)
	return total


# --- Dojo --------------------------------------------------------------------------------
## Muñecos que no atacan para probar jutsus, sinergias y daño. Eliges hasta 8 jutsus y su
## nivel; llevas siempre la herrería a tu nivel y, si quieres, un trofeo completo y un
## talismán de prueba con el efecto que elijas.

const PlayerDB = preload("res://scripts/data/player_db.gd")
const CompanionDB = preload("res://scripts/data/companion_db.gd")
const SkinDB = preload("res://scripts/data/skin_db.gd")
const SealDB = preload("res://scripts/data/seal_db.gd")
const SeedDB = preload("res://scripts/data/seed_db.gd")
const CodexDB = preload("res://scripts/data/codex_db.gd")
const AchievementDB = preload("res://scripts/data/achievement_db.gd")


## Jutsus que se pueden practicar: todos menos los de la academia que no has aprendido.
static func dojo_skills(unlocked: Array) -> Array:
	return SkillDB.SKILLS.keys().filter(func(id): return not SkillDB.SKILLS[id].get("academy", false) or id in unlocked)


## Nivel máximo con el que se puede practicar un jutsu.
static func dojo_max_level(id: String) -> int:
	return SkillDB.MAX_LEVEL if SkillDB.SKILLS[id].get("upgradable", true) else 1


## Talismán de prueba con un efecto de equipo (valor de un objeto épico).
static func test_item(effect_id: String, param: String, avoid_slot := "") -> Dictionary:
	var e = ItemDB.EFFECTS[effect_id]
	# Su ranura propia; si el trofeo la ocupa, otra cualquiera (el efecto funciona en todas).
	var slot = e.slots[0]
	for s in e.slots + ItemDB.SLOTS:
		if s != avoid_slot:
			slot = s
			break
	var v := 1.0
	if e.has("base"):
		v = float(e.base) * ItemDB.EFFECT_EPIC
		v = snappedf(v, 0.01) if e.get("pct", false) else float(maxi(1, int(round(v))))
	return {"base": "dojo_prueba", "slot": slot, "rarity": "epico", "name": "Talismán de prueba",
		"stats": {}, "effect": {"id": effect_id, "param": param, "value": v}}


## El ninja del dojo según la configuración (ver Save.dojo_config()).
## character: el personaje elegido (sus estadísticas y su pasiva).
static func dojo_player(cfg: Dictionary, forge_levels: Dictionary, character := PlayerDB.DEFAULT):
	var p = PlayerDB.create_player(character)
	p.skills = []
	p.skill_levels = {}
	for e in cfg.skills:
		p.skills.append(e.id)
		p.skill_levels[e.id] = int(e.lvl)
	equip_forge(p, forge_levels)
	var trophy_slot := ""
	if cfg.trophy != "":
		var tr_item = ItemDB.legendary(cfg.trophy)
		trophy_slot = tr_item.slot
		ItemDB.equip(p, tr_item)
	if cfg.effect != "":
		ItemDB.equip(p, test_item(cfg.effect, cfg.param, trophy_slot))
	p.hp = p.max_hp
	return p
