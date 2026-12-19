extends RefCounted
## Semillas: cada incursión tiene un código de 8 letras (p. ej. K7QM-2XRA) que fija todo su azar
## (mapa, enemigos, botín, tienda, eventos y recompensas). Con las mismas decisiones, sale la misma
## incursión. Se puede escribir uno al elegir personaje; esas incursiones son de práctica: cuentan
## para las estadísticas y la enciclopedia, pero no dan recursos, trofeos ni desbloqueos.
##
## Alfabeto sin letras que se confunden (sin 0/O, 1/I/L): 31 símbolos, 8 caracteres.

const ALPHABET := "23456789ABCDEFGHJKMNPQRSTUVWXYZ"
const LENGTH := 8


## Número máximo de semillas distintas (31^8).
static func count() -> int:
	var n := 1
	for i in LENGTH:
		n *= ALPHABET.length()
	return n


## Una semilla nueva al azar (1..count()-1; 0 no se usa).
static func random_value(rng: RandomNumberGenerator) -> int:
	var hi = rng.randi() % 65536
	var lo = rng.randi()
	return maxi(1, ((hi << 32) | lo) % count())


## Número → «K7QM-2XRA».
static func encode(value: int) -> String:
	var v = posmod(value, count())
	var out := ""
	for i in LENGTH:
		out = ALPHABET[v % ALPHABET.length()] + out
		v /= ALPHABET.length()
	return out.substr(0, 4) + "-" + out.substr(4)


## «k7qm 2xra» / «K7QM-2XRA» → número, o -1 si no es un código válido.
static func decode(text: String) -> int:
	var t = text.strip_edges().to_upper().replace("-", "").replace(" ", "")
	if t.length() != LENGTH:
		return -1
	var v := 0
	for ch in t:
		var k = ALPHABET.find(ch)
		if k < 0:
			return -1
		v = v * ALPHABET.length() + k
	return v if v > 0 else -1


## Texto limpio para mostrar lo que se ha escrito («k7qm2xra» → «K7QM-2XRA»), o "" si no vale.
static func normalize(text: String) -> String:
	var v = decode(text)
	return encode(v) if v > 0 else ""
