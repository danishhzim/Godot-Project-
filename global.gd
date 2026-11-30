extends Node
## Persistent campaign state shared by the Play page, campfire, and battle.

signal progress_changed

const GUEST_SAVE_PATH := "user://guest_progress.cfg"
const PROFILE_SAVE_DIRECTORY := "user://profiles"
const MAX_STAGES := 21

var active_profile_identifier := "guest"
var active_profile_is_guest := true
var _active_save_path := GUEST_SAVE_PATH

var highest_unlocked_stage := 1
var highest_cleared_stage := 0
var stages_played: Dictionary = {}
var completed_stages: Dictionary = {}
var learned_vocabulary_ids: Dictionary = {}
var stage_learning_complete: Dictionary = {}
var scores_by_stage: Dictionary = {}
var unlocked_powerups: Array[String] = []
var equipped_powerups: Array[String] = []
var boss_clear_times: Dictionary = {}
var raid_boss_clears: int = 0
var raid_boss_best_score: int = 0
var raid_boss_best_time: float = 0.0
var raid_boss_stats: Dictionary = {}
var best_combo_streak: int = 0
var total_correct_answers: int = 0
var total_answered_questions: int = 0
var selected_character: String = "male"
var selected_pfp: String = "male"
var character_selected: bool = false
var tutorial_state: Dictionary = {}
var weak_vocabulary_ids: Dictionary = {}
var seen_powerups: Array[String] = []
var has_unseen_weak_words: bool = false


func _ready() -> void:
	_reset_progress_memory()
	_load_progress()


func switch_profile(profile_identifier: String, is_guest: bool) -> void:
	_reset_progress_memory()
	active_profile_is_guest = is_guest
	active_profile_identifier = "guest" if is_guest else _sanitize_profile_identifier(profile_identifier)
	_active_save_path = GUEST_SAVE_PATH if is_guest else "%s/%s_progress.cfg" % [PROFILE_SAVE_DIRECTORY, active_profile_identifier]
	_load_progress()
	progress_changed.emit()


func reset_progress() -> void:
	_reset_progress_memory()
	_save_progress()
	progress_changed.emit()


func set_selected_character(character_name: String) -> void:
	selected_character = character_name.to_lower()
	character_selected = true
	_save_progress()
	progress_changed.emit()


func set_selected_pfp(pfp_name: String) -> void:
	var cleaned := pfp_name.to_lower()
	if cleaned != "male" and cleaned != "female":
		cleaned = "male"
	selected_pfp = cleaned
	_save_progress()
	progress_changed.emit()


func has_seen_tutorial(tutorial_key: String) -> bool:
	return bool(tutorial_state.get(tutorial_key, false))


func mark_tutorial_seen(tutorial_key: String) -> void:
	if tutorial_key.is_empty() or bool(tutorial_state.get(tutorial_key, false)):
		return
	tutorial_state[tutorial_key] = true
	_save_progress()


func _reset_progress_memory() -> void:
	highest_unlocked_stage = 1
	highest_cleared_stage = 0
	stages_played.clear()
	completed_stages.clear()
	learned_vocabulary_ids.clear()
	stage_learning_complete.clear()
	scores_by_stage.clear()
	unlocked_powerups.clear()
	equipped_powerups.clear()
	boss_clear_times.clear()
	raid_boss_clears = 0
	raid_boss_best_score = 0
	raid_boss_best_time = 0.0
	raid_boss_stats.clear()
	best_combo_streak = 0
	total_correct_answers = 0
	total_answered_questions = 0
	selected_character = "male"
	selected_pfp = "male"
	character_selected = false
	weak_vocabulary_ids.clear()
	seen_powerups.clear()
	has_unseen_weak_words = false
	tutorial_state = {
		"intro_done": false,
		"powers_intro": false,
		"codex_intro": false,
		"combat_intro": false,
	}
	for stage in range(1, MAX_STAGES + 1):
		stages_played[stage] = false
		completed_stages[stage] = false
		stage_learning_complete[stage] = false


