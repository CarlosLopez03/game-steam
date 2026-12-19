extends Node
## Autoload "Save": datos que se conservan entre partidas (ajustes, estadísticas y,
## más adelante, progreso de la aldea y la incursión en curso).
##
## Formato: un JSON con número de versión en user://save/profile.json
##   - Escritura segura: se escribe en un .tmp y se renombra; la versión anterior queda en .bak.
##   - Si el archivo está dañado se aparta como .corrupt-FECHA.json y se usa la copia .bak.
##   - Si es de una versión antigua, se migra paso a paso (ver MIGRATIONS).
##   - Si es de una versión más nueva del juego, se carga pero NO se sobrescribe.
##   - Las claves que falten se rellenan con los valores por defecto.
##
## Para añadir datos nuevos: añadirlos en _defaults(). Si cambia el significado o la forma
## de algo ya guardado, subir FORMAT_VERSION y añadir una función _migrate_N (de N a N+1).
##
## Argumentos de prueba:  --save_dir=RUTA  usa otra carpeta (para no tocar tus datos)

signal achievements_unlocked(ids: Array)   # logros nuevos del tablón (Platform los marca en Steam)

const FORMAT_VERSION := 1
const FILE_NAME := "profile.json"
const VillageDB = preload("res://scripts/data/village_db.gd")

var dir := "user://save"
var data: Dictionary = {}
var read_only := false      # el archivo es de una versión más nueva: no se sobrescribe
var notice := ""            # aviso para el jugador si algo fue mal al cargar
var loaded_from := ""       # "nuevo", "archivo", "copia" o "defecto" (para pruebas)


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--save_dir="):
			dir = a.substr(11)
	load_profile()


# --- Valores por defecto -------------------------------------------------------------

static func _defaults() -> Dictionary:
	return {
		"version": FORMAT_VERSION,
		"game_version": "",
		"settings": {
			"sound": true,
			"hints": true,   # pistas de combate para quien empieza (hasta la primera victoria)
		},
		"stats": {
			"runs": 0,          # incursiones terminadas
			"wins": 0,
			"best_floor": 0,    # piso más alto alcanzado (1-18)
			"kills": 0,
			"deaths_by_floor": {},   # "piso" -> veces que caíste ahí
			"loss_streak": 0,   # derrotas seguidas en combate (Apoyo de la aldea; abandonar no cuenta)
			"by_character": {},   # personaje -> {runs, wins, best_floor}
			"boss2": 0,   # veces que has vencido a Sayo (jefa del bosque)
			"elites": 0,  # élites vencidos (logros)
			"practice_runs": 0, "practice_kills": 0,   # de práctica (semilla elegida): no cuentan para logros
		},
		"character": "kaito",   # personaje elegido para la próxima incursión (ver player_db.gd)
		"trophies": [],   # legendarios obtenidos al vencer al jefe: {"base", "name", "date"}
		"village": {
			"resources": {"acero": 0, "tinta": 0},   # recursos permanentes (ver village_db.gd)
			"earned_total": {"acero": 0, "tinta": 0},   # todo lo ganado desde siempre (estadística)
			"forge": {"arma": 1, "armadura": 1, "accesorio": 1},   # nivel de cada pieza de la herrería
			"academy": [],   # jutsus de la academia desbloqueados (ids de SkillDB)
			"carry": "",   # trofeo que llevas al empezar la incursión (id de legendario, "" = ninguno)
			"dojo": {"skills": [], "trophy": "", "effect": "", "param": "", "count": 1},   # lo elegido para el dojo
			"companions": [],   # espíritus comprados (los de logro se calculan, ver companion_db.gd)
			"companion": "",   # espíritu que llevas ("" = ninguno)
			"spirit_levels": {},   # ofrendas: nivel de cada espíritu (1 si no está)
			"skins": [],   # skins ganadas (ver skin_db.gd)
			"skin": {},    # personaje -> skin elegida
			"seal": {},    # personaje -> sello elegido (ver seal_db.gd)
			"achievements": [],   # logros conseguidos (ver achievement_db.gd)
			"title": "",          # título elegido (id del logro que lo da; "" = ninguno)
			"missions": [],       # misiones activas del tablón
		},
		"codex": {"seen": [], "kills": {}},
		"hints": {},   # pistas de combate ya mostradas: id -> veces   # enciclopedia: claves vistas (ver codex_db.gd) y enemigos vencidos
	}


# --- Acceso -------------------------------------------------------------------------

func get_setting(key: String, default = null):
	return data.settings.get(key, default)


func set_setting(key: String, value) -> void:
	data.settings[key] = value
	save_profile()


func stats() -> Dictionary:
	return data.stats


## Derrotas seguidas en combate (para el Apoyo de la aldea).
func loss_streak() -> int:
	return int(data.stats.get("loss_streak", 0))


