extends SceneTree
## Personajes jugables: estadísticas, jutsus iniciales, pasivas, exclusivos, desbloqueos y guardado.
## Uso:  godot --headless --path . -s res://tests/character_check.gd
const SaveSystem = preload("res://scripts/save/save_system.gd")
const CombatManager = preload("res://scripts/combat/combat_manager.gd")
const PlayerDB = preload("res://scripts/data/player_db.gd")
const SkillDB = preload("res://scripts/data/skill_db.gd")
const EnemyDB = preload("res://scripts/data/enemy_db.gd")
const CodexDB = preload("res://scripts/data/codex_db.gd")
const RunState = preload("res://scripts/run_state.gd")
var fails := 0
var dir := "user://char_test"
var _last = null


func _check(n, ok):
	print(("  ok   " if ok else "  FALLO ") + n)
	if not ok: fails += 1


## Combate de prueba contra un muñeco, sin críticos ni esquivas.
func _fight(character: String, skills: Array):
	var p = PlayerDB.create_player(character)
	p.skills = skills.duplicate()
	p.crit_chance = 0.0
	var m = CombatManager.new()
	m.fixed_seed = 3
	m.setup(p, [EnemyDB.DUMMY], 0)
	m.enemies[0].crit_chance = 0.0
	m.enemies[0].dodge = 0.0
	return m


func _use(m, id: String) -> int:
	var e = m.enemies[0]
	var before = e.hp
	m.player.cooldowns.clear()
	m.player.chakra = 999 if m.player.chakra > 100 else m.player.chakra
	m.player_use(id, e)
	return before - e.hp


