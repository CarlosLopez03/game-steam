extends SceneTree
## Pruebas del sistema de guardado (no toca tus datos: usa una carpeta temporal).
##
## Uso:  godot --headless --path . -s res://tests/save_check.gd

const SaveSystem = preload("res://scripts/save/save_system.gd")
const VillageDB = preload("res://scripts/data/village_db.gd")
const ItemDB = preload("res://scripts/data/item_db.gd")
const PlayerDB = preload("res://scripts/data/player_db.gd")
const CombatManager = preload("res://scripts/combat/combat_manager.gd")
const MapGen = preload("res://scripts/data/map_gen.gd")
const SkillDB = preload("res://scripts/data/skill_db.gd")
const TagDB = preload("res://scripts/data/tag_db.gd")
const CodexDB = preload("res://scripts/data/codex_db.gd")
const EnemyDB = preload("res://scripts/data/enemy_db.gd")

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

	# Recursos de la aldea
	_clean()
	s = _fresh()
	_check("aldea: empieza sin recursos", int(s.resources().acero) == 0 and int(s.resources().tinta) == 0)
	s.add_resources({"acero": 18, "tinta": 9})
	s.add_resources({"acero": 5})
	s = _fresh()
	_check("aldea: los recursos se guardan y se suman", int(s.resources().acero) == 23 and int(s.resources().tinta) == 9)
	s.add_resources({"acero": -100})
	_check("aldea: gastar de más no deja negativos", int(s.resources().acero) == 0)
	_check("aldea: lo ganado en total no baja al gastar", int(s.data.village.earned_total.acero) == 23)
	_clean()
	_write(dir.path_join("profile.json"), '{"version": 1, "stats": {"runs": 4}, "trophies": []}')
	s = _fresh()
	_check("aldea: perfil de la 0.3 sin aldea se completa a 0", int(s.resources().acero) == 0 and int(s.stats().runs) == 4)
	_clean()
	_write(dir.path_join("profile.json"), '{"version": 1, "village": {"resources": "mucho"}}')
	s = _fresh()
	s.add_resources({"tinta": 3})
	_check("aldea: datos raros no rompen el juego", int(s.resources().tinta) == 3)

	# Reglas de recompensa (village_db.gd)
	var full = VillageDB.run_rewards({"floors": 9, "kills": 24, "elites": 2, "events": 3, "boss": 1}, true)
	_check("recompensa: victoria lo conserva todo", full.total.acero == full.earned.acero and full.lost.acero == 0)
	_check("recompensa: cuenta de la victoria", full.total.acero == 9 * 3 + 24 + 20 + 25 and full.total.tinta == 9 + 10 + 12 + 25)
	var lost = VillageDB.run_rewards({"floors": 5, "kills": 11, "elites": 1, "events": 2}, false)
	_check("recompensa: al caer conservas la mitad (a tu favor)", lost.total.acero == 18 and lost.lost.acero == 18 and lost.total.tinta == 9)
	var odd = VillageDB.run_rewards({"floors": 0, "kills": 1}, false)
	_check("recompensa: medio punto se redondea hacia arriba", odd.total.acero == 1)
	var none = VillageDB.run_rewards({}, false)
	_check("recompensa: incursión vacía da 0 y sin líneas", none.total.acero == 0 and none.lines.is_empty())

	# Herrería
	_clean()
	s = _fresh()
	_check("herrería: todo empieza en nivel 1", s.forge_levels().values().all(func(v): return v == 1))
	_check("herrería: sin acero no se mejora", not s.forge_upgrade("arma") and s.forge_levels().arma == 1)
	s.add_resources({"acero": 100})
	_check("herrería: mejorar cobra el acero", s.forge_upgrade("arma") and int(s.resources().acero) == 70)
	_check("herrería: pieza que no existe", not s.forge_upgrade("botas") and int(s.resources().acero) == 70)
	s = _fresh()
	_check("herrería: el nivel se guarda", s.forge_levels().arma == 2 and s.forge_levels().armadura == 1)
	s.add_resources({"acero": 10000})
	for i in 10:
		s.forge_upgrade("arma")
	_check("herrería: no pasa del nivel máximo", s.forge_levels().arma == VillageDB.FORGE_MAX)
	var spent = 0
	for lv in range(1, VillageDB.FORGE_MAX):
		spent += VillageDB.forge_cost(lv)
	_check("herrería: cobra solo lo que cuesta", int(s.resources().acero) == 10100 - spent)
	_clean()
	_write(dir.path_join("profile.json"), '{"version": 1, "village": {"forge": {"arma": 99, "armadura": -3, "accesorio": "x"}}}')
	s = _fresh()
	var fl = s.forge_levels()
	_check("herrería: niveles raros se ajustan", fl.arma == VillageDB.FORGE_MAX and fl.armadura == 1 and fl.accesorio == 1)

	var ok_items = true
	for slot in VillageDB.FORGE:
		var prev = {}
		for lv in range(1, VillageDB.FORGE_MAX + 1):
			var it = VillageDB.forge_item(slot, lv)
			if it.slot != slot or int(it.forge) != lv or it.stats.is_empty():
				ok_items = false
			if not prev.is_empty():
				if ItemDB.RARITY_ORDER.find(it.rarity) < ItemDB.RARITY_ORDER.find(prev.rarity) or ItemDB.score(it) <= ItemDB.score(prev):
					ok_items = false
			if it.has("effect") and ItemDB.effect_text(it) == "":
				ok_items = false
			prev = it
	_check("herrería: cada nivel es mejor que el anterior", ok_items)
	var p = PlayerDB.create_player()
	var hp0 = p.max_hp
	VillageDB.equip_forge(p, {"arma": 5, "armadura": 5, "accesorio": 5})
	_check("herrería: empiezas con las 3 piezas y la vida llena",
		p.equipment.size() == 3 and p.max_hp > hp0 and p.hp == p.max_hp and p.chakra <= p.max_chakra)

	# Sala de trofeos
	_clean()
	_write(dir.path_join("profile.json"), '{"version": 1, "trophies": [{"base": "manto_luna"}, {"base": "manto_luna"}, {"base": "no_existe"}, 7], "village": {"carry": "colmillo_oni"}}')
	s = _fresh()
	_check("trofeos: sin repetir y solo los que existen", s.owned_trophies() == ["manto_luna"])
	_check("trofeos: no llevas uno que no tienes", s.carried_trophy() == "")
	_check("trofeos: no se puede elegir uno que no tienes", not s.set_carried_trophy("colmillo_oni"))
	_check("trofeos: elegir uno que tienes", s.set_carried_trophy("manto_luna") and s.carried_trophy() == "manto_luna")
	s = _fresh()
	_check("trofeos: la elección se guarda", s.carried_trophy() == "manto_luna")
	_check("trofeos: dejarlo en la sala", s.set_carried_trophy("") and s.carried_trophy() == "")

	var rng = RandomNumberGenerator.new()
	rng.seed = 5
	var all_ids = ItemDB.LEGENDARIES.keys()
	var ok_drop = true
	for i in 300:
		var owned_now = all_ids.slice(0, i % all_ids.size())
		var d = VillageDB.boss_trophy(owned_now, rng)
		if d.repeat or d.item.base in owned_now or d.item.rarity != "legendario":
			ok_drop = false
	_check("trofeos: el jefe solo suelta los que no tienes", ok_drop)
	var d6 = VillageDB.boss_trophy(all_ids, rng)
	_check("trofeos: con los 6, uno repetido", d6.repeat and d6.item.base in all_ids)
	var rep = VillageDB.run_rewards({"floors": 9, "boss": 1, "repeat": 1}, true)
	_check("trofeos: el repetido da recursos extra", rep.total.acero == 9 * 3 + 25 + 25 and rep.total.tinta == 9 + 25 + 25)
	var ok_weak = true
	for lid in all_ids:
		var full_t = ItemDB.legendary(lid)
		var weak = VillageDB.weakened_trophy(lid)
		if weak.effect != full_t.effect or ItemDB.score(weak) >= ItemDB.score(full_t) or not weak.get("carried", false):
			ok_weak = false
		for st in full_t.stats:
			if float(weak.stats[st]) > float(full_t.stats[st]) * 0.5 + 0.0051 + (0.5 if st in ["max_hp", "max_chakra", "chakra_regen"] else 0.0):
				ok_weak = false
	_check("trofeos: debilitado = mitad de estadísticas y efecto entero", ok_weak)
	_check("trofeos: sin trofeo no hay dificultad extra", VillageDB.run_mods("").is_empty() and VillageDB.run_mods("no_existe").is_empty())
	var m = VillageDB.run_mods("manto_luna")
	_check("trofeos: con trofeo, enemigos más fuertes", float(m.enemy_hp) > 0 and float(m.enemy_power) > 0 and float(m.elite_weight) > 1)

	var cm_plain = CombatManager.new()
	cm_plain.setup(PlayerDB.create_player(), ["monje", "bandido"], 3)
	var cm_hard = CombatManager.new()
	cm_hard.setup(PlayerDB.create_player(), ["monje", "bandido"], 3, m)
	var ok_enemy = true
	for i in 2:
		if cm_hard.enemies[i].max_hp <= cm_plain.enemies[i].max_hp or cm_hard.enemies[i].hp != cm_hard.enemies[i].max_hp \
				or cm_hard.enemies[i].power <= cm_plain.enemies[i].power:
			ok_enemy = false
	_check("trofeos: los enemigos salen con más vida y daño", ok_enemy)
	var el_plain = 0
	var el_hard = 0
	for i in 200:
		rng.seed = i
		el_plain += MapGen.generate(rng).nodes.filter(func(n): return n.kind == "elite").size()
		rng.seed = i
		el_hard += MapGen.generate(rng, float(m.elite_weight)).nodes.filter(func(n): return n.kind == "elite").size()
	print("       élites por mapa: %.2f sin trofeo · %.2f con trofeo" % [el_plain / 200.0, el_hard / 200.0])
	_check("trofeos: más élites en el mapa", el_hard > el_plain * 1.15)

	# Academia
	_clean()
	s = _fresh()
	var acad = SkillDB.academy_skills()
	_check("academia: 10 jutsus, ninguno desbloqueado al empezar", acad.size() == 10 and s.unlocked_skills().is_empty())
	SkillDB.unlocked = []
	var lockp = PlayerDB.create_player()
	var never = true
	for i in 300:
		for id in SkillDB.reward_options(lockp, 4) + SkillDB.learnable(lockp):
			if id in acad:
				never = false
	_check("academia: bloqueados no salen en recompensas ni tiendas", never)
	_check("academia: sin tinta no se desbloquea", not s.academy_unlock(acad[0]))
	s.add_resources({"tinta": 100})
	_check("academia: el primero cuesta 40", s.academy_unlock(acad[0]) and int(s.resources().tinta) == 60)
	_check("academia: no se desbloquea dos veces", not s.academy_unlock(acad[0]) and int(s.resources().tinta) == 60)
	_check("academia: el segundo cuesta 55", s.academy_unlock(acad[1]) and int(s.resources().tinta) == 5)
	_check("academia: jutsu que no es de la academia", not s.academy_unlock("kunai") and not s.academy_unlock("no_existe"))
	s = _fresh()
	_check("academia: lo desbloqueado se guarda", s.unlocked_skills() == [acad[0], acad[1]])
	SkillDB.unlocked = s.unlocked_skills()
	var seen := {}
	for i in 400:
		for id in SkillDB.reward_options(lockp, 4):
			seen[id] = true
	_check("academia: desbloqueados sí salen; el resto no", seen.has(acad[0]) and seen.has(acad[1]) and not seen.has(acad[2]))
	SkillDB.unlocked = []
	var ok_sk = true
	for id in acad:
		var sk = SkillDB.SKILLS[id]
		if not sk.has("desc") or TagDB.skill_tags(id).is_empty():
			ok_sk = false
	_check("academia: cada jutsu tiene texto y etiquetas", ok_sk)
	# Mecánicas nuevas: Rayo conductor contra Debilitado y Llama devoradora que cura
	var rng2 = RandomNumberGenerator.new()
	var dmg_plain := 0
	var dmg_weak := 0
	for i in 60:
		for weak in [false, true]:
			var cp = PlayerDB.create_player()
			cp.skills.append("rayo_conductor")
			cp.crit_chance = 0.0
			var cmw = CombatManager.new()
			cmw.setup(cp, ["oni"], 8)
			var boss = cmw.enemies[0]
			boss.dodge = 0.0
			if weak:
				boss.statuses["weak"] = 2
			var bhp0 = boss.hp
			cmw.player_use("rayo_conductor", boss)
			if weak:
				dmg_weak += bhp0 - boss.hp
			else:
				dmg_plain += bhp0 - boss.hp
	_check("academia: Rayo conductor hace el doble a un Debilitado", dmg_weak > dmg_plain * 1.8)
	var hp_p = PlayerDB.create_player()
	hp_p.skills.append("llama_devoradora")
	hp_p.hp = 40
	var cmh = CombatManager.new()
	cmh.setup(hp_p, ["oni"], 8)
	cmh.enemies[0].dodge = 0.0
	cmh.player_use("llama_devoradora", cmh.enemies[0])
	_check("academia: Llama devoradora cura al acertar", hp_p.hp >= 48 or cmh.finished)

	# Dojo
	_clean()
	s = _fresh()
	var dc = s.dojo_config()
	_check("dojo: por defecto los 4 jutsus iniciales y 1 muñeco", dc.skills.map(func(e): return e.id) == ["kunai", "meditar", "bola_fuego", "shuriken"] and dc.count == 1)
	s.data.village.dojo = {"skills": [{"id": "torrente", "lvl": 2}, {"id": "bola_fuego", "lvl": 9}, {"id": "bola_fuego", "lvl": 1},
		{"id": "meditar", "lvl": 3}, {"id": "no_existe"}, 5], "trophy": "colmillo_oni", "effect": "element_dmg", "param": "agua", "count": 7}
	dc = s.dojo_config()
	_check("dojo: quita jutsus no aprendidos, repetidos e inválidos", dc.skills.map(func(e): return e.id) == ["bola_fuego", "meditar"])
	_check("dojo: niveles dentro de lo permitido", dc.skills[0].lvl == 3 and dc.skills[1].lvl == 1)
	_check("dojo: sin el trofeo no se usa; parámetro y muñecos corregidos", dc.trophy == "" and dc.param == "fuego" and dc.count == 1)
	var many: Array = []
	for id in SkillDB.SKILLS:
		many.append({"id": id, "lvl": 1})
	s.data.village.dojo.skills = many
	_check("dojo: como mucho 8 jutsus", s.dojo_config().skills.size() == SkillDB.MAX_SKILLS)
	s.set_dojo_config({"skills": [{"id": "kunai", "lvl": 1}, {"id": "lanza_rayo", "lvl": 3}], "trophy": "", "effect": "first_free", "param": "", "count": 3})
	s = _fresh()
	dc = s.dojo_config()
	_check("dojo: la elección se guarda", dc.skills.size() == 2 and dc.effect == "first_free" and dc.count == 3)

	var dp = VillageDB.dojo_player({"skills": [{"id": "lanza_rayo", "lvl": 3}], "trophy": "manto_luna",
		"effect": "kill_heal", "param": "", "count": 1}, {"arma": 2, "armadura": 1, "accesorio": 1})
	_check("dojo: ninja con los jutsus y niveles elegidos", dp.skills == ["lanza_rayo"] and dp.skill_levels.lanza_rayo == 3)
	_check("dojo: trofeo completo y talismán en otra ranura", dp.equipment.armadura.base == "manto_luna"
		and dp.equipment.armadura.stats.max_hp == ItemDB.LEGENDARIES.manto_luna.stats.max_hp
		and dp.equipment.values().any(func(i): return i.base == "dojo_prueba") and dp.hp == dp.max_hp)

	# Modo entrenamiento: los muñecos no atacan ni caen y recuperan la vida cada turno
	var tp = PlayerDB.create_player()
	tp.skills.append("llamarada")
	tp.chakra_regen = 100
	var cmd = CombatManager.new()
	cmd.setup(tp, [EnemyDB.DUMMY, EnemyDB.DUMMY, EnemyDB.DUMMY], 0)
	cmd.training = true
	var hp_start = tp.hp
	var ok_train = true
	for turn in 60:
		cmd.begin_player_turn()
		if cmd.enemies.any(func(e): return e.hp != e.max_hp):
			ok_train = false
		for e in cmd.enemies:
			e.hp = 3   # casi sin vida: el golpe no debe derribarlo
		var sk = ["llamarada", "bola_fuego", "shuriken", "kunai"][turn % 4]
		if cmd.can_use(sk) != "":
			sk = "kunai"
		cmd.player_use(sk, cmd.enemies[turn % 3])
		cmd.run_enemy_phase()
	_check("dojo: los muñecos nunca caen ni termina el combate", not cmd.finished and cmd.alive_enemies().size() == 3 and cmd.kills == 0)
	_check("dojo: los muñecos recuperan la vida y no atacan", ok_train and tp.hp == hp_start)

	# Reciclaje: desmantelar botín y reiniciar mejoras
	_check("reciclaje: valores por rareza", VillageDB.salvage_value({"rarity": "comun"}) == 3
		and VillageDB.salvage_value({"rarity": "epico"}) == 12 and VillageDB.salvage_value({"rarity": "legendario"}) == 20)
	_check("reciclaje: herrería y trofeo llevado no valen nada", VillageDB.salvage_value(VillageDB.forge_item("arma", 5)) == 0
		and VillageDB.salvage_value(VillageDB.weakened_trophy("manto_luna")) == 0 and VillageDB.salvage_value({}) == 0)
	var rw = VillageDB.run_rewards({"floors": 2, "salvage": 27}, false)
	_check("reciclaje: el acero desmantelado entra en la recompensa (mitad si caes)", rw.earned.acero == 33 and rw.total.acero == 17
		and rw.lines.any(func(l): return l.key == "salvage" and l.acero == 27))
	_clean()
	s = _fresh()
	s.add_resources({"acero": 500, "tinta": 500})
	for k in 4:
		s.forge_upgrade("arma")
	s.forge_upgrade("accesorio")
	for id in SkillDB.academy_skills().slice(0, 3):
		s.academy_unlock(id)
	_check("reinicio: gasto previo correcto", s.resources().acero == 500 - 380 - 30 and s.resources().tinta == 500 - (40 + 55 + 70))
	_check("reinicio: la herrería devuelve todo el acero de esa pieza", s.forge_reset("arma") == 380 and s.forge_levels().arma == 1
		and s.forge_levels().accesorio == 2 and s.resources().acero == 470)
	_check("reinicio: una pieza a nivel 1 no devuelve nada", s.forge_reset("armadura") == 0 and s.resources().acero == 470)
	s.set_dojo_config({"skills": [{"id": SkillDB.academy_skills()[0], "lvl": 2}, {"id": "kunai", "lvl": 1}], "trophy": "", "effect": "", "param": "", "count": 1})
	_check("reinicio: la academia devuelve toda la tinta", s.academy_reset() == 165 and s.unlocked_skills().is_empty() and s.resources().tinta == 500)
	_check("reinicio: el dojo deja de usar los jutsus olvidados", s.dojo_config().skills.map(func(e): return e.id) == ["kunai"])
	_check("reinicio: el primero vuelve a costar lo básico", VillageDB.academy_cost(s.unlocked_skills().size()) == 40)
	s = _fresh()
	_check("reinicio: queda guardado", s.forge_levels().arma == 1 and s.resources().acero == 470 and s.resources().tinta == 500)
	s.read_only = true
	_check("reinicio: en solo lectura no hace nada", s.forge_reset("accesorio") == 0 and s.forge_levels().accesorio == 2)

	# Bosque: escalado y pisos de la enciclopedia
	var EnemyDB = CodexDB.EnemyDB
	var z10 = EnemyDB.create("zorro", 9)
	var z18 = EnemyDB.create("zorro", 17)
	_check("bosque: los enemigos crecen dentro de la zona", z18.max_hp > z10.max_hp and z18.power > z10.power)
	var sayo = EnemyDB.create("sayo", 17)
	_check("bosque: Sayo es fija (no depende del piso)", sayo.max_hp == EnemyDB.create("sayo", 9).max_hp and sayo.is_boss)
	_check("bosque: el Guardián regenera según su vida", EnemyDB.create("raices", 13).regen > 6)
	_check("enciclopedia: el zorro sale en los pisos 10-11 y con Sayo (18)", "10-11" in CodexDB.enemy_floors("zorro") and "18" in CodexDB.enemy_floors("zorro"))
	_check("enciclopedia: el lobo sale con Kurogane (9)", "9" in CodexDB.enemy_floors("lobo") and not "18" in CodexDB.enemy_floors("lobo"))

	# Enciclopedia
	var all_keys = CodexDB.all_entries()
	_check("enciclopedia: 99 entradas (15 enemigos sin el muñeco, 43 jutsus, objetos y 8 eventos)",
		CodexDB.entries("enemies").size() == 15 and not "enemy:muneco" in all_keys and CodexDB.entries("skills").size() == 43
		and CodexDB.entries("events").size() == 8)
	var names_ok = true
	for k in all_keys:
		if CodexDB.entry_name(k) == "" or CodexDB.entry_name(k) == CodexDB.id_of(k):
			names_ok = false
	_check("enciclopedia: todas las entradas tienen nombre", names_ok)
	_check("enciclopedia: un legendario cuenta como legendario y su efecto",
		CodexDB.item_keys(ItemDB.legendary("coraza_dragon")) == ["legend:coraza_dragon", "effect:kill_heal"])
	_check("enciclopedia: las piezas de la herrería no son entradas", CodexDB.item_keys(VillageDB.forge_item("arma", 1)).is_empty())
	_check("enciclopedia: pisos de cada enemigo", CodexDB.enemy_floors("samurai") == "4-8" and CodexDB.enemy_floors("oni") == "9"
		and "9" in CodexDB.enemy_floors("lobo"))
	_clean()
	s = _fresh()
	_check("enciclopedia: vacía al principio", s.codex_seen().is_empty())
	var n_new = s.add_codex(["enemy:lobo", "skill:kunai", "outcome:zorro:0:0", "enemy:lobo"], {"lobo": 3})
	_check("enciclopedia: cuenta entradas nuevas (no los resultados de evento)", n_new == 2)
	_check("enciclopedia: no repite lo ya visto", s.add_codex(["enemy:lobo", "enemy:oni"], {"lobo": 2}) == 1)
	s = _fresh()
	_check("enciclopedia: se guarda con los vencidos", s.codex_seen().has("outcome:zorro:0:0") and int(s.codex_kills().lobo) == 5
		and s.codex_seen().size() == 4)
	rw = VillageDB.run_rewards({"codex": 5}, true)
	_check("enciclopedia: 3 de tinta por entrada nueva", rw.total.tinta == 15 and rw.total.acero == 0)
	_check("enciclopedia: mitad si caes", VillageDB.run_rewards({"codex": 5}, false).total.tinta == 8)
	s.add_trophy(ItemDB.legendary("ojo_zorro"))
	_check("enciclopedia: los trofeos de la sala cuentan como vistos", s.codex_seen().has("legend:ojo_zorro")
		and s.add_codex(["legend:ojo_zorro"], {}) == 0)

	# Apoyo de la aldea: derrotas seguidas en combate
	s = _fresh()
	_check("apoyo: empieza en 0", s.loss_streak() == 0)
	s.record_run(false, 3, 2)
	s.record_run(false, 4, 3)
	_check("apoyo: cuenta las derrotas", s.loss_streak() == 2)
	s.record_run(false, 2, 0, true)
	_check("apoyo: abandonar ni suma ni reinicia", s.loss_streak() == 2)
	s.record_run(true, 9, 20)
	_check("apoyo: ganar lo reinicia", s.loss_streak() == 0)
	for k in 6:
		s.record_run(false, 1, 0)
	_check("apoyo: se guarda en el perfil", _fresh().loss_streak() == 6)
	_check("apoyo: +25% por derrota y como mucho +100%", is_equal_approx(VillageDB.streak_bonus(1), 0.25)
		and is_equal_approx(VillageDB.streak_bonus(3), 0.75) and is_equal_approx(VillageDB.streak_bonus(6), 1.0)
		and VillageDB.streak_bonus(0) == 0.0)
	var base = VillageDB.run_rewards({"floors": 4, "kills": 6}, false)
	var helped = VillageDB.run_rewards({"floors": 4, "kills": 6}, false, 2)
	var line = helped.lines.filter(func(l): return l.key == "streak")
	_check("apoyo: línea en el desglose con +50%", line.size() == 1 and int(line[0].pct) == 50
		and int(line[0].acero) == 9 and int(line[0].tinta) == 2)
	_check("apoyo: se suma antes de conservar la mitad", helped.total.acero == 14 and helped.total.tinta == 3
		and base.total.acero == 9 and base.total.tinta == 2)
	_check("apoyo: sin nada ganado no añade línea", VillageDB.run_rewards({}, false, 3).lines.is_empty())

	# Premio por llevar trofeo: solo si ganas
	var won_plain = VillageDB.run_rewards({"floors": 9, "kills": 20, "boss": 1}, true)
	var won_carry = VillageDB.run_rewards({"floors": 9, "kills": 20, "boss": 1, "carried": 1}, true)
	var tl = won_carry.lines.filter(func(l): return l.key == "carried")
	_check("trofeo: +100% al ganar llevándolo", tl.size() == 1 and int(tl[0].pct) == 100
		and won_carry.total.acero == 2 * won_plain.total.acero and won_carry.total.tinta == 2 * won_plain.total.tinta)
	_check("trofeo: nada si caes", VillageDB.run_rewards({"floors": 5, "kills": 9, "carried": 1}, false).lines.all(func(l): return l.key != "carried"))
	var both = VillageDB.run_rewards({"floors": 9, "kills": 20, "boss": 1, "carried": 1}, true, 2)
	_check("trofeo + apoyo: ambos sobre lo ganado, no uno sobre otro", both.total.acero == won_plain.total.acero * 2 + int(ceil(won_plain.total.acero * 0.5)))
	_check("trofeo: el texto del premio dice +100%", VillageDB.reward_text().contains("100"))

	_clean()
	_last.free()
	print("=== Guardado: %s ===" % ("TODO OK" if fails == 0 else "%d FALLOS" % fails))
	quit(1 if fails > 0 else 0)


var _last: Node = null


func _fresh():
	if _last != null:
		_last.free()   # cada prueba usa un sistema nuevo; el anterior se libera
	var s = SaveSystem.new()
	_last = s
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
