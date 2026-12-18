extends SceneTree
## Pruebas de los objetos: rarezas, generación y que equipar/sustituir no deje restos.
##
## Uso:  godot --headless --path . -s res://tests/item_check.gd

const ItemDB = preload("res://scripts/data/item_db.gd")
const PlayerDB = preload("res://scripts/data/player_db.gd")
const CombatManager = preload("res://scripts/combat/combat_manager.gd")
const TagDB = preload("res://scripts/data/tag_db.gd")
const SkillDB = preload("res://scripts/data/skill_db.gd")

var fails := 0


func _init() -> void:
	var rng = RandomNumberGenerator.new()
	rng.seed = 7

	# Reparto de rarezas en el piso 1 y en el 8
	for row in [0, 7]:
		var count := {}
		for i in 4000:
			var r = ItemDB.roll_rarity(row, rng)
			count[r] = count.get(r, 0) + 1
		var parts: Array = []
		for r in ItemDB.RARITY_ORDER:
			parts.append("%s %.1f%%" % [r, 100.0 * count.get(r, 0) / 4000.0])
		print("Rarezas piso %d: %s" % [row + 1, ", ".join(parts)])
	var elite_ok = true
	for i in 500:
		if ItemDB.roll_rarity(3, rng, "raro") == "comun":
			elite_ok = false
	_check("élite: nunca común", elite_ok)

	# Generación válida en todas las ranuras y rarezas
	var valid = true
	for slot in ItemDB.SLOTS:
		for r in ItemDB.RARITY_ORDER:
			for i in 30:
				var it = ItemDB.generate(i % 9, rng, slot, r)
				if it.slot != slot or it.rarity != r or it.stats.is_empty():
					valid = false
				if r != "legendario" and it.stats.size() != int(ItemDB.RARITIES[r].lines):
					valid = false
				for s in it.stats:
					if float(it.stats[s]) <= 0.0:
						valid = false
	_check("generación: ranura, rareza y nº de bonos correctos", valid)

	# Ejemplos para ver los números
	for r in ItemDB.RARITY_ORDER:
		var it = ItemDB.generate(4, rng, "", r)
		print("  %-10s %-22s %s" % [r, it.name, ", ".join(ItemDB.stat_lines(it.stats))])

	# Equipar y sustituir muchas veces no deja restos en las estadísticas
	var p = PlayerDB.create_player()
	var base = _snapshot(p)
	for i in 300:
		ItemDB.equip(p, ItemDB.generate(rng.randi_range(0, 8), rng))
	for slot in ItemDB.SLOTS:
		var old = p.equipment.get(slot, {})
		if not old.is_empty():
			ItemDB._apply_stats(p, old.stats, -1.0)
			p.equipment.erase(slot)
	var after = _snapshot(p)
	var same = true
	for k in base:
		if abs(float(base[k]) - float(after[k])) > 0.0001:
			print("    %s: %s → %s" % [k, base[k], after[k]])
			same = false
	_check("equipar/quitar 300 veces: estadísticas intactas", same)

	# La vida nunca baja de 1 al quitar una armadura con vida
	p = PlayerDB.create_player()
	ItemDB.equip(p, {"base": "x", "slot": "armadura", "rarity": "comun", "name": "x", "stats": {"max_hp": 30}})
	p.hp = 1
	ItemDB.equip(p, {"base": "y", "slot": "armadura", "rarity": "comun", "name": "y", "stats": {"power": 0.05}})
	_check("quitar vida máxima: vida >= 1 y <= máximo", p.hp >= 1 and p.hp <= p.max_hp and p.max_hp == 120)

	# Bolsa: guardar, equipar desde la bolsa, quitar a la bolsa, límite
	p = PlayerDB.create_player()
	base = _snapshot(p)
	var a = ItemDB.generate(3, rng, "arma", "raro")
	var b = ItemDB.generate(3, rng, "arma", "epico")
	ItemDB.equip(p, a)
	_check("bolsa: guardar", ItemDB.stash(p, b) and p.bag.size() == 1)
	ItemDB.equip_from_bag(p, 0)
	_check("bolsa: equipar desde la bolsa intercambia", p.equipment.arma == b and p.bag.size() == 1 and p.bag[0] == a)
	_check("bolsa: quitar a la bolsa", ItemDB.unequip_to_bag(p, "arma") and p.bag.size() == 2 and not p.equipment.has("arma"))
	_check("bolsa: sin equipo, estadísticas como al inicio", _snapshot(p) == base)
	for i in 10:
		ItemDB.stash(p, ItemDB.generate(3, rng))
	_check("bolsa: no pasa del límite", p.bag.size() == ItemDB.BAG_SIZE and not ItemDB.stash(p, a))
	ItemDB.equip(p, a)
	var lost = ItemDB.equip_keep_old(p, b)
	_check("bolsa llena: equipar pierde el anterior", lost == a and p.bag.size() == ItemDB.BAG_SIZE)
	p.bag.pop_back()
	lost = ItemDB.equip_keep_old(p, a)
	_check("con hueco: el anterior pasa a la bolsa", lost.is_empty() and p.bag.has(b))

	# Efectos: generación válida y texto
	var fx_ok = true
	var epic_fx = true
	var rare_with = 0
	for slot in ItemDB.SLOTS:
		for i in 200:
			var r = ["raro", "epico"][i % 2]
			var it = ItemDB.generate(4, rng, slot, r)
			if r == "epico" and not it.has("effect"):
				epic_fx = false
			if it.has("effect"):
				if r == "raro":
					rare_with += 1
				var e = ItemDB.EFFECTS.get(it.effect.id)
				if e == null or not (slot in e.slots) or ItemDB.effect_text(it) == "" or "{" in ItemDB.effect_text(it):
					fx_ok = false
	for lid in ItemDB.LEGENDARIES:
		var it = ItemDB.legendary(lid)
		if not it.has("effect") or ItemDB.effect_text(it) == "":
			fx_ok = false
	_check("efectos: válidos para su ranura y con texto", fx_ok)
	_check("efectos: todo épico lleva uno", epic_fx)
	print("     raros con efecto: %d%%" % int(100.0 * rare_with / 300.0))
	print("     ejemplo: " + ItemDB.effect_text({"effect": {"id": "vs_status", "param": "bleed", "value": 0.28}}))

	# Efectos en combate
	var cm = _fight({"id": "first_free", "param": "", "value": 1})
	_check("primer jutsu gratis: coste 0 y luego normal",
		cm.cost_of("bola_fuego") == 0 and _use(cm, "bola_fuego") and cm.cost_of("bola_fuego") == 20)
	cm = _fight({"id": "start_guard", "param": "", "value": 1})
	cm.begin_player_turn()
	_check("guardia al empezar: dura 2 turnos", cm.player.get_status("guard") == 2)
	cm = _fight({"id": "extra_status", "param": "burn", "value": 2})
	cm.player.crit_chance = 0.0
	cm.enemies[0].dodge = 0.0
	_use(cm, "bola_fuego")
	_check("acumulación extra de quemadura (2 + 2)", cm.enemies[0].get_status("burn") == 4)
	cm = _fight({"id": "kill_heal", "param": "", "value": 10})
	cm.player.hp = 20
	cm.enemies[0].hp = 1
	cm.enemies[0].dodge = 0.0
	_use(cm, "kunai")
	_check("vida al derrotar", cm.player.hp == 30)
	cm = _fight({"id": "element_chakra", "param": "fuego", "value": 5})
	cm.player.chakra = 50
	_use(cm, "bola_fuego")
	_check("chakra al usar fuego", cm.player.chakra == 35)
	# Daño: misma tirada con y sin efecto
	var dmg_plain = _damage({})
	var dmg_fx = _damage({"id": "element_dmg", "param": "fuego", "value": 0.5})
	_check("daño de elemento +50%% (%d → %d)" % [dmg_plain, dmg_fx], absf(dmg_fx - dmg_plain * 1.5) <= 1.0)

	# Etiquetas de sinergia
	var tags_ok = true
	for id in TagDB.EFFECT_TAG:
		if not ItemDB.EFFECTS.has(id):
			tags_ok = false
	for id in ItemDB.EFFECTS:
		var e = ItemDB.EFFECTS[id]
		for prm in e.get("params", [""]):
			var it = {"effect": {"id": id, "param": prm, "value": 1}}
			for t in TagDB.item_tags(it):
				if TagDB.tag_name(t) == t:   # sin nombre = etiqueta desconocida
					tags_ok = false
	var orphan: Array = []
	for id in ItemDB.EFFECTS:
		for prm in ItemDB.EFFECTS[id].get("params", [""]):
			for t in TagDB.item_tags({"effect": {"id": id, "param": prm, "value": 1}}):
				var used = false
				for sid in SkillDB.SKILLS:
					if t in TagDB.skill_tags(sid):
						used = true
				if not used and not t in orphan:
					orphan.append(t)
	_check("etiquetas: todas con nombre", tags_ok)
	_check("etiquetas de objetos que algún jutsu comparte (sin huérfanas: %s)" % str(orphan), orphan.is_empty())
	print("     bola_fuego: %s · shuriken: %s · meditar: %s" % [TagDB.skill_tags("bola_fuego"), TagDB.skill_tags("shuriken"), TagDB.skill_tags("meditar")])
	var sp = PlayerDB.create_player()
	if not sp.skills.has("bola_fuego"):
		sp.skills.append("bola_fuego")
	var perla = ItemDB.legendary("perla_marea")
	ItemDB.equip(sp, perla)
	_check("sinergia: Perla (quemadura) combina con Bola de fuego",
		"Bola de fuego" in TagDB.item_synergies(perla, sp) and "Perla de la marea" in TagDB.skill_synergies("bola_fuego", sp))
	_check("sinergia: Kunai no combina con la Perla", TagDB.skill_synergies("kunai", sp).is_empty())

	# Comparación
	var na = {"stats": {"power": 0.08, "crit": 0.04}}
	var ol = {"stats": {"power": 0.05, "max_hp": 9.0}, "effect": {"id": "kill_heal", "param": "", "value": 6}}
	var cmp = ItemDB.compare(na, ol)
	var by := {}
	for c in cmp:
		by[c.stat] = c.delta
	_check("comparar: sube daño, gana crítico, pierde vida",
		by.size() == 3 and by.power > 0.029 and by.power < 0.031 and by.crit > 0 and by.max_hp == -9.0)
	_check("comparar: casi iguales cuentan como iguales", ItemDB.compare({"stats": {"power": 0.051}}, {"stats": {"power": 0.05}})[0].delta == 0.0)
	_check("comparar: contra ranura vacía todo sube", ItemDB.compare(na, {}).all(func(c): return c.delta > 0))
	_check("comparar: se avisa del efecto perdido", ItemDB.lost_effect(na, ol) != "" and ItemDB.lost_effect(ol, ol) == "")
	_check("texto: " + ItemDB.stat_text("max_hp", -9.0), ItemDB.stat_text("max_hp", -9.0) == "−9 de vida máxima")

	print("=== Objetos: %s ===" % ("TODO OK" if fails == 0 else "%d FALLOS" % fails))
	quit(1 if fails > 0 else 0)


