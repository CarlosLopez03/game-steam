extends RefCounted
## Personajes jugables y creación del ninja al empezar una incursión.
##
## Cada personaje: estadísticas, 4 jutsus iniciales, una pasiva (la aplica combat_manager.gd)
## y jutsus exclusivos (en skill_db.gd con "owner": id; solo le salen a él).
## Desbloqueo: unlock = {"kind": "boss" (vencer a Kurogane) | "floor" (llegar al piso N), "value"}.

const Combatant = preload("res://scripts/combat/combatant.gd")

const DEFAULT := "kaito"

const CHARACTERS = {
	"kaito": {
		"name": "Kaito", "title": "Ninja del fuego", "look": "hero", "color": "2f3c5c",
		"desc": "Equilibrado. Quema a sus enemigos y recupera chakra al hacerlo.",
		"hp": 120, "chakra": 100, "regen": 25, "power": 1.25, "crit": 0.12, "dodge": 0.08,
		"skills": ["kunai", "meditar", "bola_fuego", "shuriken"],
		"passive": "llama_viva",
		"unlock": {},
	},
	"akane": {
		"name": "Akane", "title": "Kunoichi del veneno", "look": "kunoichi", "color": "4a2a4f",
		"desc": "Frágil y escurridiza. Envenena, se oculta en la niebla y remata a los envenenados.",
		"hp": 100, "chakra": 100, "regen": 25, "power": 1.3, "crit": 0.15, "dodge": 0.18,
		"skills": ["kunai", "meditar", "senbon", "paso_niebla"],
		"passive": "toxina",
		"unlock": {"kind": "boss", "value": 1, "text": "Vence a Kurogane"},
	},
	"daigo": {
		"name": "Daigo", "title": "Monje de piedra", "look": "stone_monk", "color": "6b5a3a",
		"desc": "Lento y muy resistente. Se cubre con Guardia y castiga con golpes de tierra.",
		"hp": 150, "chakra": 80, "regen": 20, "power": 1.05, "crit": 0.08, "dodge": 0.03,
		"skills": ["kunai", "meditar", "puno_roca", "piel_piedra"],
		"passive": "cuerpo_roca",
		"unlock": {"kind": "floor", "value": 13, "text": "Llega al piso 13 (en el bosque)"},
	},
}

## Pasivas: nombre y texto (la lógica está en combat_manager.gd).
const PASSIVES = {
	"llama_viva": {"name": "Llama viva",
		"desc": "Al aplicar Quemadura recuperas 5 de chakra (una vez por turno)."},
	"toxina": {"name": "Toxina",
		"desc": "Los enemigos envenenados reciben un 25% más de daño de tus golpes."},
	"cuerpo_roca": {"name": "Cuerpo de roca",
		"desc": "Recibes un 10% menos de daño y empiezas cada combate con Guardia."},
}
const LLAMA_VIVA_CHAKRA := 5
const TOXINA_BONUS := 0.25
const CUERPO_ROCA_REDUCTION := 0.1

## Para compatibilidad: los jutsus iniciales de Kaito.
const STARTING_SKILLS = ["kunai", "meditar", "bola_fuego", "shuriken"]


static func ids() -> Array:
	return CHARACTERS.keys()


static func info(id: String) -> Dictionary:
	return CHARACTERS.get(id, CHARACTERS[DEFAULT])


static func passive_of(id: String) -> String:
	return String(info(id).passive)


## ¿Está desbloqueado con estas estadísticas? bosses_beaten: veces que venciste a Kurogane
## (o tienes algún trofeo); best_floor: piso más alto alcanzado.
static func is_unlocked(id: String, bosses_beaten: int, best_floor: int) -> bool:
	var u: Dictionary = info(id).unlock
	match String(u.get("kind", "")):
		"boss":
			return bosses_beaten >= int(u.value)
		"floor":
			return best_floor >= int(u.value)
	return true


static func create_player(character := DEFAULT):
	if not CHARACTERS.has(character):
		character = DEFAULT
	var c: Dictionary = CHARACTERS[character]
	var p = Combatant.new()
	p.id = "player"
	p.character = character
	p.display_name = c.name
	p.is_player = true
	p.look = c.look
	p.color = Color(c.color)
	p.max_hp = c.hp
	p.hp = c.hp
	p.max_chakra = c.chakra
	p.chakra = int(c.chakra * 0.6)
	p.chakra_regen = c.regen
	p.power = c.power
	p.crit_chance = c.crit
	p.dodge = c.dodge
	for id in c.skills:
		p.skills.append(id)
		p.skill_levels[id] = 1
	return p
