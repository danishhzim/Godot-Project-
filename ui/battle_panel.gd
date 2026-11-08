class_name BattlePanel
extends Control
## Reusable category-driven battle panel for the full 20-stage campaign.

signal battle_won(stage_level: int)
signal battle_lost(stage_level: int)
signal return_requested

const PLAYER_MAX_HP := 3
const GRUNTS_PER_STAGE := 2
const BOSS_SCALE := Vector2(1.32, 1.32)
const QUESTION_SECONDS := 10.0
const WRONG_ANSWER_REVEAL_SECONDS := 2.0
const PLAYER_ART := preload("res://ui/player_art.gd")
const SCORE_MANAGER_SCRIPT := preload("res://combat/score_manager.gd")
const POWERUP_CATALOG := preload("res://combat/powerup_catalog.gd")

# Art Direction Color Palette (matching Battlefield UI Design)
const INK := Color("203A32") # Deep forest / text & outlines
const PARCHMENT := Color("F5E8D3") # Learning surfaces / cards
const CARD_BG := Color("FAF8F1") # Card surface base
const JADE := Color("287858") # Player / positive / correct
const JADE_DARK := Color("1A5840")
const PALE_JADE := Color("E5F2EA")
const CRIMSON := Color("B44B44") # Enemy / wrong
const PALE_CRIMSON := Color("FBEBEB")
const AMBER_GOLD := Color("E8B650") # Passive / Super Saiyan / reward
const PALE_GOLD := Color("FDF6E2")
const SAGE := Color("668855") # Restrained biome accents
const WHITE := Color("FFFFFF")
const MUTED_BORDER := Color("203A32")
const DISABLED_BG := Color("ECE7DE")
const DISABLED_TEXT := Color("8A8780")
const BAMBOO := Color("F3E8C7")
const RED := Color("B44B44")

const SCENERY_MAP := {
	"meadow_village": "res://ui/assets/backgrounds/meadow_village.png",
	"autumn_farm": "res://ui/assets/backgrounds/autumn_farm.png",
	"beach_oasis": "res://ui/assets/backgrounds/beach_oasis.png",
	"market_town": "res://ui/assets/backgrounds/market_town.png",
	"snow_highlands": "res://ui/assets/backgrounds/snow_highlands.png",
	"dragon_citadel": "res://ui/assets/backgrounds/dragon_citadel.png",
}

var _stage_vocabulary: Array[Dictionary] = []
var _question_deck: Array[Dictionary] = []
var _deck_index := 0
var _previous_word_id := ""
var _current_question: Dictionary = {}
var _question_number := 0
var _stage_level := 1
var _player_hp := PLAYER_MAX_HP
var _player_max_hp := PLAYER_MAX_HP
var _grunt_number := 1
var _enemy_hp := 1
var _enemy_max_hp := 1
var _stage_enemy_hp: Dictionary = {}
var _boss_encounter_active := false
var _score_manager: Variant
var _question_locked := true
var _battle_active := false
var _player_home := Vector2.ZERO
var _enemy_home := Vector2.ZERO
var _equipped_powerups: Array[String] = []
var _power_charges: Dictionary = {}
var _spent_powerups: Dictionary = {}
var _power_buttons: Dictionary = {}
var _powerups_used := false
var _second_wind_armed := false
var _second_wind_retry_available := false
var _double_score_armed := false
var _time_stop_active := false
var _frenzy_active := false
var _immunity_charges := 0
var _one_above_all_active := false
var _super_saiyan_active := false
var _time_stop_timer: Timer
var _frenzy_timer: Timer
var _pronunciation_player: AudioStreamPlayer
var _auto_pronunciation := false
var _battle_started_msec := 0

@onready var _battle_arena: Control = %CombatArena
@onready var _arena_scenery: TextureRect = %ArenaScenery
@onready var _player_combatant: Node2D = %PlayerCombatant
@onready var _enemy_combatant: Node2D = %EnemyCombatant
@onready var _player_sprite: Sprite2D = %PlayerSprite
@onready var _player_anim: AnimatedSprite2D = %PlayerAnim
@onready var _enemy_sprite: Sprite2D = %EnemySprite
@onready var _enemy_anim: AnimatedSprite2D = %EnemyAnim
@onready var _boss_crown: Polygon2D = %BossCrown
@onready var _player_attack_marker: Marker2D = %PlayerAttackMarker
@onready var _enemy_attack_marker: Marker2D = %EnemyAttackMarker
@onready var _player_hp_container: HBoxContainer = %PlayerHeartsContainer
var _player_hp_bars: Array[ProgressBar] = []
@onready var _enemy_label: Label = %EnemyLabel
@onready var _enemy_hp_bar: ProgressBar = %EnemyHPBar
@onready var _enemy_hp_label: Label = %EnemyHPLabel
@onready var _question_label: Label = %QuestionLabel
@onready var _hanzi_label: Label = %HanziLabel
@onready var _pinyin_label: Label = %PinyinLabel
@onready var _feedback_label: Label = %FeedbackLabel
@onready var _timer_label: Label = %TimerLabel
@onready var _timer_bar: ProgressBar = %TimerBar
@onready var _answer_grid: GridContainer = %AnswerGrid
@onready var _power_up_tray: HBoxContainer = %PowerUpTray
@onready var _question_timer: Timer = %QuestionTimer
@onready var _result_overlay: Control = %ResultOverlay
@onready var _settings_overlay: Control = %SettingsOverlay
@onready var _countdown_overlay: Control = %CountdownOverlay


func _ready() -> void:
	_apply_theme()
	_score_manager = SCORE_MANAGER_SCRIPT.new()
	add_child(_score_manager)
	_score_manager.score_changed.connect(_on_score_changed)
	_time_stop_timer = Timer.new()
	_time_stop_timer.one_shot = true
	_time_stop_timer.timeout.connect(_on_time_stop_timeout)
	add_child(_time_stop_timer)
	_frenzy_timer = Timer.new()
	_frenzy_timer.one_shot = true
	_frenzy_timer.timeout.connect(_on_frenzy_timeout)
	add_child(_frenzy_timer)
	_pronunciation_player = AudioStreamPlayer.new()
	if AudioServer.get_bus_index("Voice") >= 0:
		_pronunciation_player.bus = "Voice"
	add_child(_pronunciation_player)
	var preferences := ConfigFile.new()
	preferences.load("user://preferences.cfg")
	_auto_pronunciation = bool(preferences.get_value("study", "auto_play", false))
	_boss_crown.polygon = PackedVector2Array([
		Vector2(-27, 12), Vector2(-27, -9), Vector2(-15, 1), Vector2(-5, -15),
		Vector2(5, 1), Vector2(17, -12), Vector2(27, -2), Vector2(27, 12),
		Vector2(19, 19), Vector2(-19, 19),
	])
	_boss_crown.color = Color("F4C542")
	_boss_crown.visible = false
	_configure_player_hp_display(PLAYER_MAX_HP)
	_create_placeholder_combatants()
	_battle_arena.resized.connect(_layout_combatants)
	_question_timer.timeout.connect(_on_question_timeout)
	%RetryButton.pressed.connect(_on_retry_pressed)
	%ReturnButton.pressed.connect(_on_return_pressed)
	%SettingsButton.pressed.connect(_on_settings_pressed)
	%ResumeButton.pressed.connect(_on_resume_pressed)
	%SettingsRetryButton.pressed.connect(_on_retry_pressed)
	%SettingsExitButton.pressed.connect(_on_return_pressed)
	for answer_button in _answer_grid.get_children():
		(answer_button as Button).pressed.connect(_on_answer_pressed.bind(answer_button))
	_layout_combatants()
	_update_player_hp()
	_result_overlay.visible = false


func _process(_delta: float) -> void:
	if _battle_active and _time_stop_active:
		_timer_label.text = "Time Stop: %.1f s" % _time_stop_timer.time_left
		_timer_bar.max_value = 5.0
		_timer_bar.value = _time_stop_timer.time_left
	elif _battle_active and not _question_timer.is_stopped():
		_timer_label.text = "Time: %.1f s" % _question_timer.time_left
		_timer_bar.max_value = QUESTION_SECONDS
		_timer_bar.value = _question_timer.time_left