func _snapshot(p) -> Dictionary:
	return {"power": p.power, "crit": p.crit_chance, "dodge": p.dodge, "max_hp": p.max_hp,
		"max_chakra": p.max_chakra, "chakra_regen": p.chakra_regen}


## Combate de prueba con un accesorio que lleva `effect` (o sin efecto si está vacío).
func _fight(effect: Dictionary):
	var p = PlayerDB.create_player()
	if not p.skills.has("bola_fuego"):
		p.skills.append("bola_fuego")
	if not effect.is_empty():
		var it = {"base": "test", "slot": "accesorio", "rarity": "epico", "name": "Prueba", "stats": {}, "effect": effect}
		ItemDB.equip(p, it)
	var cm = CombatManager.new()
	cm.setup(p, ["monje"], 0)
	cm.passive = ""   # sin la pasiva del personaje: se prueba solo el efecto
	return cm


func _use(cm, skill: String) -> bool:
	if cm.can_use(skill) != "":
		return false
	cm.player_use(skill, cm.enemies[0])
	return true


## Daño de Bola de fuego sin crítico ni esquiva.
func _damage(effect: Dictionary) -> int:
	var cm = _fight(effect)
	cm.player.crit_chance = 0.0
	cm.player.chakra = 100
	cm.enemies[0].dodge = 0.0
	var before = cm.enemies[0].hp
	cm.player_use("bola_fuego", cm.enemies[0])
	return before - cm.enemies[0].hp


func _check(name: String, ok: bool) -> void:
	print(("  ok   " if ok else "  FALLO ") + name)
	if not ok:
		fails += 1
