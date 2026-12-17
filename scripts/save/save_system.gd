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

const FORMAT_VERSION := 1
const FILE_NAME := "profile.json"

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
		},
		"stats": {
			"runs": 0,          # incursiones terminadas
			"wins": 0,
			"best_floor": 0,    # piso más alto alcanzado (1-9)
			"kills": 0,
			"deaths_by_floor": {},   # "piso" -> veces que caíste ahí
		},
		"trophies": [],   # legendarios obtenidos al vencer al jefe: {"base", "name", "date"}
	}


# --- Acceso -------------------------------------------------------------------------

func get_setting(key: String, default = null):
	return data.settings.get(key, default)


func set_setting(key: String, value) -> void:
	data.settings[key] = value
	save_profile()


func stats() -> Dictionary:
	return data.stats


## Registra el final de una incursión. Devuelve true si es un nuevo récord de piso.
func record_run(won: bool, floor_reached: int, kills: int) -> bool:
	var s = data.stats
	s.runs += 1
	s.kills += kills
	if won:
		s.wins += 1
	else:
		var key = str(floor_reached)
		s.deaths_by_floor[key] = int(s.deaths_by_floor.get(key, 0)) + 1
	var record = floor_reached > int(s.best_floor)
	if record:
		s.best_floor = floor_reached
	save_profile()
	return record


## Guarda un trofeo. Devuelve true si es la primera vez que consigues ese legendario.
func add_trophy(item: Dictionary) -> bool:
	var first = not data.trophies.any(func(t): return typeof(t) == TYPE_DICTIONARY and t.get("base", "") == item.base)
	data.trophies.append({"base": item.base, "name": item.name, "date": Time.get_date_string_from_system()})
	save_profile()
	return first


# --- Carga --------------------------------------------------------------------------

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
	data = _merge(_defaults(), d)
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