func _sanitize_profile_identifier(profile_identifier: String) -> String:
	var sanitizer := RegEx.new()
	sanitizer.compile("[^A-Za-z0-9_-]")
	var safe_identifier := sanitizer.sub(profile_identifier.strip_edges(), "_", true)
	return safe_identifier if not safe_identifier.is_empty() else "account"


func is_stage_unlocked(stage: int) -> bool:
	return stage >= 1 and stage <= highest_unlocked_stage


func has_played_stage(stage: int) -> bool:
	return bool(stages_played.get(stage, false))


func mark_stage_played(stage: int) -> void:
	if stage < 1 or stage > MAX_STAGES:
		return
	if has_played_stage(stage):
		return
	stages_played[stage] = true
	_save_progress()
	progress_changed.emit()


func complete_stage(stage: int) -> void:
	if stage < 1 or stage > MAX_STAGES:
		return
	var changed := not bool(completed_stages.get(stage, false))
	completed_stages[stage] = true
	if stage > highest_cleared_stage:
		highest_cleared_stage = stage
		changed = true
	var next_unlocked := mini(MAX_STAGES, highest_cleared_stage + 1)
	if next_unlocked > highest_unlocked_stage:
		highest_unlocked_stage = next_unlocked
		changed = true
	if changed:
		_save_progress()
		progress_changed.emit()


func mark_vocabulary_learned(unique_id: String) -> void:
	if unique_id.is_empty() or bool(learned_vocabulary_ids.get(unique_id, false)):
		return
	learned_vocabulary_ids[unique_id] = true
	_save_progress()
	progress_changed.emit()


func has_learned_vocabulary(unique_id: String) -> bool:
	return bool(learned_vocabulary_ids.get(unique_id, false))


func set_stage_learning_complete(stage: int, completed: bool = true) -> void:
	if stage < 1 or stage > MAX_STAGES:
		return
	if bool(stage_learning_complete.get(stage, false)) == completed:
		return
	stage_learning_complete[stage] = completed
	_save_progress()
	progress_changed.emit()


func is_stage_learning_complete(stage: int) -> bool:
	return bool(stage_learning_complete.get(stage, false))


func get_stage_highest_score(stage: int) -> int:
	if stage < 1 or stage > MAX_STAGES:
		return 0
	return int(scores_by_stage.get(str(stage), 0))


func get_total_score() -> int:
	var total := 0
	for stage in range(1, MAX_STAGES + 1):
		total += get_stage_highest_score(stage)
	return total


func record_stage_score(stage: int, score: int) -> bool:
	if stage < 1 or stage > MAX_STAGES or score <= 0:
		return false
	var key := str(stage)
	var current_highest := int(scores_by_stage.get(key, 0))
	if current_highest == 0 or score > current_highest:
		scores_by_stage[key] = score
		_save_progress()
		progress_changed.emit()
		return true
	return false


func record_boss_clear_time(stage: int, elapsed_seconds: float) -> void:
	if stage < 1 or stage > MAX_STAGES or elapsed_seconds <= 0.0:
		return
	var key := str(stage)
	var best := float(boss_clear_times.get(key, 0.0))
	if best > 0.0 and best <= elapsed_seconds:
		return
	boss_clear_times[key] = elapsed_seconds
	_save_progress()
	progress_changed.emit()


## Celestial Raid ranking rule: highest points wins; on equal points the faster clear wins.
func record_raid_clear(score: int, elapsed_seconds: float) -> void:
	raid_boss_clears += 1
	var clear_time := maxf(elapsed_seconds, 0.0)
	var is_better := score > raid_boss_best_score
	if score == raid_boss_best_score and clear_time > 0.0 and (raid_boss_best_time <= 0.0 or clear_time < raid_boss_best_time):
		is_better = true
	if is_better:
		raid_boss_best_score = score
		raid_boss_best_time = clear_time
	_save_progress()
	progress_changed.emit()


