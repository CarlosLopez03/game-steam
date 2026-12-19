extends SceneTree
## Textos para traducir: genera locale/messages.pot y avisa de textos sin marcar.
##
## Uso:  godot --headless --path . -s res://tests/i18n_extract.gd
##
## Recoge:
##   - tr("…") y TranslationServer.translate("…") de todos los scripts
##   - los campos de texto de los datos: "name", "desc", "text", "hint", "title"
##   - tablas de textos marcadas con el comentario  # i18n  (todos sus valores)
## Y revisa los scripts de pantallas (scripts/ui y main.gd) buscando textos para el jugador
## que no pasan por tr(). Una línea se puede excluir con el comentario  # notr
##
## La plantilla .pot es la que se da a los traductores (Poedit, Weblate…) para crear
## es.po, en.po… Nada se traduce todavía: el español es el texto original y la clave.

const OUT := "res://locale/messages.pot"
const DATA_FIELDS := ["name", "desc", "text", "hint", "title", "short"]

var _msgs := {}   # msgid -> Array de "archivo:línea"


func _init() -> void:
	var files: Array = []
	_collect("res://scripts", files)
	var re_tr = RegEx.create_from_string('(?:\\btr|translate)\\("((?:[^"\\\\]|\\\\.)*)"')
	var re_data = RegEx.create_from_string('"(?:' + "|".join(DATA_FIELDS) + ')":\\s*"((?:[^"\\\\]|\\\\.)*)"')
	var re_value = RegEx.create_from_string('"[a-z_]+":\\s*"((?:[^"\\\\]|\\\\.)*)"')
	var lint: Array = []
	for path in files:
		var lines = FileAccess.get_file_as_string(path).split("\n")
		var is_ui = path.begins_with("res://scripts/ui/") or path.ends_with("main.gd")
		for i in lines.size():
			var line: String = lines[i]
			if line.strip_edges().begins_with("#"):
				continue
			for m in re_tr.search_all(line):
				_add(m.get_string(1), "%s:%d" % [path, i + 1])
			for m in re_data.search_all(line):
				_add(m.get_string(1), "%s:%d" % [path, i + 1])
			# Tablas de textos marcadas con  # i18n : se recogen todos sus valores ("clave": "valor")
			if "# i18n" in line:
				for m in re_value.search_all(line):
					_add(m.get_string(1), "%s:%d" % [path, i + 1])
			if is_ui and _suspicious(line):
				lint.append("%s:%d  %s" % [path.replace("res://", ""), i + 1, line.strip_edges().left(110)])
	_write_pot()
	print("Textos para traducir: %d  →  %s" % [_msgs.size(), OUT])
	var selfc = _self_check()
	if not selfc.is_empty():
		print("FALLO: el revisor no distingue bien estos casos de prueba:")
		for l in selfc:
			print("  " + l)
	if lint.is_empty():
		print("Sin textos sueltos en las pantallas: TODO OK")
	else:
		print("Posibles textos sin tr() en las pantallas (%d):" % lint.size())
		for l in lint:
			print("  " + l)
	quit(0)


func _collect(dir: String, out: Array) -> void:
	for f in DirAccess.get_files_at(dir):
		if f.ends_with(".gd"):
			out.append(dir.path_join(f))
	for d in DirAccess.get_directories_at(dir):
		_collect(dir.path_join(d), out)


func _add(msg: String, ref: String) -> void:
	if msg.strip_edges() == "":
		return
	if not _msgs.has(msg):
		_msgs[msg] = []
	_msgs[msg].append(ref)


## Un literal con palabras en español fuera de tr()/translate() y fuera de usos técnicos.
func _suspicious(line: String) -> bool:
	if "# notr" in line or "# i18n" in line:
		return false
	for skip in ["preload(", "Sfx.play", "print(", "push_warning", "push_error", "_trace(", "args.", "get_setting",
			"set_setting", "theme_", "add_theme", "tween_property", "t.set_", "font_names", "has_meta", "connect(", "Color(\"", "find_children", "\"res://"]:
		if skip in line:
			return false
	var cleaned = RegEx.create_from_string('(?:\\btr|translate)\\("(?:[^"\\\\]|\\\\.)*"').sub(line, "", true)
	# Los campos de datos ("name": "…", "desc": "…") ya se recogen en la plantilla
	cleaned = RegEx.create_from_string('"(?:' + "|".join(DATA_FIELDS) + ')":\\s*"(?:[^"\\\\]|\\\\.)*"').sub(cleaned, "", true)
	var re_lit = RegEx.create_from_string('"((?:[^"\\\\]|\\\\.)*)"')
	for m in re_lit.search_all(cleaned):
		var s = m.get_string(1)
		# Texto para el jugador: dos palabras, una con mayúscula/acento o una palabra en MAYÚSCULAS,
		# sin pinta de id técnico (minúsculas con _ o CONSTANTES_CON_GUION)
		if "_" in s and not " " in s:
			continue
		if RegEx.create_from_string("[A-Za-zÁÉÍÓÚáéíóúñÑ]{2,}[ ,.:;!?¡¿·–—/-]+[A-Za-zÁÉÍÓÚáéíóúñÑ]").search(s) \
				or RegEx.create_from_string("^[¡¿]?[A-ZÁÉÍÓÚÑ][a-záéíóúñ]+").search(s) \
				or RegEx.create_from_string("^[¡¿]?[A-ZÁÉÍÓÚÑ]{3,}").search(s):
			if not RegEx.create_from_string("^[a-z_0-9]+$").search(s):
				return true
	return false


## Comprueba que el revisor ve los casos que ya se escaparon alguna vez (B-003).
func _self_check() -> Array:
	var fails: Array = []
	var cases = {
		'var h = UITheme.label("TIENDA · PISO %d" % n, 20)': true,
		'b.text = "EVENTO"': true,
		'l.text = "Vida %d / %d"': true,
		'x.text = "¡Victoria!"': true,
		'var t = tr("Tienda · Piso %d") % n': false,
		'var id = "kunai"': false,
		'return "ACH_" + id.to_upper()': false,
		'match kind: "elite_weight"': false,
	}
	for line in cases:
		if _suspicious(line) != cases[line]:
			fails.append(line)
	return fails


func _write_pot() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://locale"))
	var f = FileAccess.open(OUT, FileAccess.WRITE)
	f.store_line('# Senda de Sombras: textos para traducir. Generado con tests/i18n_extract.gd; no editar a mano.')
	f.store_line('msgid ""')
	f.store_line('msgstr ""')
	f.store_line('"Content-Type: text/plain; charset=UTF-8\\n"')
	f.store_line('"Content-Transfer-Encoding: 8-bit\\n"')
	f.store_line("")
	var keys = _msgs.keys()
	keys.sort()
	for k in keys:
		var refs: Array = _msgs[k]
		f.store_line("#: " + " ".join(refs.slice(0, 4)))
		if "%" in k:
			f.store_line("#, c-format")
		f.store_line('msgid "%s"' % k)
		f.store_line('msgstr ""')
		f.store_line("")
	f.close()
