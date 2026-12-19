extends RefCounted
## Espíritus acompañantes: se lleva uno a la vez (se elige en la aldea, pestaña «Espíritus»).
## Dan un bono pequeño y te acompañan en combate. Se consiguen por logros o con recursos.
##
## bonus: {"kind": dodge | crit | max_hp | gold | start_chakra, "value"}
## unlock: {"kind": boss2 (vencer a Sayo) | codex (entradas de la enciclopedia) | kills (enemigos
##          derrotados en total), "value"}  o  {"kind": "buy", "resource": acero | tinta, "value": coste}
##
## Ofrendas (H-4, 0.5): en el santuario de la aldea cada espíritu sube a nivel 2 y 3 con acero y
## tinta, y su bono crece (×1,5 y ×2). Es un gasto para cuando ya se tiene todo lo demás.
const MAX_LEVEL := 3
const LEVEL_MULT := {1: 1.0, 2: 1.5, 3: 2.0}
const OFFERING_COST := {2: {"acero": 60, "tinta": 60}, 3: {"acero": 120, "tinta": 120}}

const COMPANIONS = {
	"zorro": {"name": "Zorro de niebla", "color": "e8eef5",
		"desc": "Un zorrito de niebla que se escurre entre los golpes.",
		"bonus": {"kind": "dodge", "value": 0.03},
		"unlock": {"kind": "boss2", "value": 1, "text": "Vence a Sayo, la Dama de la Niebla"}},
	"cuervo": {"name": "Cuervo mensajero", "color": "2e2a3a",
		"desc": "Trae noticias de cada rincón... y alguna moneda brillante.",
		"bonus": {"kind": "gold", "value": 0.05},
		"unlock": {"kind": "codex", "value": 60, "text": "Descubre 60 entradas de la enciclopedia"}},
	"luciernaga": {"name": "Luciérnaga guía", "color": "c8f06a",
		"desc": "Su luz señala los puntos débiles del enemigo.",
		"bonus": {"kind": "crit", "value": 0.03},
		"unlock": {"kind": "kills", "value": 100, "text": "Derrota a 100 enemigos en total"}},
	"tanuki": {"name": "Tanuki", "color": "8a6a4a",
		"desc": "Glotón y robusto: comparte contigo su buena salud.",
		"bonus": {"kind": "max_hp", "value": 8},
		"unlock": {"kind": "buy", "resource": "acero", "value": 150}},
	"koi": {"name": "Carpa koi espiritual", "color": "f08a4a",
		"desc": "Nada en el aire y llena de calma tu chakra.",
		"bonus": {"kind": "start_chakra", "value": 10},
		"unlock": {"kind": "buy", "resource": "tinta", "value": 150}},
}


static func ids() -> Array:
	return COMPANIONS.keys()


static func info(id: String) -> Dictionary:
	return COMPANIONS.get(id, {})


## Coste de subir al nivel siguiente ({} si ya está al máximo).
static func offering_cost(level: int) -> Dictionary:
	return OFFERING_COST.get(level + 1, {})


## Valor del bono a ese nivel (los enteros, como vida y chakra, se redondean).
static func level_value(id: String, level := 1) -> float:
	var b: Dictionary = COMPANIONS[id].bonus
	var v = float(b.value) * float(LEVEL_MULT.get(clampi(level, 1, MAX_LEVEL), 1.0))
	if String(b.kind) in ["max_hp", "start_chakra"]:
		v = round(v)
	return v


## Texto del bono, p. ej. «+3% de esquiva».
static func bonus_text(id: String, level := 1) -> String:
	var b: Dictionary = COMPANIONS[id].bonus
	var v = level_value(id, level)
	match String(b.kind):
		"dodge":
			return TranslationServer.translate("+%d%% de esquiva") % int(round(v * 100))
		"crit":
			return TranslationServer.translate("+%d%% de crítico") % int(round(v * 100))
		"gold":
			return TranslationServer.translate("+%d%% de ryō en los combates") % int(round(v * 100))
		"max_hp":
			return TranslationServer.translate("+%d de vida máxima") % int(v)
		"start_chakra":
			return TranslationServer.translate("+%d de chakra al empezar cada combate") % int(v)
	return ""


## ¿Lo consigues por logro con estos datos? (Los de compra se compran en la aldea.)
## progress: {"boss2": n, "codex": n, "kills": n}
static func earned(id: String, progress: Dictionary) -> bool:
	var u: Dictionary = COMPANIONS[id].unlock
	if String(u.kind) == "buy":
		return false
	return int(progress.get(String(u.kind), 0)) >= int(u.value)


## Bonos que se aplican al crear al ninja (los de combate y ryō se miran al usarlos).
static func apply(player, id: String, level := 1) -> void:
	player.companion = id if COMPANIONS.has(id) else ""
	player.companion_level = clampi(level, 1, MAX_LEVEL) if player.companion != "" else 1
	if player.companion == "":
		return
	var b: Dictionary = COMPANIONS[id].bonus
	var v = level_value(id, player.companion_level)
	match String(b.kind):
		"dodge":
			player.dodge += v
		"crit":
			player.crit_chance += v
		"max_hp":
			player.max_hp += int(v)
			player.hp += int(v)


## Valor del bono de un tipo para el acompañante que llevas (0 si no da ese).
static func bonus(id: String, kind: String, level := 1) -> float:
	if not COMPANIONS.has(id):
		return 0.0
	var b: Dictionary = COMPANIONS[id].bonus
	return level_value(id, level) if String(b.kind) == kind else 0.0
