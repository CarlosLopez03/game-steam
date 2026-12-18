extends RefCounted
## Skins por mérito: 2 por personaje (paleta nueva y un detalle propio). Se eligen en la
## pantalla de elección de personaje y se ganan con retos de ese personaje:
##   reto medio   ("win"):  gana una incursión con él;
##   reto difícil ("hard"): vence a Sayo con él en una incursión que además cumpla su condición:
##     no_shop     sin comprar nada en la tienda
##     poison_sayo rematando a Sayo con el daño del veneno
##     no_rest     sin descansar en ningún santuario
##
## color: color base del ninja (ropa). palette: claves de ninja_sprite._palette() que cambia.
## detail: adorno que dibuja ninja_sprite (flame_band, oni_mask, flower, hood, rosary, straw_hat).

const SKINS = {
	"kaito_brasa": {"owner": "kaito", "name": "Brasa", "color": "1d1a26",
		"palette": {"accent": "ff8a3d", "pants": "2a1f1a", "iris": "ff8a3d"}, "detail": "flame_band",
		"unlock": {"kind": "win", "text": "Gana una incursión con Kaito"}},
	"kaito_fenix": {"owner": "kaito", "name": "Fénix dorado", "color": "f2eee6",
		"palette": {"accent": "d4af37", "pants": "8a6a2e", "hair": "e0b341", "iris": "d4af37", "metal": "f0d27a"},
		"detail": "oni_mask",
		"unlock": {"kind": "hard", "cond": "no_shop", "text": "Vence a Sayo con Kaito sin comprar nada en la tienda"}},
	"akane_orquidea": {"owner": "akane", "name": "Orquídea", "color": "9b6fc2",
		"palette": {"accent": "f3a6d0", "pants": "3a2450", "hair": "3a1f45"}, "detail": "flower",
		"unlock": {"kind": "win", "text": "Gana una incursión con Akane"}},
	"akane_vibora": {"owner": "akane", "name": "Víbora de jade", "color": "e8eef0",
		"palette": {"accent": "3fbf8f", "iris": "3fbf8f", "pants": "1f4a3e", "forearm": "2b3a36", "hand": "2b3a36"},
		"detail": "hood",
		"unlock": {"kind": "hard", "cond": "poison_sayo", "text": "Remata a Sayo con el veneno usando a Akane"}},
	"daigo_granito": {"owner": "daigo", "name": "Granito", "color": "5a5e68",
		"palette": {"pants": "6b6f78", "shoe": "3a3a42", "accent": "4a4a52"}, "detail": "rosary",
		"unlock": {"kind": "win", "text": "Gana una incursión con Daigo"}},
	"daigo_montana": {"owner": "daigo", "name": "Montaña sagrada", "color": "b8323f",
		"palette": {"pants": "e0952e", "shoe": "6b3a22", "accent": "b8323f"}, "detail": "straw_hat",
		"unlock": {"kind": "hard", "cond": "no_rest", "text": "Vence a Sayo con Daigo sin descansar en ningún santuario"}},
}


static func info(id: String) -> Dictionary:
	return SKINS.get(id, {})


## Skins de un personaje, en orden (primero la del reto medio).
static func of(character: String) -> Array:
	return SKINS.keys().filter(func(id): return String(SKINS[id].owner) == character)


## Skins que gana una incursión terminada. run: {"character", "won", "sayo" (venció a Sayo),
## "bought" (compras en la tienda), "rested" (descansos), "sayo_poison" (Sayo cayó por veneno)}.
static func earned_by(run: Dictionary) -> Array:
	var out: Array = []
	if not run.get("won", false):
		return out
	for id in of(String(run.get("character", ""))):
		var u: Dictionary = SKINS[id].unlock
		if String(u.kind) == "win":
			out.append(id)
		elif run.get("sayo", false):
			var ok := false
			match String(u.cond):
				"no_shop":
					ok = int(run.get("bought", 0)) == 0
				"poison_sayo":
					ok = run.get("sayo_poison", false)
				"no_rest":
					ok = int(run.get("rested", 0)) == 0
			if ok:
				out.append(id)
	return out


## Aplica la skin a un ninja_sprite ("" = la de siempre, con su color de personaje).
static func apply(sprite, id: String, default_color: Color) -> void:
	var s = info(id)
	sprite.skin_palette = {}
	sprite.detail = ""
	sprite.base_color = default_color
	if s.is_empty():
		return
	sprite.base_color = Color(s.color)
	for k in s.palette:
		sprite.skin_palette[k] = Color(s.palette[k])
	sprite.detail = String(s.detail)
