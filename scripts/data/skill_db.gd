extends RefCounted
## Base de datos de jutsus, elementos y estados alterados.
## Para añadir un jutsu nuevo basta con añadir una entrada a SKILLS.
##
## Campos de un jutsu:
##   name, element, cost (chakra), cd (turnos de recarga), target (enemy | all_enemies | self)
##   power        daño base (sube 30% por nivel)
##   melee        true = el personaje se lanza hacia el objetivo
##   apply        estados que aplica al objetivo: {"burn": 2}
##   self_apply   estados que se aplica a sí mismo: {"guard": 1}
##   stun_chance  probabilidad de aturdir
##   heal         curación (sube 30% por nivel)
##   chakra_gain  chakra que recupera
##   special      lógica única: detonate_burn, spread_burn, bonus_vs_bleed, execute, cleanse
##   pool         false = no aparece como recompensa nueva
##   upgradable   false = no se puede mejorar

const MAX_SKILLS := 8
const MAX_LEVEL := 3

const ELEMENTS = {
	"neutral": {"name": "Neutral", "color": "c9c6d6"},
	"fuego": {"name": "Fuego", "color": "ff7a3d"},
	"viento": {"name": "Viento", "color": "7fdc9a"},
	"rayo": {"name": "Rayo", "color": "ffd84a"},
	"tierra": {"name": "Tierra", "color": "c79a5b"},
	"agua": {"name": "Agua", "color": "4ab3ff"},
	"sombra": {"name": "Sombra", "color": "b38cff"},
}

const STATUSES = {
	"burn": {"name": "Quemadura", "short": "QUE", "color": "ff7a3d",
		"desc": "Recibe 2 de daño por acumulación al inicio de su turno. Pierde 1 acumulación por turno."},
	"bleed": {"name": "Sangrado", "short": "SAN", "color": "e0475b",
		"desc": "Recibe 1 de daño por acumulación al inicio de su turno. Pierde 1 acumulación por turno."},
	"stun": {"name": "Aturdido", "short": "ATU", "color": "ffd84a",
		"desc": "Pierde su próximo turno."},
	"mark": {"name": "Marca de sombra", "short": "MAR", "color": "b38cff",
		"desc": "El próximo golpe que reciba hace +60% de daño."},
	"weak": {"name": "Debilitado", "short": "DEB", "color": "9aa0b5",
		"desc": "Hace 25% menos de daño."},
	"guard": {"name": "Guardia", "short": "GUA", "color": "6fb7ff",
		"desc": "Recibe 50% menos de daño."},
	"seal": {"name": "Chakra sellado", "short": "SEL", "color": "d16bd6",
		"desc": "No puede usar jutsus que cuestan chakra."},
}