func record_raid_score_attempt(score: int) -> bool:
	if score <= 0:
		return false
	if score > raid_boss_best_score:
		raid_boss_best_score = score
		_save_progress()
		progress_changed.emit()
		return true
	return false


func get_raid_boss_stats(boss_id: String) -> Dictionary:
	var raw: Variant = raid_boss_stats.get(boss_id, {})
	var d: Dictionary = raw if raw is Dictionary else {}
	var highest_pts := int(d.get("highest_pts", 0))
	var times_beaten := int(d.get("times_beaten", 0))
	var best_time := float(d.get("best_time", 0.0))
	if boss_id == "celestial_sovereign":
		highest_pts = maxi(highest_pts, raid_boss_best_score)
		times_beaten = maxi(times_beaten, raid_boss_clears)
		if raid_boss_best_time > 0.0 and (best_time <= 0.0 or raid_boss_best_time < best_time):
			best_time = raid_boss_best_time
	return {
		"highest_pts": highest_pts,
		"times_beaten": times_beaten,
		"powerups_used": int(d.get("powerups_used", 0)),
		"correct_answers": int(d.get("correct_answers", 0)),
		"total_answers": int(d.get("total_answers", 0)),
		"best_time": best_time,
	}


func record_raid_boss_battle(
	boss_id: String,
	won: bool,
	score: int,
	elapsed_seconds: float,
	powerups_used_count: int,
	correct_cnt: int,
	answered_cnt: int
) -> void:
	var cur := get_raid_boss_stats(boss_id)
	var new_highest := maxi(int(cur["highest_pts"]), maxi(0, score))
	var new_beaten := int(cur["times_beaten"]) + (1 if won else 0)
	var new_powerups := int(cur["powerups_used"]) + maxi(0, powerups_used_count)
	var new_correct := int(cur["correct_answers"]) + maxi(0, correct_cnt)
	var new_total := int(cur["total_answers"]) + maxi(0, answered_cnt)
	var new_best_time := float(cur["best_time"])
	if won and elapsed_seconds > 0.0 and (new_best_time <= 0.0 or elapsed_seconds < new_best_time):
		new_best_time = elapsed_seconds
	raid_boss_stats[boss_id] = {
		"highest_pts": new_highest,
		"times_beaten": new_beaten,
		"powerups_used": new_powerups,
		"correct_answers": new_correct,
		"total_answers": new_total,
		"best_time": new_best_time,
	}
	_save_progress()
	progress_changed.emit()


func record_combat_answers(correct_in_battle: int, answered_in_battle: int, battle_max_streak: int) -> void:
	var changed := false
	if battle_max_streak > best_combo_streak:
		best_combo_streak = battle_max_streak
		changed = true
	if answered_in_battle > 0:
		total_correct_answers += correct_in_battle
		total_answered_questions += answered_in_battle
		changed = true
	if changed:
		_save_progress()
		progress_changed.emit()


func get_combat_accuracy_percent() -> int:
	if total_answered_questions <= 0:
		return 0
	return int(round((float(total_correct_answers) / float(total_answered_questions)) * 100.0))


func get_best_boss_record() -> Dictionary:
	var best_stage := 0
	var fastest_time := 0.0
	for k in boss_clear_times:
		var stage_num := int(k)
		var t := float(boss_clear_times[k])
		if t > 0.0 and (fastest_time <= 0.0 or t < fastest_time):
			fastest_time = t
			best_stage = stage_num
	return {
		"stage": best_stage,
		"time": fastest_time
	}


func unlock_powerup(powerup_id: String) -> void:
	if powerup_id.is_empty() or unlocked_powerups.has(powerup_id):
		return
	unlocked_powerups.append(powerup_id)
	_save_progress()
	progress_changed.emit()


