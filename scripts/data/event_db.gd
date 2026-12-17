extends RefCounted
## Eventos del mapa: una situación con varias decisiones, a menudo riesgo a cambio de recompensa.
##
## Cada opción tiene:
##   text      lo que se pulsa
##   hint      resumen visible de lo que puede pasar (sin sorpresas ocultas)
##   req       requisito opcional: hp_more (vida mínima), gold (ryō mínimo), can_learn, can_upgrade
##   outcomes  lista de resultados posibles: {chance, text, effects}
##
## Efectos (todos opcionales):
##   heal_pct   cura un % de la vida máxima         damage   pierde vida (nunca baja de 1)
##   max_hp     sube o baja la vida máxima           power    +% de daño permanente (0.05 = +5%)
##   crit       +probabilidad de crítico             dodge    +probabilidad de esquiva
##   upgrade    mejora N jutsus al azar               learn    aprende N jutsus nuevos al azar
##   gold       gana (o paga, si es negativo) ryō
##   item       objeto de equipo: {"slot": opcional, "min_rarity": opcional}
##   fight      {kind, enemies}: empieza un combate (con su recompensa normal)

const SkillDB = preload("res://scripts/data/skill_db.gd")
const ItemDB = preload("res://scripts/data/item_db.gd")

const EVENTS = {
	"zorro": {
		"title": "El santuario del zorro",
		"art": "torii",
		"text": "Entre la maleza aparece un pequeño santuario con dos estatuas de zorro. Sobre el altar hay ofrendas frescas y una campanilla que tintinea sin viento.",
		"options": [
			{"text": "Rezar", "hint": "Recuperas el 20% de tu vida.",
				"outcomes": [{"chance": 1.0, "text": "Una calma cálida te recorre el cuerpo.", "effects": {"heal_pct": 0.2}}]},
			{"text": "Ofrecer tu sangre", "hint": "Pierdes 10 de vida. Un jutsu al azar mejora.", "req": {"hp_more": 10, "can_upgrade": true},
				"outcomes": [{"chance": 1.0, "text": "Los ojos de los zorros brillan. El espíritu acepta tu ofrenda.", "effects": {"damage": 10, "upgrade": 1}}]},
			{"text": "Llevarte las ofrendas", "hint": "50%: aprendes un jutsu y 25 ryō · 50%: el guardián del santuario te ataca.", "req": {"can_learn": true},
				"outcomes": [
					{"chance": 0.5, "text": "Entre las ofrendas hay monedas y un pergamino antiguo. Nadie te detiene.", "effects": {"learn": 1, "gold": 25}},
					{"chance": 0.5, "text": "La campanilla suena furiosa. Dos sombras saltan desde los árboles.", "effects": {"fight": {"kind": "combat", "enemies": ["renegado", "lobo"]}}},
				]},
		]},
	"herido": {
		"title": "Un ninja herido",
		"art": "wounded",
		"text": "Un ninja de otra aldea yace junto al camino, con una herida en el costado. Te mira con desconfianza, pero no tiene fuerzas para huir.",
		"options": [
			{"text": "Curar sus heridas", "hint": "Pierdes 8 de vida. Te enseña un jutsu.", "req": {"hp_more": 8, "can_learn": true},
				"outcomes": [{"chance": 1.0, "text": "Agradecido, te muestra una técnica secreta de su clan antes de marcharse.", "effects": {"damage": 8, "learn": 1}}]},
			{"text": "Registrar su bolsa", "hint": "60%: un accesorio y 20 ryō · 40%: era una trampa.",
				"outcomes": [
					{"chance": 0.6, "text": "Encuentras unas monedas y un accesorio cuidadosamente envuelto.", "effects": {"item": {"slot": "accesorio"}, "gold": 20}},
					{"chance": 0.4, "text": "¡La herida era falsa! Sus compañeros salen de su escondite.", "effects": {"fight": {"kind": "combat", "enemies": ["bandido", "renegado"]}}},
				]},
			{"text": "Seguir tu camino", "hint": "No pasa nada.",
				"outcomes": [{"chance": 1.0, "text": "Lo dejas atrás. El bosque vuelve a quedarse en silencio.", "effects": {}}]},
		]},
	"cascada": {
		"title": "La cascada sagrada",
		"art": "waterfall",
		"text": "Una cascada cae sobre rocas cubiertas de musgo. Dicen que los antiguos maestros entrenaban aquí su resistencia.",
		"options": [
			{"text": "Meditar bajo la cascada", "hint": "Pierdes 6 de vida. +10 de vida máxima.", "req": {"hp_more": 6},
				"outcomes": [{"chance": 1.0, "text": "El agua helada te golpea durante horas. Sales más fuerte.", "effects": {"damage": 6, "max_hp": 10}}]},
			{"text": "Beber del estanque", "hint": "Recuperas el 30% de tu vida.",
				"outcomes": [{"chance": 1.0, "text": "El agua es pura y te devuelve las fuerzas.", "effects": {"heal_pct": 0.3}}]},
		]},
	"forja": {
		"title": "La forja abandonada",
		"art": "forge",
		"text": "Una herrería en ruinas. Las brasas de la fragua todavía brillan, como si alguien acabara de irse.",
		"options": [
			{"text": "Afilar tus armas", "hint": "+5% de daño permanente.",
				"outcomes": [{"chance": 1.0, "text": "El acero canta bajo la piedra. Tus golpes serán más certeros.", "effects": {"power": 0.05}}]},
			{"text": "Avivar la fragua", "hint": "50%: mejoras 2 jutsus · 50%: te quemas (-15 de vida).", "req": {"hp_more": 15},
				"outcomes": [
					{"chance": 0.5, "text": "El fuego responde a tu chakra. Tus técnicas se templan.", "effects": {"upgrade": 2}},
					{"chance": 0.5, "text": "Una llamarada te alcanza de lleno.", "effects": {"damage": 15}},
				]},
			{"text": "Forjar con el metal viejo", "hint": "Pierdes 10 de vida. Consigues un arma (al menos rara).", "req": {"hp_more": 10},
				"outcomes": [{"chance": 1.0, "text": "Martillas durante horas entre chispas. De la fragua sale una hoja nueva.",
					"effects": {"damage": 10, "item": {"slot": "arma", "min_rarity": "raro"}}}]},
		]},
	"duelo": {
		"title": "El desafío del rōnin",
		"art": "ronin",
		"text": "Un rōnin bloquea el puente. «Nadie cruza sin medir su acero conmigo», dice sin desenvainar.",
		"options": [
			{"text": "Aceptar el duelo", "hint": "Combate contra un rōnin. El duelo te da +5% de daño y, si vences, un pergamino.",
				"outcomes": [{"chance": 1.0, "text": "El rōnin sonríe y adopta su guardia.", "effects": {"power": 0.05, "fight": {"kind": "combat", "enemies": ["bandido"]}}}]},
			{"text": "Buscar otro paso", "hint": "Pierdes 5 de vida bajando por el barranco.",
				"outcomes": [{"chance": 1.0, "text": "Bajas por las rocas y cruzas el río a nado.", "effects": {"damage": 5}}]},
		]},
	"pergamino": {
		"title": "El pergamino prohibido",
		"art": "scroll",
		"text": "Dentro de un cofre sellado hay un pergamino envuelto en cadenas. El sello de advertencia está medio roto.",
		"options": [
			{"text": "Leerlo", "hint": "Aprendes un jutsu. -8 de vida máxima.", "req": {"can_learn": true},
				"outcomes": [{"chance": 1.0, "text": "Las palabras arden en tu mente. Aprendes algo, pero a un precio.", "effects": {"learn": 1, "max_hp": -8}}]},
			{"text": "Estudiar solo el sello", "hint": "50%: mejoras un jutsu · 50%: el sello estalla (-10 de vida).", "req": {"hp_more": 10, "can_upgrade": true},
				"outcomes": [
					{"chance": 0.5, "text": "Comprendes la estructura del sello y la aplicas a tus técnicas.", "effects": {"upgrade": 1}},
					{"chance": 0.5, "text": "El sello se rompe con una descarga de chakra.", "effects": {"damage": 10}},
				]},
			{"text": "Dejarlo donde está", "hint": "No pasa nada.",
				"outcomes": [{"chance": 1.0, "text": "Algunas cosas es mejor no saberlas.", "effects": {}}]},
		]},
	"niebla": {
		"title": "Niebla extraña",
		"art": "fog",
		"text": "Una niebla espesa cubre el sendero. Se oyen pasos que no son los tuyos.",
		"options": [
			{"text": "Atravesar la niebla", "hint": "70%: +4% de esquiva · 30%: emboscada de lobos.",
				"outcomes": [
					{"chance": 0.7, "text": "Aprendes a moverte sin ser visto. Sales al otro lado sin un rasguño.", "effects": {"dodge": 0.04}},
					{"chance": 0.3, "text": "Ojos rojos te rodean entre la bruma.", "effects": {"fight": {"kind": "combat", "enemies": ["lobo", "lobo"]}}},
				]},
			{"text": "Rodearla por el monte", "hint": "Pierdes 6 de vida.",
				"outcomes": [{"chance": 1.0, "text": "La subida es dura, pero llegas a salvo.", "effects": {"damage": 6}}]},
		]},
	"estatua": {
		"title": "El guardián de piedra",
		"art": "statue",
		"text": "Una estatua de un guerrero antiguo sostiene una espada rota. Su mano extendida parece pedir algo.",
		"options": [
			{"text": "Tocar su mano", "hint": "50%: +8% de daño permanente · 50%: la piedra te hiere (-12 de vida).", "req": {"hp_more": 12},
				"outcomes": [
					{"chance": 0.5, "text": "La fuerza del guerrero pasa a tus brazos.", "effects": {"power": 0.08}},
					{"chance": 0.5, "text": "La estatua cierra el puño de golpe.", "effects": {"damage": 12}},
				]},
			{"text": "Dejar una ofrenda", "hint": "Pagas 25 ryō. Un jutsu al azar mejora.", "req": {"gold": 25, "can_upgrade": true},
				"outcomes": [{"chance": 1.0, "text": "Las monedas tintinean en la mano de piedra. El guardián te bendice.", "effects": {"gold": -25, "upgrade": 1}}]},
			{"text": "Hacer una reverencia", "hint": "Recuperas el 12% de tu vida.",
				"outcomes": [{"chance": 1.0, "text": "Sientes que el guardián vela por ti un momento.", "effects": {"heal_pct": 0.12}}]},
		]},
}


