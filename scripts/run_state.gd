extends Node
## Autoload "Run": estado de la incursión actual (persiste entre pantallas).

const PlayerDB = preload("res://scripts/data/player_db.gd")
const EnemyDB = preload("res://scripts/data/enemy_db.gd")
const SkillDB = preload("res://scripts/data/skill_db.gd")
const MapGen = preload("res://scripts/data/map_gen.gd")
const EventDB = preload("res://scripts/data/event_db.gd")
const ShopDB = preload("res://scripts/data/shop_db.gd")
const ItemDB = preload("res://scripts/data/item_db.gd")
const VillageDB = preload("res://scripts/data/village_db.gd")
const CodexDB = preload("res://scripts/data/codex_db.gd")
const ZoneDB = preload("res://scripts/data/zone_db.gd")
const CompanionDB = preload("res://scripts/data/companion_db.gd")
const SkinDB = preload("res://scripts/data/skin_db.gd")
const SeedDB = preload("res://scripts/data/seed_db.gd")
const AchievementDB = preload("res://scripts/data/achievement_db.gd")

## Probabilidad de botín al ganar un combate (los élites siempre dan, como mínimo raro).
const LOOT_CHANCE := {"combat": 0.25, "event": 0.4, "elite": 1.0}
const AWAKENED_GOLD := 1.5   # el élite despertado (segunda fase) da más ryō

const REST_HEAL := 0.35
const VICTORY_HEAL := 0.2

var player
var map: Dictionary = {}
var current := -1            # id del nodo actual (-1 = aún en la entrada)
var visited: Array = []      # ids recorridos, en orden
var floor_idx := 0           # fila del nodo actual dentro de su zona (0-8); el piso real es depth()
var zone := 0                # 0 = valle de Kurogane, 1 = bosque de bambú (ver ZoneDB)
var bosses := 0              # jefes vencidos en esta incursión
var trophy_saved := false    # el trofeo de Kurogane ya está en la sala (al seguir al bosque)
var encounter: Dictionary = {}
var event_id := ""
var seen_events: Array = []
var shop: Array = []          # surtido de la tienda actual
var from_event := false       # el combate actual empezó en un evento
var loot: Array = []          # objetos encontrados pendientes de equipar o dejar
var trophy: Dictionary = {}   # legendario obtenido al vencer al jefe
var trophy_repeat := false    # ya tenías los 6: el del jefe es repetido
var owned_trophies: Array = []   # trofeos que ya tenías al empezar (el jefe suelta los que faltan)
var mods: Dictionary = {}     # dificultad extra por llevar un trofeo (VillageDB.run_mods)
var kills := 0
var elites := 0              # élites vencidos (para los recursos de la aldea)
var reward_bonus := ""       # opción de la recompensa actual con un nivel extra (premio del élite; "" si ninguna)
var salvage := 0             # acero conseguido desmantelando botín
var node_cleared := false    # el nodo actual ya se superó (estás de vuelta en el mapa)
var codex_known: Dictionary = {}   # enciclopedia al empezar (claves vistas)
var codex_new: Array = []          # claves descubiertas en esta incursión
var codex_kills: Dictionary = {}   # enemigo -> vencidos en esta incursión
var room_seed := 0           # azar fijo de la sala actual (al continuar, todo sale igual)
# Para los retos de las skins (ver skin_db.gd)
var bought := 0              # compras en la tienda
var rested := 0              # descansos en santuarios
var sayo_poison := false     # Sayo cayó por el daño del veneno
# Semilla (ver seed_db.gd): fija todo el azar de la incursión
var run_seed := 0            # la de esta incursión (se muestra como código al final)
var seeded := false          # la eligió el jugador: incursión de práctica (sin recursos ni desbloqueos)
var next_seed := 0           # semilla elegida para la próxima new_run (0 = al azar); se gasta al usarla
var rng := RandomNumberGenerator.new()


## Personaje si new_run no recibe uno (pantallas de prueba: --character=ID).
var default_character := PlayerDB.DEFAULT
var default_companion := ""   # ídem para el espíritu (--companion=ID)
var default_skin := ""        # ídem para la skin (--skin=ID)