## Pistas de combate: activas hasta la primera victoria (y se pueden apagar en la pausa).
const HINT_MAX := 2   # veces que sale cada pista como mucho

func hints_active() -> bool:
	return bool(get_setting("hints", true)) and int(data.stats.wins) == 0


func hint_left(id: String) -> bool:
	return int(data.hints.get(id, 0)) < HINT_MAX


func mark_hint(id: String) -> void:
	data.hints[id] = int(data.hints.get(id, 0)) + 1
	save_profile()


## Registra el final de una incursión. Devuelve true si es un nuevo récord de piso.
## abandoned: no cuenta para las derrotas seguidas (ni las suma ni las reinicia).
## practice: semilla elegida por el jugador. Solo suma la incursión y los enemigos derrotados;
## no cuenta victorias, récords, sellos ni derrotas seguidas.
func record_run(won: bool, floor_reached: int, kills: int, abandoned := false, character := "", seal := 0, practice := false) -> bool:
	var s = data.stats
	s.runs += 1
	s.kills += kills
	if practice:
		s.practice_runs = int(s.get("practice_runs", 0)) + 1
		s.practice_kills = int(s.get("practice_kills", 0)) + kills
		if character != "":
			var pc: Dictionary = s.by_character.get(character, {"runs": 0, "wins": 0, "best_floor": 0})
			pc.runs = int(pc.get("runs", 0)) + 1
			s.by_character[character] = pc
		save_profile()
		return false
	if character != "":
		var c: Dictionary = s.by_character.get(character, {"runs": 0, "wins": 0, "best_floor": 0})
		c.runs = int(c.get("runs", 0)) + 1
		c.wins = int(c.get("wins", 0)) + (1 if won else 0)
		c.best_floor = maxi(int(c.get("best_floor", 0)), floor_reached)
		if won:   # sello más alto ganado (-1 = ninguna victoria)
			c["best_seal"] = maxi(_best_seal(c), seal)
		s.by_character[character] = c
	if won:
		s.wins += 1
		s.loss_streak = 0
	else:
		if not abandoned:
			s.loss_streak = int(s.get("loss_streak", 0)) + 1
		var key = str(floor_reached)
		s.deaths_by_floor[key] = int(s.deaths_by_floor.get(key, 0)) + 1
	var record = floor_reached > int(s.best_floor)
	if record:
		s.best_floor = floor_reached
	save_profile()
	return record


# --- Espíritus acompañantes (companion_db.gd) ----------------------------------------------

## Progreso para los espíritus de logro: Sayo vencida, entradas de la enciclopedia y enemigos.
func companion_progress() -> Dictionary:
	var codex = codex_seen().keys().filter(func(k): return VillageDB.CodexDB.is_entry(k)).size()
	# Los enemigos de las incursiones de práctica no cuentan (igual que en los logros).
	var kills = int(data.stats.kills) - int(data.stats.get("practice_kills", 0))
	return {"boss2": int(data.stats.get("boss2", 0)), "codex": codex, "kills": maxi(0, kills)}


func companion_owned(id: String) -> bool:
	if not VillageDB.CompanionDB.COMPANIONS.has(id):
		return false
	return id in data.village.companions or VillageDB.CompanionDB.earned(id, companion_progress())


## Nivel de un espíritu (1-3). Solo cuentan las ofrendas a espíritus que son tuyos.
func spirit_level(id: String) -> int:
	if not companion_owned(id):
		return 1
	return clampi(int(data.village.get("spirit_levels", {}).get(id, 1)), 1, VillageDB.CompanionDB.MAX_LEVEL)


## Ofrenda: sube un espíritu tuyo al nivel siguiente pagando acero y tinta. false si no se puede.
func offer_spirit(id: String) -> bool:
	if read_only or not companion_owned(id):
		return false
	var lvl = spirit_level(id)
	var cost = VillageDB.CompanionDB.offering_cost(lvl)
	if cost.is_empty():
		return false
	for r in cost:
		if int(resources().get(r, 0)) < int(cost[r]):
			return false
	for r in cost:
		data.village.resources[r] = int(resources()[r]) - int(cost[r])
	if typeof(data.village.get("spirit_levels")) != TYPE_DICTIONARY:
		data.village.spirit_levels = {}
	data.village.spirit_levels[id] = lvl + 1
	save_profile()
	return true


func owned_companions() -> Array:
	return VillageDB.CompanionDB.ids().filter(func(id): return companion_owned(id))


## Compra un espíritu con recursos. Devuelve false si no se puede.
func buy_companion(id: String) -> bool:
	var c = VillageDB.CompanionDB.info(id)
	if read_only or c.is_empty() or String(c.unlock.kind) != "buy" or companion_owned(id):
		return false
	var res = String(c.unlock.resource)
	var cost = int(c.unlock.value)
	if int(resources().get(res, 0)) < cost:
		return false
	data.village.resources[res] = int(resources()[res]) - cost
	data.village.companions.append(id)
	save_profile()
	return true


