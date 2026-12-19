extends RefCounted
## Economía de la incursión: ryō ganado en combate y surtido de la tienda.

const SkillDB = preload("res://scripts/data/skill_db.gd")
const ItemDB = preload("res://scripts/data/item_db.gd")

const HEAL_PCT := 0.3
const MIN_SKILLS := 3   # no se puede olvidar un jutsu si te quedarías con menos
const KEEP := ["kunai", "meditar"]   # básicos que nunca se olvidan


static func forgettable(player) -> Array:
	return player.skills.filter(func(id): return not (id in KEEP))


## Ryō que se gana al vencer un combate.
## H-5 (0.5): el ryō es más escaso para que cada compra pese. Los combates normales y de evento
## dan un 40% menos; los élites, solo un 10% menos, así que su premio pesa más que antes.
static func gold_for(kind: String, row: int, rng: RandomNumberGenerator) -> int:
	match kind:
		"elite":
			return rng.randi_range(40, 50)
		"boss":
			return 0
		"event":
			return rng.randi_range(8, 12)
	return rng.randi_range(11, 15) + int(row * 1.2)


## Surtido de una tienda. Cada artículo: {type, id, price, sold}
##   type: skill (jutsu nuevo) | item (objeto: se equipa al comprarlo) | train (mejorar uno a elegir)
##         | heal | forget (olvidar uno)
static func generate(player, row: int, rng: RandomNumberGenerator) -> Array:
	var items: Array = []
	var pool = SkillDB.learnable(player)
	if pool.is_empty():
		# Sin hueco para jutsus nuevos: igualmente se muestran, pero hará falta olvidar uno antes.
		for id in SkillDB.SKILLS:
			if not (id in player.skills) and SkillDB.SKILLS[id].get("pool", true):
				pool.append(id)
	SkillDB.shuffle_with(pool, rng)
	for id in pool.slice(0, 3):
		var s = SkillDB.SKILLS[id]
		var price = 40 + int(s.cost * 0.4) + row * 2 + rng.randi_range(-4, 4)
		items.append({"type": "skill", "id": id, "price": price, "sold": false})
	var gear = ItemDB.generate(row, rng)
	items.append({"type": "item", "id": gear.base, "item": gear, "price": ItemDB.price(gear, row), "sold": false})
	items.append({"type": "train", "id": "", "price": 42 + row * 2, "sold": false})
	items.append({"type": "heal", "id": "", "price": 25, "sold": false})
	items.append({"type": "forget", "id": "", "price": 25, "sold": false})
	return items


## Motivo por el que no se puede comprar, o "" si se puede.
static func blocked(item: Dictionary, player) -> String:
	if item.sold:
		return TranslationServer.translate("Vendido")
	if player.gold < int(item.price):
		return TranslationServer.translate("Te faltan %d ryō") % (int(item.price) - player.gold)
	match String(item.type):
		"skill":
			if player.skills.size() >= SkillDB.MAX_SKILLS:
				return TranslationServer.translate("No te caben más jutsus")
		"train":
			if SkillDB.trainable(player).is_empty():
				return TranslationServer.translate("Nada que mejorar")
		"heal":
			if player.hp >= player.max_hp:
				return TranslationServer.translate("Vida completa")
		"forget":
			if player.skills.size() <= MIN_SKILLS or forgettable(player).is_empty():
				return TranslationServer.translate("Necesitas al menos %d jutsus") % MIN_SKILLS
	return ""
