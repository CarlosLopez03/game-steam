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
##   special      lógica única: detonate_burn, spread_burn, bonus_vs_bleed, bonus_vs_weak, execute, cleanse,
##                detonate_poison (+4 por Veneno), from_fog (doble si empezaste el turno en la Niebla),
##                double_poison (duplica el Veneno), stun_if_guard (aturde si tienes Guardia),
##                missing_hp (+1 de daño por cada 4 de vida que te falte)
##   owner        exclusivo de un personaje (player_db.gd): solo le sale a él
##   hits         golpes seguidos (cada uno puede fallar; los estados se aplican una vez)
##   pool         false = no aparece como recompensa nueva
##   upgradable   false = no se puede mejorar
##   ultimate     definitivo: muy caro, solo desde ULTIMATE_FROM_DEPTH y uno a la vez

const MAX_SKILLS := 8
const MAX_LEVEL := 3
## Definitivos: salen en recompensas desde este piso real (0 = primero; 5 = piso 6) y con esta probabilidad.
const ULTIMATE_FROM_DEPTH := 5
const ULTIMATE_CHANCE := 0.35
const POISON_DETONATE := 4   # Fuego tóxico: daño extra por cada Veneno

## Combos: usar un jutsu de `to` justo después de uno de `from` (sin otro jutsu en medio).
## Solo con jutsus de ataque. effect: shock (+50% y aturde), firestorm (+2 Quemadura),
## mud (Debilita 1), lava (+50% si arde), phantom (no puede fallar).
const COMBOS = [
	{"from": "agua", "to": "rayo", "id": "shock", "name": "Electrocutar", "desc": "+50% de daño y aturde al objetivo."},
	{"from": "viento", "to": "fuego", "id": "firestorm", "name": "Tormenta ígnea", "desc": "+2 de Quemadura a cada objetivo alcanzado."},
	{"from": "tierra", "to": "agua", "id": "mud", "name": "Barro", "desc": "Debilita a cada objetivo alcanzado."},
	{"from": "fuego", "to": "tierra", "id": "lava", "name": "Lava", "desc": "+50% de daño contra objetivos con Quemadura."},
	{"from": "sombra", "to": "viento", "id": "phantom", "name": "Corte fantasma", "desc": "El ataque no puede fallar."},
]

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
	"poison": {"name": "Veneno", "short": "VEN", "color": "8fd14f",
		"desc": "Recibe 1 de daño por acumulación al inicio de su turno. No baja solo: se quita al curarse o al acabar el combate."},
	"fog": {"name": "Niebla", "short": "NIE", "color": "c9d6e3",
		"desc": "+40% de esquiva hasta su próximo turno. Los ataques en área no fallan contra quien está en la niebla."},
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
		"power": 14, "special": "detonate_burn",
		"desc": "Inflige 14 de daño, +8 por cada Quemadura del objetivo. Consume sus Quemaduras."},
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
	"prision_agua": {"name": "Prisión de agua", "element": "agua", "cost": 25, "cd": 3, "target": "enemy",
		"power": 13, "apply": {"stun": 1},
		"desc": "Inflige 13 de daño y aturde al objetivo."},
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
	"torrente": {"name": "Torrente", "element": "agua", "cost": 25, "cd": 2, "target": "all_enemies",
		"power": 11, "apply": {"weak": 2}, "academy": true,
		"desc": "Golpea a todos: 11 de daño y los Debilita durante 2 turnos (hacen menos daño)."},
	"sello_maldito": {"name": "Sello maldito", "element": "sombra", "cost": 20, "cd": 2, "target": "enemy",
		"power": 8, "apply": {"mark": 1, "weak": 1}, "academy": true,
		"desc": "Inflige 8 de daño, marca al objetivo y lo Debilita."},

	# --- 0.5: veneno y niebla para el jugador ---
	"senbon": {"name": "Senbon venenoso", "element": "sombra", "cost": 15, "cd": 1, "target": "enemy",
		"power": 10, "apply": {"poison": 3},
		"desc": "Inflige 10 de daño y aplica 3 de Veneno (no baja solo)."},
	"paso_niebla": {"name": "Paso en la niebla", "element": "agua", "cost": 0, "cd": 3, "target": "self",
		"chakra_gain": 15, "self_apply": {"fog": 1},
		"desc": "Te envuelves en Niebla (+40% de esquiva hasta tu turno) y recuperas 15 de chakra."},
	"golpe_relampago": {"name": "Golpe relámpago", "element": "rayo", "cost": 20, "cd": 1, "target": "enemy",
		"power": 8, "hits": 2, "melee": true,
		"desc": "Dos golpes rápidos de 8 de daño."},
	"temblor": {"name": "Temblor", "element": "tierra", "cost": 30, "cd": 2, "target": "all_enemies",
		"power": 10, "stun_chance": 0.2,
		"desc": "Golpea a todos: 10 de daño con 20% de aturdir a cada uno."},
	"fuego_toxico": {"name": "Fuego tóxico", "element": "fuego", "cost": 25, "cd": 2, "target": "enemy",
		"power": 12, "special": "detonate_poison", "academy": true,
		"desc": "Inflige 12 de daño, +4 por cada Veneno del objetivo (el veneno se queda)."},
	"emboscada": {"name": "Emboscada", "element": "viento", "cost": 20, "cd": 1, "target": "enemy",
		"power": 16, "melee": true, "special": "from_fog", "academy": true,
		"desc": "Inflige 16 de daño. Daño doble si empezaste el turno en la Niebla."},
	"lluvia_acida": {"name": "Lluvia ácida", "element": "agua", "cost": 30, "cd": 2, "target": "all_enemies",
		"power": 6, "apply": {"poison": 2}, "academy": true,
		"desc": "Golpea a todos: 6 de daño y 2 de Veneno."},
	"sombra_niebla": {"name": "Sombra en la niebla", "element": "sombra", "cost": 15, "cd": 2, "target": "enemy",
		"power": 6, "apply": {"mark": 1}, "self_apply": {"fog": 1}, "academy": true,
		"desc": "Inflige 6 de daño, marca al objetivo y te envuelves en Niebla."},

	# --- Exclusivos de cada personaje (owner): solo le salen a él ---
	"puno_igneo": {"name": "Puño ígneo", "element": "fuego", "cost": 15, "cd": 1, "target": "enemy",
		"power": 12, "melee": true, "apply": {"burn": 2}, "owner": "kaito",
		"desc": "Exclusivo de Kaito. Inflige 12 de daño y aplica 2 de Quemadura."},
	"espiral_brasas": {"name": "Espiral de brasas", "element": "fuego", "cost": 30, "cd": 3, "target": "all_enemies",
		"power": 5, "apply": {"burn": 3}, "owner": "kaito",
		"desc": "Exclusivo de Kaito. Golpea a todos: 5 de daño y 3 de Quemadura."},
	"beso_vibora": {"name": "Beso de víbora", "element": "sombra", "cost": 20, "cd": 2, "target": "enemy",
		"power": 8, "melee": true, "special": "double_poison", "owner": "akane",
		"desc": "Exclusivo de Akane. Inflige 8 de daño y duplica el Veneno del objetivo."},
	"velo_humo": {"name": "Velo de humo", "element": "agua", "cost": 15, "cd": 3, "target": "all_enemies",
		"power": 3, "apply": {"weak": 1}, "self_apply": {"fog": 1}, "owner": "akane",
		"desc": "Exclusivo de Akane. Golpea a todos: 3 de daño y los Debilita; te envuelves en Niebla."},
	"golpe_sismico": {"name": "Golpe sísmico", "element": "tierra", "cost": 20, "cd": 2, "target": "enemy",
		"power": 14, "melee": true, "special": "stun_if_guard", "owner": "daigo",
		"desc": "Exclusivo de Daigo. Inflige 14 de daño; si tienes Guardia, aturde seguro."},
	"palma_montana": {"name": "Palma de montaña", "element": "tierra", "cost": 25, "cd": 2, "target": "enemy",
		"power": 12, "melee": true, "special": "missing_hp", "owner": "daigo",
		"desc": "Exclusivo de Daigo. Inflige 12 de daño, +1 por cada 4 de vida que te falte."},

	# --- Definitivos: desde el piso 6, uno a la vez ---
	"fenix": {"name": "Fénix carmesí", "element": "fuego", "cost": 70, "cd": 5, "target": "all_enemies",
		"power": 22, "apply": {"burn": 4}, "ultimate": true, "upgradable": false,
		"desc": "Definitivo. Golpea a todos: 22 de daño y 4 de Quemadura."},
	"tifon": {"name": "Tifón de cuchillas", "element": "viento", "cost": 65, "cd": 5, "target": "all_enemies",
		"power": 8, "hits": 3, "apply": {"bleed": 2}, "ultimate": true, "upgradable": false,
		"desc": "Definitivo. Tres golpes de 8 a todos y 2 de Sangrado."},
	"juicio_trueno": {"name": "Juicio del trueno", "element": "rayo", "cost": 65, "cd": 5, "target": "enemy",
		"power": 45, "stun_chance": 1.0, "ultimate": true, "upgradable": false,
		"desc": "Definitivo. Inflige 45 de daño y aturde al objetivo."},
	"caida_montana": {"name": "Caída de la montaña", "element": "tierra", "cost": 70, "cd": 5, "target": "all_enemies",
		"power": 18, "stun_chance": 0.5, "self_apply": {"guard": 2}, "ultimate": true, "upgradable": false,
		"desc": "Definitivo. Golpea a todos: 18 de daño con 50% de aturdir, y obtienes Guardia durante 2 turnos."},
	"diluvio": {"name": "Diluvio", "element": "agua", "cost": 65, "cd": 5, "target": "all_enemies",
		"power": 12, "apply": {"weak": 2}, "heal": 12, "special": "cleanse", "ultimate": true, "upgradable": false,
		"desc": "Definitivo. Golpea a todos: 12 de daño y Debilita. Te curas 12 por enemigo alcanzado y te purificas."},
	"noche_eterna": {"name": "Noche eterna", "element": "sombra", "cost": 60, "cd": 5, "target": "all_enemies",
		"power": 14, "apply": {"mark": 1, "weak": 2}, "self_apply": {"fog": 1}, "ultimate": true, "upgradable": false,
		"desc": "Definitivo. Golpea a todos: 14 de daño, los marca y Debilita, y te envuelves en Niebla."},
}