func has_unseen_powerups() -> bool:
	for id in unlocked_powerups:
		if not seen_powerups.has(id):
			return true
	return false


func mark_all_powerups_seen() -> void:
	var changed := false
	for id in unlocked_powerups:
		if not seen_powerups.has(id):
			seen_powerups.append(id)
			changed = true
	if changed:
		_save_progress()


func record_weak_vocabulary(unique_id: String) -> void:
	var cleaned := unique_id.strip_edges()
	if cleaned.is_empty():
		return
	weak_vocabulary_ids[cleaned] = int(weak_vocabulary_ids.get(cleaned, 0)) + 1
	has_unseen_weak_words = true
	_save_progress()
	progress_changed.emit()


func is_weak_vocabulary(unique_id: String) -> bool:
	return int(weak_vocabulary_ids.get(unique_id.strip_edges(), 0)) > 0


func dismiss_weak_vocabulary(unique_id: String) -> bool:
	var cleaned := unique_id.strip_edges()
	if cleaned.is_empty() or not weak_vocabulary_ids.has(cleaned):
		return false
	weak_vocabulary_ids.erase(cleaned)
	if weak_vocabulary_ids.is_empty():
		has_unseen_weak_words = false
	_save_progress()
	progress_changed.emit()
	return true


func dismiss_all_weak_vocabulary() -> int:
	var cleared := weak_vocabulary_ids.size()
	if cleared <= 0:
		return 0
	weak_vocabulary_ids.clear()
	has_unseen_weak_words = false
	_save_progress()
	progress_changed.emit()
	return cleared


func mark_weak_words_seen() -> void:
	if not has_unseen_weak_words:
		return
	has_unseen_weak_words = false
	_save_progress()


func set_equipped_powerups(powerup_ids: Array[String]) -> void:
	var filtered: Array[String] = []
	for powerup_id in powerup_ids:
		if unlocked_powerups.has(powerup_id) and not filtered.has(powerup_id) and filtered.size() < 3:
			filtered.append(powerup_id)
	if filtered.has("super_saiyan"):
		filtered.erase("one_above_all")
		filtered.erase("frenzy")
	if equipped_powerups == filtered:
		return
	equipped_powerups = filtered
	_save_progress()
	progress_changed.emit()


