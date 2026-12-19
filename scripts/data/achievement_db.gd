extends RefCounted
## Tablón de la aldea: logros permanentes y misiones.
##
## Logros (30, en 6 grupos): se consiguen una vez y para siempre al cumplir su condición, que se
## mira en el perfil (ver save_system.achievement_facts). Cada uno da un título; algunos dan además
## un adorno de la aldea (adorno) o una skin nueva (skin). Sus ids serán los logros de Steam.
##
## Misiones: hay 3 activas a la vez. Su progreso se acumula entre incursiones (las de práctica,
## con semilla elegida, no cuentan). Al cumplirla se cobra en el tablón y sale otra.

const GROUPS := ["progreso", "combate", "personajes", "sellos", "aldea", "coleccion"]
const GROUP_NAMES := {"progreso": "Progreso", "combate": "Combate", "personajes": "Personajes",
	"sellos": "Sellos", "aldea": "Aldea", "coleccion": "Colección"}  # i18n

## fact: dato del perfil que se mira; value: lo que hay que alcanzar.
const LOGROS := {
	# Progreso
	"primera_victoria": {"group": "progreso", "name": "Primera victoria", "desc": "Gana una incursión.",
		"fact": "wins", "value": 1, "title": "Ninja de la senda"},
	"piso_10": {"group": "progreso", "name": "Hacia el bosque", "desc": "Llega al piso 10.",
		"fact": "best_floor", "value": 10, "title": "Explorador del bambú"},
	"sayo": {"group": "progreso", "name": "Niebla disipada", "desc": "Vence a Sayo, la Dama de la Niebla.",
		"fact": "boss2", "value": 1, "title": "Disipador de la niebla"},
	"victorias_10": {"group": "progreso", "name": "Diez victorias", "desc": "Gana 10 incursiones.",
		"fact": "wins", "value": 10, "title": "Veterano"},
	"sayo_5": {"group": "progreso", "name": "Señor del bosque", "desc": "Vence a Sayo 5 veces.",
		"fact": "boss2", "value": 5, "title": "Señor del bosque"},
	"incursiones_25": {"group": "progreso", "name": "Incansable", "desc": "Termina 25 incursiones.",
		"fact": "runs", "value": 25, "title": "Incansable"},
	# Combate
	"kills_100": {"group": "combate", "name": "Cien enemigos", "desc": "Derrota a 100 enemigos.",
		"fact": "kills", "value": 100, "title": "Cazador"},
	"kills_500": {"group": "combate", "name": "Quinientos enemigos", "desc": "Derrota a 500 enemigos.",
		"fact": "kills", "value": 500, "title": "Azote de bandidos"},
	"kills_1500": {"group": "combate", "name": "Mil quinientos enemigos", "desc": "Derrota a 1500 enemigos.",
		"fact": "kills", "value": 1500, "title": "Sombra temida", "adorno": "estandarte"},
	"elites_10": {"group": "combate", "name": "Cazador de élites", "desc": "Vence a 10 élites.",
		"fact": "elites", "value": 10, "title": "Cazador de élites"},
	"elites_50": {"group": "combate", "name": "Rompeélites", "desc": "Vence a 50 élites.",
		"fact": "elites", "value": 50, "title": "Rompeélites", "adorno": "campana"},
	# Personajes
	"gana_kaito": {"group": "personajes", "name": "Fuego que no se apaga", "desc": "Gana una incursión con Kaito.",
		"fact": "win_kaito", "value": 1, "title": "Llama viva"},
	"gana_akane": {"group": "personajes", "name": "Veneno lento", "desc": "Gana una incursión con Akane.",
		"fact": "win_akane", "value": 1, "title": "Toxina silenciosa"},
	"gana_daigo": {"group": "personajes", "name": "La montaña no se mueve", "desc": "Gana una incursión con Daigo.",
		"fact": "win_daigo", "value": 1, "title": "Muro de piedra"},
	"gana_tres": {"group": "personajes", "name": "Tres caminos", "desc": "Gana una incursión con cada personaje.",
		"fact": "chars_won", "value": 3, "title": "Maestro de estilos", "adorno": "farol"},
	"sayo_tres": {"group": "personajes", "name": "Tres nieblas", "desc": "Vence a Sayo con cada personaje.",
		"fact": "sayo_chars", "value": 3, "title": "Leyenda de la aldea"},
	# Sellos
	"sello_1": {"group": "sellos", "name": "Primer sello", "desc": "Gana una incursión con el Sello 1.",
		"fact": "best_seal", "value": 1, "title": "Sellado"},
	"sello_3": {"group": "sellos", "name": "Tres sellos", "desc": "Gana una incursión con el Sello 3.",
		"fact": "best_seal", "value": 3, "title": "Portador de sellos"},
	"sello_5_kaito": {"group": "sellos", "name": "Kaito, quinto sello", "desc": "Gana con Kaito con el Sello 5.",
		"fact": "seal_kaito", "value": 5, "title": "Brasa indomable", "skin": "kaito_tormenta"},
	"sello_5_akane": {"group": "sellos", "name": "Akane, quinto sello", "desc": "Gana con Akane con el Sello 5.",
		"fact": "seal_akane", "value": 5, "title": "Veneno de luna", "skin": "akane_luna"},
	"sello_5_daigo": {"group": "sellos", "name": "Daigo, quinto sello", "desc": "Gana con Daigo con el Sello 5.",
		"fact": "seal_daigo", "value": 5, "title": "Roca eterna", "skin": "daigo_jade"},
	"sello_10": {"group": "sellos", "name": "Décimo sello", "desc": "Gana una incursión con el Sello 10.",
		"fact": "best_seal", "value": 10, "title": "Rompesellos", "adorno": "torii"},
	# Aldea
	"forja_1": {"group": "aldea", "name": "Pieza maestra", "desc": "Sube una pieza de la herrería al nivel máximo.",
		"fact": "forge_max", "value": 1, "title": "Aprendiz de herrero"},
	"forja_3": {"group": "aldea", "name": "Equipo legendario", "desc": "Sube las tres piezas de la herrería al nivel máximo.",
		"fact": "forge_max", "value": 3, "title": "Maestro herrero"},
	"academia": {"group": "aldea", "name": "Biblioteca completa", "desc": "Aprende todos los jutsus de la academia.",
		"fact": "academy_pct", "value": 100, "title": "Erudito"},
	"trofeos": {"group": "aldea", "name": "Sala llena", "desc": "Consigue los 6 trofeos de Kurogane.",
		"fact": "trophies", "value": 6, "title": "Guardián de leyendas"},
	# Colección
	"codex_mitad": {"group": "coleccion", "name": "Medio libro", "desc": "Completa la mitad de la enciclopedia.",
		"fact": "codex_pct", "value": 50, "title": "Curioso"},
	"codex_todo": {"group": "coleccion", "name": "El libro entero", "desc": "Completa la enciclopedia.",
		"fact": "codex_pct", "value": 100, "title": "Sabio de la senda", "adorno": "cerezo"},
	"espiritus": {"group": "coleccion", "name": "Santuario lleno", "desc": "Consigue los 5 espíritus acompañantes.",
		"fact": "companions", "value": 5, "title": "Amigo de los espíritus", "adorno": "zorro"},
	"skins_6": {"group": "coleccion", "name": "Armario ninja", "desc": "Consigue 6 skins.",
		"fact": "skins", "value": 6, "title": "Elegante"},
}

