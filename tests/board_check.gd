extends SceneTree
## Tablón: datos de logros y misiones, perfil, cobro, títulos, skins de logro y práctica.
## Uso:  godot --headless --path . -s res://tests/board_check.gd
const SaveSystem = preload("res://scripts/save/save_system.gd")
const AchievementDB = preload("res://scripts/data/achievement_db.gd")
const SkinDB = preload("res://scripts/data/skin_db.gd")
const PlayerDB = preload("res://scripts/data/player_db.gd")
const Platform = preload("res://scripts/platform/platform.gd")
var fails := 0
var dir := "user://board_test"
var _last = null


func _check(n, ok):
	print(("  ok   " if ok else "  FALLO ") + n)
	if not ok: fails += 1


func _run(extra := {}) -> Dictionary:
	var r = {"floors": 9, "kills": 16, "elites": 1, "events": 2, "boss": 1, "boss2": 0, "codex": 0, "seal": 0,
		"won": true, "character": "kaito", "floor": 9, "bought": 2, "rested": 1}
	r.merge(extra, true)
	return r


func _init() -> void:
	# --- Datos ---
	var ids = AchievementDB.ids()
	_check("30 logros", ids.size() == 30)
	var groups_ok = ids.all(func(id): return String(AchievementDB.info(id).group) in AchievementDB.GROUPS)
	_check("todos en uno de los 6 grupos", groups_ok and AchievementDB.GROUPS.size() == 6)
	var titles = ids.map(func(id): return String(AchievementDB.info(id).title))
	var uniq := {}
	for t in titles:
		uniq[t] = true
	_check("cada logro tiene título y no se repiten", uniq.size() == 30 and not titles.has(""))
	var adornos = ids.filter(func(id): return AchievementDB.info(id).has("adorno")).map(func(id): return String(AchievementDB.info(id).adorno))
	_check("6 adornos distintos y conocidos", adornos.size() == 6 and adornos.all(func(a): return AchievementDB.ADORNOS.has(a)))
	var skins = ids.filter(func(id): return AchievementDB.info(id).has("skin")).map(func(id): return String(AchievementDB.info(id).skin))
	var owners = skins.map(func(s): return String(SkinDB.info(s).get("owner", "")))
	_check("3 skins de logro, una por personaje", skins.size() == 3 and owners.has("kaito") and owners.has("akane") and owners.has("daigo")
		and skins.all(func(s): return String(SkinDB.info(s).unlock.kind) == "logro"))
	var facts_keys = ["runs", "wins", "kills", "best_floor", "boss2", "elites", "trophies", "companions", "skins", "chars_won",
		"sayo_chars", "best_seal", "forge_max", "academy_pct", "codex_pct"] + PlayerDB.ids().map(func(c): return "win_" + c) \
		+ PlayerDB.ids().map(func(c): return "seal_" + c)
	_check("cada logro mira un dato que existe", ids.all(func(id): return String(AchievementDB.info(id).fact) in facts_keys))
	_check("las skins de logro no las da una incursión", not SkinDB.earned_by({"character": "kaito", "won": true, "sayo": true,
		"bought": 0, "rested": 0, "sayo_poison": true}).has("kaito_tormenta"))
	# Textos de misión sin huecos sin rellenar
	var rng = RandomNumberGenerator.new()
	rng.seed = 5
	var texts_ok := true
	var kinds := {}
	for i in 400:
		var m = AchievementDB.new_mission(rng, [], {"characters": ["kaito", "akane"], "codex_left": 50, "seal_open": 3})
		kinds[m.kind] = true
		var t = AchievementDB.mission_text(m, {"kaito": "Kaito", "akane": "Akane"})
		if "%" in t or int(m.reward) < 40 or int(m.reward) > 150 or not String(m.resource) in ["acero", "tinta"]:
			texts_ok = false
	_check("misiones: textos completos y premios 40-150", texts_ok)
	_check("salen todos los tipos de misión (%d)" % kinds.size(), kinds.size() == AchievementDB.MISSIONS.size())
	_check("«Gana una incursión» en singular", AchievementDB.mission_text({"kind": "win", "target": 1}) == "Gana una incursión")
	var no_seal := true
	var no_codex := true
	for i in 300:
		var m = AchievementDB.new_mission(rng, [], {"characters": ["kaito"], "codex_left": 2, "seal_open": 0})
		no_seal = no_seal and m.kind != "win_seal"
		no_codex = no_codex and m.kind != "codex"
	_check("sin sellos abiertos no pide sellos; con la enciclopedia casi llena no pide entradas", no_seal and no_codex)
	var a = [{"kind": "kills"}, {"kind": "elites"}]
	var distinct := true
	for i in 100:
		distinct = distinct and not AchievementDB.new_mission(rng, a, {"characters": ["kaito"]}).kind in ["kills", "elites"]
	_check("una misión nueva no repite tipo con las activas", distinct)
	# Progreso
	var fc = {"kind": "floor_char", "target": 12, "progress": 5, "character": "daigo"}
	_check("piso con personaje: otro personaje no cuenta", AchievementDB.mission_progress(fc, _run({"floor": 14})) == 5)
	_check("piso con personaje: guarda el mejor, no suma", AchievementDB.mission_progress(fc, _run({"character": "daigo", "floor": 8})) == 8
		and AchievementDB.mission_progress(fc, _run({"character": "daigo", "floor": 3})) == 5)
	var ws = {"kind": "win_seal", "target": 2, "progress": 0}
	_check("sello: perder no cuenta", AchievementDB.mission_progress(ws, _run({"won": false, "seal": 3})) == 0
		and AchievementDB.mission_progress(ws, _run({"seal": 3})) == 3)
	_check("enemigos y élites se acumulan", AchievementDB.mission_progress({"kind": "kills", "progress": 10}, _run()) == 26
		and AchievementDB.mission_progress({"kind": "elites", "progress": 1}, _run()) == 2)

	# --- Perfil ---
	_clean()
	var s = _fresh()
	_check("perfil nuevo: ningún logro", s.check_achievements().is_empty() and s.achievements().is_empty())
	var ms = s.missions()
	_check("perfil nuevo: 3 misiones distintas", ms.size() == 3 and ms[0].kind != ms[1].kind and ms[1].kind != ms[2].kind and ms[0].kind != ms[2].kind)
	_check("las misiones se guardan", _fresh().missions().map(func(m): return m.kind) == ms.map(func(m): return m.kind))
	s = _last
	# Fuerza una misión fácil para cobrar
	s.data.village.missions[0] = {"kind": "kills", "target": 20, "progress": 0, "reward": 60, "resource": "tinta"}
	s.record_run(true, 9, 16, false, "kaito", 0)
	var b = s.record_board(_run())
	_check("16 enemigos: la misión de 20 aún no", b.missions.filter(func(m): return m.kind == "kills").is_empty() and s.missions_ready() == 0
		or s.missions().slice(1).any(func(m): return AchievementDB.mission_done(m)))
	_check("primera victoria: logros «Primera victoria» y «Llama viva»", "primera_victoria" in b.achievements and "gana_kaito" in b.achievements)
	_check("élites sumados al perfil", int(s.stats().elites) == 1)
	s.record_run(false, 5, 8, false, "kaito", 0)
	b = s.record_board(_run({"won": false, "kills": 8, "floor": 5, "boss": 0}))
	_check("misión cumplida al pasar de 20 enemigos", b.missions.any(func(m): return m.kind == "kills") and AchievementDB.mission_done(s.missions()[0]))
	var tinta = int(s.resources().tinta)
	var got = s.claim_mission(0)
	_check("cobrar da su premio y la cambia por otra", got == 60 and int(s.resources().tinta) == tinta + 60 and s.missions()[0].kind != "kills"
		and not AchievementDB.mission_done(s.missions()[0]) and s.missions().size() == 3)
	_check("no se cobra dos veces ni una sin cumplir", s.claim_mission(0) == 0 and s.claim_mission(7) == 0)
	# Títulos
	_check("título: solo de un logro conseguido", not s.set_title("sello_10") and s.set_title("gana_kaito") and s.title_id() == "gana_kaito")
	_check("título guardado", _fresh().title_id() == "gana_kaito")
	s = _last
	# Sayo por personaje y práctica
	s.record_run(true, 18, 30, false, "akane", 0)
	s.record_board(_run({"character": "akane", "boss2": 1, "floor": 18}))
	_check("Sayo con Akane se apunta en su personaje", int(s.data.stats.by_character.akane.get("boss2", 0)) == 1
		and int(s.achievement_facts().sayo_chars) == 1)
	var kills_before = int(s.achievement_facts().kills)
	s.record_run(true, 18, 500, false, "kaito", 0, true)   # práctica
	_check("práctica: sus enemigos no cuentan para los logros", int(s.achievement_facts().kills) == kills_before
		and not "kills_500" in s.check_achievements())
	# Skins de logro y la cadena «6 skins»
	s.data.stats.by_character["daigo"] = {"runs": 5, "wins": 2, "best_floor": 18, "best_seal": 5}
	s.data.village.skins = ["kaito_brasa", "kaito_fenix", "akane_orquidea", "akane_vibora", "daigo_granito"]
	var new = s.check_achievements()
	_check("Sello 5 con Daigo da su skin y, con ella, «6 skins»", "sello_5_daigo" in new and s.skin_owned("daigo_jade") and "skins_6" in new)
	_check("logros permanentes: no se pierden", _fresh().achievements().size() == _last.achievements().size())
	s = _last
	# Aviso a la plataforma (Steam): Save emite los logros nuevos
	var heard: Array = []
	s.achievements_unlocked.connect(func(got): heard.append_array(got))
	s.data.stats.by_character["kaito"]["best_seal"] = 5
	var fresh = s.check_achievements()
	_check("Save avisa de los logros nuevos (para Steam)", "sello_5_kaito" in heard and heard == fresh)
	var pl = Platform.new()
	pl.unlock_all(["sello_10", "kills_100"])
	_check("sin Steam: marcar logros no falla y queda anotado", not pl.active() and pl.unlocked_log == ["sello_10", "kills_100"])
	var re = RegEx.create_from_string("^ACH_[A-Z0-9_]+$")
	_check("nombres de Steam válidos y únicos (ACH_SELLO_10)", Platform.steam_name("sello_10") == "ACH_SELLO_10"
		and ids.all(func(id): return re.search(Platform.steam_name(id)) != null))
	pl.free()
	# Adornos
	s.data.village.achievements.append("sello_10")
	_check("adornos de los logros (ganar con los 3 = faroles; Sello 10 = torii)", s.adornos() == ["farol", "torii"])
	# Perfil antiguo sin claves nuevas
	_clean()
	DirAccess.make_dir_recursive_absolute(dir)
	var old = FileAccess.open(dir.path_join("profile.json"), FileAccess.WRITE)
	old.store_string(JSON.stringify({"version": 1, "stats": {"runs": 30, "wins": 12, "best_floor": 18, "kills": 600, "boss2": 2,
		"by_character": {"kaito": {"runs": 30, "wins": 12, "best_floor": 18}}}, "village": {"resources": {"acero": 5, "tinta": 5}}}))
	old.close()
	s = _fresh()
	new = s.check_achievements()
	_check("perfil antiguo: logros por sus estadísticas (%d)" % new.size(), "victorias_10" in new and "kills_500" in new and "incursiones_25" in new
		and "sayo" in new and not "kills_1500" in new and s.missions().size() == 3)
	_clean()
	if _last != null:
		_last.free()
	print("=== Tablón: %s ===" % ("TODO OK" if fails == 0 else "%d FALLOS" % fails))
	quit()


func _fresh():
	if _last != null:
		_last.free()
	var s = SaveSystem.new()
	_last = s
	s.dir = dir
	s.load_profile()
	return s


func _clean() -> void:
	if DirAccess.dir_exists_absolute(dir):
		for f in DirAccess.get_files_at(dir):
			DirAccess.remove_absolute(dir.path_join(f))