## El que llevas ("" si ninguno o si ya no es tuyo).
func selected_companion() -> String:
	var id = String(data.village.get("companion", ""))
	return id if companion_owned(id) else ""


## Elegir el espíritu que llevarás ("" para ninguno).
func set_companion(id: String) -> bool:
	if read_only or (id != "" and not companion_owned(id)):
		return false
	data.village.companion = id
	save_profile()
	return true


## Vencer a Sayo (para el Zorro de niebla).
func record_boss2() -> void:
	data.stats.boss2 = int(data.stats.get("boss2", 0)) + 1
	save_profile()


# --- Tablón: logros y misiones (achievement_db.gd) ----------------------------------------

## Datos del perfil con los que se miran los logros (las incursiones de práctica no cuentan).
func achievement_facts() -> Dictionary:
	var s = data.stats
	var f := {
		"runs": int(s.runs) - int(s.get("practice_runs", 0)),
		"wins": int(s.wins),
		"kills": int(s.kills) - int(s.get("practice_kills", 0)),
		"best_floor": int(s.best_floor),
		"boss2": int(s.get("boss2", 0)),
		"elites": int(s.get("elites", 0)),
		"trophies": owned_trophies().size(),
		"companions": owned_companions().size(),
		"skins": data.village.get("skins", []).size(),
	}
	var chars_won := 0
	var sayo_chars := 0
	var best_seal := 0
	for id in VillageDB.PlayerDB.ids():
		var c: Dictionary = s.by_character.get(id, {})
		var wins = int(c.get("wins", 0))
		f["win_" + id] = wins
		f["seal_" + id] = maxi(0, _best_seal(c))
		best_seal = maxi(best_seal, f["seal_" + id])
		chars_won += 1 if wins > 0 else 0
		sayo_chars += 1 if int(c.get("boss2", 0)) > 0 else 0
	f["chars_won"] = chars_won
	f["sayo_chars"] = sayo_chars
	f["best_seal"] = best_seal
	var lv = forge_levels()
	f["forge_max"] = VillageDB.ItemDB.SLOTS.filter(func(sl): return int(lv[sl]) >= VillageDB.FORGE_MAX).size()
	var aca = VillageDB.SkillDB.academy_skills()
	f["academy_pct"] = 100 * unlocked_skills().size() / maxi(1, aca.size())
	var all = VillageDB.CodexDB.all_entries()
	var seen = codex_seen()
	f["codex_pct"] = 100 * all.filter(func(k): return seen.has(k)).size() / maxi(1, all.size())
	f["codex_left"] = all.size() - all.filter(func(k): return seen.has(k)).size()
	return f


func achievements() -> Array:
	return data.village.get("achievements", [])


## Da los logros que ya se cumplen y aún no tienes (y sus skins). Devuelve los nuevos.
func check_achievements() -> Array:
	if read_only:
		return []
	var new: Array = []
	for id in VillageDB.AchievementDB.met(achievement_facts()):
		if not id in achievements():
			data.village.achievements.append(id)
			new.append(id)
			var skin = String(VillageDB.AchievementDB.info(id).get("skin", ""))
			if skin != "" and not skin_owned(skin):
				data.village.skins.append(skin)
	if not new.is_empty():
		save_profile()
		achievements_unlocked.emit(new.duplicate())
		var more = check_achievements()   # una skin nueva puede cumplir «6 skins»
		new.append_array(more)
	return new


## Adornos de la aldea ganados con logros.
func adornos() -> Array:
	var out: Array = []
	for id in achievements():
		var a = String(VillageDB.AchievementDB.info(id).get("adorno", ""))
		if a != "":
			out.append(a)
	return out


## Título elegido (id del logro), "" si ninguno.
func title_id() -> String:
	var id = String(data.village.get("title", ""))
	return id if id in achievements() else ""


func title_text() -> String:
	var id = title_id()
	return tr(VillageDB.AchievementDB.info(id).title) if id != "" else ""


func set_title(id: String) -> bool:
	if read_only or (id != "" and not id in achievements()):
		return false
	data.village.title = id
	save_profile()
	return true


func _mission_ctx() -> Dictionary:
	var best := 0
	for id in VillageDB.PlayerDB.ids():
		best = maxi(best, seal_open(id))
	return {"characters": unlocked_characters(), "codex_left": int(achievement_facts().codex_left), "seal_open": best}


