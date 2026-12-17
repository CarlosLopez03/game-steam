extends RefCounted
## Idioma de prueba ("--lang=prueba"): carga locale/messages.pot y "traduce" cada texto
## poniéndolo entre ‹ › sin cambiar su escritura. Así se ve de un vistazo qué textos del
## juego ya pasan por la traducción: lo que aparezca sin ‹ › aún no está preparado.
## (Los nombres propios como «Kaito» no se traducen y salen sin marcas.)

const POT := "res://locale/messages.pot"
const LOCALE := "zz"


static func install() -> int:
	if not FileAccess.file_exists(POT):
		push_warning("Falta %s: genera la plantilla con tests/i18n_extract.gd" % POT)
		return 0
	var t = Translation.new()
	t.locale = LOCALE
	var count := 0
	for line in FileAccess.get_file_as_string(POT).split("\n"):
		if line.begins_with('msgid "') and line.length() > 8:
			var key = line.substr(7, line.length() - 8).c_unescape()
			t.add_message(key, mark(key))
			count += 1
	TranslationServer.add_translation(t)
	TranslationServer.set_locale(LOCALE)
	return count


## "Vida %d / %d" → "‹Vida %d / %d›". Los huecos de formato y el BBCode quedan intactos.
static func mark(s: String) -> String:
	return "‹" + s + "›"
