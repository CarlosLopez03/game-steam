extends Node
## Autoload "Platform": puente con la tienda donde se publica el juego (Steam).
##
## Hoy no hay Steam: si el juego corre sin GodotSteam, todo esto no hace nada y el juego funciona
## igual. Cuando se instale GodotSteam (GDExtension) y se ponga el App ID (ver STEAM.md):
##   - logros: al conseguir uno en el tablón, Save emite achievements_unlocked y aquí se marca en
##     Steam. Al arrancar se vuelven a marcar todos los que ya tienes (sirve para los conseguidos
##     sin conexión o antes de tener Steam).
##   - guardado en la nube: se usa la Nube automática de Steam (Steam Auto-Cloud) sobre la carpeta
##     del perfil; no necesita código, se configura en Steamworks (ver STEAM.md).
##
## Argumentos de prueba:  --no_steam  no intenta usar Steam aunque esté instalado.

const APP_ID := 0   # App ID del juego en Steamworks (0 = aún no hay). Ver STEAM.md.

var steam: Object = null      # el singleton de GodotSteam, si está y arrancó bien
var unlocked_log: Array = []  # logros marcados en esta sesión (para pruebas y depuración)


func _ready() -> void:
	if not "--no_steam" in OS.get_cmdline_user_args():
		_init_steam()
	var save = get_node_or_null("/root/Save")
	if save != null:
		save.achievements_unlocked.connect(unlock_all)
		unlock_all(save.achievements())   # los que ya tenías


func _process(_delta: float) -> void:
	if steam != null:
		steam.run_callbacks()


## Arranca Steam si GodotSteam está instalado y hay App ID. Devuelve si quedó activo.
func _init_steam() -> bool:
	if APP_ID <= 0 or not Engine.has_singleton("Steam"):
		return false
	var s = Engine.get_singleton("Steam")
	var r = s.steamInitEx(APP_ID, true)
	if typeof(r) == TYPE_DICTIONARY and int(r.get("status", 1)) != 0:
		push_warning("Steam no arrancó: %s" % str(r.get("verbal", r)))
		return false
	steam = s
	return true


func active() -> bool:
	return steam != null


## Nombre del logro en Steamworks (API name): «sello_10» → «ACH_SELLO_10».
static func steam_name(id: String) -> String:
	return "ACH_" + id.to_upper()


## Marca logros del tablón en Steam (los ids de achievement_db.gd).
func unlock_all(ids: Array) -> void:
	for id in ids:
		if not id in unlocked_log:
			unlocked_log.append(id)
		if steam != null:
			steam.setAchievement(steam_name(String(id)))
	if steam != null and not ids.is_empty():
		steam.storeStats()
