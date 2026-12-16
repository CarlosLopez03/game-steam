extends Node
## Autoload "Run": estado de la incursión actual (persiste entre combates).

const PlayerDB = preload("res://scripts/data/player_db.gd")
const EnemyDB = preload("res://scripts/data/enemy_db.gd")
const SkillDB = preload("res://scripts/data/skill_db.gd")

const REST_HEAL := 0.3
const VICTORY_HEAL := 0.25

var player
var encounters: Array = []
var floor_idx := 0
var kills := 0
var rng := RandomNumberGenerator.new()


func new_run() -> void:
	rng.randomize()
	player = PlayerDB.create_player()
	encounters = EnemyDB.generate_run(rng)
	floor_idx = 0
	kills = 0


func current_encounter() -> Dictionary:
	return encounters[floor_idx]


func is_last_floor() -> bool:
	return floor_idx >= encounters.size() - 1


func reward_options() -> Array:
	var count = 4 if current_encounter().kind == "elite" else 3
	return SkillDB.reward_options(player, count)


func apply_reward(skill_id: String) -> void:
	if skill_id in player.skills:
		player.skill_levels[skill_id] = int(player.skill_levels.get(skill_id, 1)) + 1
	else:
		player.skills.append(skill_id)
		player.skill_levels[skill_id] = 1


## Respiro tras ganar un combate.
func victory_heal() -> int:
	return player.heal(int(player.max_hp * VICTORY_HEAL))


func rest() -> int:
	return player.heal(int(player.max_hp * REST_HEAL))
