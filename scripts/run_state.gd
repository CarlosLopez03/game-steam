extends Node
## Autoload "Run": estado de la incursión actual (persiste entre pantallas).

const PlayerDB = preload("res://scripts/data/player_db.gd")
const EnemyDB = preload("res://scripts/data/enemy_db.gd")
const SkillDB = preload("res://scripts/data/skill_db.gd")
const MapGen = preload("res://scripts/data/map_gen.gd")
const EventDB = preload("res://scripts/data/event_db.gd")
const ShopDB = preload("res://scripts/data/shop_db.gd")
const ItemDB = preload("res://scripts/data/item_db.gd")

## Probabilidad de botín al ganar un combate (los élites siempre dan, como mínimo raro).
const LOOT_CHANCE := {"combat": 0.25, "event": 0.4, "elite": 1.0}

const REST_HEAL := 0.35
const VICTORY_HEAL := 0.2

var player
var map: Dictionary = {}
var current := -1            # id del nodo actual (-1 = aún en la entrada)
var visited: Array = []      # ids recorridos, en orden
var floor_idx := 0           # fila del nodo actual
var encounter: Dictionary = {}
var event_id := ""
var seen_events: Array = []
var shop: Array = []          # surtido de la tienda actual
var from_event := false       # el combate actual empezó en un evento
var loot: Array = []          # objetos encontrados pendientes de equipar o dejar
var trophy: Dictionary = {}   # legendario obtenido al vencer al jefe
var kills := 0
var rng := RandomNumberGenerator.new()


func new_run() -> void:
	rng.randomize()
	player = PlayerDB.create_player()
	map = MapGen.generate(rng)
	current = -1
	visited = []
	floor_idx = 0
	encounter = {}
	event_id = ""
	seen_events = []
	shop = []
	from_event = false
	loot = []
	trophy = {}
	kills = 0


func total_floors() -> int:
	return int(map.rows)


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
	encounter = {}
	from_event = false
	if n.kind in ["combat", "elite", "boss"]:
		encounter = EnemyDB.encounter_for(n.kind, n.row, rng)
	elif n.kind == "event":
		event_id = EventDB.pick(seen_events, rng)
		seen_events.append(event_id)
	elif n.kind == "shop":
		shop = ShopDB.generate(player, n.row, rng)
	return n


## Un evento que termina en pelea: prepara ese combate.
func start_event_fight(fight: Dictionary) -> void:
	encounter = {"kind": String(fight.get("kind", "combat")), "enemies": Array(fight.enemies).duplicate()}
	from_event = true


## Ryō por ganar el combate actual. Lo suma y devuelve cuánto fue.
func earn_combat_gold() -> int:
	var kind = "event" if from_event else String(encounter.get("kind", "combat"))
	var g = ShopDB.gold_for(kind, floor_idx, rng)
	player.gold += g
	return g


## Botín al ganar el combate actual: puede añadir un objeto a `loot`. Devuelve el objeto o {}.
func roll_combat_loot() -> Dictionary:
	var kind = "event" if from_event else String(encounter.get("kind", "combat"))
	if kind == "boss":
		trophy = ItemDB.generate(floor_idx, rng, "", "legendario")
		return trophy
	if rng.randf() >= float(LOOT_CHANCE.get(kind, 0.0)):
		return {}
	var item = ItemDB.generate(floor_idx, rng, "", "", "raro" if kind == "elite" else "comun")
	loot.append(item)
	return item


## Compra un artículo de la tienda (sin elección). Para train/forget usa buy_with_skill.
func buy(item: Dictionary, skill_id := "") -> void:
	player.gold -= int(item.price)
	item.sold = true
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


## Para pruebas: salta directamente a un nodo de combate de la fila indicada.
func debug_jump(row: int) -> void:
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
	return SkillDB.reward_options(player, count)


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
	return player.heal(int(player.max_hp * VICTORY_HEAL))


func rest() -> int:
	return player.heal(int(player.max_hp * REST_HEAL))
