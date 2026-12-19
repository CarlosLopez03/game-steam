extends RefCounted
## Genera el mapa de caminos de una incursión.
##
## Filas de abajo (inicio, fila 0) a arriba (jefe, fila ROWS). Varios caminos suben
## desviándose una columna como mucho en cada paso y sin cruzarse entre sí.
## Cada nodo es un diccionario:
##   id, row, col, kind (combat | elite | rest | event | shop | boss), next (ids de la fila siguiente),
##   ox, oy (desplazamiento visual para que no parezca una cuadrícula),
##   awakened (solo en un élite por mapa: élite despertado, con segunda fase)

const ROWS := 8          # filas normales; encima va el jefe
const COLS := 5
const PATHS := 5
const ELITE_FROM := 3    # primera fila (0 = la de abajo) donde puede haber élite
const REST_FROM := 2

## Peso de cada tipo de nodo en las filas intermedias.
## H-5 (0.5): tiendas al doble (antes 1.1): se pasaba por 0,6 por incursión y el ryō no tenía en qué gastarse.
const WEIGHTS := {"combat": 5.0, "elite": 2.0, "rest": 1.6, "event": 2.4, "shop": 2.2}
const SHOP_FROM := 2


## elite_weight multiplica la probabilidad de élites (llevar un trofeo la sube).
## zone: 0 = valle de Kurogane; 1+ = zonas siguientes (empiezan con un respiro en la fila 1).
static func generate(rng: RandomNumberGenerator, elite_weight := 1.0, zone := 0, awakened := 1) -> Dictionary:
	var cell_id: Dictionary = {}   # Vector2i(row, col) -> id
	var nodes: Array = []
	var edges: Dictionary = {}     # Vector4i(r, c, r2, c2) -> true

	var first_col := -1
	for p in PATHS:
		var c = rng.randi_range(0, COLS - 1)
		# Los dos primeros caminos empiezan en columnas distintas para que siempre haya elección.
		if p == 1:
			while c == first_col:
				c = rng.randi_range(0, COLS - 1)
		if p == 0:
			first_col = c
		for r in ROWS:
			var cell = Vector2i(r, c)
			if not cell_id.has(cell):
				cell_id[cell] = nodes.size()
				nodes.append({"id": nodes.size(), "row": r, "col": c, "kind": "", "next": [],
					"ox": rng.randf_range(-16, 16), "oy": rng.randf_range(-4, 4)})
			if r == ROWS - 1:
				break
			var nc = clampi(c + rng.randi_range(-1, 1), 0, COLS - 1)
			# Evitar que dos caminos se crucen en X.
			if nc == c + 1 and edges.has(Vector4i(r, c + 1, r + 1, c)):
				nc = c
			elif nc == c - 1 and edges.has(Vector4i(r, c - 1, r + 1, c)):
				nc = c
			edges[Vector4i(r, c, r + 1, nc)] = true
			c = nc

	for e in edges:
		var a = cell_id[Vector2i(e.x, e.y)]
		var b = cell_id[Vector2i(e.z, e.w)]
		if not nodes[a].next.has(b):
			nodes[a].next.append(b)

	# Jefe: todos los nodos de la última fila llevan a él.
	var boss_id = nodes.size()
	nodes.append({"id": boss_id, "row": ROWS, "col": (COLS - 1) / 2.0, "kind": "boss", "next": [], "ox": 0.0, "oy": 0.0})
	for n in nodes:
		if n.row == ROWS - 1:
			n.next.append(boss_id)

	_assign_kinds(nodes, rng, elite_weight, zone, awakened)
	return {"nodes": nodes, "boss": boss_id, "rows": ROWS + 1, "zone": zone}


static func _assign_kinds(nodes: Array, rng: RandomNumberGenerator, elite_weight := 1.0, zone := 0, awakened := 1) -> void:
	var parents: Dictionary = {}
	for n in nodes:
		for b in n.next:
			if not parents.has(b):
				parents[b] = []
			parents[b].append(n.id)
	var ordered = nodes.duplicate()
	ordered.sort_custom(func(a, b): return a.row < b.row)
	for n in ordered:
		if n.kind == "boss":
			continue
		if n.row == 0:
			n.kind = "combat"
			continue
		if n.row == ROWS - 1:
			n.kind = "rest"   # santuario justo antes del jefe
			continue
		if zone > 0 and n.row == 1:
			# Zonas siguientes: tras el primer combate, un respiro (santuario o tienda)
			n.kind = "rest" if rng.randf() < 0.5 else "shop"
			continue
		var parent_kinds: Array = []
		for pid in parents.get(n.id, []):
			parent_kinds.append(nodes[pid].kind)
		var w = WEIGHTS.duplicate()
		w.elite *= elite_weight
		if n.row < ELITE_FROM or parent_kinds.has("elite"):
			w.elite = 0.0
		# Nada de santuarios seguidos ni justo antes del santuario final.
		if n.row < REST_FROM or n.row >= ROWS - 2 or parent_kinds.has("rest"):
			w.rest = 0.0
		if n.row < SHOP_FROM or parent_kinds.has("shop"):
			w.shop = 0.0
		n.kind = _weighted(w, rng)

	# Garantizar al menos un élite, y dos tiendas: una en la primera mitad y otra en la segunda.
	_ensure(nodes, "elite", ELITE_FROM, ROWS - 1, rng)
	_ensure(nodes, "shop", SHOP_FROM, 5, rng)
	_ensure(nodes, "shop", 5, ROWS - 1, rng)
	# Un élite al azar está despertado: tiene segunda fase y da más ryō (se ve en el mapa)
	var elites = nodes.filter(func(n): return n.kind == "elite")
	for i in mini(awakened, elites.size()):   # el Sello 8 despierta dos
		var k = rng.randi_range(0, elites.size() - 1)
		elites[k]["awakened"] = true
		elites.remove_at(k)


## Si no hay ningún nodo de ese tipo entre las filas row_from y row_to (sin incluirla), convierte un combate.
static func _ensure(nodes: Array, kind: String, row_from: int, row_to: int, rng: RandomNumberGenerator) -> void:
	if nodes.any(func(n): return n.kind == kind and n.row >= row_from and n.row < row_to):
		return
	var cands = nodes.filter(func(n): return n.kind == "combat" and n.row >= row_from and n.row < row_to)
	if cands.size() > 0:
		cands[rng.randi_range(0, cands.size() - 1)].kind = kind


static func _weighted(w: Dictionary, rng: RandomNumberGenerator) -> String:
	var total := 0.0
	for k in w:
		total += w[k]
	var x = rng.randf() * total
	for k in w:
		x -= w[k]
		if x <= 0.0:
			return k
	return "combat"


## Nodos a los que se puede ir desde `current` (-1 = aún no se ha empezado).
static func reachable(map: Dictionary, current: int) -> Array:
	if current < 0:
		return map.nodes.filter(func(n): return n.row == 0).map(func(n): return n.id)
	return map.nodes[current].next.duplicate()