func start_stage(stage_level: int, stage_vocabulary: Array[Dictionary] = []) -> void:
	if stage_level < 1 or stage_level > Global.MAX_STAGES or not Global.is_stage_unlocked(stage_level):
		push_warning("Stage %d is not currently accessible." % stage_level)
		return
	_stage_level = stage_level
	var preferences := ConfigFile.new()
	preferences.load("user://preferences.cfg")
	_auto_pronunciation = bool(preferences.get_value("study", "auto_play", false))
	_equipped_powerups = Global.equipped_powerups.duplicate()
	_power_charges.clear()
	_spent_powerups.clear()
	_powerups_used = false
	_second_wind_armed = false
	_second_wind_retry_available = false
	_double_score_armed = false
	_time_stop_active = false
	_frenzy_active = false
	_one_above_all_active = _equipped_powerups.has("one_above_all")
	_super_saiyan_active = _equipped_powerups.has("super_saiyan")
	_immunity_charges = 1 if _one_above_all_active or _super_saiyan_active else 0
	_time_stop_timer.stop()
	_time_stop_timer.paused = false
	_frenzy_timer.stop()
	for power_id in _equipped_powerups:
		_power_charges[power_id] = 2 if power_id == "the_truth" else (0 if power_id in ["one_above_all", "super_saiyan"] else 1)
	_refresh_powerup_tray()
	_layout_combatants()
	if not _load_stage_vocabulary(stage_level, stage_vocabulary):
		return
	_stage_enemy_hp = Curriculum.get_stage_enemy_hp(stage_level)
	if int(_stage_enemy_hp.get("total", 0)) <= 0:
		_show_data_error("Stage %d has no enemy HP configuration." % stage_level)
		return
	_result_overlay.visible = false
	_settings_overlay.visible = false
	_countdown_overlay.visible = false
	_question_timer.stop()
	_question_timer.paused = false
	_battle_active = true
	_question_locked = true
	var max_hp := 6 if _super_saiyan_active else (5 if _one_above_all_active else PLAYER_MAX_HP)
	_configure_player_hp_display(max_hp)
	_player_hp = max_hp
	_grunt_number = 1
	_boss_encounter_active = Curriculum.is_boss_stage(_stage_level)
	_enemy_max_hp = int(_stage_enemy_hp.get("boss" if _boss_encounter_active else "grunt_1", 1))
	_enemy_hp = _enemy_max_hp
	_question_number = 0
	_score_manager.reset()
	_deck_index = 0
	_previous_word_id = ""
	_question_deck = _stage_vocabulary.duplicate()
	_question_deck.shuffle()
	_player_combatant.position = _player_home
	_enemy_combatant.position = _enemy_home
	_player_combatant.visible = false
	_enemy_combatant.visible = false
	_player_combatant.modulate = WHITE
	_enemy_combatant.modulate = WHITE
	_player_combatant.scale = Vector2.ONE
	_enemy_combatant.scale = BOSS_SCALE if _boss_encounter_active else Vector2.ONE
	_boss_crown.visible = _boss_encounter_active and not _is_custom_boss()
	%EnemyNameLabel.text = _get_boss_name(_stage_level) if _boss_encounter_active else "GRUNT"
	%PlayerNameLabel.text = "Guest" if Global.active_profile_is_guest else (DatabaseManager.player_username if not DatabaseManager.player_username.is_empty() else "Player")
	%StageLabel.text = "STAGE %d  •  %s" % [_stage_level, Curriculum.get_stage_title(_stage_level).to_upper()]
	_update_scenery_background(_stage_level)
	_refresh_player_character()
	_refresh_enemy_combatant()
	_update_player_hp()
	_update_enemy_status()
	%SettingsButton.disabled = true
	_run_countdown()


