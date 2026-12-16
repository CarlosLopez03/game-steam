extends RefCounted
## Crea al ninja del jugador al empezar una incursión.

const Combatant = preload("res://scripts/combat/combatant.gd")

const STARTING_SKILLS = ["kunai", "meditar", "bola_fuego", "shuriken"]


static func create_player():
	var p = Combatant.new()
	p.id = "player"
	p.display_name = "Kaito"
	p.is_player = true
	p.look = "hero"
	p.color = Color("2f3c5c")
	p.max_hp = 120
	p.hp = 120
	p.max_chakra = 100
	p.chakra = 60
	p.chakra_regen = 25
	p.power = 1.25
	p.crit_chance = 0.12
	p.dodge = 0.08
	for id in STARTING_SKILLS:
		p.skills.append(id)
		p.skill_levels[id] = 1
	return p