const ADORNOS := {"farol": "Guirnalda de faroles", "estandarte": "Estandartes", "cerezo": "Gran cerezo",
	"campana": "Torre de la campana", "zorro": "Estatua del zorro", "torii": "Torii de la colina"}  # i18n


static func ids() -> Array:
	return LOGROS.keys()


static func info(id: String) -> Dictionary:
	return LOGROS.get(id, {})


static func of_group(group: String) -> Array:
	return LOGROS.keys().filter(func(id): return String(LOGROS[id].group) == group)


## Progreso de un logro: [actual (sin pasar del objetivo), objetivo].
static func progress(id: String, facts: Dictionary) -> Array:
	var l = info(id)
	var v = int(l.get("value", 1))
	return [mini(int(facts.get(String(l.get("fact", "")), 0)), v), v]


## Logros cumplidos según los datos del perfil.
static func met(facts: Dictionary) -> Array:
	return LOGROS.keys().filter(func(id): return int(facts.get(String(LOGROS[id].fact), 0)) >= int(LOGROS[id].value))


## Texto del premio extra (adorno o skin), o "".
static func extra_text(id: String) -> String:
	var l = info(id)
	if l.has("adorno"):
		return "Adorno"
	if l.has("skin"):
		return "Skin nueva"
	return ""


# --- Misiones --------------------------------------------------------------------------------

