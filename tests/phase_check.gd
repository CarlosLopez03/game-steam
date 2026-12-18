extends SceneTree
## Jefes con fases y élite despertado: umbrales, cambio de movimientos, golpe cargado que se
## conserva, saltos de fase, invocación doble, un élite despertado por mapa y enciclopedia.
## Uso:  godot --headless --path . -s res://tests/phase_check.gd
const CombatManager = preload("res://scripts/combat/combat_manager.gd")
const PlayerDB = preload("res://scripts/data/player_db.gd")
const EnemyDB = preload("res://scripts/data/enemy_db.gd")
const MapGen = preload("res://scripts/data/map_gen.gd")
const CodexDB = preload("res://scripts/data/codex_db.gd")
var fails := 0


func _check(n, ok):
	print(("  ok   " if ok else "  FALLO ") + n)
	if not ok: fails += 1


## Baja la vida de c hasta la fracción k y devuelve los eventos de cambio de fase.
func _hurt_to(m, c, k: float) -> Array:
	m._events = []
	c.hp = int(floor(c.max_hp * k))
	m._after_damage(c)
	return m._flush().filter(func(ev): return ev.type == "phase")


func _ids(moves: Array) -> Array:
	return moves.map(func(x): return x.id)


func _init() -> void:
	# --- Kurogane: 2 fases, cambio al 50 % ---
	var m = CombatManager.new()
	m.fixed_seed = 5
	m.setup(PlayerDB.create_player(), ["oni"], 8)
	var oni = m.enemies[0]
	_check("kurogane: empieza en la fase 1 con sus movimientos de siempre", oni.phase == 0 and "rugido" in _ids(oni.moves))
	_check("kurogane: tiene una fase extra", oni.phases.size() == 1)
	var evs = _hurt_to(m, oni, 0.51)
	_check("kurogane: al 51 % aún no cambia", evs.is_empty() and oni.phase == 0)
	evs = _hurt_to(m, oni, 0.5)
	_check("kurogane: al 50 % cambia de fase (un aviso)", evs.size() == 1 and oni.phase == 1 and evs[0].boss)
	_check("kurogane: en la fase 2 ya no ruge y llama a la manada", not ("rugido" in _ids(oni.moves)) and "manada" in _ids(oni.moves))
	_check("kurogane: lo anunciado es de la fase nueva", oni.intent.is_empty() or oni.intent.id in _ids(oni.moves))
	evs = _hurt_to(m, oni, 0.2)
	_check("kurogane: no vuelve a cambiar", evs.is_empty() and oni.phase == 1)
	_check("kurogane: sin furia de daño (el poder no sube)", is_equal_approx(oni.power, EnemyDB.create("oni", 8).power * (1.0 + float(m.enemy_mods.get("enemy_power", 0.0)))))

	# Golpe cargado en la fase 1: tras cambiar de fase lo sigue dando
	var mc = CombatManager.new()
	mc.setup(PlayerDB.create_player(), ["oni"], 8)
	var o2 = mc.enemies[0]
	o2.intent = o2.move_by_id("preparar")
	mc._events = []
	mc._enemy_act(o2)
	_check("carga: tras Concentra su furia toca el Golpe del Oni", o2.next_forced == "golpe_oni")
	_hurt_to(mc, o2, 0.3)
	mc._choose_intent(o2)
	_check("carga: cambiar de fase no anula el golpe cargado", o2.intent.get("id", "") == "golpe_oni")
	var mc2 = CombatManager.new()
	mc2.setup(PlayerDB.create_player(), ["oni"], 8)
	var o3 = mc2.enemies[0]
	o3.intent = o3.move_by_id("preparar")
	_hurt_to(mc2, o3, 0.3)
	_check("carga: si estaba anunciando la carga, la mantiene", o3.intent.get("id", "") == "preparar")

	# Manada: dos lobos (sin pasar de 3 enemigos)
	var mm = CombatManager.new()
	mm.setup(PlayerDB.create_player(), ["oni"], 8)
	var o4 = mm.enemies[0]
	_hurt_to(mm, o4, 0.4)
	o4.intent = o4.move_by_id("manada")
	mm._events = []
	mm._enemy_act(o4)
	_check("manada: invoca dos lobos", mm.alive_enemies().size() == 3 and mm.enemies.filter(func(x): return x.id == "lobo").size() == 2)
	_check("manada: los invocados no tienen fases", mm.enemies.filter(func(x): return x.id == "lobo").all(func(x): return x.phases.is_empty()))
	o4.intent = o4.move_by_id("manada")
	mm._enemy_act(o4)
	_check("manada: nunca más de 3 enemigos", mm.alive_enemies().size() == 3)

	# --- Sayo: 3 fases (66 % y 33 %) ---
	var ms = CombatManager.new()
	ms.setup(PlayerDB.create_player(), ["sayo"], 17)
	var sayo = ms.enemies[0]
	_check("sayo: tres fases (dos cambios)", sayo.phases.size() == 2)
	_check("sayo: en la fase 1 no tiene el Lamento", not ("lamento" in _ids(sayo.moves)) and not ("reunir" in _ids(sayo.moves)))
	_hurt_to(ms, sayo, 0.67)
	_check("sayo: al 67 % sigue en la fase 1", sayo.phase == 0)
	evs = _hurt_to(ms, sayo, 0.66)
	_check("sayo: al 66 % pasa a «La niebla se espesa»", sayo.phase == 1 and evs.size() == 1 and evs[0].phase == 1)
	_check("sayo: fase 2 con Agujas de hielo y Espejismo", "agujas" in _ids(sayo.moves) and "espejismo" in _ids(sayo.moves))
	evs = _hurt_to(ms, sayo, 0.33)
	_check("sayo: al 33 % pasa a «Luna roja»", sayo.phase == 2 and evs.size() == 1 and evs[0].phase == 2)
	_check("sayo: fase 3 con Tormenta de hojas y Velo eterno", "tormenta" in _ids(sayo.moves) and "velo_eterno" in _ids(sayo.moves))
	var ms2 = CombatManager.new()
	ms2.setup(PlayerDB.create_player(), ["sayo"], 17)
	var s2 = ms2.enemies[0]
	evs = _hurt_to(ms2, s2, 0.2)
	_check("sayo: un golpe enorme salta a la última fase con un solo aviso", s2.phase == 2 and evs.size() == 1 and "tormenta" in _ids(s2.moves))
	s2.hp = 0
	ms2._events = []
	ms2._after_damage(s2)
	_check("sayo: al morir no hay aviso de fase", ms2._flush().filter(func(ev): return ev.type == "phase").is_empty())
	# Espejismo: se pone niebla y llama un zorro
	var ms3 = CombatManager.new()
	ms3.setup(PlayerDB.create_player(), ["sayo"], 17)
	var s3 = ms3.enemies[0]
	_hurt_to(ms3, s3, 0.5)
	s3.intent = s3.move_by_id("espejismo")
	ms3._events = []
	ms3._enemy_act(s3)
	_check("espejismo: niebla para ella y aparece un zorro", s3.get_status("fog") > 0 and ms3.enemies.any(func(x): return x.id == "zorro"))
	# Intención con varios golpes
	s3.intent = s3.move_by_id("agujas")
	_check("intención: las Agujas de hielo se anuncian ×3", String(EnemyDB.intent_info(s3).text).contains("×3"))

	# --- Élite despertado ---
	for id in ["samurai", "raices", "reina"]:
		var plain = EnemyDB.create(id, 5 if id == "samurai" else 13)
		var woke = EnemyDB.create(id, 5 if id == "samurai" else 13, true)
		_check("%s: normal sin fases, despertado con una" % id, plain.phases.is_empty() and woke.phases.size() == 1 and woke.awakened and not plain.awakened)
	var me = CombatManager.new()
	me.setup(PlayerDB.create_player(), ["samurai"], 5, {}, true)
	var sam = me.enemies[0]
	evs = _hurt_to(me, sam, 0.5)
	_check("samurái despertado: al 50 % cambia (aviso pequeño, no de jefe)", evs.size() == 1 and not evs[0].boss and "dos_filos" in _ids(sam.moves))
	var mr = CombatManager.new()
	mr.setup(PlayerDB.create_player(), ["reina"], 13, {}, true)
	var reina = mr.enemies[0]
	_hurt_to(mr, reina, 0.4)
	reina.intent = reina.move_by_id("crias")
	mr._events = []
	mr._enemy_act(reina)
	_check("reina despertada: las crías no salen despertadas", mr.enemies.filter(func(x): return x.id == "arana").all(func(x): return not x.awakened and x.phases.is_empty()))

	# --- Mapa: exactamente un élite despertado ---
	var bad := 0
	for sd in 300:
		var rng = RandomNumberGenerator.new()
		rng.seed = sd
		var map = MapGen.generate(rng, 1.0 + (sd % 3) * 0.5, sd % 2)
		var elites = map.nodes.filter(func(n): return n.kind == "elite")
		var woke = elites.filter(func(n): return n.get("awakened", false))
		if elites.size() > 0 and woke.size() != 1:
			bad += 1
		if map.nodes.any(func(n): return n.get("awakened", false) and n.kind != "elite"):
			bad += 1
	_check("mapa: en 300 mapas, siempre un élite despertado y solo en élites", bad == 0)

	# --- Enciclopedia ---
	var all = _ids(EnemyDB.all_moves("sayo"))
	_check("enciclopedia: todos los movimientos de Sayo (sin repetir)", "lamento" in all and "tormenta" in all and all.count("abanico") == 1)
	_check("enciclopedia: el lobo sale en el piso del jefe (manada)", CodexDB.enemy_floors("lobo").contains("9"))
	print("=== Fases: %s ===" % ("TODO OK" if fails == 0 else "%d FALLOS" % fails))
	quit()