## Elige un evento al azar que no se haya visto aún en esta incursión.
static func pick(seen: Array, rng: RandomNumberGenerator) -> String:
	var ids: Array = EVENTS.keys().filter(func(id): return not (id in seen))
	if ids.is_empty():
		ids = EVENTS.keys()
	return ids[rng.randi_range(0, ids.size() - 1)]


## ¿Se puede elegir esta opción? Devuelve "" si sí, o el motivo si no.
static func option_blocked(option: Dictionary, player) -> String:
	var req: Dictionary = option.get("req", {})
	if req.has("hp_more") and player.hp <= int(req.hp_more):
		return TranslationServer.translate("Necesitas más de %d de vida.") % int(req.hp_more)
	if req.has("gold") and player.gold < int(req.gold):
		return TranslationServer.translate("Necesitas %d ryō.") % int(req.gold)
	if req.get("can_learn", false) and SkillDB.learnable(player).is_empty():
		return TranslationServer.translate("No te caben más jutsus.")
	if req.get("can_upgrade", false) and SkillDB.trainable(player).is_empty():
		return TranslationServer.translate("No tienes jutsus que mejorar.")
	return ""


static func roll_outcome(option: Dictionary, rng: RandomNumberGenerator) -> Dictionary:
	var x = rng.randf()
	for o in option.outcomes:
		x -= float(o.chance)
		if x <= 0.0:
			return o
	return option.outcomes[-1]


