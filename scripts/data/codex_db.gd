extends RefCounted
## Enciclopedia: qué entradas hay y cómo se nombran.
##
## Cada entrada tiene una clave "tipo:id":
##   enemy:lobo   skill:bola_fuego   base:tanto   legend:manto_luna   effect:burn_stacks   event:zorro
## Además se recuerdan los resultados de evento vistos ("outcome:zorro:2:1" = evento, opción,
## resultado), que no cuentan como entradas. Se descubre al verlo: el enemigo al encontrarlo,
## el jutsu al ofrecértelo o aprenderlo, el objeto al encontrarlo, el evento al llegar a él.

const EnemyDB = preload("res://scripts/data/enemy_db.gd")
const SkillDB = preload("res://scripts/data/skill_db.gd")
const ItemDB = preload("res://scripts/data/item_db.gd")
const EventDB = preload("res://scripts/data/event_db.gd")

## Tinta por cada entrada nueva (se cobra al terminar la incursión, como el resto de recursos).
const TINTA_PER_ENTRY := 3

const SECTIONS := ["enemies", "skills", "items", "events"]
const SECTION_NAMES := {"enemies": "Enemigos", "skills": "Jutsus", "items": "Objetos", "events": "Eventos"}  # i18n


## Todas las claves de una sección, en el orden en que se muestran.
static func entries(section: String) -> Array:
	match section:
		"enemies":
			return EnemyDB.ENEMIES.keys().filter(func(id): return not EnemyDB.ENEMIES[id].get("dummy", false)).map(func(id): return "enemy:" + id)
		"skills":
			return SkillDB.SKILLS.keys().map(func(id): return "skill:" + id)
		"items":
			return ItemDB.BASES.keys().map(func(id): return "base:" + id) \
				+ ItemDB.LEGENDARIES.keys().map(func(id): return "legend:" + id) \
				+ ItemDB.EFFECTS.keys().map(func(id): return "effect:" + id)
		"events":
			return EventDB.EVENTS.keys().map(func(id): return "event:" + id)
	return []


static func all_entries() -> Array:
	var out: Array = []
	for s in SECTIONS:
		out += entries(s)
	return out


## ¿Es una entrada de la enciclopedia (y no un resultado de evento ni algo que ya no existe)?
static func is_entry(key: String) -> bool:
	return key in all_entries()


static func kind(key: String) -> String:
	return key.get_slice(":", 0)


static func id_of(key: String) -> String:
	return key.get_slice(":", 1)


## Claves que descubre un objeto: su pieza base (o legendario) y su efecto.
static func item_keys(item: Dictionary) -> Array:
	var out: Array = []
	if item.is_empty():
		return out
	var base = String(item.get("base", ""))
	if ItemDB.LEGENDARIES.has(base):
		out.append("legend:" + base)
	elif ItemDB.BASES.has(base):
		out.append("base:" + base)
	if item.has("effect") and ItemDB.EFFECTS.has(String(item.effect.get("id", ""))):
		out.append("effect:" + String(item.effect.id))
	return out


static func outcome_key(event_id: String, option: int, outcome: int) -> String:
	return "outcome:%s:%d:%d" % [event_id, option, outcome]


## Nombre de la entrada (sin traducir).
static func entry_name(key: String) -> String:
	var id = id_of(key)
	match kind(key):
		"enemy":
			return EnemyDB.ENEMIES[id].name
		"skill":
			return SkillDB.SKILLS[id].name
		"base":
			return ItemDB.BASES[id].name
		"legend":
			return ItemDB.LEGENDARIES[id].name
		"effect":
			return ItemDB.EFFECTS[id].text
		"event":
			return EventDB.EVENTS[id].title
	return id


## En qué pisos puede salir un enemigo (1 = primero), según los grupos del mapa.
static func enemy_floors(id: String) -> String:
	var out: Array = []
	var all_pools := {0: EnemyDB.POOLS}
	all_pools.merge(EnemyDB.ZONE_POOLS)
	for z in all_pools:
		# Pisos de cada nivel, desplazados 9 por zona (el bosque va del 10 al 18)
		var b = 9 * int(z)
		var tiers := {"easy": "%d-%d" % [b + 1, b + 2], "mid": "%d-%d" % [b + 3, b + 5], "hard": "%d-%d" % [b + 6, b + 8],
			"elite": "%d-%d" % [b + 4, b + 8], "boss": str(b + 9)}
		for tier in all_pools[z]:
			for group in all_pools[z][tier]:
				if id in group and not tiers[tier] in out:
					out.append(tiers[tier])
		# Invocados por el jefe de la zona
		for eid in all_pools[z].boss[0]:
			for m in EnemyDB.all_moves(eid):
				if String(m.get("summon", "")) == id and not tiers.boss in out:
					out.append(tiers.boss)
	return ", ".join(out)
