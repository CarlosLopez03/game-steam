extends RefCounted
## Zonas de la incursión. Cada zona es un mapa de FLOORS pisos (MapGen) con su jefe arriba.
##
## Zona 0: el valle de Kurogane. Al vencerlo eliges volver a la aldea (victoria, como antes)
## o adentrarte en la zona 1, el bosque de bambú, con su propio mapa, enemigos y jefe.
## Los pisos se cuentan seguidos: el bosque va del piso 10 al 18 (ver RunState.depth()).

const FLOORS := 9   # pisos por zona (MapGen.ROWS filas + el jefe)

const ZONES := [
	{"name": "Valle del Oni", "boss": "oni",
		"desc": "Bandidos, ninjas renegados y monjes del sello. Al final espera Kurogane, el Oni."},
	{"name": "Bosque de bambú", "boss": "sayo",
		"desc": "Espíritus del bosque: venenos, niebla y criaturas que no se dejan ver. Al final espera Sayo, la Dama de la Niebla."},
]

## Al entrar en la zona siguiente recuperas esta parte de la vida máxima y todo el chakra.
const ENTER_HEAL := 0.5


static func count() -> int:
	return ZONES.size()


static func zone_name(z: int) -> String:
	return TranslationServer.translate(ZONES[clampi(z, 0, ZONES.size() - 1)].name)


static func boss_of(z: int) -> String:
	return String(ZONES[clampi(z, 0, ZONES.size() - 1)].boss)


static func is_last(z: int) -> bool:
	return z >= ZONES.size() - 1