func _init() -> void:
	# --- Datos ---
	_check("3 personajes: Kaito, Akane y Daigo", PlayerDB.ids() == ["kaito", "akane", "daigo"])
	var k = PlayerDB.create_player()
	var a = PlayerDB.create_player("akane")
	var d = PlayerDB.create_player("daigo")
	_check("Kaito sigue igual (120 de vida, ×1,25, sus 4 jutsus)", k.max_hp == 120 and is_equal_approx(k.power, 1.25) and k.skills == PlayerDB.STARTING_SKILLS)
	_check("Akane: 100 de vida, 18% de esquiva, Senbon y Paso en la niebla", a.max_hp == 100 and is_equal_approx(a.dodge, 0.18) and "senbon" in a.skills and "paso_niebla" in a.skills)
	_check("Daigo: 150 de vida, 80 de chakra, Puño de roca y Piel de piedra", d.max_hp == 150 and d.max_chakra == 80 and "puno_roca" in d.skills and "piel_piedra" in d.skills)
	_check("personaje desconocido: Kaito", PlayerDB.create_player("nadie").character == "kaito")
	var all_ok := true
	for cid in PlayerDB.ids():
		var ex = SkillDB.exclusive_skills(cid)
		if ex.size() != 2:
			all_ok = false
		for sid in PlayerDB.info(cid).skills:
			if not SkillDB.SKILLS.has(sid):
				all_ok = false
	_check("cada uno tiene 2 exclusivos y sus jutsus existen", all_ok)

	# --- Exclusivos solo para su dueño ---
	SkillDB.unlocked = []
	SkillDB.character = "kaito"
	_check("exclusivos: a Kaito le salen los suyos y no los de Akane", SkillDB.in_pool("puno_igneo") and not SkillDB.in_pool("beso_vibora"))
	SkillDB.character = "akane"
	var seen_other := false
	var seen_own := false
	var pa = PlayerDB.create_player("akane")
	seed(5)
	for i in 400:
		for id in SkillDB.reward_options(pa, 3, 8):
			if SkillDB.owner_of(id) not in ["", "akane"]:
				seen_other = true
			if SkillDB.owner_of(id) == "akane":
				seen_own = true
	_check("exclusivos: en 400 recompensas Akane ve los suyos y nunca los ajenos", seen_own and not seen_other)
	SkillDB.character = "kaito"

	# --- Pasivas ---
	var m = _fight("kaito", ["bola_fuego", "puno_igneo"])
	m.player.chakra = 50
	_use(m, "bola_fuego")
	_check("Llama viva: quemar devuelve 5 de chakra (50 - 20 + 5)", m.player.chakra == 35)
	m.player.cooldowns.clear()
	m.player_use("puno_igneo", m.enemies[0])
	_check("Llama viva: solo una vez por turno (35 - 15)", m.player.chakra == 20)
	m.begin_player_turn()
	var ch = m.player.chakra
	m.player.cooldowns.clear()
	m.player_use("puno_igneo", m.enemies[0])
	_check("Llama viva: vuelve a valer el turno siguiente", m.player.chakra == ch - 15 + 5)

	m = _fight("akane", ["senbon", "kunai"])
	var plain = _use(m, "kunai")
	m.enemies[0].statuses["poison"] = 3
	var tox = _use(m, "kunai")
	_check("Toxina: +25%% contra envenenados (%d → %d)" % [plain, tox], abs(tox - plain * 1.25) <= 1)

	m = _fight("daigo", ["kunai"])
	m.begin_player_turn()
	_check("Cuerpo de roca: empieza el combate con Guardia", m.player.get_status("guard") >= 1)
	var mk = _fight("kaito", ["kunai"])
	var e = mk.enemies[0]
	var md = _fight("daigo", ["kunai"])
	var hit_k = 0
	var hit_d = 0
	for i in 20:
		mk.player.hp = 120
		md.player.hp = 150
		md.player.statuses.clear()
		mk._hit(mk.enemies[0], mk.player, 20.0)
		md._hit(md.enemies[0], md.player, 20.0)
		hit_k += 120 - mk.player.hp
		hit_d += 150 - md.player.hp
	_check("Cuerpo de roca: recibe un 10%% menos (%d frente a %d)" % [hit_d, hit_k], abs(hit_d - hit_k * 0.9) <= 20)

	# --- Efectos de los exclusivos ---
	m = _fight("akane", ["beso_vibora"])
	m.enemies[0].statuses["poison"] = 4
	_use(m, "beso_vibora")
	_check("Beso de víbora: duplica el Veneno (4 → 8)", m.enemies[0].get_status("poison") == 8)
	m = _fight("akane", ["velo_humo"])
	_use(m, "velo_humo")
	_check("Velo de humo: Debilita y te da Niebla", m.enemies[0].get_status("weak") > 0 and m.player.get_status("fog") > 0)
	m = _fight("daigo", ["golpe_sismico"])
	_use(m, "golpe_sismico")
	_check("Golpe sísmico: sin Guardia no aturde", m.enemies[0].get_status("stun") == 0)
	m.player.statuses["guard"] = 1
	_use(m, "golpe_sismico")
	_check("Golpe sísmico: con Guardia aturde", m.enemies[0].get_status("stun") > 0)
	m = _fight("daigo", ["palma_montana"])
	var full = _use(m, "palma_montana")
	m.player.hp = m.player.max_hp - 80
	var hurt = _use(m, "palma_montana")
	_check("Palma de montaña: +1 por cada 4 de vida perdida (%d → %d)" % [full, hurt], abs((hurt - full) - 20 * m.player.power) <= 1)

	# --- Incursión: personaje, exclusivos y guardado ---
	var run = RunState.new()
	run.new_run({}, [], [], {}, "daigo")
	_check("incursión: empieza con Daigo y sus exclusivos pueden salir", run.player.character == "daigo" and SkillDB.character == "daigo")
	var snap = run.snapshot("map")
	run.new_run()
	_check("incursión: sin personaje usa Kaito", run.player.character == "kaito")
	_check("continuar: vuelve con Daigo", run.restore(snap) and run.player.character == "daigo" and run.player.max_hp == 150 and SkillDB.character == "daigo")
	var old = snap.duplicate(true)
	old.player.erase("character")
	_check("continuar: guardado de antes de los personajes = Kaito", run.restore(old) and run.player.character == "kaito")
	if run is Node:
		run.free()

	# --- Desbloqueos y estadísticas ---
	_clean()
	var s = _fresh()
	_check("perfil nuevo: solo Kaito", s.unlocked_characters() == ["kaito"] and s.selected_character() == "kaito")
	_check("no se puede elegir un bloqueado", not s.set_character("akane") and s.selected_character() == "kaito")
	s.add_trophy({"base": "oni_kanabo", "name": "Kanabō"})
	_check("vencer a Kurogane (trofeo) desbloquea a Akane", s.character_unlocked("akane") and not s.character_unlocked("daigo"))
	s.record_run(false, 13, 30, false, "akane")
	_check("llegar al piso 13 desbloquea a Daigo", s.character_unlocked("daigo"))
	_check("elegir a Akane se guarda", s.set_character("akane") and _fresh().selected_character() == "akane")
	s = _fresh()
	s.record_run(true, 9, 20, false, "akane")
	var st = s.character_stats("akane")
	_check("estadísticas por personaje", st.runs == 2 and st.wins == 1 and st.best_floor == 13 and s.character_stats("kaito").runs == 0)
	_check("perfil antiguo sin personaje: Kaito", _old_profile().selected_character() == "kaito")
	_clean()

	# --- Enciclopedia ---
	_check("enciclopedia: los 6 exclusivos son entradas", SkillDB.exclusive_skills("akane").all(func(id): return CodexDB.is_entry("skill:" + id)))

	if _last != null:
		_last.free()
	print("=== Personajes: %s ===" % ("TODO OK" if fails == 0 else "%d FALLOS" % fails))
	quit()


func _fresh():
	if _last != null:
		_last.free()
	var s = SaveSystem.new()
	_last = s
	s.dir = dir
	s.load_profile()
	return s


func _old_profile():
	_clean()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir))
	var f = FileAccess.open(dir.path_join("profile.json"), FileAccess.WRITE)
	f.store_string('{"version": 1, "stats": {"runs": 3, "wins": 1, "best_floor": 9}}')
	f.close()
	return _fresh()


func _clean() -> void:
	if DirAccess.dir_exists_absolute(dir):
		for f in DirAccess.get_files_at(dir):
			DirAccess.remove_absolute(dir.path_join(f))
