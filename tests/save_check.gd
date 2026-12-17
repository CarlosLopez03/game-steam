extends SceneTree
## Pruebas del sistema de guardado (no toca tus datos: usa una carpeta temporal).
##
## Uso:  godot --headless --path . -s res://tests/save_check.gd

const SaveSystem = preload("res://scripts/save/save_system.gd")

var fails := 0
var dir := "user://save_test"


func _init() -> void:
	_clean()
	var s = _fresh()
	_check("nuevo: sin archivo usa valores por defecto", s.loaded_from == "nuevo" and int(s.stats().runs) == 0)

	# Guardar y volver a cargar
	s.set_setting("sound", false)
	var rec = s.record_run(false, 4, 7)
	s.record_run(true, 9, 20)
	s = _fresh()
	_check("recarga: ajuste guardado", s.get_setting("sound") == false)
	_check("recarga: estadísticas", int(s.stats().runs) == 2 and int(s.stats().wins) == 1 and int(s.stats().kills) == 27)
	_check("recarga: mejor piso y récord", int(s.stats().best_floor) == 9 and rec)
	_check("recarga: muertes por piso", int(s.stats().deaths_by_floor.get("4", 0)) == 1)
	_check("existe copia .bak", FileAccess.file_exists(s.path() + ".bak"))

	# Archivo principal dañado: se recupera la copia
	_write(s.path(), "{ esto no es json")
	s = _fresh()
	_check("dañado: usa la copia", s.loaded_from == "copia" and s.notice != "")
	_check("dañado: datos de la copia", int(s.stats().runs) >= 1)
	_check("dañado: se apartó como .corrupt", _count_corrupt() == 1)
	_check("dañado: se reescribió el principal", s._read_json(s.path()) != null)

	# Principal y copia dañados: empieza de cero sin borrar nada
	_write(s.path(), "basura")
	_write(s.path() + ".bak", "más basura")
	s = _fresh()
	_check("ambos dañados: valores por defecto", s.loaded_from == "defecto" and int(s.stats().runs) == 0)
	_check("ambos dañados: aviso al jugador", s.notice != "")

	# Versión más nueva: solo lectura, el archivo no se toca
	_clean()
	var future = '{"version": 99, "settings": {"sound": true}, "stats": {"runs": 5}, "algo_nuevo": 1}'
	_write(dir.path_join("profile.json"), future)
	s = _fresh()
	s.record_run(true, 9, 1)
	var after = FileAccess.get_file_as_string(s.path())
	_check("versión nueva: solo lectura", s.read_only and s.notice != "")
	_check("versión nueva: no se sobrescribe", after == future)

	# Versión antigua sin número y con claves que faltan: se migra y se completa
	_clean()
	_write(dir.path_join("profile.json"), '{"stats": {"runs": 3}}')
	s = _fresh()
	_check("antigua: migrada a la versión actual", int(s.data.version) == SaveSystem.FORMAT_VERSION)
	_check("antigua: conserva lo que había", int(s.stats().runs) == 3)
	_check("antigua: completa claves que faltan", s.get_setting("sound") == true and s.stats().has("best_floor"))

	# Apartado borrado a mano (JSON válido): se rellena con valores iniciales
	_clean()
	_write(dir.path_join("profile.json"), '{"version": 1, "settings": {"sound": false}}')
	s = _fresh()
	_check("apartado borrado: stats en cero", int(s.stats().runs) == 0 and s.stats().has("wins"))
	_check("apartado borrado: el resto se conserva", s.get_setting("sound") == false)

	# Tipos equivocados: no rompen el juego
	_clean()
	_write(dir.path_join("profile.json"), '{"version": 1, "settings": "hola", "stats": {"runs": "muchas", "wins": 2, "deaths_by_floor": 7}}')
	s = _fresh()
	_check("tipos raros: settings por defecto", s.get_setting("sound") == true)
	_check("tipos raros: valores válidos se conservan", int(s.stats().wins) == 2 and int(s.stats().runs) == 0)
	s.record_run(false, 3, 1)
	_check("tipos raros: se puede seguir guardando", int(s.stats().runs) == 1 and int(s.stats().deaths_by_floor.get("3", 0)) == 1)

	_clean()
	print("=== Guardado: %s ===" % ("TODO OK" if fails == 0 else "%d FALLOS" % fails))
	quit(1 if fails > 0 else 0)


func _fresh():
	var s = SaveSystem.new()
	s.dir = dir
	s.load_profile()
	return s


func _check(name: String, ok: bool) -> void:
	print(("  ok   " if ok else "  FALLO ") + name)
	if not ok:
		fails += 1


func _write(p: String, text: String) -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir))
	var f = FileAccess.open(p, FileAccess.WRITE)
	f.store_string(text)
	f.close()


func _count_corrupt() -> int:
	var n = 0
	for f in DirAccess.get_files_at(dir):
		if ".corrupt-" in f:
			n += 1
	return n


func _clean() -> void:
	if DirAccess.dir_exists_absolute(dir):
		for f in DirAccess.get_files_at(dir):
			DirAccess.remove_absolute(dir.path_join(f))