## Aplica los efectos al jugador. Devuelve líneas de resumen para mostrar.
## (El combate, si lo hay, lo inicia quien llama.)
## Si hay "item", el objeto generado se añade a `loot` (para equiparlo o dejarlo después).
static func apply(effects: Dictionary, player, rng: RandomNumberGenerator, row := 3, loot = null) -> Array:
	var lines: Array = []
	if effects.has("item"):
		var spec: Dictionary = effects.item
		var it = ItemDB.generate(row, rng, String(spec.get("slot", "")), "", String(spec.get("min_rarity", "comun")))
		if loot != null:
			loot.append(it)
		lines.append(TranslationServer.translate("Objeto: %s (%s)") % [TranslationServer.translate(it.name), TranslationServer.translate(ItemDB.RARITIES[it.rarity].name)])
	if effects.has("max_hp"):
		var v = int(effects.max_hp)
		player.max_hp = maxi(20, player.max_hp + v)
		if v > 0:
			player.hp += v
		player.hp = mini(player.hp, player.max_hp)
		lines.append(TranslationServer.translate("%+d de vida máxima") % v)
	if effects.has("damage"):
		var before = player.hp
		player.hp = maxi(1, player.hp - int(effects.damage))
		lines.append(TranslationServer.translate("-%d de vida") % (before - player.hp))
	if effects.has("heal_pct"):
		var healed = player.heal(int(player.max_hp * float(effects.heal_pct)))
		lines.append(TranslationServer.translate("+%d de vida") % healed)
	if effects.has("gold"):
		var g = int(effects.gold)
		player.gold = maxi(0, player.gold + g)
		lines.append(TranslationServer.translate("%+d ryō") % g)
	if effects.has("power"):
		player.power += float(effects.power)
		lines.append(TranslationServer.translate("+%d%% de daño") % int(round(float(effects.power) * 100)))
	if effects.has("crit"):
		player.crit_chance += float(effects.crit)
		lines.append(TranslationServer.translate("+%d%% de crítico") % int(round(float(effects.crit) * 100)))
	if effects.has("dodge"):
		player.dodge += float(effects.dodge)
		lines.append(TranslationServer.translate("+%d%% de esquiva") % int(round(float(effects.dodge) * 100)))
	for i in int(effects.get("learn", 0)):
		var opts = SkillDB.learnable(player)
		if opts.is_empty():
			break
		var id = opts[rng.randi_range(0, opts.size() - 1)]
		player.skills.append(id)
		player.skill_levels[id] = 1
		lines.append(TranslationServer.translate("Nuevo jutsu: %s") % TranslationServer.translate(SkillDB.SKILLS[id].name))
	for i in int(effects.get("upgrade", 0)):
		var opts = SkillDB.trainable(player)
		if opts.is_empty():
			break
		var id = opts[rng.randi_range(0, opts.size() - 1)]
		player.skill_levels[id] = int(player.skill_levels.get(id, 1)) + 1
		lines.append(TranslationServer.translate("%s → Nv %d") % [TranslationServer.translate(SkillDB.SKILLS[id].name), player.skill_levels[id]])
	return lines