## Merge cloud values into the local save without losing progress already on this device.
func merge_cloud_progress(cloud_data: Dictionary) -> void:
	var cloud_accessible_stage := clampi(int(cloud_data.get("highest_unlocked_stage", 1)), 1, MAX_STAGES)
	var cloud_cleared_stage := int(cloud_data.get("highest_cleared_stage", -1))
	if cloud_cleared_stage < 0:
		cloud_cleared_stage = maxi(0, cloud_accessible_stage - 1)
	_merge_stage_flags(stages_played, cloud_data.get("stages_played", {}))
	_merge_stage_flags(completed_stages, cloud_data.get("completed_stages", {}))
	_merge_stage_flags(stage_learning_complete, cloud_data.get("stage_learning_complete", {}))
	for stage in range(1, MAX_STAGES + 1):
		if bool(completed_stages.get(stage, false)):
			cloud_cleared_stage = maxi(cloud_cleared_stage, stage)
	highest_cleared_stage = clampi(maxi(highest_cleared_stage, cloud_cleared_stage), 0, MAX_STAGES)
	for stage in range(1, highest_cleared_stage + 1):
		completed_stages[stage] = true
	var next_unlocked := mini(MAX_STAGES, highest_cleared_stage + 1)
	highest_unlocked_stage = clampi(maxi(highest_unlocked_stage, maxi(cloud_accessible_stage, next_unlocked)), 1, MAX_STAGES)

	var cloud_words: Variant = cloud_data.get("learned_vocabulary_ids", {})
	if cloud_words is Dictionary:
		for word_id in cloud_words:
			if bool(cloud_words[word_id]):
				learned_vocabulary_ids[str(word_id)] = true

	var cloud_scores: Variant = cloud_data.get("scores_by_stage", {})
	if cloud_scores is Dictionary:
		for stage_key in cloud_scores:
			var key := str(stage_key)
			scores_by_stage[key] = maxi(int(scores_by_stage.get(key, 0)), int(cloud_scores[stage_key]))

	var cloud_powerups: Variant = cloud_data.get("unlocked_powerups", [])
	if cloud_powerups is Array:
		for powerup_id in cloud_powerups:
			var id := str(powerup_id)
			if not id.is_empty() and not unlocked_powerups.has(id):
				unlocked_powerups.append(id)
	var cloud_equipped: Variant = cloud_data.get("equipped_powerups", [])
	if cloud_equipped is Array:
		var saved_loadout: Array[String] = []
		for powerup_id in cloud_equipped:
			var id := str(powerup_id)
			if unlocked_powerups.has(id) and not saved_loadout.has(id) and saved_loadout.size() < 3:
				saved_loadout.append(id)
		set_equipped_powerups(saved_loadout)
	var cloud_boss_times: Variant = cloud_data.get("boss_clear_times", {})
	if cloud_boss_times is Dictionary:
		for stage_key in cloud_boss_times:
			var key := str(stage_key)
			var cloud_time := float(cloud_boss_times[stage_key])
			var local_time := float(boss_clear_times.get(key, 0.0))
			if cloud_time > 0.0 and (local_time <= 0.0 or cloud_time < local_time):
				boss_clear_times[key] = cloud_time

	var cloud_raid_score := int(cloud_data.get("raid_boss_best_score", 0))
	var cloud_raid_time := float(cloud_data.get("raid_boss_best_time", 0.0))
	raid_boss_clears = maxi(raid_boss_clears, int(cloud_data.get("raid_boss_clears", 0)))
	var cloud_raid_is_better := cloud_raid_score > raid_boss_best_score
	if cloud_raid_score > 0 and cloud_raid_score == raid_boss_best_score and cloud_raid_time > 0.0 and (raid_boss_best_time <= 0.0 or cloud_raid_time < raid_boss_best_time):
		cloud_raid_is_better = true
	if cloud_raid_is_better:
		raid_boss_best_score = cloud_raid_score
		raid_boss_best_time = cloud_raid_time

	best_combo_streak = maxi(best_combo_streak, int(cloud_data.get("best_combo_streak", 0)))
	total_correct_answers = maxi(total_correct_answers, int(cloud_data.get("total_correct_answers", 0)))
	total_answered_questions = maxi(total_answered_questions, int(cloud_data.get("total_answered_questions", 0)))

	if cloud_data.has("character"):
		var c_str := str(cloud_data.get("character", "")).to_lower()
		if c_str == "male" or c_str == "female":
			selected_character = c_str
			character_selected = true
	if cloud_data.has("selected_pfp"):
		var p_str := str(cloud_data.get("selected_pfp", "")).to_lower()
		if p_str == "male" or p_str == "female":
			selected_pfp = p_str
	if cloud_data.has("character_selected"):
		character_selected = bool(cloud_data.get("character_selected", character_selected))

	_save_progress()
	progress_changed.emit()


func _merge_stage_flags(target: Dictionary, cloud_value: Variant) -> void:
	if not cloud_value is Dictionary:
		return
	for stage in range(1, MAX_STAGES + 1):
		var key := str(stage)
		if bool(cloud_value.get(key, cloud_value.get(stage, false))):
			target[stage] = true