## Las 3 misiones activas (si faltan, salen nuevas).
func missions() -> Array:
	var ms: Array = data.village.get("missions", [])
	if ms.size() < 3 and not read_only:
		var rng = RandomNumberGenerator.new()
		rng.randomize()
		while ms.size() < 3:
			ms.append(VillageDB.AchievementDB.new_mission(rng, ms, _mission_ctx()))
		data.village.missions = ms
		save_profile()
	return ms


## Suma una incursión terminada (no de práctica) a las misiones. Devuelve las que se acaban de cumplir.
func progress_missions(run: Dictionary) -> Array:
	var done: Array = []
	for m in missions():
		var was = VillageDB.AchievementDB.mission_done(m)
		m.progress = VillageDB.AchievementDB.mission_progress(m, run)
		if not was and VillageDB.AchievementDB.mission_done(m):
			done.append(m.duplicate())
	save_profile()
	return done


## Cobra una misión cumplida: da su premio y la cambia por otra. Devuelve lo cobrado (0 si no se puede).
func claim_mission(i: int) -> int:
	var ms = missions()
	if read_only or i < 0 or i >= ms.size() or not VillageDB.AchievementDB.mission_done(ms[i]):
		return 0
	var m: Dictionary = ms[i]
	add_resources({String(m.resource): int(m.reward)})
	ms.remove_at(i)
	var rng = RandomNumberGenerator.new()
	rng.randomize()
	ms.insert(i, VillageDB.AchievementDB.new_mission(rng, ms, _mission_ctx()))
	data.village.missions = ms
	save_profile()
	return int(m.reward)


func missions_ready() -> int:
	return missions().filter(func(m): return VillageDB.AchievementDB.mission_done(m)).size()


## Final de una incursión que cuenta (no de práctica): élites, Sayo por personaje, misiones y logros.
## run: como en AchievementDB.mission_progress. Devuelve {"missions": [...], "achievements": [...]}.
func record_board(run: Dictionary) -> Dictionary:
	var s = data.stats
	s.elites = int(s.get("elites", 0)) + int(run.get("elites", 0))
	var ch = String(run.get("character", ""))
	if int(run.get("boss2", 0)) > 0 and bool(run.get("won", false)) and ch != "":
		var c: Dictionary = s.by_character.get(ch, {"runs": 0, "wins": 0, "best_floor": 0})
		c["boss2"] = int(c.get("boss2", 0)) + 1
		s.by_character[ch] = c
	var done = progress_missions(run)
	return {"missions": done, "achievements": check_achievements()}


# --- Skins por mérito (skin_db.gd) ---------------------------------------------------------

func skin_owned(id: String) -> bool:
	return id in data.village.get("skins", [])


## Añade las skins ganadas. Devuelve solo las nuevas.
func add_skins(ids: Array) -> Array:
	var new: Array = []
	for id in ids:
		if VillageDB.SkinDB.SKINS.has(id) and not skin_owned(id):
			data.village.skins.append(id)
			new.append(id)
	if not new.is_empty():
		save_profile()
	return new


## Skin elegida para un personaje ("" = la de siempre, o si ya no es tuya).
func selected_skin(character: String) -> String:
	var id = str(data.village.get("skin", {}).get(character, ""))
	return id if skin_owned(id) and String(VillageDB.SkinDB.info(id).owner) == character else ""


func set_skin(character: String, id: String) -> bool:
	if read_only or (id != "" and (not skin_owned(id) or String(VillageDB.SkinDB.info(id).owner) != character)):
		return false
	data.village.skin[character] = id
	save_profile()
	return true


# --- Personajes (player_db.gd) ---------------------------------------------------------

## ¿Está desbloqueado? Kurogane vencido = algún trofeo en la sala; piso = el más alto alcanzado.
func character_unlocked(id: String) -> bool:
	return VillageDB.PlayerDB.CHARACTERS.has(id) and VillageDB.PlayerDB.is_unlocked(id, data.trophies.size(), int(data.stats.best_floor))


func unlocked_characters() -> Array:
	return VillageDB.PlayerDB.ids().filter(func(id): return character_unlocked(id))


## Personaje para la próxima incursión (si el guardado ya no vale, Kaito).
func selected_character() -> String:
	var id = String(data.get("character", VillageDB.PlayerDB.DEFAULT))
	return id if character_unlocked(id) else VillageDB.PlayerDB.DEFAULT


func set_character(id: String) -> bool:
	if read_only or not character_unlocked(id):
		return false
	data.character = id
	save_profile()
	return true


## Estadísticas de un personaje: {runs, wins, best_floor}.
func character_stats(id: String) -> Dictionary:
	var c: Dictionary = data.stats.by_character.get(id, {})
	return {"runs": int(c.get("runs", 0)), "wins": int(c.get("wins", 0)), "best_floor": int(c.get("best_floor", 0)), "best_seal": _best_seal(c)}


# --- Sellos (seal_db.gd) -----------------------------------------------------------------