const SKILLS = {
	# --- Iniciales ---
	"kunai": {"name": "Kunai", "element": "neutral", "cost": 0, "cd": 0, "target": "enemy",
		"power": 12, "melee": true, "pool": false,
		"desc": "Ataque básico. Inflige 12 de daño."},
	"meditar": {"name": "Meditar", "element": "neutral", "cost": 0, "cd": 2, "target": "self",
		"chakra_gain": 40, "self_apply": {"guard": 1}, "pool": false, "upgradable": false,
		"desc": "Recupera 40 de chakra y obtienes Guardia hasta tu próximo turno."},
	"bola_fuego": {"name": "Bola de fuego", "element": "fuego", "cost": 20, "cd": 1, "target": "enemy",
		"power": 18, "apply": {"burn": 2}, "pool": false,
		"desc": "Inflige 18 de daño y aplica 2 de Quemadura."},
	"shuriken": {"name": "Shuriken giratorio", "element": "viento", "cost": 15, "cd": 1, "target": "all_enemies",
		"power": 7, "apply": {"bleed": 1}, "pool": false,
		"desc": "Golpea a todos los enemigos: 7 de daño y 1 de Sangrado."},

	# --- Recompensas ---
	"llamarada": {"name": "Llamarada del dragón", "element": "fuego", "cost": 35, "cd": 3, "target": "enemy",
		"power": 28, "apply": {"burn": 3},
		"desc": "Inflige 28 de daño y aplica 3 de Quemadura."},
	"mar_llamas": {"name": "Mar de llamas", "element": "fuego", "cost": 40, "cd": 3, "target": "all_enemies",
		"power": 11, "apply": {"burn": 2},
		"desc": "Golpea a todos: 11 de daño y 2 de Quemadura."},
	"kunai_explosivo": {"name": "Kunai explosivo", "element": "fuego", "cost": 20, "cd": 2, "target": "enemy",
		"power": 12, "special": "detonate_burn",
		"desc": "Inflige 12 de daño, +6 por cada Quemadura del objetivo. Consume sus Quemaduras."},
	"vendaval": {"name": "Vendaval cortante", "element": "viento", "cost": 25, "cd": 2, "target": "all_enemies",
		"power": 9, "special": "spread_burn",
		"desc": "Golpea a todos: 9 de daño. Si algún enemigo arde, todos reciben la mitad de su Quemadura."},
	"hoja_viento": {"name": "Hoja de viento", "element": "viento", "cost": 15, "cd": 1, "target": "enemy",
		"power": 13, "apply": {"bleed": 2},
		"desc": "Inflige 13 de daño y aplica 2 de Sangrado."},
	"lanza_rayo": {"name": "Lanza de rayo", "element": "rayo", "cost": 30, "cd": 2, "target": "enemy",
		"power": 20, "special": "bonus_vs_bleed",
		"desc": "Inflige 20 de daño. Daño doble si el objetivo tiene Sangrado."},
	"cadena_rayo": {"name": "Descarga en cadena", "element": "rayo", "cost": 35, "cd": 3, "target": "all_enemies",
		"power": 13, "stun_chance": 0.3,
		"desc": "Golpea a todos: 13 de daño con 30% de aturdir a cada uno."},
	"puno_roca": {"name": "Puño de roca", "element": "tierra", "cost": 25, "cd": 2, "target": "enemy",
		"power": 20, "melee": true, "stun_chance": 0.5,
		"desc": "Inflige 20 de daño con 50% de aturdir."},
	"piel_piedra": {"name": "Piel de piedra", "element": "tierra", "cost": 20, "cd": 3, "target": "self",
		"heal": 10, "self_apply": {"guard": 2},
		"desc": "Te curas 10 y obtienes Guardia durante 2 turnos enemigos."},
	"prision_agua": {"name": "Prisión de agua", "element": "agua", "cost": 30, "cd": 3, "target": "enemy",
		"power": 8, "apply": {"stun": 1},
		"desc": "Inflige 8 de daño y aturde al objetivo."},
	"ola_curativa": {"name": "Ola curativa", "element": "agua", "cost": 30, "cd": 3, "target": "self",
		"heal": 25, "special": "cleanse",
		"desc": "Te curas 25 y eliminas Quemadura, Sangrado, Debilidad y Sello."},
	"marca_sombra": {"name": "Marca de sombra", "element": "sombra", "cost": 10, "cd": 1, "target": "enemy",
		"power": 5, "apply": {"mark": 1},
		"desc": "Inflige 5 de daño y marca al objetivo: su próximo golpe recibido hace +60%."},
	"ejecucion": {"name": "Ejecución sombría", "element": "sombra", "cost": 40, "cd": 4, "target": "enemy",
		"power": 24, "melee": true, "special": "execute",
		"desc": "Inflige 24 de daño. x2.5 si el objetivo tiene menos del 30% de vida."},

	# --- Academia: bloqueados hasta desbloquearlos en la aldea con tinta ---
	"llama_devoradora": {"name": "Llama devoradora", "element": "fuego", "cost": 25, "cd": 2, "target": "enemy",
		"power": 16, "apply": {"burn": 1}, "heal": 8, "academy": true,
		"desc": "Inflige 16 de daño y aplica 1 de Quemadura. Si acierta, te curas 8."},
	"danza_cuchillas": {"name": "Danza de cuchillas", "element": "viento", "cost": 25, "cd": 2, "target": "all_enemies",
		"power": 6, "apply": {"bleed": 2}, "academy": true,
		"desc": "Golpea a todos: 6 de daño y 2 de Sangrado."},
	"rayo_conductor": {"name": "Rayo conductor", "element": "rayo", "cost": 25, "cd": 2, "target": "enemy",
		"power": 17, "special": "bonus_vs_weak", "academy": true,
		"desc": "Inflige 17 de daño. Daño doble si el objetivo está Debilitado."},
	"estacas_piedra": {"name": "Estacas de piedra", "element": "tierra", "cost": 25, "cd": 2, "target": "enemy",
		"power": 14, "apply": {"bleed": 3}, "academy": true,
		"desc": "Inflige 14 de daño y aplica 3 de Sangrado."},
	"torrente": {"name": "Torrente", "element": "agua", "cost": 30, "cd": 3, "target": "all_enemies",
		"power": 9, "apply": {"weak": 2}, "academy": true,
		"desc": "Golpea a todos: 9 de daño y los Debilita durante 2 turnos (hacen menos daño)."},
	"sello_maldito": {"name": "Sello maldito", "element": "sombra", "cost": 20, "cd": 2, "target": "enemy",
		"power": 8, "apply": {"mark": 1, "weak": 1}, "academy": true,
		"desc": "Inflige 8 de daño, marca al objetivo y lo Debilita."},
}

## Jutsus de la academia desbloqueados para la incursión actual (lo pone Run.new_run).
static var unlocked: Array = []


## ¿Puede salir este jutsu en recompensas, tiendas y eventos?
static func in_pool(id: String) -> bool:
	var s = SKILLS[id]
	return s.get("pool", true) and (not s.get("academy", false) or id in unlocked)


## Ids de los jutsus de la academia, en orden.
static func academy_skills() -> Array:
	return SKILLS.keys().filter(func(id): return SKILLS[id].get("academy", false))


static func element_color(element: String) -> Color:
	return Color(ELEMENTS.get(element, ELEMENTS.neutral).color)


static func status_color(key: String) -> Color:
	return Color(STATUSES[key].color)


## Jutsus que el jugador ya tiene y aún puede mejorar.
static func trainable(player) -> Array:
	return player.skills.filter(func(id):
		return SKILLS[id].get("upgradable", true) and int(player.skill_levels.get(id, 1)) < MAX_LEVEL)


## Jutsus nuevos que el jugador podría aprender (si tiene hueco).
static func learnable(player) -> Array:
	if player.skills.size() >= MAX_SKILLS:
		return []
	var out: Array = []
	for id in SKILLS:
		if not (id in player.skills) and in_pool(id):
			out.append(id)
	return out


## Opciones de recompensa: jutsus nuevos o mejoras de los que ya tienes.
static func reward_options(player, count: int) -> Array:
	var candidates: Array = []
	for id in SKILLS:
		var s = SKILLS[id]
		if id in player.skills:
			if s.get("upgradable", true) and int(player.skill_levels.get(id, 1)) < MAX_LEVEL:
				candidates.append(id)
		elif in_pool(id) and player.skills.size() < MAX_SKILLS:
			candidates.append(id)
	candidates.shuffle()
	return candidates.slice(0, count)