func new_run(p_mods := {}, p_owned := [], p_unlocked := [], p_known := {}, p_character := "", p_companion := "", p_skin := "", p_companion_level := 1) -> void:
	rng.randomize()
	seeded = next_seed > 0
	run_seed = next_seed if seeded else SeedDB.random_value(rng)
	next_seed = 0
	rng.seed = run_seed   # desde aquí todo el azar de la incursión sale de la semilla
	SkillDB.unlocked = p_unlocked   # jutsus de la academia que pueden salir
	mods = p_mods
	owned_trophies = p_owned
	player = PlayerDB.create_player(p_character if p_character != "" else default_character)
	SkillDB.character = player.character   # sus exclusivos pueden salir
	CompanionDB.apply(player, p_companion if p_companion != "" else default_companion, p_companion_level)   # espíritu acompañante y su bono
	if mods.has("start_hp"):   # Sello 9
		player.max_hp = int(round(player.max_hp * float(mods.start_hp)))
		player.hp = player.max_hp
	var sk = p_skin if p_skin != "" else default_skin
	player.skin = sk if String(SkinDB.info(sk).get("owner", "")) == player.character else ""
	map = MapGen.generate(rng, float(mods.get("elite_weight", 1.0)), 0, int(mods.get("awakened", 1)))
	current = -1
	visited = []
	floor_idx = 0
	zone = 0
	bosses = 0
	trophy_saved = false
	encounter = {}
	event_id = ""
	seen_events = []
	shop = []
	from_event = false
	loot = []
	trophy = {}
	trophy_repeat = false
	kills = 0
	elites = 0
	salvage = 0
	node_cleared = false
	room_seed = 0
	bought = 0
	rested = 0
	sayo_poison = false
	codex_known = p_known
	codex_new = []
	codex_kills = {}


## Pisos de la incursión hasta el final de la zona actual (9 en el valle, 18 en el bosque).
func total_floors() -> int:
	return ZoneDB.FLOORS * (zone + 1)


## Piso real contando las zonas anteriores (0 = el primero). Para dificultad, botín y textos.
func depth() -> int:
	return zone * ZoneDB.FLOORS + floor_idx


## Número de piso para mostrar (1-18).
func floor_num() -> int:
	return depth() + 1


## Tras vencer al jefe de una zona: pasa a la siguiente, con su mapa y un respiro
## (ZoneDB.ENTER_HEAL de la vida y todo el chakra).
func enter_next_zone() -> void:
	zone += 1
	map = MapGen.generate(rng, float(mods.get("elite_weight", 1.0)), zone, int(mods.get("awakened", 1)))
	current = -1
	visited = []
	floor_idx = 0
	encounter = {}
	event_id = ""
	shop = []
	from_event = false
	node_cleared = false
	player.heal(int(player.max_hp * ZoneDB.ENTER_HEAL))
	player.chakra = player.max_chakra


func node(id: int) -> Dictionary:
	return map.nodes[id]


func current_node() -> Dictionary:
	return {} if current < 0 else map.nodes[current]


func reachable() -> Array:
	return MapGen.reachable(map, current)


## Avanza al nodo `id`. Si es un combate, prepara los enemigos.
func enter(id: int) -> Dictionary:
	current = id
	visited.append(id)
	var n = map.nodes[id]
	floor_idx = n.row
	node_cleared = false
	encounter = {}
	from_event = false
	if n.kind in ["combat", "elite", "boss"]:
		encounter = EnemyDB.encounter_for(n.kind, n.row, rng, zone)
		if n.get("awakened", false):
			encounter["awakened"] = true
	elif n.kind == "event":
		event_id = EventDB.pick(seen_events, rng)
		seen_events.append(event_id)
	elif n.kind == "shop":
		shop = ShopDB.generate(player, depth(), rng)
		var pk = float(mods.get("shop_price", 1.0))   # Sello 5
		if pk != 1.0:
			for it in shop:
				it.price = int(ceil(int(it.price) * pk))
	return n