## Sello más alto ganado (-1 si nunca ha ganado; los perfiles de antes cuentan sus victorias como Sello 0).
func _best_seal(c: Dictionary) -> int:
	if c.has("best_seal"):
		return int(c.best_seal)
	return 0 if int(c.get("wins", 0)) > 0 else -1


## Sello más alto que puede elegir un personaje.
func seal_open(character: String) -> int:
	return VillageDB.SealDB.max_open(_best_seal(data.stats.by_character.get(character, {})))


func selected_seal(character: String) -> int:
	return clampi(int(data.village.get("seal", {}).get(character, 0)), 0, seal_open(character))


func set_seal(character: String, level: int) -> bool:
	if read_only or level < 0 or level > seal_open(character):
		return false
	data.village.seal[character] = level
	save_profile()
	return true


## Guarda un trofeo. Devuelve true si es la primera vez que consigues ese legendario.
func add_trophy(item: Dictionary) -> bool:
	var first = not data.trophies.any(func(t): return typeof(t) == TYPE_DICTIONARY and t.get("base", "") == item.base)
	data.trophies.append({"base": item.base, "name": item.name, "date": Time.get_date_string_from_system()})
	save_profile()
	return first


## Recursos de la aldea que tienes ahora: {"acero": n, "tinta": n}.
func resources() -> Dictionary:
	return data.village.resources


## Suma (o resta, con valores negativos) recursos de la aldea. Nunca baja de 0.
func add_resources(amounts: Dictionary) -> void:
	var r: Dictionary = data.village.resources
	for id in amounts:
		var v = int(amounts[id])
		r[id] = maxi(0, int(r.get(id, 0)) + v)
		if v > 0:
			data.village.earned_total[id] = int(data.village.earned_total.get(id, 0)) + v
	save_profile()


## Nivel de cada pieza de la herrería: {"arma": n, "armadura": n, "accesorio": n}.
func forge_levels() -> Dictionary:
	var out := {}
	for slot in VillageDB.FORGE:
		out[slot] = clampi(int(data.village.forge.get(slot, 1)), 1, VillageDB.FORGE_MAX)
	return out


## Sube un nivel la pieza de `slot` pagando su acero. Devuelve false si no se puede.
func forge_upgrade(slot: String) -> bool:
	if read_only or not VillageDB.FORGE.has(slot):
		return false
	var lvl = int(forge_levels()[slot])
	var cost = VillageDB.forge_cost(lvl)
	if cost <= 0 or int(resources().get("acero", 0)) < cost:
		return false
	data.village.resources.acero = int(resources().acero) - cost
	data.village.forge[slot] = lvl + 1
	save_profile()
	return true

## Reinicia una pieza de la herrería al nivel 1 y devuelve todo el acero gastado en ella.
func forge_reset(slot: String) -> int:
	if read_only or not VillageDB.FORGE.has(slot):
		return 0
	var refund = VillageDB.forge_refund(int(forge_levels()[slot]))
	if refund <= 0:
		return 0
	data.village.resources.acero = int(resources().get("acero", 0)) + refund
	data.village.forge[slot] = 1
	save_profile()
	return refund


## Ids de los trofeos que tienes (sin repetir).
func owned_trophies() -> Array:
	return VillageDB.owned_trophies(data.trophies)


## Trofeo elegido para la próxima incursión ("" si ninguno o si ya no es válido).
func carried_trophy() -> String:
	var id = String(data.village.get("carry", ""))
	return id if id in owned_trophies() else ""


## Elige el trofeo que llevarás ("" para no llevar ninguno). Devuelve false si no lo tienes.
func set_carried_trophy(id: String) -> bool:
	if read_only or (id != "" and not id in owned_trophies()):
		return false
	data.village.carry = id
	save_profile()
	return true


## Jutsus de la academia desbloqueados (solo ids válidos, sin repetir).
func unlocked_skills() -> Array:
	var out: Array = []
	for id in data.village.academy:
		if typeof(id) == TYPE_STRING and id in VillageDB.SkillDB.academy_skills() and not id in out:
			out.append(id)
	return out


## Desbloquea un jutsu de la academia pagando su tinta. Devuelve false si no se puede.
func academy_unlock(id: String) -> bool:
	var have = unlocked_skills()
	if read_only or id in have or not id in VillageDB.SkillDB.academy_skills():
		return false
	var cost = VillageDB.academy_cost(have.size())
	if int(resources().get("tinta", 0)) < cost:
		return false
	data.village.resources.tinta = int(resources().tinta) - cost
	have.append(id)
	data.village.academy = have
	save_profile()
	return true


## Olvida todos los jutsus de la academia y devuelve toda la tinta gastada.
func academy_reset() -> int:
	var n = unlocked_skills().size()
	if read_only or n == 0:
		return 0
	var refund = VillageDB.academy_refund(n)
	data.village.resources.tinta = int(resources().get("tinta", 0)) + refund
	data.village.academy = []
	save_profile()
	return refund


