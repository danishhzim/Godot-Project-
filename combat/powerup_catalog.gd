extends RefCounted
## Shared names and player-facing descriptions for campaign abilities.

const DEFINITIONS := {
	"erasure": {"name": "Erasure", "description": "Remove one incorrect answer option. (3 uses per battle)", "unlock_hint": "Defeat the Level 3 Boss.", "stage": 3},
	"second_wind": {"name": "Second Wind", "description": "The next mistake gives you one more try on the same question without taking damage.", "unlock_hint": "Defeat the Level 6 Boss.", "stage": 6},
	"double_score": {"name": "Double Score", "description": "Double the score for one question. A wrong answer costs 1,000 points.", "unlock_hint": "Defeat the Level 9 Boss.", "stage": 9},
	"time_stop": {"name": "Time Stop", "description": "Answer as many questions as you can during a seven-second window.", "unlock_hint": "Defeat the Level 12 Boss with every answer correct and each correct answer submitted with at least 8 seconds left.", "stage": 12},
	"revert": {"name": "Revert", "description": "Restore one charge to used Erasure, Time Stop, and Time Erasure. Revert does not work on The Truth.", "unlock_hint": "Defeat the Level 12 Boss.", "stage": 12},
	"frenzy": {"name": "Frenzy", "description": "Earn 1.5× score for nine seconds.", "unlock_hint": "Defeat the Level 15 Boss.", "stage": 15},
	"the_truth": {"name": "The Truth", "description": "Reveal the correct answer and take 1 enemy heart. Two uses per stage.", "unlock_hint": "Defeat the Level 15 Boss without using any power-ups.", "stage": 15},
	"one_above_all": {"name": "One Above All", "description": "Gain two extra HP and one block against a wrong answer for this stage.", "unlock_hint": "Unlock all earlier power-ups, then defeat the Level 18 Boss.", "stage": 18},
	"time_erasure": {"name": "Time Erasure", "description": "Skip three questions, receive full score, and deal 3 damage to the enemy.", "unlock_hint": "Earn at least 20,000 points during the Level 18 Boss battle.", "stage": 18},
	"super_saiyan": {"name": "Super Saiyan", "description": "Gain three HP, renewing immunity, 1.5× score, and lifesteal. Enemy hits deal double damage.", "unlock_hint": "Unlock all earlier powers; defeat the Level 20 Boss with no power-ups used, at least 30,000 stage points, and every answer correct in under 5 seconds.", "stage": 20},
}

const POWER_ORDER: Array[String] = [
	"erasure", "second_wind", "double_score", "time_stop", "revert",
	"frenzy", "the_truth", "one_above_all", "time_erasure", "super_saiyan"
]

const REVERTABLE: Array[String] = [
	"erasure", "second_wind", "double_score", "time_stop", "time_erasure"
]

static func get_definition(power_id: String) -> Dictionary:
	return DEFINITIONS.get(power_id, {})