## Jutsus de la academia desbloqueados para la incursión actual (lo pone Run.new_run).
static var unlocked: Array = []
## Personaje de la incursión actual: sus exclusivos pueden salir (lo pone Run.new_run).
static var character := "kaito"


## ¿Puede salir este jutsu en recompensas, tiendas y eventos?
## Los definitivos no: solo salen en las recompensas (ver reward_options).
static func in_pool(id: String) -> bool:
	var s = SKILLS[id]
	return s.get("pool", true) and not s.get("ultimate", false) and (not s.get("academy", false) or id in unlocked) \
		and String(s.get("owner", character)) == character


## Personaje dueño de un jutsu exclusivo ("" si es de todos).
static func owner_of(id: String) -> String:
	return String(SKILLS[id].get("owner", ""))


## Exclusivos de un personaje.
static func exclusive_skills(character_id: String) -> Array:
	return SKILLS.keys().filter(func(id): return owner_of(id) == character_id)


static func is_ultimate(id: String) -> bool:
	return SKILLS[id].get("ultimate", false)


static func ultimate_skills() -> Array:
	return SKILLS.keys().filter(func(id): return is_ultimate(id))


## Combos que permiten los jutsus del jugador: [{"combo", "from": [nombres], "to": [nombres]}].
static func player_combos(player) -> Array:
	var out: Array = []
	for c in COMBOS:
		var from: Array = []
		var to: Array = []
		for id in player.skills:
			var s = SKILLS[id]
			if s.element == c.from:
				from.append(TranslationServer.translate(s.name))
			if s.element == c.to and String(s.get("target", "")) in ["enemy", "all_enemies"]:
				to.append(TranslationServer.translate(s.name))
		if not from.is_empty() and not to.is_empty():
			out.append({"combo": c, "from": from, "to": to})
	return out