## Enciclopedia: claves vistas (como diccionario, para buscar rápido).
func codex_seen() -> Dictionary:
	var out := {}
	for k in data.codex.get("seen", []):
		out[str(k)] = true
	for lid in owned_trophies():   # los trofeos de la sala ya están vistos (también en perfiles antiguos)
		out["legend:" + lid] = true
	return out


func codex_kills() -> Dictionary:
	return data.codex.get("kills", {})


## Añade lo descubierto en una incursión. Devuelve cuántas entradas nuevas había.
func add_codex(keys: Array, kills: Dictionary) -> int:
	if read_only:
		return 0
	var seen = codex_seen()
	var added := 0
	for k in keys:
		if not seen.has(k):
			seen[k] = true
			data.codex.seen.append(k)
			if VillageDB.CodexDB.is_entry(k):
				added += 1
	for id in kills:
		data.codex.kills[id] = int(data.codex.kills.get(id, 0)) + int(kills[id])
	save_profile()
	return added


## Lo elegido para el dojo, ya comprobado: {"skills": [{"id", "lvl"}], "trophy", "effect", "param", "count"}.
## Sin jutsus válidos usa los 4 con los que empiezas una incursión.
func dojo_config() -> Dictionary:
	var d: Dictionary = data.village.dojo
	var allowed = VillageDB.dojo_skills(unlocked_skills())
	var skills: Array = []
	var seen: Array = []
	for e in d.get("skills", []):
		if typeof(e) != TYPE_DICTIONARY:
			continue
		var id = String(e.get("id", ""))
		if id in allowed and not id in seen and skills.size() < VillageDB.SkillDB.MAX_SKILLS:
			seen.append(id)
			skills.append({"id": id, "lvl": clampi(int(e.get("lvl", 1)), 1, VillageDB.dojo_max_level(id))})
	if skills.is_empty():
		for id in VillageDB.PlayerDB.STARTING_SKILLS:
			skills.append({"id": id, "lvl": 1})
	var trophy = String(d.get("trophy", ""))
	if not trophy in owned_trophies():
		trophy = ""
	var effect = String(d.get("effect", ""))
	var param = String(d.get("param", ""))
	if not VillageDB.ItemDB.EFFECTS.has(effect):
		effect = ""
		param = ""
	else:
		var params: Array = VillageDB.ItemDB.EFFECTS[effect].get("params", [])
		if params.is_empty():
			param = ""
		elif not param in params:
			param = params[0]
	var count = 3 if int(d.get("count", 1)) == 3 else 1
	return {"skills": skills, "trophy": trophy, "effect": effect, "param": param, "count": count}


func set_dojo_config(cfg: Dictionary) -> void:
	data.village.dojo = cfg.duplicate(true)
	save_profile()


# --- Carga --------------------------------------------------------------------------

# --- Incursión en curso (archivo aparte: run.save) --------------------------------------
## Se escribe con var_to_str para conservar los tipos (enteros, colores…) del estado.

const RUN_FILE := "run.save"


func run_path() -> String:
	return dir.path_join(RUN_FILE)


func save_run(d: Dictionary) -> bool:
	if read_only:
		return false
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir))
	var tmp = run_path() + ".tmp"
	var f = FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		push_warning("Save: no se pudo escribir %s" % tmp)
		return false
	f.store_string(var_to_str(d))
	f.close()
	var g = ProjectSettings.globalize_path(run_path())
	if FileAccess.file_exists(run_path()):
		DirAccess.remove_absolute(g)
	return DirAccess.rename_absolute(ProjectSettings.globalize_path(tmp), g) == OK


## La incursión guardada, o {} si no hay (o el archivo no se puede leer).
func load_run() -> Dictionary:
	if not FileAccess.file_exists(run_path()):
		return {}
	var f = FileAccess.open(run_path(), FileAccess.READ)
	if f == null:
		return {}
	var v = str_to_var(f.get_as_text())
	f.close()
	return v if typeof(v) == TYPE_DICTIONARY else {}


func has_run() -> bool:
	return FileAccess.file_exists(run_path())


func clear_run() -> void:
	if FileAccess.file_exists(run_path()):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(run_path()))


func path() -> String:
	return dir.path_join(FILE_NAME)