func _load_progress() -> void:
	var config := ConfigFile.new()
	if config.load(_active_save_path) != OK:
		return

	highest_unlocked_stage = clampi(int(config.get_value("campaign", "highest_unlocked_stage", 1)), 1, MAX_STAGES)
	var saved_played: Variant = config.get_value("campaign", "stages_played", {})
	if saved_played is Dictionary:
		for stage in range(1, MAX_STAGES + 1):
			stages_played[stage] = bool(saved_played.get(stage, saved_played.get(str(stage), false)))
	var saved_completed: Variant = config.get_value("campaign", "completed_stages", {})
	if saved_completed is Dictionary:
		for stage in range(1, MAX_STAGES + 1):
			completed_stages[stage] = bool(saved_completed.get(stage, saved_completed.get(str(stage), false)))
	var inferred_cleared_stage := int(config.get_value("campaign", "highest_cleared_stage", -1))
	if inferred_cleared_stage < 0:
		# Existing saves stored the next accessible stage, so infer the cleared stage from it.
		inferred_cleared_stage = maxi(0, highest_unlocked_stage - 1)
	for stage in range(1, MAX_STAGES + 1):
		if bool(completed_stages.get(stage, false)):
			inferred_cleared_stage = maxi(inferred_cleared_stage, stage)
	highest_cleared_stage = clampi(inferred_cleared_stage, 0, MAX_STAGES)
	for stage in range(1, highest_cleared_stage + 1):
		completed_stages[stage] = true
	highest_unlocked_stage = clampi(maxi(highest_unlocked_stage, mini(MAX_STAGES, highest_cleared_stage + 1)), 1, MAX_STAGES)

	var saved_words: Variant = config.get_value("vocabulary", "learned_ids", {})
	if saved_words is Dictionary:
		learned_vocabulary_ids = saved_words

	var saved_learning: Variant = config.get_value("vocabulary", "stage_complete", {})
	if saved_learning is Dictionary:
		for stage in range(1, MAX_STAGES + 1):
			stage_learning_complete[stage] = bool(saved_learning.get(stage, saved_learning.get(str(stage), false)))
	# Read the earlier Stage 1 campfire flag so existing learning progress survives this update.
	if not is_stage_learning_complete(1):
		stage_learning_complete[1] = bool(config.get_value("learning", "stage_1_initial_check_complete", false))

	var saved_scores: Variant = config.get_value("campaign", "scores_by_stage", {})
	if saved_scores is Dictionary:
		scores_by_stage.clear()
		for k in saved_scores:
			scores_by_stage[str(k)] = int(saved_scores[k])
	var saved_powerups: Variant = config.get_value("campaign", "unlocked_powerups", [])
	if saved_powerups is Array:
		unlocked_powerups.clear()
		for powerup_id in saved_powerups:
			unlocked_powerups.append(str(powerup_id))
	var saved_equipped: Variant = config.get_value("campaign", "equipped_powerups", [])
	if saved_equipped is Array:
		for powerup_id in saved_equipped:
			var id := str(powerup_id)
			if unlocked_powerups.has(id) and not equipped_powerups.has(id) and equipped_powerups.size() < 3:
				equipped_powerups.append(id)
	if equipped_powerups.has("super_saiyan"):
		equipped_powerups.erase("one_above_all")
		equipped_powerups.erase("frenzy")
	var saved_boss_times: Variant = config.get_value("campaign", "boss_clear_times", {})
	if saved_boss_times is Dictionary:
		boss_clear_times = saved_boss_times
	raid_boss_clears = int(config.get_value("campaign", "raid_boss_clears", 0))
	raid_boss_best_score = int(config.get_value("campaign", "raid_boss_best_score", 0))
	raid_boss_best_time = float(config.get_value("campaign", "raid_boss_best_time", 0.0))
	var saved_raid_stats: Variant = config.get_value("campaign", "raid_boss_stats", {})
	if saved_raid_stats is Dictionary:
		raid_boss_stats = saved_raid_stats.duplicate(true)
	best_combo_streak = int(config.get_value("combat", "best_combo_streak", 0))
	total_correct_answers = int(config.get_value("combat", "total_correct_answers", 0))
	total_answered_questions = int(config.get_value("combat", "total_answered_questions", 0))
	selected_character = str(config.get_value("player", "character", "male")).to_lower()
	if selected_character != "male" and selected_character != "female":
		selected_character = "male"
	selected_pfp = str(config.get_value("player", "selected_pfp", selected_character)).to_lower()
	if selected_pfp != "male" and selected_pfp != "female":
		selected_pfp = selected_character if (selected_character == "male" or selected_character == "female") else "male"
	character_selected = bool(config.get_value("player", "character_selected", false))
	var saved_tutorials: Variant = config.get_value("player", "tutorial_state", {})
	if saved_tutorials is Dictionary:
		for t_key in saved_tutorials:
			tutorial_state[str(t_key)] = bool(saved_tutorials[t_key])
	var saved_weak: Variant = config.get_value("vocabulary", "weak_ids", {})
	if saved_weak is Dictionary:
		weak_vocabulary_ids.clear()
		for w_key in saved_weak:
			var count := int(saved_weak[w_key])
			if count > 0:
				weak_vocabulary_ids[str(w_key)] = count
	has_unseen_weak_words = bool(config.get_value("vocabulary", "has_unseen_weak_words", false))
	var saved_seen_powers: Variant = config.get_value("campaign", "seen_powerups", [])
	if saved_seen_powers is Array:
		seen_powerups.clear()
		for p_id in saved_seen_powers:
			seen_powerups.append(str(p_id))


