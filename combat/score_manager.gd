extends Node
## Tracks a battle's points and correct-answer streak.

signal score_changed(score: int, streak: int, multiplier: float, awarded: int)

const QUESTION_TIME_SECONDS := 10.0

var score := 0
var streak := 0
var max_streak := 0
var multiplier := 1.0
var all_answers_within_two_seconds := true
var all_correct_answers_under_five_seconds := true
var answered_question_count := 0
var correct_answer_count := 0


func reset() -> void:
	score = 0
	streak = 0
	max_streak = 0
	multiplier = 1.0
	all_answers_within_two_seconds = true
	all_correct_answers_under_five_seconds = true
	answered_question_count = 0
	correct_answer_count = 0
	score_changed.emit(score, streak, multiplier, 0)


func record_correct_answer(time_left: float, score_multiplier: float = 1.0) -> int:
	streak += 1
	if streak > max_streak:
		max_streak = streak
	multiplier = _multiplier_for_streak(streak)
	correct_answer_count += 1
	var base_score := 250
	if time_left > QUESTION_TIME_SECONDS * 0.5:
		base_score = roundi(600.0 + (clampf(time_left, 0.0, QUESTION_TIME_SECONDS) / QUESTION_TIME_SECONDS * 400.0))
	var awarded := roundi(float(base_score) * maxf(multiplier, score_multiplier))
	score += awarded
	score_changed.emit(score, streak, multiplier, awarded)
	return awarded


func record_miss(double_score_penalty: bool = false) -> void:
	streak = 0
	multiplier = 1.0
	if double_score_penalty:
		score = maxi(0, score - 1000)
	score_changed.emit(score, streak, multiplier, 0)


func record_answer_speed(time_left: float, was_correct: bool, timed_response: bool = true) -> void:
	answered_question_count += 1
	if not timed_response or not was_correct or time_left < 8.0:
		all_answers_within_two_seconds = false
	# Fewer than five seconds elapsed means strictly more than five remain.
	if not timed_response or (was_correct and time_left <= QUESTION_TIME_SECONDS * 0.5):
		all_correct_answers_under_five_seconds = false


func invalidate_timed_unlock_challenges() -> void:
	all_answers_within_two_seconds = false
	all_correct_answers_under_five_seconds = false


func met_fast_answer_challenge() -> bool:
	return answered_question_count > 0 and correct_answer_count == answered_question_count and all_answers_within_two_seconds


func met_under_five_seconds_challenge() -> bool:
	return answered_question_count > 0 and correct_answer_count == answered_question_count and all_correct_answers_under_five_seconds


func _multiplier_for_streak(current_streak: int) -> float:
	if current_streak >= 10:
		return 1.5
	if current_streak >= 5:
		return 1.25
	if current_streak >= 3:
		return 1.1
	return 1.0
