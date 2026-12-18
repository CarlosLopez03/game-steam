extends RefCounted
## Etiquetas de sinergia: se calculan solas a partir de los jutsus y de los efectos de equipo.
## Un objeto y un jutsu que comparten etiqueta se combinan (p. ej. "Quemadura" en Bola de fuego
## y en una perla con "+1 de acumulación de quemadura").

const SkillDB = preload("res://scripts/data/skill_db.gd")

## Etiquetas que no son elementos. Los elementos usan su nombre y color de SkillDB.ELEMENTS.
const TAGS := {
	"melee": {"name": "Cuerpo a cuerpo", "color": "d9b48a"},
	"area": {"name": "Área", "color": "8fd0e8"},
	"burn": {"name": "Quemadura", "color": "ff7a3d"},
	"bleed": {"name": "Sangrado", "color": "e0475b"},
	"poison": {"name": "Veneno", "color": "8fd14f"},
	"fog": {"name": "Niebla", "color": "c9d6e3"},
	"mark": {"name": "Marca", "color": "b38cff"},
	"weak": {"name": "Debilitar", "color": "9aa0b5"},
	"finisher": {"name": "Remate", "color": "c9c3d9"},
	"chakra": {"name": "Chakra", "color": "5aa9ff"},
	"guard": {"name": "Guardia", "color": "a9b8c9"},
	"heal": {"name": "Curación", "color": "6fd39a"},
}

## Etiqueta que da cada efecto de equipo ("param" = la del parámetro del efecto).
const EFFECT_TAG := {
	"element_dmg": "param", "element_chakra": "param",
	"vs_status": "param", "extra_status": "param", "dot_bonus": "param",
	"melee_dmg": "melee", "aoe_dmg": "area", "crit_mark": "mark",
	"kill_heal": "finisher", "kill_chakra": "finisher",
	"start_guard": "guard", "heal_bonus": "heal", "meditate_bonus": "chakra",
}


static func skill_tags(id: String) -> Array:
	var s: Dictionary = SkillDB.SKILLS[id]
	var out: Array = []
	if s.element != "neutral":
		out.append(s.element)
	if s.get("melee", false):
		out.append("melee")
	if s.get("target", "") == "all_enemies":
		out.append("area")
	var apply: Dictionary = s.get("apply", {})
	var special = String(s.get("special", ""))
	if apply.has("burn") or special in ["detonate_burn", "spread_burn"]:
		out.append("burn")
	if apply.has("bleed") or special == "bonus_vs_bleed":
		out.append("bleed")
	if apply.has("poison") or special == "detonate_poison":
		out.append("poison")
	if s.get("self_apply", {}).has("fog") or special == "from_fog":
		out.append("fog")
	if apply.has("mark"):
		out.append("mark")
	if apply.has("weak") or special == "bonus_vs_weak":
		out.append("weak")
	if special == "execute":
		out.append("finisher")
	if s.has("chakra_gain"):
		out.append("chakra")
	if s.get("self_apply", {}).has("guard"):
		out.append("guard")
	if s.has("heal"):
		out.append("heal")
	return out


static func item_tags(item: Dictionary) -> Array:
	if item.is_empty() or not item.has("effect"):
		return []
	var fx: Dictionary = item.effect
	var t = String(EFFECT_TAG.get(fx.id, ""))
	if t == "param":
		t = String(fx.get("param", ""))
	return [t] if t != "" else []


static func tag_name(tag: String) -> String:
	if TAGS.has(tag):
		return TranslationServer.translate(TAGS[tag].name)
	if SkillDB.ELEMENTS.has(tag):
		return TranslationServer.translate(SkillDB.ELEMENTS[tag].name)
	return tag


static func tag_color(tag: String) -> Color:
	if TAGS.has(tag):
		return Color(TAGS[tag].color)
	if SkillDB.ELEMENTS.has(tag):
		return SkillDB.element_color(tag)
	return Color("9a98b0")


## Etiquetas de todos los jutsus del jugador.
static func player_skill_tags(player) -> Array:
	var out: Array = []
	for id in player.skills:
		for t in skill_tags(id):
			if not t in out:
				out.append(t)
	return out


## Etiquetas del equipo puesto del jugador.
static func player_item_tags(player) -> Array:
	var out: Array = []
	for slot in player.equipment:
		for t in item_tags(player.equipment[slot]):
			if not t in out:
				out.append(t)
	return out


## Sinergias activas: etiquetas que comparten el equipo puesto y los jutsus del jugador.
## [{"tag", "items": [nombres], "skills": [nombres]}]
static func active_synergies(player) -> Array:
	var out: Array = []
	for t in player_item_tags(player):
		var items: Array = []
		for slot in player.equipment:
			var it: Dictionary = player.equipment[slot]
			if t in item_tags(it):
				items.append(TranslationServer.translate(it.name))
		var skills: Array = []
		for id in player.skills:
			if t in skill_tags(id):
				skills.append(TranslationServer.translate(SkillDB.SKILLS[id].name))
		if not skills.is_empty():
			out.append({"tag": t, "items": items, "skills": skills})
	return out


## Nombres de los jutsus del jugador que combinan con un objeto.
static func item_synergies(item: Dictionary, player) -> Array:
	var tags = item_tags(item)
	var out: Array = []
	for id in player.skills:
		for t in skill_tags(id):
			if t in tags:
				out.append(SkillDB.SKILLS[id].name)
				break
	return out


## Nombres de los objetos equipados que combinan con un jutsu.
static func skill_synergies(id: String, player) -> Array:
	var tags = skill_tags(id)
	var out: Array = []
	for slot in player.equipment:
		var it: Dictionary = player.equipment[slot]
		for t in item_tags(it):
			if t in tags:
				out.append(TranslationServer.translate(it.name))
				break
	return out