func _save_progress() -> void:
	if not active_profile_is_guest:
		var absolute_profile_directory := ProjectSettings.globalize_path(PROFILE_SAVE_DIRECTORY)
		var directory_error := DirAccess.make_dir_recursive_absolute(absolute_profile_directory)
		if directory_error != OK and directory_error != ERR_ALREADY_EXISTS:
			push_warning("Could not create the local profile save directory (error %d)." % directory_error)
			return
	var config := ConfigFile.new()
	config.load(_active_save_path)
	config.set_value("campaign", "highest_unlocked_stage", highest_unlocked_stage)
	config.set_value("campaign", "highest_cleared_stage", highest_cleared_stage)
	config.set_value("campaign", "stages_played", stages_played)
	config.set_value("campaign", "completed_stages", completed_stages)
	config.set_value("campaign", "scores_by_stage", scores_by_stage)
	config.set_value("campaign", "unlocked_powerups", unlocked_powerups)
	config.set_value("campaign", "equipped_powerups", equipped_powerups)
	config.set_value("campaign", "seen_powerups", seen_powerups)
	config.set_value("campaign", "boss_clear_times", boss_clear_times)
	config.set_value("campaign", "raid_boss_clears", raid_boss_clears)
	config.set_value("campaign", "raid_boss_best_score", raid_boss_best_score)
	config.set_value("campaign", "raid_boss_best_time", raid_boss_best_time)
	config.set_value("campaign", "raid_boss_stats", raid_boss_stats)
	config.set_value("combat", "best_combo_streak", best_combo_streak)
	config.set_value("combat", "total_correct_answers", total_correct_answers)
	config.set_value("combat", "total_answered_questions", total_answered_questions)
	config.set_value("vocabulary", "learned_ids", learned_vocabulary_ids)
	config.set_value("vocabulary", "weak_ids", weak_vocabulary_ids)
	config.set_value("vocabulary", "has_unseen_weak_words", has_unseen_weak_words)
	config.set_value("vocabulary", "stage_complete", stage_learning_complete)
	config.set_value("player", "character", selected_character)
	config.set_value("player", "selected_pfp", selected_pfp)
	config.set_value("player", "character_selected", character_selected)
	config.set_value("player", "tutorial_state", tutorial_state)
	# Keep the legacy key synchronized for compatibility with older project versions.
	config.set_value("learning", "stage_1_initial_check_complete", is_stage_learning_complete(1))
	var error := config.save(_active_save_path)
	if error != OK:
		push_warning("Could not save campaign progress (error %d)." % error)