## Un evento que termina en pelea: prepara ese combate.
func start_event_fight(fight: Dictionary) -> void:
	encounter = {"kind": String(fight.get("kind", "combat")), "enemies": Array(fight.enemies).duplicate()}
	from_event = true


## Ryō por ganar el combate actual. Lo suma y devuelve cuánto fue.
func earn_combat_gold() -> int:
	var kind = "event" if from_event else String(encounter.get("kind", "combat"))
	var g = ShopDB.gold_for(kind, depth(), rng)
	if encounter.get("awakened", false) and not from_event:
		g = int(round(g * AWAKENED_GOLD))
	var cb = CompanionDB.bonus(player.companion, "gold", player.companion_level)
	if cb > 0.0:
		g = int(ceil(g * (1.0 + cb)))
	player.gold += g
	return g


## Botín al ganar el combate actual: puede añadir un objeto a `loot`. Devuelve el objeto o {}.
func roll_combat_loot() -> Dictionary:
	var kind = "event" if from_event else String(encounter.get("kind", "combat"))
	if kind == "boss":
		if zone > 0:
			return {}   # los jefes de las zonas siguientes dan recursos (ver VillageDB.REWARDS)
		var drop = VillageDB.boss_trophy(owned_trophies, rng)
		trophy = drop.item
		trophy_repeat = drop.repeat
		return trophy
	if rng.randf() >= float(LOOT_CHANCE.get(kind, 0.0)):
		return {}
	var item = ItemDB.generate(depth(), rng, "", "", "raro" if kind == "elite" else "comun")
	loot.append(item)
	return item


## Compra un artículo de la tienda (sin elección). Para train/forget usa buy_with_skill.
func buy(item: Dictionary, skill_id := "") -> void:
	player.gold -= int(item.price)
	item.sold = true
	bought += 1
	match String(item.type):
		"skill":
			apply_reward(String(item.id))
		"train":
			apply_reward(skill_id)
		"heal":
			player.heal(int(player.max_hp * ShopDB.HEAL_PCT))
		"item":
			ItemDB.equip_keep_old(player, item.item)
		"forget":
			player.skills.erase(skill_id)
			player.skill_levels.erase(skill_id)
			player.cooldowns.erase(skill_id)


## Pisos superados: el actual cuenta si ganaste o si ya volviste al mapa tras superarlo.
func floors_cleared(won := false) -> int:
	return depth() + (1 if won or node_cleared else 0)


## Resumen de logros para los recursos de la aldea (ver village_db.gd).
func run_summary(won: bool) -> Dictionary:
	return {
		"floors": floors_cleared(won),
		"kills": kills,
		"elites": elites,
		"events": seen_events.size(),
		"boss": 1 if bosses >= 1 else 0,
		"boss2": 1 if bosses >= 2 else 0,
		"repeat": 1 if bosses >= 1 and trophy_repeat else 0,
		"salvage": salvage,
		"codex": codex_new.filter(func(k): return CodexDB.is_entry(k)).size(),
		"carried": 1 if mods.has("trophy") else 0,
		"seal": int(mods.get("seal", 0)),
	}


## Desmantela un objeto (ya quitado de donde estuviera): suma su acero a la incursión.
func salvage_item(item: Dictionary) -> int:
	var v = VillageDB.salvage_value(item)
	salvage += v
	return v


# --- Guardado a mitad de incursión -------------------------------------------------------
## Se guarda al empezar cada pantalla de la incursión (mapa, sala, recompensa, botín). Al
## continuar se vuelve a esa pantalla con el mismo azar, así que cerrar el juego no da ventaja:
## un combate a medias empieza otra vez igual.

const RUN_FORMAT := 1
const PLAYER_FIELDS := ["id", "display_name", "is_player", "look", "color", "max_hp", "hp", "max_chakra",
	"chakra", "chakra_regen", "power", "crit_chance", "dodge", "gold", "equipment", "bag", "skills",
	"skill_levels", "statuses"]
