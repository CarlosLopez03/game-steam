extends RefCounted
## Un luchador en combate: el jugador o un enemigo.
## Solo guarda estado; las reglas viven en combat_manager.gd.

var id := ""
var display_name := ""
var is_player := false
var is_boss := false
var is_elite := false
var stun_immune := false
var can_enrage := false
var enraged := false

# Aspecto (placeholder dibujado por ninja_sprite.gd)
var look := "ninja"
var color := Color.WHITE

# Estadísticas
var max_hp := 100
var hp := 100
var max_chakra := 0
var chakra := 0
var chakra_regen := 0
var power := 1.0
var crit_chance := 0.1
var dodge := 0.05

# Jugador: dinero (ryō) para la tienda
var gold := 0

# Jugador: objeto equipado en cada ranura (arma, armadura, accesorio). Ver item_db.gd
var equipment: Dictionary = {}
# Jugador: objetos guardados sin equipar (máximo ItemDB.BAG_SIZE)
var bag: Array = []

# Jugador: jutsus equipados, nivel de cada uno y recargas
var skills: Array = []
var skill_levels: Dictionary = {}
var cooldowns: Dictionary = {}

# Estados alterados: id -> acumulaciones / turnos
var statuses: Dictionary = {}

# Enemigo: movimientos posibles e intención para el próximo turno
var moves: Array = []
var intent: Dictionary = {}
var next_forced := ""
var last_move := ""


func alive() -> bool:
	return hp > 0


func take_damage(amount: int) -> void:
	hp = maxi(0, hp - amount)


func heal(amount: int) -> int:
	var before = hp
	hp = mini(max_hp, hp + amount)
	return hp - before


func get_status(key: String) -> int:
	return int(statuses.get(key, 0))


func add_status(key: String, amount: int) -> void:
	var value = get_status(key) + amount
	if value <= 0:
		statuses.erase(key)
	else:
		statuses[key] = value


func move_by_id(move_id: String) -> Dictionary:
	for m in moves:
		if m.id == move_id:
			return m
	return {}


func reset_for_combat() -> void:
	statuses.clear()
	cooldowns.clear()
	chakra = int(max_chakra * 0.6)