func _run_countdown() -> void:
	_countdown_overlay.visible = true
	await get_tree().process_frame
	await get_tree().process_frame
	if not _battle_active or not is_inside_tree():
		return
	_layout_combatants(true)
	_player_combatant.visible = true
	_enemy_combatant.visible = true
	for count in [3, 2, 1]:
		if not _battle_active or not is_inside_tree():
			return
		%CountdownLabel.text = str(count)
		%CountdownLabel.scale = Vector2(0.62, 0.62)
		var pop_tween := create_tween()
		pop_tween.tween_property(%CountdownLabel, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		await get_tree().create_timer(0.72).timeout
	if not _battle_active or not is_inside_tree():
		return
	_countdown_overlay.visible = false
	%SettingsButton.disabled = false
	_battle_started_msec = Time.get_ticks_msec()
	_show_question()


func _load_stage_vocabulary(stage_level: int, stage_vocabulary: Array[Dictionary]) -> bool:
	_stage_vocabulary = stage_vocabulary.duplicate(true) if not stage_vocabulary.is_empty() else Curriculum.get_vocabulary_for_stage(stage_level)
	if _stage_vocabulary.size() < 4:
		var error := Curriculum.get_load_error()
		if error.is_empty():
			error = "Stage %d needs at least four complete vocabulary entries." % stage_level
		_show_data_error(error)
		return false
	if _make_answer_options(_stage_vocabulary[0]).size() < 4:
		_show_data_error("Stage %d does not have four distinct English answer choices." % stage_level)
		return false
	return true


func _show_data_error(message: String) -> void:
	_battle_active = false
	_question_locked = true
	_question_timer.stop()
	%StageLabel.text = "STAGE %d  •  VOCABULARY SETUP" % _stage_level
	_question_label.text = "Stage %d could not start" % _stage_level
	_hanzi_label.text = ""
	_pinyin_label.text = ""
	_feedback_label.text = message
	_feedback_label.add_theme_color_override("font_color", RED)
	_timer_label.text = ""
	for child in _answer_grid.get_children():
		_set_answer_button_state(child as Button, "disabled")
	_result_overlay.visible = true
	%ResultIcon.text = "!"
	%ResultIcon.add_theme_color_override("font_color", CRIMSON)
	%RetryButton.visible = false
	%ReturnButton.visible = true
	%ResultTitle.text = "Stage %d could not start" % _stage_level
	%ResultTitle.add_theme_color_override("font_color", CRIMSON)
	%ResultMessage.text = message


func _show_question() -> void:
	if not _battle_active:
		return
	_current_question = _draw_question()
	if _current_question.is_empty():
		_show_data_error("No usable vocabulary is available for this stage.")
		return
	_question_number += 1
	_question_locked = false
	%SettingsButton.disabled = false
	_question_label.text = "Question %d" % _question_number
	_on_score_changed(int(_score_manager.score), int(_score_manager.streak), float(_score_manager.multiplier), 0)
	_hanzi_label.text = str(_current_question.get("Mandarin", ""))
	_pinyin_label.text = str(_current_question.get("Pinyin", ""))
	_pinyin_label.visible = true
	if _auto_pronunciation:
		_play_current_pronunciation()
	_feedback_label.text = "Choose the English meaning"
	_feedback_label.add_theme_color_override("font_color", INK)
	_timer_label.text = "Time: %.1f s" % QUESTION_SECONDS
	_timer_bar.max_value = QUESTION_SECONDS
	_timer_bar.value = QUESTION_SECONDS
	var options := _make_answer_options(_current_question)
	if options.size() != 4:
		_show_data_error("Stage %d needs four distinct English answer choices." % _stage_level)
		return
	for index in range(_answer_grid.get_child_count()):
		var button := _answer_grid.get_child(index) as Button
		button.text = options[index]
		button.set_meta("original_text", options[index])
		button.set_meta("is_correct", options[index] == str(_current_question.get("English", "")))
		button.visible = true
		_set_answer_button_state(button, "normal")
	_update_enemy_status()
	if not _time_stop_active:
		_question_timer.start(QUESTION_SECONDS)


func _draw_question() -> Dictionary:
	if _deck_index >= _question_deck.size():
		_question_deck = _stage_vocabulary.duplicate()
		_question_deck.shuffle()
		if _question_deck.size() > 1 and str(_question_deck[0].get("UniqueID", "")) == _previous_word_id:
			var swap_index := randi_range(1, _question_deck.size() - 1)
			var first_card := _question_deck[0]
			_question_deck[0] = _question_deck[swap_index]
			_question_deck[swap_index] = first_card
		_deck_index = 0
	var card: Dictionary = _question_deck[_deck_index]
	_deck_index += 1
	_previous_word_id = str(card.get("UniqueID", ""))
	return card


func _make_answer_options(card: Dictionary) -> Array[String]:
	var correct_answer := str(card.get("English", ""))
	var distractors: Array[String] = []
	for entry in _stage_vocabulary:
		var meaning := str(entry.get("English", ""))
		if meaning != correct_answer and not meaning.is_empty() and not distractors.has(meaning):
			distractors.append(meaning)
	distractors.shuffle()
	var options: Array[String] = [correct_answer]
	options.append_array(distractors.slice(0, mini(3, distractors.size())))
	options.shuffle()
	return options


func _on_answer_pressed(selected_button: Button) -> void:
	_resolve_answer(selected_button)


func _on_question_timeout() -> void:
	_resolve_answer(null)


func _resolve_answer(selected_button: Button) -> void:
	if _question_locked or not _battle_active:
		return
	var answer_time_left := QUESTION_SECONDS if _time_stop_active else _question_timer.time_left
	_question_locked = true
	_question_timer.stop()
	if _time_stop_active:
		_time_stop_timer.paused = true
	%SettingsButton.disabled = true
	var correct_button: Button
	var selected_correctly := false
	for child in _answer_grid.get_children():
		var button := child as Button
		if bool(button.get_meta("is_correct", false)):
			correct_button = button
		if button == selected_button:
			selected_correctly = bool(button.get_meta("is_correct", false))
	if correct_button == null:
		return
	_score_manager.record_answer_speed(answer_time_left, selected_correctly, not _time_stop_active)
	if selected_correctly:
		_score_manager.record_correct_answer(answer_time_left, _active_score_multiplier())
		if _super_saiyan_active and _immunity_charges <= 0:
			_immunity_charges = 1
		if _super_saiyan_active and _player_hp < _player_max_hp:
			_player_hp += 1
			_update_player_hp()
		_set_answer_button_state(correct_button, "correct")
		for child in _answer_grid.get_children():
			var btn := child as Button
			if btn != correct_button:
				_set_answer_button_state(btn, "disabled")
		_feedback_label.text = "Correct!  %s — %s" % [_current_question.get("Mandarin", ""), _current_question.get("English", "")]
		_feedback_label.add_theme_color_override("font_color", JADE_DARK)
		_enemy_hp = maxi(0, _enemy_hp - 1)
		_update_enemy_status()
		await _animate_player_attack()
		if not _battle_active or not is_inside_tree():
			return
		if _enemy_hp <= 0:
			await _defeat_current_enemy()
			if not _battle_active:
				return
		await get_tree().create_timer(1.0).timeout
		if not _battle_active or not is_inside_tree():
			return
		_resume_time_stop_after_feedback()
		_show_question()
		return
	if selected_button != null:
		_set_answer_button_state(selected_button, "wrong")
	_set_answer_button_state(correct_button, "correct")
	for child in _answer_grid.get_children():
		var btn := child as Button
		if btn != correct_button and btn != selected_button:
			_set_answer_button_state(btn, "disabled")
	var double_score_penalty := _double_score_armed
	_score_manager.record_miss(double_score_penalty)
	_double_score_armed = false
	var answer_text := str(_current_question.get("English", ""))
	_feedback_label.text = "Time is up! The answer is %s." % answer_text if selected_button == null else "Not quite. The answer is %s." % answer_text
	_feedback_label.add_theme_color_override("font_color", INK)
	await _animate_enemy_attack()
	if not _battle_active or not is_inside_tree():
		return
	if _second_wind_armed and not _second_wind_retry_available:
		_second_wind_armed = false
		_second_wind_retry_available = true
		await get_tree().create_timer(WRONG_ANSWER_REVEAL_SECONDS).timeout
		if not _battle_active or not is_inside_tree():
			return
		if is_instance_valid(_player_anim) and _player_anim.sprite_frames and _player_anim.sprite_frames.has_animation("idle"):
			_player_anim.play("idle")
		_feedback_label.text = "Second Wind! Try this question again."
		for child in _answer_grid.get_children():
			var retry_button := child as Button
			retry_button.visible = true
			_set_answer_button_state(retry_button, "normal")
		_question_locked = false
		%SettingsButton.disabled = false
		_resume_time_stop_after_feedback()
		_update_powerup_buttons()
		if not _time_stop_active:
			_question_timer.start(QUESTION_SECONDS)
		return
	if _second_wind_retry_available:
		_second_wind_retry_available = false
	_take_enemy_damage()
	await get_tree().create_timer(WRONG_ANSWER_REVEAL_SECONDS).timeout
	if not _battle_active or not is_inside_tree():
		return
	if is_instance_valid(_player_anim) and _player_anim.sprite_frames and _player_anim.sprite_frames.has_animation("idle"):
		_player_anim.play("idle")
	_resume_time_stop_after_feedback()
	if _player_hp <= 0:
		_finish_battle(false)
		return
	_show_question()


func _take_enemy_damage() -> void:
	var damage := 2 if _super_saiyan_active else 1
	if _immunity_charges > 0:
		_immunity_charges -= 1
		_feedback_label.text = "Immunity blocked the hit!"
		return
	_player_hp = maxi(0, _player_hp - damage)
	_update_player_hp()


func _resume_time_stop_after_feedback() -> void:
	if _time_stop_active and _time_stop_timer.time_left > 0.0:
		_time_stop_timer.paused = false


func _play_current_pronunciation() -> void:
	var unique_id := str(_current_question.get("UniqueID", ""))
	var audio_path := "res://VocabAudio/Godot_Audio/%s.mp3" % unique_id
	if not unique_id.is_empty() and ResourceLoader.exists(audio_path):
		_pronunciation_player.stream = load(audio_path) as AudioStream
		_pronunciation_player.play()


func _animate_player_attack() -> void:
	if is_instance_valid(_player_anim) and _player_anim.sprite_frames and _player_anim.sprite_frames.has_animation("attack"):
		_player_anim.play("attack")
	var target_position := _player_home
	var attack_target := _enemy_attack_marker.global_position
	target_position.x += clampf(attack_target.x - _player_combatant.global_position.x - 80.0, 34.0, 70.0)
	var tween := create_tween()
	tween.tween_property(_player_combatant, "position", target_position, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(_enemy_combatant, "modulate", Color("FF7777"), 0.08)
	tween.parallel().tween_callback(func():
		if (_is_custom_boss() or not _boss_encounter_active) and is_instance_valid(_enemy_anim) and _enemy_anim.sprite_frames and _enemy_anim.sprite_frames.has_animation("hit"):
			_enemy_anim.play("hit")
	)
	tween.tween_interval(0.18)
	tween.tween_property(_player_combatant, "position", _player_home, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.parallel().tween_property(_enemy_combatant, "modulate", WHITE, 0.14)
	await tween.finished
	if is_instance_valid(_player_anim) and _player_anim.sprite_frames and _player_anim.sprite_frames.has_animation("idle"):
		_player_anim.play("idle")
	if (_is_custom_boss() or not _boss_encounter_active) and is_instance_valid(_enemy_anim) and _enemy_anim.sprite_frames and _enemy_anim.sprite_frames.has_animation("idle"):
		_enemy_anim.play("idle")


func _animate_enemy_attack() -> void:
	if _boss_encounter_active:
		if _stage_level == 12:
			await _animate_stone_golem_attack()
			return
		elif _stage_level == 15:
			await _animate_ice_wizard_attack()
			return
		elif _stage_level == 20:
			await _animate_dragon_fireball_attack()
			return

	var target_position := _enemy_home
	target_position.x -= clampf(_enemy_combatant.global_position.x - _player_combatant.global_position.x - 80.0, 34.0, 70.0)
	var tween := create_tween()
	tween.tween_property(_enemy_combatant, "position", target_position, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.parallel().tween_callback(func():
		if (_is_custom_boss() or not _boss_encounter_active) and is_instance_valid(_enemy_anim) and _enemy_anim.sprite_frames and _enemy_anim.sprite_frames.has_animation("attack"):
			_enemy_anim.play("attack")
	)
	tween.tween_property(_player_combatant, "modulate", Color("FF7777"), 0.08)
	tween.parallel().tween_callback(func():
		if is_instance_valid(_player_anim) and _player_anim.sprite_frames and _player_anim.sprite_frames.has_animation("hit"):
			_player_anim.play("hit")
	)
	tween.tween_interval(0.18)
	tween.tween_property(_enemy_combatant, "position", _enemy_home, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(_player_combatant, "modulate", WHITE, 0.14)
	await tween.finished
	if (_is_custom_boss() or not _boss_encounter_active) and is_instance_valid(_enemy_anim) and _enemy_anim.sprite_frames and _enemy_anim.sprite_frames.has_animation("idle"):
		_enemy_anim.play("idle")
	# Note: Player intentionally remains frozen in the getting hit animation for the 2-second answer review.
	# It transitions back to idle once the reveal timer finishes.


func _animate_stone_golem_attack() -> void:
	# 1. Stone Golem begins attack animation (reaches down and lifts boulder overhead)
	if is_instance_valid(_enemy_anim) and _enemy_anim.sprite_frames and _enemy_anim.sprite_frames.has_animation("attack"):
		_enemy_anim.play("attack")

	# Wait for frame 2->3 when Golem brings the rock forward and throws
	await get_tree().create_timer(0.38).timeout
	if not _battle_active or not is_inside_tree():
		return

	# 2. Spawn Stone Projectile at Golem's throwing position
	var stone_frames_path := "res://assets/characters/stone_golem/projectile/stone_projectile_frames.tres"
	var stone_sprite := AnimatedSprite2D.new()
	if ResourceLoader.exists(stone_frames_path):
		stone_sprite.sprite_frames = load(stone_frames_path)
	stone_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	stone_sprite.play("flight")

	var arena: Node = _enemy_combatant.get_parent()
	arena.add_child(stone_sprite)

	var start_pos := _enemy_combatant.position + Vector2(-60.0, -40.0)
	var end_pos := _player_combatant.position + Vector2(10.0, 5.0)

	stone_sprite.position = start_pos
	stone_sprite.scale = Vector2(0.5, 0.5)

	# Boulder spins and flies across towards player
	var fly_tween := create_tween()
	fly_tween.tween_property(stone_sprite, "scale", Vector2(0.7, 0.7), 0.1)
	fly_tween.parallel().tween_property(stone_sprite, "position", end_pos, 0.32).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await fly_tween.finished

	if not _battle_active or not is_inside_tree():
		if is_instance_valid(stone_sprite):
			stone_sprite.queue_free()
		return

	# 3. Boulder impacts and shatters on player!
	if stone_sprite.sprite_frames and stone_sprite.sprite_frames.has_animation("impact"):
		stone_sprite.play("impact")

	# Player takes hit
	_player_combatant.modulate = Color("FF7777")
	if is_instance_valid(_player_anim) and _player_anim.sprite_frames and _player_anim.sprite_frames.has_animation("hit"):
		_player_anim.play("hit")

	var impact_tween := create_tween()
	impact_tween.tween_property(_player_combatant, "modulate", WHITE, 0.22)
	await get_tree().create_timer(0.38).timeout

	if is_instance_valid(stone_sprite):
		stone_sprite.queue_free()

	# Golem returns to idle
	if is_instance_valid(_enemy_anim) and _enemy_anim.sprite_frames and _enemy_anim.sprite_frames.has_animation("idle"):
		_enemy_anim.play("idle")


func _animate_ice_wizard_attack() -> void:
	# 1. Ice Wizard begins attack animation (charges frost magic in hands)
	if is_instance_valid(_enemy_anim) and _enemy_anim.sprite_frames and _enemy_anim.sprite_frames.has_animation("attack"):
		_enemy_anim.play("attack")

	# Wait for frame 2 when Wizard thrusts arm forward releasing the frost spell
	await get_tree().create_timer(0.24).timeout
	if not _battle_active or not is_inside_tree():
		return

	# 2. Spawn Ice Projectile at Wizard's hand
	var ice_frames_path := "res://assets/characters/ice_wizard/projectile/ice_projectile_frames.tres"
	var ice_sprite := AnimatedSprite2D.new()
	if ResourceLoader.exists(ice_frames_path):
		ice_sprite.sprite_frames = load(ice_frames_path)
	ice_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	ice_sprite.play("flight")

	var arena: Node = _enemy_combatant.get_parent()
	arena.add_child(ice_sprite)

	var start_pos := _enemy_combatant.position + Vector2(-60.0, -20.0)
	var end_pos := _player_combatant.position + Vector2(10.0, -5.0)

	ice_sprite.position = start_pos
	ice_sprite.scale = Vector2(0.6, 0.6)

	# Ice shard speeds across towards player
	var fly_tween := create_tween()
	fly_tween.tween_property(ice_sprite, "scale", Vector2.ONE, 0.1)
	fly_tween.parallel().tween_property(ice_sprite, "position", end_pos, 0.30).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await fly_tween.finished

	if not _battle_active or not is_inside_tree():
		if is_instance_valid(ice_sprite):
			ice_sprite.queue_free()
		return

	# 3. Ice shard shatters on player with frost nova burst!
	if ice_sprite.sprite_frames and ice_sprite.sprite_frames.has_animation("impact"):
		ice_sprite.play("impact")

	# Player takes hit
	_player_combatant.modulate = Color("88DDFF")
	if is_instance_valid(_player_anim) and _player_anim.sprite_frames and _player_anim.sprite_frames.has_animation("hit"):
		_player_anim.play("hit")

	var impact_tween := create_tween()
	impact_tween.tween_property(_player_combatant, "modulate", WHITE, 0.22)
	await get_tree().create_timer(0.38).timeout

	if is_instance_valid(ice_sprite):
		ice_sprite.queue_free()

	# Wizard returns to idle
	if is_instance_valid(_enemy_anim) and _enemy_anim.sprite_frames and _enemy_anim.sprite_frames.has_animation("idle"):
		_enemy_anim.play("idle")


func _animate_dragon_fireball_attack() -> void:
	# 1. Dragon starts attack animation (inhales and breaths flame)
	if is_instance_valid(_enemy_anim) and _enemy_anim.sprite_frames and _enemy_anim.sprite_frames.has_animation("attack"):
		_enemy_anim.play("attack")

	# Small anticipation delay so dragon rears head and flame starts at mouth
	await get_tree().create_timer(0.2).timeout
	if not _battle_active or not is_inside_tree():
		return

	# 2. Spawn Fireball projectile at Dragon's mouth
	var fireball_frames_path := "res://assets/characters/dragon/effects/dragon_fireball_frames.tres"
	var fireball_sprite := AnimatedSprite2D.new()
	if ResourceLoader.exists(fireball_frames_path):
		fireball_sprite.sprite_frames = load(fireball_frames_path)
	fireball_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	fireball_sprite.play("fireball")
	
	var arena: Node = _enemy_combatant.get_parent()
	arena.add_child(fireball_sprite)
	
	var start_pos := _enemy_combatant.position + Vector2(-65.0, -20.0)
	var end_pos := _player_combatant.position + Vector2(10.0, -10.0)
	
	fireball_sprite.position = start_pos
	fireball_sprite.scale = Vector2(0.5, 0.5)
	
	# Fireball flies across towards player
	var fly_tween := create_tween()
	fly_tween.tween_property(fireball_sprite, "scale", Vector2.ONE, 0.12)
	fly_tween.parallel().tween_property(fireball_sprite, "position", end_pos, 0.38).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await fly_tween.finished
	
	if not _battle_active or not is_inside_tree():
		if is_instance_valid(fireball_sprite):
			fireball_sprite.queue_free()
		return
	
	# 3. Fireball impact explosion on player!
	if fireball_sprite.sprite_frames and fireball_sprite.sprite_frames.has_animation("explosion"):
		fireball_sprite.play("explosion")
	
	# Player takes hit
	_player_combatant.modulate = Color("FF7777")
	if is_instance_valid(_player_anim) and _player_anim.sprite_frames and _player_anim.sprite_frames.has_animation("hit"):
		_player_anim.play("hit")
	
	var impact_tween := create_tween()
	impact_tween.tween_property(_player_combatant, "modulate", WHITE, 0.22)
	await get_tree().create_timer(0.38).timeout
	
	if is_instance_valid(fireball_sprite):
		fireball_sprite.queue_free()
	
	# Dragon returns to idle
	if is_instance_valid(_enemy_anim) and _enemy_anim.sprite_frames and _enemy_anim.sprite_frames.has_animation("idle"):
		_enemy_anim.play("idle")


func _defeat_current_enemy() -> void:
	if is_instance_valid(_enemy_anim) and _enemy_anim.sprite_frames and _enemy_anim.sprite_frames.has_animation("defeat"):
		_enemy_anim.play("defeat")
		await get_tree().create_timer(0.65).timeout
	var tween := create_tween()
	tween.tween_property(_enemy_combatant, "scale", Vector2(0.72, 0.72), 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tween.parallel().tween_property(_enemy_combatant, "modulate:a", 0.0, 0.22)
	await tween.finished
	if is_instance_valid(_player_anim) and _player_anim.sprite_frames and _player_anim.sprite_frames.has_animation("idle"):
		_player_anim.play("idle")
	if not _battle_active or not is_inside_tree():
		return
	if _boss_encounter_active:
		_finish_battle(true)
		return
	if _grunt_number >= GRUNTS_PER_STAGE:
		_finish_battle(true)
		return
	_grunt_number += 1
	_enemy_max_hp = int(_stage_enemy_hp.get("grunt_2", 1))
	_enemy_hp = _enemy_max_hp
	_refresh_enemy_combatant()
	_enemy_combatant.position = _enemy_home + Vector2(70, 0)
	_enemy_combatant.scale = Vector2(0.72, 0.72)
	_enemy_combatant.modulate = Color(1, 1, 1, 0)
	_update_enemy_status()
	var spawn_tween := create_tween()
	spawn_tween.tween_property(_enemy_combatant, "position", _enemy_home, 0.26).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	spawn_tween.parallel().tween_property(_enemy_combatant, "scale", Vector2.ONE, 0.26)
	spawn_tween.parallel().tween_property(_enemy_combatant, "modulate:a", 1.0, 0.26)
	await spawn_tween.finished


func _finish_battle(won: bool) -> void:
	_battle_active = false
	_question_locked = true
	_question_timer.stop()
	_question_timer.paused = false
	_time_stop_timer.stop()
	_time_stop_timer.paused = false
	_frenzy_timer.stop()
	_settings_overlay.visible = false
	_countdown_overlay.visible = false
	%SettingsButton.disabled = true
	_timer_label.text = ""
	_result_overlay.visible = true
	%RetryButton.visible = not won
	%ReturnButton.visible = true
	%ReturnButton.text = "Return to Level Map" if won else "Return to Play"
	if won:
		if is_instance_valid(_player_anim) and _player_anim.sprite_frames and _player_anim.sprite_frames.has_animation("idle"):
			_player_anim.play("idle")
		%ResultIcon.text = "⚑"
		%ResultIcon.add_theme_color_override("font_color", JADE)
		%ResultTitle.text = "Game Completed!" if _stage_level == Global.MAX_STAGES else "Stage Clear!"
		%ResultTitle.add_theme_color_override("font_color", INK)
	else:
		if is_instance_valid(_player_anim) and _player_anim.sprite_frames and _player_anim.sprite_frames.has_animation("hit"):
			_player_anim.play("hit")
		%ResultIcon.text = "🛡"
		%ResultIcon.add_theme_color_override("font_color", CRIMSON)
		%ResultTitle.text = "Stage Defeated"
		%ResultTitle.add_theme_color_override("font_color", CRIMSON)
	var stage_score := int(_score_manager.get("score"))
	var prev_highest := Global.get_stage_highest_score(_stage_level)
	var is_new_record := false
	if won:
		is_new_record = Global.record_stage_score(_stage_level, stage_score)
		if _boss_encounter_active and _battle_started_msec > 0:
			Global.record_boss_clear_time(_stage_level, float(Time.get_ticks_msec() - _battle_started_msec) / 1000.0)
	var rewards: Array[String] = []
	if won and Curriculum.is_boss_stage(_stage_level):
		rewards = _evaluate_boss_rewards()
	if won:
		if _stage_level == Global.MAX_STAGES:
			%ResultMessage.text = "Congratulations! You completed all 20 stages. All stages are now available to replay."
		elif Curriculum.is_boss_stage(_stage_level):
			%ResultMessage.text = "You defeated the boss. Great work!"
		else:
			%ResultMessage.text = "You defeated both grunts. Great work!"
		if not rewards.is_empty():
			var reward_names: Array[String] = []
			for power_id in rewards:
				reward_names.append(str(POWERUP_CATALOG.get_definition(power_id).get("name", power_id)))
			%ResultMessage.text += "\nUnlocked: %s" % ", ".join(reward_names)
		if is_new_record:
			if prev_highest == 0:
				%ResultMessage.text += "\nStage Score: %s pts (New Highest Score!)" % _format_score(stage_score)
			else:
				%ResultMessage.text += "\nStage Score: %s pts (New Highest Score! Previous: %s pts)" % [_format_score(stage_score), _format_score(prev_highest)]
		else:
			%ResultMessage.text += "\nStage Score: %s pts (Highest Score: %s pts)" % [_format_score(stage_score), _format_score(prev_highest)]
		%ResultMessage.text += "\nTotal Points: %s pts" % _format_score(Global.get_total_score())
		battle_won.emit(_stage_level)
	else:
		var messages: Array[String] = ["Keep practicing!", "Don't give up!", "Review your vocabulary!", "Almost had it!"]
		%ResultMessage.text = messages.pick_random()
		%ResultMessage.text += "\nFinal Score: %s pts" % _format_score(stage_score)
		if prev_highest > 0:
			%ResultMessage.text += " (Highest Score: %s pts)" % _format_score(prev_highest)
		battle_lost.emit(_stage_level)


func _refresh_powerup_tray() -> void:
	if not is_instance_valid(_power_up_tray):
		return
	for child in _power_up_tray.get_children():
		child.queue_free()
	_power_buttons.clear()
	_power_up_tray.visible = not _equipped_powerups.is_empty()
	for power_id in _equipped_powerups:
		var definition := POWERUP_CATALOG.get_definition(power_id)
		var button := Button.new()
		button.custom_minimum_size = Vector2(0, 56)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.tooltip_text = str(definition.get("description", ""))
		button.focus_mode = Control.FOCUS_NONE

		var hbox := HBoxContainer.new()
		hbox.name = "HBox"
		hbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hbox.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		hbox.alignment = BoxContainer.ALIGNMENT_CENTER
		hbox.add_theme_constant_override("separation", 8)
		button.add_child(hbox)

		var left_spacer := Control.new()
		left_spacer.custom_minimum_size = Vector2(2, 0)
		left_spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hbox.add_child(left_spacer)

		# Circular Power-Up Icon
		var icon_rect := TextureRect.new()
		icon_rect.name = "Icon"
		icon_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		icon_rect.custom_minimum_size = Vector2(38, 38)
		icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		
		var circle_icon_path := "res://ui/assets/powerups/circular/circle_%s.png" % power_id
		var standard_icon_path := "res://ui/assets/powerups/%s.png" % power_id
		if ResourceLoader.exists(circle_icon_path):
			icon_rect.texture = load(circle_icon_path) as Texture2D
		elif ResourceLoader.exists(standard_icon_path):
			icon_rect.texture = load(standard_icon_path) as Texture2D
		hbox.add_child(icon_rect)

		var vbox := VBoxContainer.new()
		vbox.name = "VBox"
		vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		vbox.alignment = BoxContainer.ALIGNMENT_CENTER
		vbox.add_theme_constant_override("separation", 1)
		hbox.add_child(vbox)

		var name_label := Label.new()
		name_label.name = "NameLabel"
		name_label.text = str(definition.get("name", power_id))
		name_label.add_theme_font_size_override("font_size", 13)
		name_label.add_theme_color_override("font_color", INK)
		name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vbox.add_child(name_label)

		var status_label := Label.new()
		status_label.name = "StatusLabel"
		status_label.add_theme_font_size_override("font_size", 11)
		status_label.add_theme_color_override("font_color", SAGE)
		status_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vbox.add_child(status_label)

		button.set_meta("name_label", name_label)
		button.set_meta("status_label", status_label)
		button.set_meta("icon_rect", icon_rect)

		_power_up_tray.add_child(button)
		_power_buttons[power_id] = button
		button.pressed.connect(_on_powerup_pressed.bind(power_id))
	_update_powerup_buttons()


func _update_powerup_buttons() -> void:
	for power_id in _power_buttons:
		var button := _power_buttons[power_id] as Button
		var charges := int(_power_charges.get(power_id, 0))
		var passive: bool = power_id in ["one_above_all", "super_saiyan"]
		var active: bool = false
		if power_id == "frenzy" and _frenzy_active:
			active = true
		elif power_id == "time_stop" and _time_stop_active:
			active = true
		elif power_id == "double_score" and _double_score_armed:
			active = true
		elif power_id == "second_wind" and (_second_wind_armed or _second_wind_retry_available):
			active = true
		elif passive and ((power_id == "super_saiyan" and _super_saiyan_active) or (power_id == "one_above_all" and _one_above_all_active)):
			active = true

		button.disabled = not _battle_active or _question_locked or passive or charges <= 0
		var name_lbl := button.get_meta("name_label", null) as Label
		var status_lbl := button.get_meta("status_label", null) as Label
		var icon_rct := button.get_meta("icon_rect", null) as TextureRect

		if status_lbl:
			if passive:
				status_lbl.text = "PASSIVE" if not active else "PASSIVE ACTIVE"
			elif active:
				status_lbl.text = "ACTIVE"
			elif charges <= 0:
				status_lbl.text = "-- · Used"
			else:
				status_lbl.text = "%d · Ready" % charges

		# Card StyleBox based on state
		if passive or active:
			_style_power_button(button, PALE_GOLD, AMBER_GOLD, INK, AMBER_GOLD.darkened(0.2))
			if icon_rct: icon_rct.modulate = WHITE
		elif charges <= 0:
			_style_power_button(button, DISABLED_BG, Color("A8B8AE"), DISABLED_TEXT, DISABLED_TEXT)
			if icon_rct: icon_rct.modulate = Color(0.65, 0.65, 0.65, 0.8)
		else:
			_style_power_button(button, CARD_BG, INK, INK, SAGE)
			if icon_rct: icon_rct.modulate = WHITE


func _style_power_button(button: Button, bg: Color, border: Color, title_col: Color, status_col: Color) -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = bg
	style.border_color = border
	style.set_border_width_all(2)
	style.set_corner_radius_all(4)
	style.content_margin_left = 6
	style.content_margin_right = 6
	style.content_margin_top = 4
	style.content_margin_bottom = 4
	button.add_theme_stylebox_override("normal", style)
	button.add_theme_stylebox_override("hover", style)
	button.add_theme_stylebox_override("pressed", style)
	button.add_theme_stylebox_override("disabled", style)
	var name_lbl := button.get_meta("name_label", null) as Label
	var status_lbl := button.get_meta("status_label", null) as Label
	if name_lbl: name_lbl.add_theme_color_override("font_color", title_col)
	if status_lbl: status_lbl.add_theme_color_override("font_color", status_col)


func _on_powerup_pressed(power_id: String) -> void:
	if not _battle_active or _question_locked or int(_power_charges.get(power_id, 0)) <= 0:
		return
	_powerups_used = true
	_power_charges[power_id] = int(_power_charges[power_id]) - 1
	if int(_power_charges[power_id]) <= 0:
		_spent_powerups[power_id] = true
	_update_powerup_buttons()
	match power_id:
		"erasure":
			var wrong_buttons: Array[Button] = []
			for child in _answer_grid.get_children():
				var answer_button := child as Button
				if not bool(answer_button.get_meta("is_correct", false)) and answer_button.visible:
					wrong_buttons.append(answer_button)
			if not wrong_buttons.is_empty():
				wrong_buttons.pick_random().visible = false
		"second_wind":
			_second_wind_armed = true
			_feedback_label.text = "Second Wind ready — a mistake will give you another try."
		"double_score":
			_double_score_armed = true
			_feedback_label.text = "Double Score is active for this question."
		"time_stop":
			_time_stop_active = true
			_question_timer.stop()
			_time_stop_timer.paused = false
			_time_stop_timer.start(5.0)
			_feedback_label.text = "Time Stop! Answer quickly while time is frozen."
		"revert":
			for spent_id in POWERUP_CATALOG.REVERTABLE:
				if bool(_spent_powerups.get(spent_id, false)):
					_power_charges[spent_id] = int(_power_charges.get(spent_id, 0)) + 1
					_spent_powerups.erase(spent_id)
			_feedback_label.text = "Revert restored eligible used powers. The Truth is not affected."
		"frenzy":
			_frenzy_active = true
			_frenzy_timer.start(6.0)
			_feedback_label.text = "Frenzy! Score multiplier increased to 1.5×."
		"the_truth":
			_score_manager.invalidate_timed_unlock_challenges()
			await _reveal_with_truth()
			return
		"time_erasure":
			_score_manager.invalidate_timed_unlock_challenges()
			await _use_time_erasure()
			return
	_update_powerup_buttons()


func _reveal_with_truth() -> void:
	_question_locked = true
	_question_timer.stop()
	if _time_stop_active:
		_time_stop_timer.paused = true
	for child in _answer_grid.get_children():
		var button := child as Button
		if bool(button.get_meta("is_correct", false)):
			_set_answer_button_state(button, "correct")
		else:
			_set_answer_button_state(button, "disabled")
	_feedback_label.text = "The Truth: %s — %s" % [_current_question.get("Mandarin", ""), _current_question.get("English", "")]
	_feedback_label.add_theme_color_override("font_color", JADE_DARK)
	_score_manager.record_correct_answer(QUESTION_SECONDS, _active_score_multiplier())
	_enemy_hp = maxi(0, _enemy_hp - 1)
	_update_enemy_status()
	await _animate_player_attack()
	if not _battle_active or not is_inside_tree():
		return
	if _enemy_hp <= 0:
		await _defeat_current_enemy()
		if not _battle_active or not is_inside_tree():
			return
	await get_tree().create_timer(1.2).timeout
	if not _battle_active or not is_inside_tree():
		return
	_resume_time_stop_after_feedback()
	_show_question()


func _use_time_erasure() -> void:
	_question_locked = true
	_question_timer.stop()
	if _time_stop_active:
		_time_stop_timer.paused = true
	for child in _answer_grid.get_children():
		_set_answer_button_state(child as Button, "disabled")
	_feedback_label.text = "Time Erasure! Skipping 3 questions & taking 3 enemy hearts!"
	_feedback_label.add_theme_color_override("font_color", JADE_DARK)
	for index in range(3):
		if not _battle_active or not is_inside_tree():
			return
		if index > 0:
			_current_question = _draw_question()
			_question_number += 1
		_score_manager.record_correct_answer(QUESTION_SECONDS, _active_score_multiplier())
		_enemy_hp = maxi(0, _enemy_hp - 1)
		_update_enemy_status()
		await _animate_player_attack()
		if not _battle_active or not is_inside_tree():
			return
		if _enemy_hp <= 0:
			await _defeat_current_enemy()
			if not _battle_active or not is_inside_tree():
				return
		if index < 2:
			await get_tree().create_timer(0.12).timeout
	_resume_time_stop_after_feedback()
	_show_question()


func _active_score_multiplier() -> float:
	if _double_score_armed:
		_double_score_armed = false
		return 2.0
	if _frenzy_active or _super_saiyan_active:
		return 1.5
	return 1.0


func _on_time_stop_timeout() -> void:
	_time_stop_active = false
	_time_stop_timer.paused = false
	if _battle_active and not _question_locked:
		_question_timer.start(QUESTION_SECONDS)
		_timer_label.text = "Time: %.1f s" % QUESTION_SECONDS
	_feedback_label.text = "Time Stop ended. The normal question timer has resumed."
	_update_powerup_buttons()


func _on_frenzy_timeout() -> void:
	_frenzy_active = false
	_update_powerup_buttons()


func _evaluate_boss_rewards() -> Array[String]:
	var score := int(_score_manager.score)
	var no_powerups_used := not _powerups_used and not _one_above_all_active and not _super_saiyan_active
	var rewards: Array[String] = []
	match _stage_level:
		3:
			_add_power_reward("erasure", rewards)
		6:
			_add_power_reward("second_wind", rewards)
		9:
			_add_power_reward("double_score", rewards)
		12:
			if _score_manager.met_fast_answer_challenge():
				_add_power_reward("time_stop", rewards)
			_add_power_reward("revert", rewards)
		15:
			_add_power_reward("frenzy", rewards)
			if no_powerups_used:
				_add_power_reward("the_truth", rewards)
		18:
			if _has_all_powers_before("one_above_all"):
				_add_power_reward("one_above_all", rewards)
			if score >= 20000:
				_add_power_reward("time_erasure", rewards)
		20:
			if _has_all_powers_before("super_saiyan") and no_powerups_used and score >= 30000 and _score_manager.met_under_five_seconds_challenge():
				_add_power_reward("super_saiyan", rewards)
	return rewards


func _has_all_powers_before(power_id: String) -> bool:
	var end_index := POWERUP_CATALOG.POWER_ORDER.find(power_id)
	for index in range(end_index):
		if not Global.unlocked_powerups.has(POWERUP_CATALOG.POWER_ORDER[index]):
			return false
	return end_index >= 0


func _add_power_reward(power_id: String, rewards: Array[String]) -> void:
	if Global.unlocked_powerups.has(power_id):
		return
	Global.unlock_powerup(power_id)
	rewards.append(power_id)


func _on_score_changed(current_score: int, current_streak: int, current_multiplier: float, _awarded: int) -> void:
	var streak_text := "  ·  Streak %d" % current_streak if current_streak > 0 else ""
	var active_multiplier := maxf(current_multiplier, 2.0 if _double_score_armed else (1.5 if _frenzy_active or _super_saiyan_active else 1.0))
	%ScoreLabel.text = "Score: %s  ·  %.2f×%s" % [_format_score(current_score), active_multiplier, streak_text]
	_update_powerup_buttons()


func _format_score(value: int) -> String:
	var digits := str(maxi(value, 0))
	var groups: Array[String] = []
	while digits.length() > 3:
		groups.push_front(digits.substr(digits.length() - 3, 3))
		digits = digits.substr(0, digits.length() - 3)
	groups.push_front(digits)
	return ",".join(groups)


func _on_retry_pressed() -> void:
	start_stage(_stage_level, _stage_vocabulary)


func _on_settings_pressed() -> void:
	if not _battle_active or _question_locked:
		return
	_question_timer.paused = true
	_settings_overlay.visible = true
	%SettingsButton.disabled = true


func _on_resume_pressed() -> void:
	_settings_overlay.visible = false
	_question_timer.paused = false
	%SettingsButton.disabled = false


func _on_return_pressed() -> void:
	_question_timer.stop()
	_question_timer.paused = false
	_time_stop_timer.stop()
	_time_stop_timer.paused = false
	_frenzy_timer.stop()
	_time_stop_active = false
	_frenzy_active = false
	_battle_active = false
	_settings_overlay.visible = false
	_countdown_overlay.visible = false
	return_requested.emit()


func _update_player_hp() -> void:
	if _player_hp_bars.size() != _player_max_hp:
		_configure_player_hp_display(_player_max_hp)
	for index in range(_player_hp_bars.size()):
		_player_hp_bars[index].value = 1.0 if index < _player_hp else 0.0
	if _super_saiyan_active:
		%PlayerHeading.text = "PLAYER · SUPER SAIYAN"
		%PlayerHeading.add_theme_color_override("font_color", AMBER_GOLD)
	else:
		%PlayerHeading.text = "PLAYER HP"
		%PlayerHeading.add_theme_color_override("font_color", SAGE)


func _configure_player_hp_display(max_hp: int) -> void:
	_player_max_hp = maxi(1, max_hp)
	if not is_instance_valid(_player_hp_container):
		return
	for child in _player_hp_container.get_children():
		child.free()
	_player_hp_bars.clear()
	var bar_width := maxf(22.0, 160.0 / float(_player_max_hp))
	for index in range(_player_max_hp):
		var hp_bar := ProgressBar.new()
		hp_bar.custom_minimum_size = Vector2(bar_width, 16)
		hp_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hp_bar.max_value = 1.0
		hp_bar.value = 1.0
		hp_bar.show_percentage = false
		hp_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var fill_color := AMBER_GOLD if index >= 3 else JADE
		hp_bar.add_theme_stylebox_override("background", _flat_card_style(Color("1C2621"), INK, 2, 2))
		hp_bar.add_theme_stylebox_override("fill", _flat_card_style(fill_color, INK, 2, 2))
		_player_hp_container.add_child(hp_bar)
		_player_hp_bars.append(hp_bar)


func _update_enemy_status() -> void:
	if _boss_encounter_active:
		_enemy_label.text = "👑 FINAL BOSS" if _stage_level == Global.MAX_STAGES else "👑 BOSS"
	else:
		_enemy_label.text = "⚔ Grunt %d / %d" % [_grunt_number, GRUNTS_PER_STAGE]
	_enemy_hp_bar.max_value = _enemy_max_hp
	_enemy_hp_bar.value = _enemy_hp
	_enemy_hp_label.text = "%d / %d HP" % [_enemy_hp, _enemy_max_hp]


func _create_placeholder_combatants() -> void:
	if is_instance_valid(_player_sprite):
		_player_sprite.visible = false
	_refresh_player_character()
	_refresh_enemy_combatant()
	_boss_crown.position = Vector2(0, -77)
	%PlayerNameLabel.text = "PLAYER"
	%EnemyNameLabel.text = "BOSS" if _boss_encounter_active else "GRUNT"


func _refresh_player_character() -> void:
	if not is_instance_valid(_player_anim):
		return
	var gender := Global.selected_character.to_lower() if not Global.selected_character.is_empty() else "male"
	if gender != "male" and gender != "female":
		gender = "male"
	var frames_path := "res://assets/characters/%s/%s_frames.tres" % [gender, gender]
	if ResourceLoader.exists(frames_path):
		_player_anim.sprite_frames = load(frames_path)
	_player_anim.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if is_instance_valid(_player_sprite):
		_player_sprite.visible = false
	_player_anim.visible = true
	if _player_anim.sprite_frames and _player_anim.sprite_frames.has_animation("idle"):
		_player_anim.play("idle")


func _get_boss_frames_path(stage: int) -> String:
	match stage:
		3: return "res://assets/characters/boss_knight/boss_knight_frames.tres"
		6: return "res://assets/characters/pumpkin_boss/pumpkin_boss_frames.tres"
		9: return "res://assets/characters/mummified_boss/mummified_boss_frames.tres"
		12: return "res://assets/characters/stone_golem/stone_golem_frames.tres"
		15: return "res://assets/characters/ice_wizard/ice_wizard_frames.tres"
		18: return "res://assets/characters/dark_knight/dark_knight_frames.tres"
		20: return "res://assets/characters/dragon/dragon_frames.tres"
		_: return ""


func _get_boss_name(stage: int) -> String:
	match stage:
		3: return "HUGE KNIGHT"
		6: return "PUMPKIN JACK"
		9: return "MUMMIFIED KING"
		12: return "STONE GOLEM"
		15: return "ICE WIZARD"
		18: return "DARK KNIGHT"
		20: return "RED DRAGON"
		_: return "BOSS"


func _is_custom_boss() -> bool:
	return _boss_encounter_active and not _get_boss_frames_path(_stage_level).is_empty()


func _refresh_enemy_combatant() -> void:
	if _boss_encounter_active:
		if _is_custom_boss():
			if is_instance_valid(_enemy_sprite):
				_enemy_sprite.visible = false
			if is_instance_valid(_enemy_anim):
				var boss_frames_path := _get_boss_frames_path(_stage_level)
				if ResourceLoader.exists(boss_frames_path):
					_enemy_anim.sprite_frames = load(boss_frames_path)
				_enemy_anim.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
				_enemy_anim.visible = true
				_enemy_anim.modulate = WHITE
				if _enemy_anim.sprite_frames and _enemy_anim.sprite_frames.has_animation("idle"):
					_enemy_anim.play("idle")
			_boss_crown.visible = false
			%EnemyNameLabel.text = _get_boss_name(_stage_level)
		else:
			if is_instance_valid(_enemy_anim):
				_enemy_anim.visible = false
			if is_instance_valid(_enemy_sprite):
				_enemy_sprite.visible = true
				_enemy_sprite.texture = _create_pixel_enemy()
				_enemy_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
				_enemy_sprite.modulate = Color("D9C2FF")
			_boss_crown.visible = true
			%EnemyNameLabel.text = "BOSS"
	else:
		if is_instance_valid(_enemy_sprite):
			_enemy_sprite.visible = false
		if is_instance_valid(_enemy_anim):
			var grunt_frames_path := "res://assets/characters/grunt/grunt_frames.tres"
			if ResourceLoader.exists(grunt_frames_path):
				_enemy_anim.sprite_frames = load(grunt_frames_path)
			_enemy_anim.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			_enemy_anim.visible = true
			_enemy_anim.modulate = WHITE
			if _enemy_anim.sprite_frames and _enemy_anim.sprite_frames.has_animation("idle"):
				_enemy_anim.play("idle")
		_boss_crown.visible = false
		%EnemyNameLabel.text = "GRUNT"


func _create_pixel_enemy() -> Texture2D:
	var image := Image.create(96, 128, false, Image.FORMAT_RGBA8)
	image.fill(Color(0, 0, 0, 0))
	var skin := Color("F0BF91")
	var primary := Color("9D5745")
	var shadow := Color("6F3B35")
	image.fill_rect(Rect2i(33, 8, 30, 29), skin)
	image.fill_rect(Rect2i(27, 39, 42, 42), primary)
	image.fill_rect(Rect2i(21, 46, 9, 31), shadow)
	image.fill_rect(Rect2i(66, 46, 9, 31), shadow)
	image.fill_rect(Rect2i(31, 80, 14, 35), shadow)
	image.fill_rect(Rect2i(51, 80, 14, 35), shadow)
	image.fill_rect(Rect2i(25, 114, 23, 7), INK)
	image.fill_rect(Rect2i(48, 114, 23, 7), INK)
	image.fill_rect(Rect2i(27, 7, 8, 12), Color("E3B84F"))
	image.fill_rect(Rect2i(61, 7, 8, 12), Color("E3B84F"))
	image.fill_rect(Rect2i(38, 19, 6, 6), Color("F8D66D"))
	image.fill_rect(Rect2i(53, 19, 6, 6), Color("F8D66D"))
	return ImageTexture.create_from_image(image)


func _layout_combatants(force_reset: bool = false) -> void:
	var arena_size := _battle_arena.size
	var viewport_size := get_viewport_rect().size
	if arena_size.x <= 0.0:
		arena_size.x = viewport_size.x
	if arena_size.y <= 0.0:
		arena_size.y = maxf(360.0, viewport_size.y - 586.0)
	if arena_size.x <= 0.0 or arena_size.y <= 0.0:
		return
	var arena_width := arena_size.x
	_player_home = Vector2(clampf(arena_width * 0.27, 72.0, arena_width * 0.42), arena_size.y * 0.57)
	var enemy_y := arena_size.y * 0.57
	if _boss_encounter_active:
		enemy_y -= 58.0 * (BOSS_SCALE.y - 1.0)
	_enemy_home = Vector2(clampf(arena_width * 0.73, arena_width * 0.58, arena_width - 72.0), enemy_y)
	if not _battle_active or force_reset:
		_player_combatant.position = _player_home
		_enemy_combatant.position = _enemy_home
	_player_attack_marker.position = Vector2(47, -8)
	_enemy_attack_marker.position = Vector2(-47, -8)


func _apply_theme() -> void:
	%BattleBackground.color = Color("F6F4EB")
	_update_scenery_background(_stage_level)

	if has_node("%TopStatusZone"):
		%TopStatusZone.add_theme_stylebox_override("panel", _flat_card_style(CARD_BG, INK, 2, 0))
	if has_node("%QuizZone"):
		%QuizZone.add_theme_stylebox_override("panel", _flat_card_style(PARCHMENT, INK, 0, 0))

	%QuestionCard.add_theme_stylebox_override("panel", _flat_card_style(CARD_BG, INK, 2, 6))
	%ResultCard.add_theme_stylebox_override("panel", _flat_card_style(CARD_BG, INK, 3, 8))
	%SettingsCard.add_theme_stylebox_override("panel", _flat_card_style(CARD_BG, INK, 2, 6))

	# Labels
	%StageLabel.add_theme_color_override("font_color", SAGE)
	%StageLabel.add_theme_font_size_override("font_size", 14)

	%ScoreLabel.add_theme_color_override("font_color", SAGE)
	%ScoreLabel.add_theme_font_size_override("font_size", 13)

	%EnemyLabel.add_theme_color_override("font_color", INK)
	%EnemyLabel.add_theme_font_size_override("font_size", 13)

	%EnemyHPLabel.add_theme_color_override("font_color", INK)
	%EnemyHPLabel.add_theme_font_size_override("font_size", 13)

	%PlayerHeading.add_theme_color_override("font_color", SAGE)
	%PlayerHeading.add_theme_font_size_override("font_size", 13)

	%QuestionLabel.add_theme_color_override("font_color", SAGE)
	%QuestionLabel.add_theme_font_size_override("font_size", 14)

	%HanziLabel.add_theme_color_override("font_color", INK)
	%HanziLabel.add_theme_font_size_override("font_size", 52)

	%PinyinLabel.add_theme_color_override("font_color", INK)
	%PinyinLabel.add_theme_font_size_override("font_size", 24)

	%FeedbackLabel.add_theme_color_override("font_color", INK)
	%FeedbackLabel.add_theme_font_size_override("font_size", 15)

	%TimerLabel.add_theme_color_override("font_color", INK)
	%TimerLabel.add_theme_font_size_override("font_size", 14)

	%ResultIcon.add_theme_font_size_override("font_size", 44)
	%ResultTitle.add_theme_font_size_override("font_size", 30)
	%ResultMessage.add_theme_color_override("font_color", INK)
	%ResultMessage.add_theme_font_size_override("font_size", 17)

	%SettingsTitle.add_theme_color_override("font_color", INK)
	%SettingsTitle.add_theme_font_size_override("font_size", 26)

	%CountdownLabel.add_theme_color_override("font_color", WHITE)
	%CountdownLabel.add_theme_font_size_override("font_size", 96)

	# Combatant badges
	var pill_style := _pill_label_style()
	%PlayerNameLabel.add_theme_stylebox_override("normal", pill_style)
	%PlayerNameLabel.add_theme_color_override("font_color", INK)
	%PlayerNameLabel.add_theme_font_size_override("font_size", 13)

	%EnemyNameLabel.add_theme_stylebox_override("normal", pill_style)
	%EnemyNameLabel.add_theme_color_override("font_color", INK)
	%EnemyNameLabel.add_theme_font_size_override("font_size", 13)

	# HP and Timer Bars
	%EnemyHPBar.add_theme_stylebox_override("background", _flat_card_style(Color("1C2621"), Color("1C2621"), 0, 3))
	%EnemyHPBar.add_theme_stylebox_override("fill", _flat_card_style(CRIMSON, CRIMSON, 0, 3))

	%TimerBar.add_theme_stylebox_override("background", _flat_card_style(Color("1C2621"), Color("1C2621"), 0, 2))
	%TimerBar.add_theme_stylebox_override("fill", _flat_card_style(AMBER_GOLD, AMBER_GOLD, 0, 2))

	# Settings Button (44x44 square rounded button)
	%SettingsButton.custom_minimum_size = Vector2(44, 44)
	%SettingsButton.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	%SettingsButton.add_theme_font_size_override("font_size", 22)
	%SettingsButton.add_theme_color_override("font_color", INK)
	%SettingsButton.add_theme_color_override("font_hover_color", INK)
	%SettingsButton.add_theme_color_override("font_pressed_color", INK)
	%SettingsButton.add_theme_stylebox_override("normal", _flat_card_style(CARD_BG, INK, 2, 4))
	%SettingsButton.add_theme_stylebox_override("hover", _flat_card_style(Color("F3F7F4"), JADE_DARK, 2, 4))
	%SettingsButton.add_theme_stylebox_override("pressed", _flat_card_style(Color("E5EEE8"), JADE_DARK, 2, 4))
	%SettingsButton.add_theme_stylebox_override("disabled", _flat_card_style(DISABLED_BG, MUTED_BORDER, 2, 4))

	# Overlay Buttons
	_apply_action_button(%RetryButton, JADE, WHITE)
	_apply_action_button(%ReturnButton, BAMBOO, INK)
	_apply_action_button(%ResumeButton, JADE, WHITE)
	_apply_action_button(%SettingsRetryButton, BAMBOO, INK)
	_apply_action_button(%SettingsExitButton, Color("EDE4CE"), INK)
	_set_fixed_button_width(%RetryButton, 280)
	_set_fixed_button_width(%ReturnButton, 280)

	for answer: Button in _answer_grid.get_children():
		answer.custom_minimum_size = Vector2(0, 60)
		answer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		answer.add_theme_font_size_override("font_size", 17)
		_set_answer_button_state(answer, "normal")


func get_scenery_for_stage(stage_level: int) -> String:
	if stage_level <= 3:
		return "meadow_village"
	elif stage_level <= 6:
		return "autumn_farm"
	elif stage_level <= 9:
		return "beach_oasis"
	elif stage_level <= 12:
		return "market_town"
	elif stage_level <= 15:
		return "snow_highlands"
	else:
		return "dragon_citadel"


func _update_scenery_background(stage_level: int) -> void:
	if not is_instance_valid(_arena_scenery):
		return
	var scenery_key := get_scenery_for_stage(stage_level)
	var path: String = SCENERY_MAP.get(scenery_key, "")
	if not path.is_empty():
		if ResourceLoader.exists(path):
			_arena_scenery.texture = load(path) as Texture2D
		else:
			var global_path := ProjectSettings.globalize_path(path)
			if FileAccess.file_exists(path) or FileAccess.file_exists(global_path):
				var img := Image.load_from_file(global_path)
				if img != null and not img.is_empty():
					_arena_scenery.texture = ImageTexture.create_from_image(img)


func _set_answer_button_state(button: Button, state: String) -> void:
	var original_text := str(button.get_meta("original_text", button.text))
	button.set_meta("original_text", original_text)
	match state:
		"normal":
			button.text = original_text
			button.disabled = false
			button.add_theme_color_override("font_color", INK)
			button.add_theme_color_override("font_hover_color", INK)
			button.add_theme_color_override("font_pressed_color", INK)
			button.add_theme_color_override("font_disabled_color", INK)
			button.add_theme_stylebox_override("normal", _flat_card_style(CARD_BG, INK, 2, 4))
			button.add_theme_stylebox_override("hover", _flat_card_style(Color("F3F7F4"), JADE_DARK, 2, 4))
			button.add_theme_stylebox_override("pressed", _flat_card_style(Color("E5EEE8"), JADE_DARK, 2, 4))
			button.add_theme_stylebox_override("disabled", _flat_card_style(DISABLED_BG, MUTED_BORDER, 2, 4))
		"correct":
			button.text = "%s  ✓" % original_text
			button.disabled = true
			button.add_theme_color_override("font_disabled_color", JADE_DARK)
			var correct_style := _flat_card_style(PALE_JADE, JADE, 2, 4)
			button.add_theme_stylebox_override("normal", correct_style)
			button.add_theme_stylebox_override("disabled", correct_style)
		"wrong":
			button.text = "%s  ✕" % original_text
			button.disabled = true
			button.add_theme_color_override("font_disabled_color", CRIMSON)
			var wrong_style := _flat_card_style(PALE_CRIMSON, CRIMSON, 2, 4)
			button.add_theme_stylebox_override("normal", wrong_style)
			button.add_theme_stylebox_override("disabled", wrong_style)
		"disabled":
			button.text = original_text
			button.disabled = true
			button.add_theme_color_override("font_disabled_color", DISABLED_TEXT)
			var dis_style := _flat_card_style(DISABLED_BG, Color("A8B8AE"), 1, 4)
			button.add_theme_stylebox_override("normal", dis_style)
			button.add_theme_stylebox_override("disabled", dis_style)


func _flat_card_style(bg: Color, border: Color, border_width: int = 2, radius: int = 4) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = bg
	style.border_color = border
	style.set_border_width_all(border_width)
	style.set_corner_radius_all(radius)
	return style


func _pill_label_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = CARD_BG
	style.border_color = INK
	style.set_border_width_all(2)
	style.set_corner_radius_all(10)
	style.content_margin_left = 12
	style.content_margin_right = 12
	style.content_margin_top = 2
	style.content_margin_bottom = 2
	return style


func _apply_action_button(button: Button, background: Color, foreground: Color) -> void:
	button.custom_minimum_size = Vector2(0, 52)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.add_theme_font_size_override("font_size", 17)
	button.add_theme_color_override("font_color", foreground)
	button.add_theme_color_override("font_hover_color", foreground)
	button.add_theme_color_override("font_pressed_color", foreground)
	button.add_theme_color_override("font_disabled_color", DISABLED_TEXT)
	var border := INK
	button.add_theme_stylebox_override("normal", _flat_card_style(background, border, 2, 4))
	button.add_theme_stylebox_override("hover", _flat_card_style(background.lightened(0.08), border, 2, 4))
	button.add_theme_stylebox_override("pressed", _flat_card_style(background.darkened(0.08), border, 2, 4))
	button.add_theme_stylebox_override("disabled", _flat_card_style(DISABLED_BG, border, 2, 4))


func _set_fixed_button_width(button: Button, width: float) -> void:
	button.custom_minimum_size = Vector2(width, button.custom_minimum_size.y)
	button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