const RUN_FIELDS := ["map", "current", "visited", "floor_idx", "encounter", "event_id", "seen_events", "shop",
	"from_event", "loot", "trophy", "trophy_repeat", "owned_trophies", "mods", "kills", "elites", "salvage",
	"node_cleared", "codex_known", "codex_new", "codex_kills"]
## Campos del jugador añadidos después (0.5): si faltan, valen esto.
const PLAYER_FIELDS_OPT := {"character": "kaito", "companion": "", "skin": "", "companion_level": 1}
## Campos añadidos después (0.5): si faltan en un guardado antiguo, valen esto.
const RUN_FIELDS_OPT := {"zone": 0, "bosses": 0, "trophy_saved": false, "bought": 0, "rested": 0, "sayo_poison": false,
	"run_seed": 0, "seeded": false}


## Estado completo para guardar. phase = pantalla a la que se vuelve; extra = datos de esa pantalla.
func snapshot(phase: String, extra := {}) -> Dictionary:
	var p := {}
	for k in PLAYER_FIELDS + PLAYER_FIELDS_OPT.keys():
		p[k] = player.get(k)
	var d := {"format": RUN_FORMAT, "phase": phase, "extra": extra, "player": p,
		"rng_seed": rng.seed, "rng_state": rng.state, "unlocked": SkillDB.unlocked.duplicate()}
	for k in RUN_FIELDS + RUN_FIELDS_OPT.keys():
		d[k] = get(k)
	return d.duplicate(true)


## Recupera un estado guardado. Devuelve false (sin tocar nada) si no es válido o es de
## otra versión del juego que ya no encaja (jutsus, enemigos o salas que no existen).
func restore(d: Dictionary) -> bool:
	if not _valid_snapshot(d):
		return false
	d = d.duplicate(true)
	player = PlayerDB.create_player(String(d.player.get("character", PlayerDB.DEFAULT)))
	for k in PLAYER_FIELDS:
		player.set(k, d.player[k])
	player.companion = String(d.player.get("companion", ""))   # sus bonos ya están en las estadísticas guardadas
	player.skin = String(d.player.get("skin", ""))
	player.companion_level = clampi(int(d.player.get("companion_level", 1)), 1, CompanionDB.MAX_LEVEL)
	SkillDB.character = player.character
	for k in RUN_FIELDS:
		set(k, d[k])
	for k in RUN_FIELDS_OPT:
		set(k, d.get(k, RUN_FIELDS_OPT[k]))
	SkillDB.unlocked = Array(d.unlocked)
	rng.seed = int(d.rng_seed)
	rng.state = int(d.rng_state)
	room_seed = 0
	return true


func _valid_snapshot(d: Dictionary) -> bool:
	if int(d.get("format", -1)) != RUN_FORMAT or typeof(d.get("player")) != TYPE_DICTIONARY:
		return false
	for k in RUN_FIELDS + ["phase", "extra", "unlocked", "rng_seed", "rng_state"]:
		if not d.has(k):
			return false
	for k in PLAYER_FIELDS:
		if not d.player.has(k):
			return false
	if typeof(d.map) != TYPE_DICTIONARY or not d.map.has("nodes") or int(d.current) >= d.map.nodes.size():
		return false
	for id in d.player.skills:
		if not SkillDB.SKILLS.has(id):
			return false
	for id in Array(d.encounter.get("enemies", [])):
		if not EnemyDB.ENEMIES.has(id):
			return false
	if String(d.event_id) != "" and not EventDB.EVENTS.has(d.event_id):
		return false
	return true


# --- Enciclopedia ------------------------------------------------------------------------

func discover(key: String) -> void:
	if not codex_known.has(key) and not key in codex_new:
		codex_new.append(key)