## El combo que dispara usar `to_element` justo después de `from_element` ({} si ninguno).
static func combo_for(from_element: String, to_element: String) -> Dictionary:
	for c in COMBOS:
		if c.from == from_element and c.to == to_element:
			return c
	return {}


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
## depth: piso real (0 = primero). Desde ULTIMATE_FROM_DEPTH puede salir un definitivo
## (si no llevas ya uno y tienes hueco), en lugar de una de las opciones.
## rng: el azar de la incursión (Run.rng), para que la misma semilla dé lo mismo; sin él, el azar general.
static func reward_options(player, count: int, depth := 0, rng: RandomNumberGenerator = null) -> Array:
	var opts = _base_reward_options(player, count, rng)
	if depth >= ULTIMATE_FROM_DEPTH and player.skills.size() < MAX_SKILLS \
			and not player.skills.any(func(id): return is_ultimate(id)) and (rng.randf() if rng else randf()) < ULTIMATE_CHANCE:
		var ults = ultimate_skills()
		var pick = ults[(rng.randi() if rng else randi()) % ults.size()]
		if opts.size() >= count:
			opts[opts.size() - 1] = pick
		else:
			opts.append(pick)
	return opts


static func _base_reward_options(player, count: int, rng: RandomNumberGenerator = null) -> Array:
	var candidates: Array = []
	for id in SKILLS:
		var s = SKILLS[id]
		if id in player.skills:
			if s.get("upgradable", true) and int(player.skill_levels.get(id, 1)) < MAX_LEVEL:
				candidates.append(id)
		elif in_pool(id) and player.skills.size() < MAX_SKILLS:
			candidates.append(id)
	shuffle_with(candidates, rng)
	return candidates.slice(0, count)


## Baraja con un azar concreto (null = el general). Así la tienda, el botín y las recompensas
## salen de la semilla de la incursión y no cambian con los sonidos ni los adornos de la pantalla.
static func shuffle_with(arr: Array, rng: RandomNumberGenerator) -> void:
	if rng == null:
		arr.shuffle()
		return
	for i in range(arr.size() - 1, 0, -1):
		var j = rng.randi_range(0, i)
		var tmp = arr[i]
		arr[i] = arr[j]
		arr[j] = tmp