## text: con %d (objetivo) y, en floor_char, %s (personaje). gain: cómo avanza con una incursión
## (ver mission_gain). Los premios van emparejados con los objetivos.
const MISSIONS := {
	"kills": {"text": "Derrota a %d enemigos", "targets": [20, 30, 45], "rewards": [40, 60, 90]},
	"elites": {"text": "Vence a %d élites", "targets": [2, 3, 5], "rewards": [50, 70, 110]},
	"events": {"text": "Resuelve %d eventos", "targets": [3, 5, 7], "rewards": [40, 60, 80]},
	"floor_char": {"text": "Llega al piso %d con %s", "targets": [8, 10, 12, 14], "rewards": [50, 70, 100, 130]},
	"kurogane": {"text": "Vence a Kurogane %d veces", "text1": "Vence a Kurogane", "targets": [1, 2, 3], "rewards": [60, 110, 150]},
	"sayo": {"text": "Vence a Sayo", "targets": [1], "rewards": [150]},
	"bought": {"text": "Compra %d cosas en la tienda", "targets": [3, 5, 8], "rewards": [40, 60, 90]},
	"rested": {"text": "Descansa %d veces en un santuario", "targets": [2, 3, 5], "rewards": [40, 55, 80]},
	"codex": {"text": "Descubre %d entradas nuevas de la enciclopedia", "targets": [3, 5, 8], "rewards": [50, 70, 100]},
	"win": {"text": "Gana %d incursiones", "text1": "Gana una incursión", "targets": [1, 2], "rewards": [80, 150]},
	"win_seal": {"text": "Gana una incursión con el Sello %d o más", "targets": [1, 2, 3], "rewards": [100, 120, 150]},
}
const RESOURCES := ["acero", "tinta"]


## Nueva misión al azar, distinta de las que ya hay. ctx: {"characters": [desbloqueados],
## "codex_left": entradas por descubrir, "seal_open": sello más alto abierto en algún personaje}.
static func new_mission(rng: RandomNumberGenerator, active: Array, ctx: Dictionary) -> Dictionary:
	var used = active.map(func(m): return String(m.get("kind", "")))
	var pool: Array = []
	for kind in MISSIONS:
		if kind in used:
			continue
		if kind == "codex" and int(ctx.get("codex_left", 0)) < 8:
			continue
		if kind == "win_seal" and int(ctx.get("seal_open", 0)) < 1:
			continue
		pool.append(kind)
	if pool.is_empty():
		pool = ["kills"]
	var kind = String(pool[rng.randi() % pool.size()])
	var def: Dictionary = MISSIONS[kind]
	var n = def.targets.size()
	if kind == "win_seal":
		n = mini(n, int(ctx.get("seal_open", 1)))
	var i = rng.randi() % n
	var m = {"kind": kind, "target": int(def.targets[i]), "progress": 0,
		"reward": int(def.rewards[i]), "resource": RESOURCES[rng.randi() % RESOURCES.size()]}
	if kind == "floor_char":
		var chars: Array = ctx.get("characters", ["kaito"])
		m["character"] = String(chars[rng.randi() % chars.size()]) if not chars.is_empty() else "kaito"
	return m


## Texto de la misión (sin traducir el personaje: names es {id: nombre ya traducido}).
static func mission_text(m: Dictionary, names := {}) -> String:
	var def: Dictionary = MISSIONS.get(String(m.get("kind", "")), MISSIONS.kills)
	if String(m.kind) == "floor_char":
		var who = String(m.get("character", ""))
		return def.text % [int(m.target), names.get(who, who)]
	if int(m.target) == 1 and def.has("text1"):
		return def.text1
	if "%d" in def.text:
		return def.text % int(m.target)
	return def.text


## Cuánto avanza una misión con una incursión terminada. run: run_summary() más
## {"won", "character", "floor" (piso alcanzado), "bought", "rested"}.
## floor_char y win_seal no suman: guardan lo mejor (por eso devuelve el progreso nuevo).
static func mission_progress(m: Dictionary, run: Dictionary) -> int:
	var p = int(m.get("progress", 0))
	var won = bool(run.get("won", false))
	match String(m.kind):
		"kills": return p + int(run.get("kills", 0))
		"elites": return p + int(run.get("elites", 0))
		"events": return p + int(run.get("events", 0))
		"kurogane": return p + int(run.get("boss", 0))
		"sayo": return p + int(run.get("boss2", 0))
		"bought": return p + int(run.get("bought", 0))
		"rested": return p + int(run.get("rested", 0))
		"codex": return p + int(run.get("codex", 0))
		"win": return p + (1 if won else 0)
		"floor_char":
			if String(run.get("character", "")) == String(m.get("character", "")):
				return maxi(p, int(run.get("floor", 0)))
		"win_seal":
			if won:
				return maxi(p, int(run.get("seal", 0)))
	return p


static func mission_done(m: Dictionary) -> bool:
	return int(m.get("progress", 0)) >= int(m.get("target", 1))