## Repasa lo que hay a la vista (se llama al empezar cada pantalla): tus jutsus y equipo, el
## botín pendiente, los enemigos del combate, el evento y lo que vende la tienda.
func scan_codex() -> void:
	if player == null:
		return
	for id in player.skills:
		discover("skill:" + String(id))
	var items: Array = player.equipment.values() + player.bag + loot
	if not trophy.is_empty():   # el legendario de Kurogane
		items.append(trophy)
	for e in shop:
		if e.type == "skill":
			discover("skill:" + String(e.id))
		elif e.type == "item":
			items.append(e.item)
	for it in items:
		for k in CodexDB.item_keys(it):
			discover(k)
	for id in Array(encounter.get("enemies", [])):
		if CodexDB.EnemyDB.ENEMIES.has(id) and not CodexDB.EnemyDB.ENEMIES[id].get("dummy", false):
			discover("enemy:" + String(id))
	if event_id != "" and current >= 0 and String(current_node().get("kind", "")) == "event":
		discover("event:" + event_id)


func add_codex_kill(id: String) -> void:
	discover("enemy:" + id)
	codex_kills[id] = int(codex_kills.get(id, 0)) + 1


## Para pruebas: empieza directamente en la zona z (con su mapa).
func debug_zone(z: int) -> void:
	zone = clampi(z, 0, ZoneDB.count() - 1)
	bosses = zone
	map = MapGen.generate(rng, float(mods.get("elite_weight", 1.0)), zone, int(mods.get("awakened", 1)))
	current = -1
	floor_idx = 0


## Para pruebas: salta directamente a un nodo de combate de la fila indicada.
func debug_jump(row: int) -> void:
	row = clampi(row, 0, ZoneDB.FLOORS - 1)   # --floor va de 0 a 8 (el 9 sería el jefe: fila 8)
	var cands = map.nodes.filter(func(n): return n.row == row)
	var fights = cands.filter(func(n): return n.kind in ["combat", "elite", "boss"])
	var pick = fights[0] if fights.size() > 0 else cands[0]
	if not (pick.kind in ["combat", "elite", "boss"]):
		pick.kind = "combat"
	enter(pick.id)


func current_encounter() -> Dictionary:
	return encounter


func is_last_floor() -> bool:
	return current_node().get("kind", "") == "boss"


func reward_options() -> Array:
	var count = 4 if encounter.get("kind", "") == "elite" else 3
	var opts = SkillDB.reward_options(player, count, depth(), rng)
	for id in opts:
		discover("skill:" + String(id))
	# H-5 (0.5): tras un élite, una de las opciones da un nivel extra (premio del élite)
	reward_bonus = ""
	if encounter.get("kind", "") == "elite":
		var boost = opts.filter(func(id): return can_boost(String(id)))
		if not boost.is_empty():
			reward_bonus = String(boost[rng.randi_range(0, boost.size() - 1)])
	return opts


## ¿Puede esta opción de recompensa dar un nivel extra? (sube dos niveles sin pasar del máximo)
func can_boost(id: String) -> bool:
	var s: Dictionary = SkillDB.SKILLS.get(id, {})
	if s.is_empty() or not s.get("upgradable", true) or SkillDB.is_ultimate(id):
		return false
	var lvl = int(player.skill_levels.get(id, 1)) + 1 if id in player.skills else 1
	return lvl + 1 <= SkillDB.MAX_LEVEL


## Elegir una recompensa: la aprende o mejora, y si es la del premio del élite, un nivel más.
func claim_reward(skill_id: String) -> void:
	apply_reward(skill_id)
	if skill_id == reward_bonus and int(player.skill_levels.get(skill_id, 1)) < SkillDB.MAX_LEVEL:
		player.skill_levels[skill_id] = int(player.skill_levels[skill_id]) + 1
	reward_bonus = ""


func apply_reward(skill_id: String) -> void:
	if skill_id in player.skills:
		player.skill_levels[skill_id] = int(player.skill_levels.get(skill_id, 1)) + 1
	else:
		player.skills.append(skill_id)
		player.skill_levels[skill_id] = 1


## Jutsus que se pueden entrenar (mejorar) en un santuario.
func trainable_skills() -> Array:
	return SkillDB.trainable(player)


## Respiro tras ganar un combate.
func victory_heal() -> int:
	return player.heal(int(player.max_hp * VICTORY_HEAL * float(mods.get("victory_heal", 1.0))))


func rest() -> int:
	rested += 1
	return player.heal(int(player.max_hp * REST_HEAL * float(mods.get("rest_heal", 1.0))))
