extends SceneTree
## Mecánicas del bosque: Veneno, Niebla, golpes dobles, estallido, regeneración y niebla en grupo.
## Uso:  godot --headless --path . -s res://tests/forest_check.gd
const CombatManager = preload("res://scripts/combat/combat_manager.gd")
const PlayerDB = preload("res://scripts/data/player_db.gd")
const SkillDB = preload("res://scripts/data/skill_db.gd")
var fails := 0
func _check(n, ok):
	print(("  ok   " if ok else "  FALLO ") + n)
	if not ok: fails += 1
func _init() -> void:
	var p = PlayerDB.create_player()
	var m = CombatManager.new()
	m.fixed_seed = 3
	m.setup(p, ["arana"], 9)
	var hp0 = p.hp
	m._apply(p, "poison", 3)
	m.begin_player_turn()
	_check("veneno: daña lo acumulado al empezar el turno", p.hp == hp0 - 3)
	_check("veneno: no baja solo", p.get_status("poison") == 3)
	m._execute(p, {"name": "Cura", "target": "self", "heal": 5}, 1, null)
	_check("veneno: curarse lo quita", p.get_status("poison") == 0)
	# Niebla: área no falla; individual falla más
	var e = m.enemies[0]
	e.dodge = 0.0
	var miss_single := 0
	var miss_area := 0
	for i in 400:
		e.statuses["fog"] = 1
		e.hp = e.max_hp
		if not m._hit(p, e, 1.0, false): miss_single += 1
		if not m._hit(p, e, 1.0, true): miss_area += 1
	_check("niebla: los ataques individuales fallan ~40%% (%d/400)" % miss_single, miss_single > 120 and miss_single < 200)
	_check("niebla: los ataques en área no fallan", miss_area == 0)
	m._start_turn(e)
	_check("niebla: se va al empezar su turno", e.get_status("fog") == 0)
	# Cuervo: dos golpes
	var m2 = CombatManager.new()
	var p2 = PlayerDB.create_player()
	m2.setup(p2, ["cuervo"], 9)
	p2.dodge = 0.0
	var dmg := 0
	for ev in (func(): m2._events = []; m2._execute(m2.enemies[0], m2.enemies[0].move_by_id("picotazo"), 1, p2); return m2._flush()).call():
		if ev.type == "damage": dmg += 1
	_check("cuervo: el picotazo golpea dos veces", dmg == 2)
	# Farol: estalla al morir
	var m3 = CombatManager.new()
	var p3 = PlayerDB.create_player()
	m3.setup(p3, ["farol"], 9)
	p3.dodge = 0.0
	var f = m3.enemies[0]
	var hp3 = p3.hp
	f.take_damage(9999)
	m3._after_damage(f)
	_check("farol: al morir estalla contra el jugador y quema", p3.hp < hp3 and p3.get_status("burn") > 0)
	# Guardián: regenera
	var m4 = CombatManager.new()
	m4.setup(PlayerDB.create_player(), ["raices"], 13)
	var g = m4.enemies[0]
	g.hp = 50
	m4._start_turn(g)
	_check("guardián: regenera al empezar su turno (+%d)" % g.regen, g.hp == 50 + g.regen)
	# Sayo: la niebla cubre a sus aliados
	var m5 = CombatManager.new()
	m5.setup(PlayerDB.create_player(), ["sayo", "zorro"], 17)
	m5._execute(m5.enemies[0], m5.enemies[0].move_by_id("santuario"), 1, null)
	_check("sayo: Niebla del santuario cubre a todos sus aliados", m5.enemies.all(func(x): return x.get_status("fog") > 0))
	print("=== Estados del bosque: %s ===" % ("TODO OK" if fails == 0 else "%d FALLOS" % fails))
	quit()
