extends RefCounted
## Sellos: dificultad voluntaria por niveles (1-10), de cada personaje. Ganar una incursión con
## un personaje en el Sello N le abre el N+1 (el 1 se abre con su primera victoria). Cada nivel
## suma su regla a las de los anteriores. A cambio, +10% de acero y tinta por nivel.
##
## Los efectos se guardan como modificadores de la incursión (Run.mods), igual que el trofeo:
##   enemy_hp / enemy_power   (+fracción)        boss_hp     (+fracción, solo jefes)
##   elite_weight             (×, élites)       awakened    (élites despertados por mapa)
##   victory_heal / rest_heal (× la curación)   shop_price  (× los precios de la tienda)
##   start_hp                 (× vida máxima al empezar)
##   seal                     (nivel elegido)

const MAX := 10
const REWARD_PER_LEVEL := 0.1

const RULES = [
	{"text": "Enemigos +10% de vida", "mods": {"enemy_hp": 0.1}},
	{"text": "Más élites en el mapa", "mods": {"elite_weight": 1.5}},
	{"text": "Enemigos +10% de daño", "mods": {"enemy_power": 0.1}},
	{"text": "El respiro tras cada combate cura la mitad", "mods": {"victory_heal": 0.5}},
	{"text": "La tienda cuesta un 25% más", "mods": {"shop_price": 1.25}},
	{"text": "Los santuarios curan la mitad", "mods": {"rest_heal": 0.5}},
	{"text": "Kurogane y Sayo +20% de vida", "mods": {"boss_hp": 0.2}},
	{"text": "Dos élites despertados por mapa", "mods": {"awakened": 2}},
	{"text": "Empiezas con un 10% menos de vida máxima", "mods": {"start_hp": 0.9}},
	{"text": "Enemigos otro +10% de vida y de daño", "mods": {"enemy_hp": 0.1, "enemy_power": 0.1}},
]

## Cómo se combinan los modificadores repetidos (con los del trofeo, por ejemplo).
const ADD := ["enemy_hp", "enemy_power", "boss_hp"]
const MUL := ["elite_weight", "victory_heal", "rest_heal", "shop_price", "start_hp"]


## Reglas activas en un nivel (las de los niveles 1..level).
static func rules(level: int) -> Array:
	return RULES.slice(0, clampi(level, 0, MAX))


## Modificadores de un nivel, ya sumados.
static func mods(level: int) -> Dictionary:
	var out := {}
	for r in rules(level):
		out = merge(out, r.mods)
	if level > 0:
		out["seal"] = clampi(level, 0, MAX)
	return out


## Junta dos juegos de modificadores (p. ej. trofeo + sello) sin pisar ninguno.
static func merge(a: Dictionary, b: Dictionary) -> Dictionary:
	var out = a.duplicate()
	for k in b:
		if not out.has(k):
			out[k] = b[k]
		elif k in ADD:
			out[k] = float(out[k]) + float(b[k])
		elif k in MUL:
			out[k] = float(out[k]) * float(b[k])
		else:
			out[k] = maxi(int(out[k]), int(b[k])) if typeof(b[k]) == TYPE_INT else b[k]
	return out


## Bono de recursos por jugar con un sello.
static func reward(level: int) -> float:
	return REWARD_PER_LEVEL * clampi(level, 0, MAX)


## Nivel más alto que puede elegir un personaje según su mejor sello ganado (-1 = aún no ha ganado).
static func max_open(best_won: int) -> int:
	return 0 if best_won < 0 else mini(MAX, best_won + 1)