func load_profile() -> void:
	notice = ""
	read_only = false
	var p = path()
	if not FileAccess.file_exists(p) and not FileAccess.file_exists(p + ".bak"):
		data = _defaults()
		loaded_from = "nuevo"
		return
	var d = _read_json(p)
	loaded_from = "archivo"
	if d == null:
		if FileAccess.file_exists(p):
			_quarantine(p)
		d = _read_json(p + ".bak")
		loaded_from = "copia"
		if d == null:
			data = _defaults()
			loaded_from = "defecto"
			notice = tr("No se pudieron leer tus datos guardados. Se empieza de cero (el archivo dañado se ha conservado).")
			push_warning("Save: perfil ilegible y sin copia válida")
			return
		notice = tr("Tus datos guardados estaban dañados. Se ha recuperado la copia de seguridad.")
		push_warning("Save: perfil dañado, se usa la copia .bak")
	var v = int(d.get("version", 0))
	if v > FORMAT_VERSION:
		read_only = true
		notice = tr("Estos datos son de una versión más nueva del juego. No se guardarán cambios para no estropearlos.")
		push_warning("Save: versión %d > %d, modo solo lectura" % [v, FORMAT_VERSION])
	else:
		d = _migrate(d)
	data = _sanitize(_merge(_defaults(), d))
	if loaded_from == "copia":
		save_profile()


func _read_json(p: String):
	if not FileAccess.file_exists(p):
		return null
	var f = FileAccess.open(p, FileAccess.READ)
	if f == null:
		return null
	var json = JSON.new()
	var err = json.parse(f.get_as_text())
	f.close()
	if err != OK or typeof(json.data) != TYPE_DICTIONARY:
		return null
	return json.data


## Aparta un archivo dañado para no perderlo ni volver a leerlo.
func _quarantine(p: String) -> void:
	var stamp = Time.get_datetime_string_from_system().replace(":", "-")
	var dest = p.get_basename() + ".corrupt-%s.json" % stamp
	DirAccess.rename_absolute(ProjectSettings.globalize_path(p), ProjectSettings.globalize_path(dest))


## Rellena las claves que falten con las de `base` (recursivo en diccionarios).
## Si un valor guardado tiene un tipo distinto del esperado (p. ej. "stats": 5),
## se ignora y se usa el valor por defecto, para que el juego nunca se rompa.
static func _merge(base: Dictionary, over: Dictionary) -> Dictionary:
	var out = base.duplicate(true)
	for k in over:
		if not out.has(k):
			out[k] = over[k]   # claves desconocidas se conservan tal cual
			continue
		var tb = typeof(out[k])
		var to = typeof(over[k])
		var numeric = tb in [TYPE_INT, TYPE_FLOAT] and to in [TYPE_INT, TYPE_FLOAT]
		if tb == TYPE_DICTIONARY and to == TYPE_DICTIONARY:
			out[k] = over[k].duplicate(true) if k == "deaths_by_floor" else _merge(out[k], over[k])
		elif tb == to or numeric:
			out[k] = over[k]
		else:
			push_warning("Save: valor de '%s' con tipo inesperado, se usa el de por defecto" % k)
	return out


## Quita lo que no vale de un perfil editado a mano o dañado a medias (ids desconocidos o
## repetidos, números negativos, misiones incompletas) para que el juego nunca se rompa.
## Un perfil normal sale igual que entró.
static func _sanitize(d: Dictionary) -> Dictionary:
	var nonneg = func(v) -> int: return maxi(0, int(v)) if typeof(v) in [TYPE_INT, TYPE_FLOAT] else 0
	var s: Dictionary = d.stats
	for k in ["runs", "wins", "best_floor", "kills", "loss_streak", "boss2", "elites", "practice_runs", "practice_kills"]:
		s[k] = nonneg.call(s.get(k, 0))
	var bc := {}
	for id in s.by_character:
		var c = s.by_character[id]
		if typeof(c) != TYPE_DICTIONARY or not VillageDB.PlayerDB.CHARACTERS.has(String(id)):
			continue
		var out := {}
		for k in ["runs", "wins", "best_floor", "boss2"]:
			if c.has(k):
				out[k] = nonneg.call(c[k])
		if c.has("best_seal") and typeof(c.best_seal) in [TYPE_INT, TYPE_FLOAT]:
			out["best_seal"] = clampi(int(c.best_seal), -1, VillageDB.SealDB.MAX)
		bc[String(id)] = out
	s.by_character = bc
	var dbf := {}
	for k in s.deaths_by_floor:
		dbf[str(k)] = nonneg.call(s.deaths_by_floor[k])
	s.deaths_by_floor = dbf
	if not VillageDB.PlayerDB.CHARACTERS.has(str(d.character)):
		d.character = VillageDB.PlayerDB.DEFAULT
	# Solo se quitan los que no son trofeos; uno de un legendario que ya no existe se conserva
	# (owned_trophies ya lo ignora, pero sigue contando para desbloquear a Akane).
	d.trophies = d.trophies.filter(func(t): return typeof(t) == TYPE_DICTIONARY and typeof(t.get("base")) == TYPE_STRING)
	var v: Dictionary = d.village
	for k in ["resources", "earned_total"]:
		for r in VillageDB.ORDER:
			v[k][r] = nonneg.call(v[k].get(r, 0))
	var unique_valid = func(arr: Array, valid: Callable) -> Array:
		var out: Array = []
		for x in arr:
			if typeof(x) == TYPE_STRING and valid.call(x) and not x in out:
				out.append(x)
		return out
	v.companions = unique_valid.call(v.companions, func(x): return VillageDB.CompanionDB.COMPANIONS.has(x))
	var sl := {}
	if typeof(v.get("spirit_levels")) == TYPE_DICTIONARY:
		for k in v.spirit_levels:
			if VillageDB.CompanionDB.COMPANIONS.has(str(k)) and typeof(v.spirit_levels[k]) in [TYPE_INT, TYPE_FLOAT]:
				sl[str(k)] = clampi(int(v.spirit_levels[k]), 1, VillageDB.CompanionDB.MAX_LEVEL)
	v.spirit_levels = sl
	v.skins = unique_valid.call(v.skins, func(x): return VillageDB.SkinDB.SKINS.has(x))
	v.achievements = unique_valid.call(v.achievements, func(x): return VillageDB.AchievementDB.LOGROS.has(x))
	for k in ["companion", "title", "carry"]:
		v[k] = str(v[k])
	var sk := {}
	for c in v.skin:
		if typeof(v.skin[c]) == TYPE_STRING:
			sk[str(c)] = v.skin[c]
	v.skin = sk
	var se := {}
	for c in v.seal:
		if typeof(v.seal[c]) in [TYPE_INT, TYPE_FLOAT]:
			se[str(c)] = clampi(int(v.seal[c]), 0, VillageDB.SealDB.MAX)
	v.seal = se
	var ms: Array = []
	for m in v.missions:
		if ms.size() >= 3 or typeof(m) != TYPE_DICTIONARY or not VillageDB.AchievementDB.MISSIONS.has(str(m.get("kind", ""))):
			continue
		if typeof(m.get("target")) not in [TYPE_INT, TYPE_FLOAT] or int(m.target) <= 0 \
				or typeof(m.get("reward")) not in [TYPE_INT, TYPE_FLOAT] \
				or str(m.get("resource", "")) not in VillageDB.AchievementDB.RESOURCES:
			continue
		if ms.any(func(o): return o.kind == str(m.kind)):
			continue
		var clean = {"kind": str(m.kind), "target": int(m.target), "progress": nonneg.call(m.get("progress", 0)),
			"reward": nonneg.call(m.reward), "resource": str(m.resource)}
		if clean.kind == "floor_char":
			var who = str(m.get("character", ""))
			clean["character"] = who if VillageDB.PlayerDB.CHARACTERS.has(who) else VillageDB.PlayerDB.DEFAULT
		ms.append(clean)
	v.missions = ms
	d.codex.seen = unique_valid.call(d.codex.seen, func(_x): return true)
	var ck := {}
	for id in d.codex.kills:
		if typeof(d.codex.kills[id]) in [TYPE_INT, TYPE_FLOAT]:
			ck[str(id)] = nonneg.call(d.codex.kills[id])
	d.codex.kills = ck
	return d


# --- Migraciones ----------------------------------------------------------------------

## Lleva unos datos de cualquier versión anterior a FORMAT_VERSION, paso a paso.
func _migrate(d: Dictionary) -> Dictionary:
	var v = int(d.get("version", 0))
	while v < FORMAT_VERSION:
		var fn = "_migrate_%d" % v
		if has_method(fn):
			d = call(fn, d)
		v += 1
		d.version = v
	return d


## 0 → 1: archivos sin número de versión (no debería haber, pero sirve de ejemplo).
func _migrate_0(d: Dictionary) -> Dictionary:
	return d


# --- Escritura -------------------------------------------------------------------------

func save_profile() -> bool:
	if read_only:
		return false
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir))
	data.version = FORMAT_VERSION
	data.game_version = String(ProjectSettings.get_setting("application/config/version", ""))
	var p = path()
	var tmp = p + ".tmp"
	var f = FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		push_warning("Save: no se pudo escribir %s (%s)" % [tmp, error_string(FileAccess.get_open_error())])
		return false
	f.store_string(JSON.stringify(data, "\t"))
	f.close()
	var g_p = ProjectSettings.globalize_path(p)
	if FileAccess.file_exists(p):
		if FileAccess.file_exists(p + ".bak"):
			DirAccess.remove_absolute(g_p + ".bak")
		DirAccess.rename_absolute(g_p, g_p + ".bak")
	var err = DirAccess.rename_absolute(ProjectSettings.globalize_path(tmp), g_p)
	if err != OK:
		push_warning("Save: no se pudo renombrar el archivo temporal (%s)" % error_string(err))
		return false
	return true
