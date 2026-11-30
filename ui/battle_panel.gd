class_name BattlePanel
extends Control
## Reusable category-driven battle panel for the full 20-stage campaign.

signal battle_won(stage_level: int)
signal battle_lost(stage_level: int)
signal return_requested
signal auto_play_stop_requested

const PLAYER_MAX_HP := 3
const GRUNTS_PER_STAGE := 2
const BOSS_SCALE := Vector2(1.32, 1.32)
const QUESTION_SECONDS := 10.0
const TIME_STOP_SECONDS := 7.0
const FRENZY_SECONDS := 9.0
const WRONG_ANSWER_REVEAL_SECONDS := 2.0
const PLAYER_ART := preload("res://ui/player_art.gd")
const SCORE_MANAGER_SCRIPT := preload("res://combat/score_manager.gd")
const POWERUP_CATALOG := preload("res://combat/powerup_catalog.gd")
const POWERUP_VFX_SCRIPT := preload("res://combat/powerup_vfx.gd")
const TUTORIAL_GUIDE_SCRIPT := preload("res://ui/tutorial_guide.gd")
const FONT_PIXEL_BOLD: Font = preload("res://assets/fonts/font_pixel_bold.tres")
const FONT_PIXEL_REGULAR: Font = preload("res://assets/fonts/font_pixel_regular.tres")
const FONT_HANZI: Font = preload("res://assets/fonts/font_hanzi.tres")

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
const JADE_BORDER := Color("1D5940")
const JADE_SHADOW := Color("133D2B")

const SCENERY_MAP := {
	"meadow_village": "res://ui/assets/backgrounds/meadow_village.png",
	"autumn_farm": "res://ui/assets/backgrounds/autumn_farm.png",
	"beach_oasis": "res://ui/assets/backgrounds/beach_oasis.png",
	"market_town": "res://ui/assets/backgrounds/market_town.png",
	"snow_highlands": "res://ui/assets/backgrounds/snow_highlands.png",
	"dragon_citadel": "res://ui/assets/backgrounds/dragon_citadel.png",
	"celestial_sanctum": "res://ui/assets/backgrounds/celestial_sanctum.png",
}

var _stage_vocabulary: Array[Dictionary] = []
var _question_deck: Array[Dictionary] = []
var _deck_index := 0
var _previous_word_id := ""
var _current_question: Dictionary = {}
var _question_number := 0
var _combo_streak: int = 0
var _milestones_hit: Array[int] = []
var _question_mode: String = "normal"
var _audio_replay_btn: Button = null
var _milestone_reshuffle_modal: Control = null
var _stage_level := 1
var _player_hp := PLAYER_MAX_HP
var auto_play_enabled := false
var _auto_play_elapsed: float = 0.0
var _auto_play_next_delay: float = 1.25
var _auto_play_used_power := false
var _auto_play_result_timer: float = 0.0
var _auto_play_dialog_timer: float = 0.0
var _auto_play_stop_btn: Button = null
var _auto_play_milestone_modal: Control = null
var _auto_play_milestone_swap_btn: Button = null
var _auto_play_milestone_resume_btn: Button = null
var _auto_play_milestone_timer: float = 0.0
var _auto_play_milestone_swapped := false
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
var _powerups_used_count: int = 0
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
var _tutorial_guide: Control = null
var _powerup_vfx: Node = null
var _score_hud_badge: PanelContainer = null
var _score_hud_icon: TextureRect = null
var _score_hud_pulse_tween: Tween = null
var _revert_animating := false
var _battle_music_slider: HSlider = null
var _battle_sfx_slider: HSlider = null
var _battle_mute_music_chk: CheckButton = null
var _battle_mute_sfx_chk: CheckButton = null
var _mistake_words: Array[Dictionary] = []
var _mistake_word_ids: Dictionary = {}
var _mistake_review_box: VBoxContainer = null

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
var _player_heart_icons: Array[TextureRect] = []
var _player_prev_hp := -1
@onready var _enemy_label: Label = %EnemyLabel
@onready var _score_label: Label = %ScoreLabel
@onready var _enemy_hp_bar: ProgressBar = %EnemyHPBar
@onready var _enemy_hp_label: Label = %EnemyHPLabel
var _enemy_tex_hp_bar: TextureProgressBar = null
var _enemy_hp_tween: Tween = null
var _enemy_label_icon: TextureRect = null
var _boss_crown_sprite: Sprite2D = null
var _ui_icon_cache: Dictionary = {}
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
	_tutorial_guide = TUTORIAL_GUIDE_SCRIPT.new()
	_tutorial_guide.name = "BattleTutorialGuide"
	_tutorial_guide.tutorial_dismissed.connect(_on_battle_tutorial_dismissed)
	add_child(_tutorial_guide)
	var preferences := ConfigFile.new()
	preferences.load("user://preferences.cfg")
	_auto_pronunciation = bool(preferences.get_value("study", "auto_play", false))
	_boss_crown.polygon = PackedVector2Array([
		Vector2(-27, 12), Vector2(-27, -9), Vector2(-15, 1), Vector2(-5, -15),
		Vector2(5, 1), Vector2(17, -12), Vector2(27, -2), Vector2(27, 12),
		Vector2(19, 19), Vector2(-19, 19),
	])
	_boss_crown.color = Color(0, 0, 0, 0)
	_boss_crown.visible = false
	var crown_tex := _load_ui_icon("icon_boss_crown")
	if crown_tex != null:
		_boss_crown_sprite = Sprite2D.new()
		_boss_crown_sprite.texture = crown_tex
		_boss_crown_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_boss_crown_sprite.scale = Vector2(0.08, 0.08)
		_boss_crown.add_child(_boss_crown_sprite)
	_setup_custom_enemy_hud()
	_setup_battle_pause_audio_controls()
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
	_powerup_vfx = POWERUP_VFX_SCRIPT.new()
	_powerup_vfx.name = "PowerupVFXController"
	add_child(_powerup_vfx)
	_powerup_vfx.setup(self, _battle_arena, _player_combatant, _enemy_combatant, _power_up_tray)
	_result_overlay.z_index = 60
	_settings_overlay.z_index = 60
	_countdown_overlay.z_index = 60
	_update_player_hp()
	_result_overlay.visible = false


func _process(delta: float) -> void:
	if _battle_active and _time_stop_active:
		_timer_label.text = "Time Stop: %.1f s" % _time_stop_timer.time_left
		_timer_bar.max_value = TIME_STOP_SECONDS
		_timer_bar.value = _time_stop_timer.time_left
	elif _battle_active and not _question_timer.is_stopped():
		_timer_label.text = "Time: %.1f s" % _question_timer.time_left
		_timer_bar.max_value = QUESTION_SECONDS
		_timer_bar.value = _question_timer.time_left
	if auto_play_enabled and visible:
		_tick_auto_play(delta)


func set_auto_play_enabled(enabled: bool) -> void:
	auto_play_enabled = enabled
	_auto_play_elapsed = 0.0
	_auto_play_result_timer = 0.0
	_auto_play_dialog_timer = 0.0
	_auto_play_used_power = false
	_auto_play_next_delay = randf_range(0.95, 1.65)
	if enabled and not is_instance_valid(_auto_play_stop_btn):
		_auto_play_stop_btn = Button.new()
		_auto_play_stop_btn.name = "BattleStopAutoDemoBtn"
		_auto_play_stop_btn.text = "■ STOP DEMO"
		_auto_play_stop_btn.anchor_left = 0.5
		_auto_play_stop_btn.anchor_right = 0.5
		_auto_play_stop_btn.anchor_top = 0.0
		_auto_play_stop_btn.anchor_bottom = 0.0
		_auto_play_stop_btn.offset_left = -74.0
		_auto_play_stop_btn.offset_right = 74.0
		var top_safe := _get_top_safe_margin()
		_auto_play_stop_btn.offset_top = top_safe + 2.0
		_auto_play_stop_btn.offset_bottom = top_safe + 38.0
		_auto_play_stop_btn.z_index = 90
		_apply_pixel_button_theme(_auto_play_stop_btn, CRIMSON, Color("6B1E1E"), Color("3E1010"), 13, WHITE, Vector2(148, 36))
		_auto_play_stop_btn.pressed.connect(func() -> void:
			set_auto_play_enabled(false)
			auto_play_stop_requested.emit()
		)
		add_child(_auto_play_stop_btn)
	if is_instance_valid(_auto_play_stop_btn):
		_auto_play_stop_btn.visible = enabled


func _tick_auto_play(delta: float) -> void:
	# 1. Handle Milestone Card-Flip Reshuffle modal (Stage 21 Sovereign Raid)
	if is_instance_valid(_auto_play_milestone_modal) and _auto_play_milestone_modal.visible:
		_auto_play_milestone_timer += delta
		if not _auto_play_milestone_swapped and _auto_play_milestone_timer >= 0.85:
			_auto_play_milestone_swapped = true
			if is_instance_valid(_auto_play_milestone_swap_btn) and not _auto_play_milestone_swap_btn.disabled:
				_auto_play_milestone_swap_btn.pressed.emit()
		elif _auto_play_milestone_swapped and _auto_play_milestone_timer >= 1.75:
			if is_instance_valid(_auto_play_milestone_resume_btn):
				_auto_play_milestone_resume_btn.pressed.emit()
			_auto_play_milestone_modal = null
			_auto_play_milestone_swap_btn = null
			_auto_play_milestone_resume_btn = null
			_auto_play_milestone_timer = 0.0
			_auto_play_milestone_swapped = false
		return

	# 2. Handle pre-battle or mid-battle Tutorial / Dialogue overlay
	if is_instance_valid(_tutorial_guide) and _tutorial_guide.visible:
		_auto_play_dialog_timer += delta
		if _auto_play_dialog_timer >= 1.15:
			_auto_play_dialog_timer = 0.0
			if _tutorial_guide.has_method("_on_next_pressed"):
				_tutorial_guide.call("_on_next_pressed")
			else:
				_tutorial_guide.visible = false
		return
	_auto_play_dialog_timer = 0.0

	# 3. Handle Result Overlay (Victory / Defeat -> return to Map after brief celebration)
	if is_instance_valid(_result_overlay) and _result_overlay.visible:
		_auto_play_result_timer += delta
		if _auto_play_result_timer >= 1.45:
			_auto_play_result_timer = 0.0
			if has_node("%ReturnButton") and not %ReturnButton.disabled:
				%ReturnButton.pressed.emit()
		return
	_auto_play_result_timer = 0.0

	# 4. Active Quiz Turn — natural human thinking, Battle Power usage & occasional safe mistake
	if not _battle_active or _question_locked:
		_auto_play_elapsed = 0.0
		_auto_play_used_power = false
		return

	_auto_play_elapsed += delta

	# Trigger an equipped active Battle Power naturally (~30% chance per question when ready)
	if not _auto_play_used_power and _auto_play_elapsed >= 0.45:
		_auto_play_used_power = true
		if randf() < 0.30:
			var ready_powers: Array[Button] = []
			for pid in _power_buttons:
				var pbtn := _power_buttons[pid] as Button
				if is_instance_valid(pbtn) and not pbtn.disabled:
					ready_powers.append(pbtn)
			if not ready_powers.is_empty():
				var chosen_power: Button = ready_powers[randi() % ready_powers.size()]
				chosen_power.pressed.emit()

	if _auto_play_elapsed < _auto_play_next_delay:
		return

	var correct_btn: Button = null
	var wrong_btns: Array[Button] = []
	for child in _answer_grid.get_children():
		var btn := child as Button
		if not is_instance_valid(btn) or btn.disabled or not btn.visible:
			continue
		if bool(btn.get_meta("is_correct", false)):
			correct_btn = btn
		else:
			wrong_btns.append(btn)

	if correct_btn == null:
		return

	# Realistic human-like play: ~13% chance to make a mistake ONLY when HP >= 2 so the player always wins
	var mistake_chance := 0.10 if _stage_level == 21 else 0.14
	var chosen_btn: Button = correct_btn
	if _player_hp >= 2 and not wrong_btns.is_empty() and randf() < mistake_chance:
		chosen_btn = wrong_btns[randi() % wrong_btns.size()]

	_auto_play_elapsed = 0.0
	_auto_play_used_power = false
	_auto_play_next_delay = randf_range(0.75, 1.25) if _stage_level == 21 else randf_range(1.05, 1.85)
	_on_answer_pressed(chosen_btn)


func start_stage(stage_level: int, stage_vocabulary: Array[Dictionary] = []) -> void:
	if stage_level < 1 or stage_level > Global.MAX_STAGES or not Global.is_stage_unlocked(stage_level):
		push_warning("Stage %d is not currently accessible." % stage_level)
		return
	_stage_level = stage_level
	if is_instance_valid(_powerup_vfx):
		_powerup_vfx.reset_all()
	AudioManager.restore_bgm(0.1)
	AudioManager.stop_loop_sfx(0.1)
	AudioManager.play_battle_bgm(Curriculum.is_boss_stage(_stage_level), _stage_level == 21)
	var preferences := ConfigFile.new()
	preferences.load("user://preferences.cfg")
	_auto_pronunciation = bool(preferences.get_value("study", "auto_play", false))
	_equipped_powerups = Global.equipped_powerups.duplicate()
	_power_charges.clear()
	_spent_powerups.clear()
	_mistake_words.clear()
	_mistake_word_ids.clear()
	_combo_streak = 0
	_milestones_hit.clear()
	_question_mode = "normal"
	_powerups_used = false
	_powerups_used_count = 0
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
		_power_charges[power_id] = 3 if power_id == "erasure" else (2 if power_id == "the_truth" else (0 if power_id in ["one_above_all", "super_saiyan"] else 1))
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
	_battle_arena.visible = true
	_question_timer.stop()
	_question_timer.paused = false
	_battle_active = true
	_question_locked = true
	var max_hp := 6 if _super_saiyan_active else (5 if _one_above_all_active else PLAYER_MAX_HP)
	_configure_player_hp_display(max_hp)
	_player_hp = max_hp
	_grunt_number = 1
	_boss_encounter_active = Curriculum.is_boss_stage(_stage_level)
	_layout_combatants(true)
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
	_apply_passive_powerup_vfx()
	_update_player_hp()
	_update_enemy_status()
	%SettingsButton.disabled = true
	_layout_combatants(true)
	call_deferred("_layout_combatants", true)
	if not Global.has_seen_tutorial("combat_intro"):
		_show_combat_tutorial()
	elif _boss_encounter_active and not Global.has_seen_tutorial("story_boss_pre_%d" % _stage_level):
		_show_boss_pre_banter()
	else:
		_run_countdown()


func _apply_passive_powerup_vfx() -> void:
	if not is_instance_valid(_powerup_vfx):
		return
	if _one_above_all_active:
		_powerup_vfx.call("set_oaa_golden_aura", true)
		_powerup_vfx.call("set_holy_shield", _immunity_charges > 0)
	if _super_saiyan_active:
		_powerup_vfx.call("set_saiyan_aura", true)
		AudioManager.play_sfx("saiyan_aura")


func _show_combat_tutorial() -> void:
	if not is_instance_valid(_tutorial_guide):
		_run_countdown()
		return
	_layout_combatants(true)
	_player_combatant.visible = true
	_enemy_combatant.visible = true
	var steps: Array = [
		{
			"pose": "staff",
			"title": "Welcome to the Battlefield!",
			"body": "Young warrior, vocabulary is your ultimate weapon! Answer Mandarin questions before time runs out to unleash your martial strikes.",
			"cta": "Next ▸",
			"pointer_text": "⚔ Your Hero vs The Enemy",
			"target_control": _battle_arena,
			"pointer_inside_top": true,
		},
		{
			"pose": "front",
			"title": "Hearts & Enemy Health",
			"body": "You have 3 Hearts on the top-right and the Enemy HP bar on the top-left. Wrong answers cost 1 Heart; correct answers strike the enemy!",
			"cta": "Next ▸",
			"pointer_text": "⬆ Enemy HP (Left) · 💚 3 Hearts (Right)",
			"target_control": %TopStatusZone,
		},
		{
			"pose": "staff",
			"title": "10-Second Timer & Combos",
			"body": "Every question has a 10-second timer at the bottom. Faster answers earn bonus points, and streaks build your Combo Multiplier!",
			"cta": "Next ▸",
			"banner_pos": "top",
			"pointer_text": "⬇ 10-Second Timer Bar",
			"target_control": %TimerBar,
		},
		{
			"pose": "front",
			"title": "Translations & Power Charms",
			"body": "Tap the matching English meaning below to attack! Equip Power Charms before battle for special shields and bonus points.",
			"cta": "To Battle! ⚔",
			"banner_pos": "top",
			"pointer_text": "👇 Tap the Correct Meaning Below",
			"target_control": _answer_grid,
		},
	]
	_tutorial_guide.call("show_tutorial", "combat_intro", steps)


func _on_battle_tutorial_dismissed(key: String) -> void:
	if key.begins_with("story_boss_post_"):
		if is_instance_valid(_result_overlay):
			_result_overlay.visible = true
		return
	if _battle_active and is_inside_tree():
		_run_countdown()


func _get_boss_story_lines(stage_level: int) -> Dictionary:
	match stage_level:
		3:
			return {
				"boss_line": "Halt, apprentice! None shall cross the Meadow Gate without proving their mastery!",
				"player_line": "Stand aside, Huge Knight—my Mandarin blade is sharper than your lance!",
				"victory_line": "Your pronunciation is true... Take the Meadow's blessing and press onward!",
			}
		6:
			return {
				"boss_line": "Hehehe! Lost in the autumn mist? Your words belong to my harvest now!",
				"player_line": "Your tricks won't work on me, Pumpkin Jack!",
				"victory_line": "Curses... The harvest winds scatter my magic!",
			}
		9:
			return {
				"boss_line": "Three thousand years I have guarded the Oasis Scroll. Leave, mortal!",
				"player_line": "I came to restore the scroll to the people, Mummified King!",
				"victory_line": "Worthy scholar... The sands yield the Oasis Scroll to you.",
			}
		12:
			return {
				"boss_line": "STONE DOES NOT BEND. SPEAK TRUE OR BE CRUSHED.",
				"player_line": "Then listen closely to every word I strike with!",
				"victory_line": "CRACK... YOUR WORDS RING TRUE...",
			}
		15:
			return {
				"boss_line": "The mountain freezes all who hesitate. Can you answer before the frost takes you?",
				"player_line": "My focus won't waver in the cold, Ice Wizard!",
				"victory_line": "Impossible... Your warmth melted my permafrost...",
			}
		18:
			return {
				"boss_line": "You survived the realms to reach my citadel ridge? Show me your resolve!",
				"player_line": "One step closer to the Red Dragon—let's clash, Dark Knight!",
				"victory_line": "Impressive... You may yet stand a chance against the Red Dragon.",
			}
		20:
			return {
				"boss_line": "SO THE LITTLE APPRENTICE DARES CHALLENGE THE DRAGON EMPEROR! YOUR LEXICON ENDS HERE!",
				"player_line": "Master Lao and all six realms are counting on me. I'm taking back the Grand Scroll!",
				"victory_line": "ROARRR... IMPOSSIBLE! You have mastered the Mandarin Lexicon... You are the true Conqueror!",
			}
		21:
			return {
				"boss_line": "MORTAL SCHOLAR... YOU STEP INTO THE CELESTIAL SANCTUM. 150 HEAVENLY RUNES AWAIT. DO YOU TRULY POSSESS HARMONY OF TONE AND MIND?",
				"player_line": "Celestial Sovereign, I carry the wisdom of all six realms. I will conquer this ultimate trial!",
				"victory_line": "ASCENSION COMPLETE... THE CELESTIAL LEXICON AWAKENS! YOU STAND AS SUPREME GRANDMASTER OF MANDARIN CONQUEST!",
			}
		_:
			return {
				"boss_line": "Prepare yourself, challenger!",
				"player_line": "I won't back down!",
				"victory_line": "Well fought, warrior!",
			}


func _show_boss_pre_banter() -> void:
	if not is_instance_valid(_tutorial_guide):
		_run_countdown()
		return
	_layout_combatants(true)
	_player_combatant.visible = true
	_enemy_combatant.visible = true
	var boss_name := _get_boss_name(_stage_level)
	var lines := _get_boss_story_lines(_stage_level)
	var warrior_name := "Guest" if Global.active_profile_is_guest else (DatabaseManager.player_username if not DatabaseManager.player_username.is_empty() else "Warrior")
	_tutorial_guide.call("show_tutorial", "story_boss_pre_%d" % _stage_level, [
		{
			"speaker": "boss",
			"speaker_name": boss_name,
			"boss_frames": _get_boss_frames_path(_stage_level),
			"boss_portrait": "res://assets/characters/sovereign_dragon/convo_closeup.png" if _stage_level == 21 else "",
			"title": "Realm Guardian Confrontation",
			"body": String(lines["boss_line"]),
			"cta": "Reply ▸",
		},
		{
			"speaker": "player",
			"speaker_name": warrior_name,
			"expression": "angry",
			"title": warrior_name,
			"body": String(lines["player_line"]),
			"cta": "Draw Sword! ⚔",
		},
	])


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
		AudioManager.play_sfx("countdown_tick", -1.5, 1.0 + (3 - count) * 0.06)
		var pop_tween := create_tween()
		pop_tween.tween_property(%CountdownLabel, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		await get_tree().create_timer(0.72).timeout
	if not _battle_active or not is_inside_tree():
		return
	AudioManager.play_sfx("countdown_go", -1.0)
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
	
	_question_mode = "normal"
	if _stage_level == 21 or (_stage_level >= 18 and _question_number % 4 == 0):
		var mode_roll := randf()
		if mode_roll < 0.25:
			_question_mode = "audio_only"

	if _question_mode == "audio_only":
		_hanzi_label.text = "🔊 [Audio Hearing Trial]"
		_pinyin_label.text = "Listen carefully to the voice & choose the English meaning!"
		_pinyin_label.visible = true
		_play_current_pronunciation()
		_show_audio_trial_replay_button(true)
	else:
		_hanzi_label.text = str(_current_question.get("Mandarin", ""))
		_pinyin_label.text = str(_current_question.get("Pinyin", ""))
		_pinyin_label.visible = true
		_show_audio_trial_replay_button(false)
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
		var was_double_score := _double_score_armed
		var prev_score := int(_score_manager.score)
		_score_manager.record_correct_answer(answer_time_left, _active_score_multiplier())
		var awarded_pts := maxi(0, int(_score_manager.score) - prev_score)
		if was_double_score:
			_show_double_score_outcome(true, awarded_pts)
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
		
		var damage_dealt := 1
		if _question_mode == "audio_only":
			_hanzi_label.text = str(_current_question.get("Mandarin", ""))
			_pinyin_label.text = str(_current_question.get("Pinyin", ""))
			_show_audio_trial_replay_button(false)
		if _stage_level == 21:
			_combo_streak += 1
			if _combo_streak >= 10:
				damage_dealt = 2
				_feedback_label.text = "🔥 10-STREAK FEVER! CRITICAL STRIKE (2 DMG)!  %s (%s) — %s" % [_current_question.get("Mandarin", ""), _current_question.get("Pinyin", ""), _current_question.get("English", "")]
				_feedback_label.add_theme_color_override("font_color", AMBER_GOLD)
				if is_instance_valid(_powerup_vfx) and _powerup_vfx.has_method("play_saiyan_hit_spark"):
					_powerup_vfx.play_saiyan_hit_spark()
			else:
				_feedback_label.text = "Correct! %d/10 Streak  •  %s (%s) — %s" % [_combo_streak, _current_question.get("Mandarin", ""), _current_question.get("Pinyin", ""), _current_question.get("English", "")]
				_feedback_label.add_theme_color_override("font_color", JADE_DARK)
		else:
			_feedback_label.text = "Correct!  %s (%s) — %s" % [_current_question.get("Mandarin", ""), _current_question.get("Pinyin", ""), _current_question.get("English", "")]
			_feedback_label.add_theme_color_override("font_color", JADE_DARK)

		_enemy_hp = maxi(0, _enemy_hp - damage_dealt)
		_update_enemy_status()
		await _animate_player_attack()
		if not _battle_active or not is_inside_tree():
			return
		if _enemy_hp <= 0:
			await _defeat_current_enemy()
			if not _battle_active:
				return
		elif _stage_level == 21:
			for milestone_hp in [120, 90, 60, 30]:
				if _enemy_hp <= milestone_hp and not _milestones_hit.has(milestone_hp):
					_milestones_hit.append(milestone_hp)
					await _trigger_milestone_reshuffle(milestone_hp)
					if not _battle_active or not is_inside_tree():
						return
					break
		await get_tree().create_timer(1.0).timeout
		if not _battle_active or not is_inside_tree():
			return
		_resume_time_stop_after_feedback()
		_show_question()
		return
	_combo_streak = 0
	_record_mistake_word(_current_question)
	if _second_wind_armed and not _second_wind_retry_available:
		_second_wind_armed = false
		_second_wind_retry_available = true
		AudioManager.play_sfx("second_wind", -1.0, 1.08)
		if is_instance_valid(_powerup_vfx):
			_powerup_vfx.call("set_second_wind_aura", false)
		if selected_button != null:
			_set_answer_button_state(selected_button, "wrong")
		_show_second_wind_banner("✨ SECOND WIND! Answer this same question again — no HP lost!")
		_feedback_label.text = "✨ Second Wind saved you! You can answer this same question again!"
		_feedback_label.add_theme_color_override("font_color", Color("8C5A00"))
		_question_locked = false
		%SettingsButton.disabled = false
		_resume_time_stop_after_feedback()
		_update_powerup_buttons()
		if not _time_stop_active:
			_question_timer.start(QUESTION_SECONDS)
		return
	if selected_button != null:
		_set_answer_button_state(selected_button, "wrong")
	_set_answer_button_state(correct_button, "correct")
	for child in _answer_grid.get_children():
		var btn := child as Button
		if btn != correct_button and btn != selected_button:
			_set_answer_button_state(btn, "disabled")
	var double_score_penalty := _double_score_armed
	_double_score_armed = false
	_score_manager.record_miss(double_score_penalty)
	if double_score_penalty:
		_show_double_score_outcome(false, -1000)
	var answer_text := str(_current_question.get("English", ""))
	if _question_mode == "audio_only":
		_hanzi_label.text = str(_current_question.get("Mandarin", ""))
		_pinyin_label.text = str(_current_question.get("Pinyin", ""))
		_show_audio_trial_replay_button(false)
		_feedback_label.text = "The answer is %s (%s · %s)." % [answer_text, _current_question.get("Mandarin", ""), _current_question.get("Pinyin", "")]
	else:
		_feedback_label.text = "Time is up! The answer is %s." % answer_text if selected_button == null else "Not quite. The answer is %s." % answer_text
	_feedback_label.add_theme_color_override("font_color", INK)
	await _animate_enemy_attack()
	if not _battle_active or not is_inside_tree():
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
		_feedback_label.text = "Holy Shield shattered and blocked the hit!" if _one_above_all_active else "Immunity blocked the hit!"
		return
	_player_hp = maxi(0, _player_hp - damage)
	_update_player_hp()


func _will_shield_block_current_hit() -> bool:
	return _immunity_charges > 0 and not (_second_wind_armed and not _second_wind_retry_available)


func _apply_player_hit_or_shield_block(tint_color: Color = Color("FF7777")) -> void:
	if _will_shield_block_current_hit():
		# Suppress player's hit/hurt animation when Holy Shield / Super Saiyan Immunity blocks the attack
		if _one_above_all_active:
			AudioManager.play_sfx("shield_break")
			if is_instance_valid(_powerup_vfx):
				_powerup_vfx.call("play_holy_shield_break")
		else:
			AudioManager.play_sfx("saiyan_aura", -2.0, 1.15)
		if is_instance_valid(_player_anim) and _player_anim.sprite_frames and _player_anim.sprite_frames.has_animation("idle"):
			_player_anim.play("idle")
		_player_combatant.modulate = Color(1.25, 1.18, 0.90, 1.0)
		var shield_tw := create_tween()
		shield_tw.tween_property(_player_combatant, "modulate", WHITE, 0.22)
	else:
		_player_combatant.modulate = tint_color
		if is_instance_valid(_player_anim) and _player_anim.sprite_frames and _player_anim.sprite_frames.has_animation("hit"):
			_player_anim.play("hit")
		var hit_tw := create_tween()
		hit_tw.tween_property(_player_combatant, "modulate", WHITE, 0.22)


func _resume_time_stop_after_feedback() -> void:
	if _time_stop_active and _time_stop_timer.time_left > 0.0:
		_time_stop_timer.paused = false


func _play_current_pronunciation() -> void:
	_play_vocab_audio(str(_current_question.get("UniqueID", "")))


func _play_vocab_audio(unique_id: String) -> void:
	var audio_path := "res://VocabAudio/Godot_Audio/%s.mp3" % unique_id
	if not unique_id.is_empty() and ResourceLoader.exists(audio_path):
		_pronunciation_player.stream = load(audio_path) as AudioStream
		_pronunciation_player.play()


func _record_mistake_word(card: Dictionary) -> void:
	var uid := str(card.get("UniqueID", "")).strip_edges()
	if uid.is_empty():
		return
	Global.record_weak_vocabulary(uid)
	if _mistake_word_ids.has(uid):
		var idx := int(_mistake_word_ids[uid])
		if idx >= 0 and idx < _mistake_words.size():
			_mistake_words[idx]["misses"] = int(_mistake_words[idx].get("misses", 1)) + 1
		return
	_mistake_word_ids[uid] = _mistake_words.size()
	_mistake_words.append({
		"UniqueID": uid,
		"Mandarin": str(card.get("Mandarin", "")),
		"Pinyin": str(card.get("Pinyin", "")),
		"English": str(card.get("English", "")),
		"misses": 1,
	})


func _get_enemy_melee_vfx_and_sfx() -> Dictionary:
	if not _boss_encounter_active:
		return {"slash_key": "slash_grunt_claw", "sfx": "claw_slash", "tint": Color("77FF9E")}
	match _stage_level:
		3:
			return {"slash_key": "slash_knight_pierce", "sfx": "spear_pierce", "tint": Color("FF6B6B")}
		6:
			return {"slash_key": "slash_pumpkin", "sfx": "curse_slash", "tint": Color("FFB74D")}
		9:
			return {"slash_key": "slash_mummy", "sfx": "curse_slash", "tint": Color("FFD54F")}
		18:
			return {"slash_key": "slash_dark_knight", "sfx": "fire_slash", "tint": Color("FF7043")}
		_:
			return {"slash_key": "slash_grunt_claw", "sfx": "claw_slash", "tint": Color("FF7777")}


func _animate_player_attack() -> void:
	if is_instance_valid(_player_anim) and _player_anim.sprite_frames and _player_anim.sprite_frames.has_animation("attack"):
		_player_anim.play("attack")
	# Lunge all the way across the arena into direct close-quarters melee contact in front of the enemy
	var contact_gap := 68.0 if _boss_encounter_active else 52.0
	var target_position := Vector2(maxf(_player_home.x + 48.0, _enemy_home.x - contact_gap), _player_home.y)
	var tween := create_tween()
	tween.tween_property(_player_combatant, "position", target_position, 0.16).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_callback(func():
		AudioManager.play_sfx("sword_slash")
		if is_instance_valid(_powerup_vfx):
			_powerup_vfx.call("play_attack_slash_on_enemy", "slash_player")
		if _super_saiyan_active:
			AudioManager.play_sfx("saiyan_hit")
			if is_instance_valid(_powerup_vfx):
				_powerup_vfx.call("play_saiyan_hit_spark")
		if (_is_custom_boss() or not _boss_encounter_active) and is_instance_valid(_enemy_anim) and _enemy_anim.sprite_frames and _enemy_anim.sprite_frames.has_animation("hit"):
			_enemy_anim.play("hit")
		_enemy_combatant.modulate = Color("FFE066") if _super_saiyan_active else Color("FF7777")
		# Punchy close-contact knockback recoil nudge on the defender
		var recoil_tw := create_tween()
		recoil_tw.tween_property(_enemy_combatant, "position:x", _enemy_home.x + 11.0, 0.05).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		recoil_tw.tween_property(_enemy_combatant, "position:x", _enemy_home.x, 0.11).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	)
	tween.tween_interval(0.18)
	tween.tween_property(_player_combatant, "position", _player_home, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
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

	# Lunge all the way across the arena into direct close-quarters melee contact in front of the player
	var contact_gap := 72.0 if _boss_encounter_active else 52.0
	var target_position := Vector2(minf(_enemy_home.x - 48.0, _player_home.x + contact_gap), _enemy_home.y)
	var melee_cfg := _get_enemy_melee_vfx_and_sfx()
	var slash_key := String(melee_cfg.get("slash_key", "slash_grunt_claw"))
	var sfx_key := String(melee_cfg.get("sfx", "claw_slash"))
	var hit_tint: Color = melee_cfg.get("tint", Color("FF7777"))

	var tween := create_tween()
	tween.tween_property(_enemy_combatant, "position", target_position, 0.17).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_callback(func():
		if (_is_custom_boss() or not _boss_encounter_active) and is_instance_valid(_enemy_anim) and _enemy_anim.sprite_frames and _enemy_anim.sprite_frames.has_animation("attack"):
			_enemy_anim.play("attack")
	)
	tween.tween_callback(func():
		AudioManager.play_sfx(sfx_key)
		if is_instance_valid(_powerup_vfx):
			_powerup_vfx.call("play_attack_slash_on_player", slash_key)
		_apply_player_hit_or_shield_block(hit_tint)
		# Punchy close-contact knockback recoil nudge on the player
		var recoil_tw := create_tween()
		recoil_tw.tween_property(_player_combatant, "position:x", _player_home.x - 10.0, 0.05).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		recoil_tw.tween_property(_player_combatant, "position:x", _player_home.x, 0.11).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	)
	tween.tween_interval(0.18)
	tween.tween_property(_enemy_combatant, "position", _enemy_home, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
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
	AudioManager.play_sfx("title_smash", -3.0, 1.15)

	# Player takes hit (or blocks with Holy Shield)
	_apply_player_hit_or_shield_block(Color("FF7777"))
	var golem_recoil := create_tween()
	golem_recoil.tween_property(_player_combatant, "position:x", _player_home.x - 10.0, 0.05)
	golem_recoil.tween_property(_player_combatant, "position:x", _player_home.x, 0.11)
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
	AudioManager.play_sfx("curse_slash", -1.0, 1.25)

	# Player takes hit (or blocks with Holy Shield)
	_apply_player_hit_or_shield_block(Color("88DDFF"))
	var ice_recoil := create_tween()
	ice_recoil.tween_property(_player_combatant, "position:x", _player_home.x - 9.0, 0.05)
	ice_recoil.tween_property(_player_combatant, "position:x", _player_home.x, 0.11)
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
	AudioManager.play_sfx("fire_slash", 0.0, 0.92)
	
	# Player takes hit (or blocks with Holy Shield)
	_apply_player_hit_or_shield_block(Color("FF7777"))
	var fire_recoil := create_tween()
	fire_recoil.tween_property(_player_combatant, "position:x", _player_home.x - 11.0, 0.05)
	fire_recoil.tween_property(_player_combatant, "position:x", _player_home.x, 0.11)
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
	_frenzy_timer.paused = false
	_time_stop_active = false
	_frenzy_active = false
	_double_score_armed = false
	_second_wind_armed = false
	_second_wind_retry_available = false
	_revert_animating = false
	_update_score_hud_badge()
	AudioManager.restore_bgm(0.25)
	AudioManager.stop_loop_sfx(0.20)
	if is_instance_valid(_powerup_vfx):
		_powerup_vfx.call("reset_all")
	_settings_overlay.visible = false
	_countdown_overlay.visible = false
	%SettingsButton.disabled = true
	_timer_label.text = ""
	var will_show_boss_post_story := won and _boss_encounter_active and is_instance_valid(_tutorial_guide) and not Global.has_seen_tutorial("story_boss_post_%d" % _stage_level)
	_result_overlay.visible = not will_show_boss_post_story
	%RetryButton.visible = not won
	%ReturnButton.visible = true
	%ReturnButton.text = "Return to Level Map" if won else "Return to Play"
	if won:
		AudioManager.play_sfx("victory", -1.0)
		if is_instance_valid(_player_anim) and _player_anim.sprite_frames and _player_anim.sprite_frames.has_animation("idle"):
			_player_anim.play("idle")
		%ResultIcon.text = "⚑"
		%ResultIcon.add_theme_color_override("font_color", JADE)
		%ResultTitle.text = "Game Completed!" if _stage_level == Global.MAX_STAGES else "Stage Clear!"
		%ResultTitle.add_theme_color_override("font_color", INK)
	else:
		AudioManager.play_sfx("defeat", -1.0)
		if is_instance_valid(_player_anim) and _player_anim.sprite_frames and _player_anim.sprite_frames.has_animation("hit"):
			_player_anim.play("hit")
		%ResultIcon.text = "🛡"
		%ResultIcon.add_theme_color_override("font_color", CRIMSON)
		%ResultTitle.text = "Stage Defeated"
		%ResultTitle.add_theme_color_override("font_color", CRIMSON)
	var stage_score := int(_score_manager.get("score"))
	var prev_highest := Global.get_stage_highest_score(_stage_level)
	var is_new_record := false

	# Record combat answer statistics & combo streak to Global
	var correct_cnt: int = int(_score_manager.get("correct_answer_count"))
	var answered_cnt: int = int(_score_manager.get("answered_question_count"))
	var battle_max_streak: int = int(_score_manager.get("max_streak"))
	Global.record_combat_answers(correct_cnt, answered_cnt, battle_max_streak)

	if won:
		is_new_record = Global.record_stage_score(_stage_level, stage_score)
		if _boss_encounter_active and _battle_started_msec > 0:
			Global.record_boss_clear_time(_stage_level, float(Time.get_ticks_msec() - _battle_started_msec) / 1000.0)
	var rewards: Array[String] = []
	if won and Curriculum.is_boss_stage(_stage_level):
		rewards = _evaluate_boss_rewards()
	if won:
		if _stage_level == 21:
			%ResultMessage.text = "⚡ DIVINE ASCENSION! You conquered the 150 HP Celestial Sovereign and awakened the Celestial Lexicon!"
			var raid_elapsed := 0.0
			if _battle_started_msec > 0:
				raid_elapsed = float(Time.get_ticks_msec() - _battle_started_msec) / 1000.0
			Global.record_raid_clear(stage_score, raid_elapsed)
			Global.record_raid_boss_battle("celestial_sovereign", true, stage_score, raid_elapsed, _powerups_used_count, correct_cnt, answered_cnt)
		elif _stage_level == 20:
			%ResultMessage.text = "Congratulations! You defeated the Red Dragon! The Celestial Sovereign Sanctum (Stage 21) is now unlocked!"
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
		if _boss_encounter_active and is_instance_valid(_tutorial_guide) and not Global.has_seen_tutorial("story_boss_post_%d" % _stage_level):
			var post_lines := _get_boss_story_lines(_stage_level)
			var warrior_name := "Guest" if Global.active_profile_is_guest else (DatabaseManager.player_username if not DatabaseManager.player_username.is_empty() else "Warrior")
			_tutorial_guide.call("show_tutorial", "story_boss_post_%d" % _stage_level, [
				{
					"speaker": "boss",
					"speaker_name": _get_boss_name(_stage_level),
					"boss_frames": _get_boss_frames_path(_stage_level),
					"boss_portrait": "res://assets/characters/sovereign_dragon/convo_closeup.png" if _stage_level == 21 else "",
					"title": "Guardian Defeated",
					"body": String(post_lines["victory_line"]),
					"cta": "Next ▸",
				},
				{
					"speaker": "player",
					"speaker_name": warrior_name,
					"expression": "calm",
					"title": "Victory Reflection",
					"body": "The guardian's seal is broken. Every character and tone is becoming clearer to me now.",
					"cta": "Next ▸",
				},
				{
					"speaker": "master_lao",
					"pose": "front",
					"title": "Master Lao's Praise",
					"body": "Magnificent! Another seal of the Grand Lexicon is broken—check your Powers or continue your journey!",
					"cta": "Victory! ★",
				},
			])
	else:
		var messages: Array[String] = ["Keep practicing!", "Don't give up!", "Review your vocabulary!", "Almost had it!"]
		%ResultMessage.text = messages.pick_random()
		if _stage_level == 21:
			var raid_loss_elapsed := 0.0
			if _battle_started_msec > 0:
				raid_loss_elapsed = float(Time.get_ticks_msec() - _battle_started_msec) / 1000.0
			Global.record_raid_boss_battle("celestial_sovereign", false, stage_score, raid_loss_elapsed, _powerups_used_count, correct_cnt, answered_cnt)
		if _stage_level == 21 and stage_score > 0:
			var stage_best_updated := Global.record_stage_score(_stage_level, stage_score)
			var raid_best_updated := Global.record_raid_score_attempt(stage_score)
			if stage_best_updated or raid_best_updated:
				%ResultMessage.text += "\nRaid Score: %s pts (New Highest Raid Score!)" % _format_score(stage_score)
			else:
				%ResultMessage.text += "\nRaid Score: %s pts (Best Raid Score: %s pts)" % [_format_score(stage_score), _format_score(maxi(prev_highest, Global.raid_boss_best_score))]
		else:
			%ResultMessage.text += "\nFinal Score: %s pts" % _format_score(stage_score)
			if prev_highest > 0:
				%ResultMessage.text += " (Highest Score: %s pts)" % _format_score(prev_highest)
		battle_lost.emit(_stage_level)
	_populate_mistake_review_ui()


func _apply_pixel_button_theme(button: Button, bg_color: Color, border_color: Color, shadow_color: Color, font_size: int, text_color: Color, min_size: Vector2 = Vector2.ZERO) -> void:
	if min_size != Vector2.ZERO:
		button.custom_minimum_size = min_size
	var normal_sb := StyleBoxFlat.new()
	normal_sb.bg_color = bg_color
	normal_sb.border_color = border_color
	normal_sb.set_border_width_all(2)
	normal_sb.border_width_bottom = 4
	normal_sb.set_corner_radius_all(10)
	normal_sb.content_margin_left = 12
	normal_sb.content_margin_right = 12
	normal_sb.content_margin_top = 8
	normal_sb.content_margin_bottom = 8
	normal_sb.shadow_color = shadow_color
	normal_sb.shadow_size = 3
	button.add_theme_stylebox_override("normal", normal_sb)
	button.add_theme_stylebox_override("hover", normal_sb)
	button.add_theme_stylebox_override("pressed", normal_sb)
	button.add_theme_stylebox_override("disabled", normal_sb)
	button.add_theme_color_override("font_color", text_color)
	button.add_theme_font_size_override("font_size", font_size)


func _show_audio_trial_replay_button(should_show: bool) -> void:
	if not is_instance_valid(_audio_replay_btn):
		_audio_replay_btn = Button.new()
		_audio_replay_btn.name = "AudioTrialReplayButton"
		_audio_replay_btn.text = "🔊 Replay Pronunciation"
		_audio_replay_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		_audio_replay_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		_apply_pixel_button_theme(_audio_replay_btn, JADE, JADE_BORDER, JADE_SHADOW, 16, WHITE, Vector2(268, 46))
		_audio_replay_btn.pressed.connect(_play_current_pronunciation)
		var prompt_box := %PinyinLabel.get_parent() if has_node("%PinyinLabel") else null
		if is_instance_valid(prompt_box):
			prompt_box.add_child(_audio_replay_btn)
	if is_instance_valid(_audio_replay_btn):
		_audio_replay_btn.visible = should_show


func _trigger_milestone_reshuffle(milestone_hp: int) -> void:
	if not _battle_active:
		return
	_question_timer.paused = true
	_time_stop_timer.paused = true
	_frenzy_timer.paused = true

	# Screen shake
	var shake_tween := create_tween()
	var arena_start_x := _battle_arena.position.x
	shake_tween.tween_property(_battle_arena, "position:x", arena_start_x + 9.0, 0.04)
	shake_tween.tween_property(_battle_arena, "position:x", arena_start_x - 9.0, 0.04)
	shake_tween.tween_property(_battle_arena, "position:x", arena_start_x + 5.0, 0.04)
	shake_tween.tween_property(_battle_arena, "position:x", arena_start_x, 0.04)

	AudioManager.play_ui_click()

	# Fullscreen overlay modal
	var modal := Control.new()
	modal.name = "MilestoneReshuffleModal"
	modal.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	modal.z_index = 35
	add_child(modal)

	var bg := ColorRect.new()
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.04, 0.07, 0.06, 0.90)
	modal.add_child(bg)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	modal.add_child(center)

	var main_card := PanelContainer.new()
	main_card.custom_minimum_size = Vector2(600, 520)
	var card_style := StyleBoxFlat.new()
	card_style.bg_color = Color("14211B")
	card_style.border_color = AMBER_GOLD
	card_style.set_border_width_all(3)
	card_style.border_width_bottom = 6
	card_style.set_corner_radius_all(16)
	card_style.content_margin_left = 18
	card_style.content_margin_right = 18
	card_style.content_margin_top = 18
	card_style.content_margin_bottom = 18
	card_style.shadow_color = Color(0, 0, 0, 0.65)
	card_style.shadow_size = 14
	main_card.add_theme_stylebox_override("panel", card_style)
	center.add_child(main_card)

	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation", 14)
	layout.alignment = BoxContainer.ALIGNMENT_CENTER
	main_card.add_child(layout)

	var title_lbl := Label.new()
	title_lbl.text = "⚡ CELESTIAL RESURGENCE (%d HP MILESTONE)" % milestone_hp
	title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_lbl.add_theme_font_size_override("font_size", 23)
	title_lbl.add_theme_color_override("font_color", AMBER_GOLD)
	layout.add_child(title_lbl)

	var sub_lbl := Label.new()
	sub_lbl.text = "Qi surges through your soul! Depleted powerups flip to new techniques.\nKeep your passives or tap Swap to roll a new technique!"
	sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sub_lbl.add_theme_font_size_override("font_size", 16)
	sub_lbl.add_theme_color_override("font_color", Color("D0DDD6"))
	layout.add_child(sub_lbl)

	var cards_row := HBoxContainer.new()
	cards_row.alignment = BoxContainer.ALIGNMENT_CENTER
	cards_row.add_theme_constant_override("separation", 14)
	layout.add_child(cards_row)

	var working_loadout := _equipped_powerups.duplicate()
	while working_loadout.size() < 3:
		working_loadout.append("")

	var card_nodes: Array[Dictionary] = []

	for slot_idx in range(3):
		var cur_id := str(working_loadout[slot_idx])

		var card_slot := Control.new()
		card_slot.custom_minimum_size = Vector2(164, 250)
		card_slot.pivot_offset = Vector2(82, 125)
		cards_row.add_child(card_slot)

		var card_bg := TextureRect.new()
		card_bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		card_bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		card_bg.stretch_mode = TextureRect.STRETCH_SCALE
		card_bg.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		card_slot.add_child(card_bg)

		var front_content := VBoxContainer.new()
		front_content.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		front_content.alignment = BoxContainer.ALIGNMENT_CENTER
		front_content.add_theme_constant_override("separation", 5)
		front_content.mouse_filter = Control.MOUSE_FILTER_IGNORE

		var margin := MarginContainer.new()
		margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		margin.add_theme_constant_override("margin_left", 10)
		margin.add_theme_constant_override("margin_right", 10)
		margin.add_theme_constant_override("margin_top", 16)
		margin.add_theme_constant_override("margin_bottom", 12)
		margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
		margin.add_child(front_content)
		card_slot.add_child(margin)

		var icon_rect := TextureRect.new()
		icon_rect.custom_minimum_size = Vector2(56, 56)
		icon_rect.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		icon_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		front_content.add_child(icon_rect)

		var name_lbl := Label.new()
		name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		name_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		name_lbl.add_theme_font_size_override("font_size", 16)
		name_lbl.add_theme_color_override("font_color", INK)
		name_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		front_content.add_child(name_lbl)

		var status_lbl := Label.new()
		status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		status_lbl.add_theme_font_size_override("font_size", 14)
		status_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		front_content.add_child(status_lbl)

		var swap_btn := Button.new()
		swap_btn.text = "🎲 Swap"
		_apply_pixel_button_theme(swap_btn, JADE, JADE_BORDER, JADE_SHADOW, 12, WHITE, Vector2(96, 30))
		swap_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		front_content.add_child(swap_btn)

		var card_data: Dictionary = {
			"slot": slot_idx,
			"card_slot": card_slot,
			"card_bg": card_bg,
			"front_content": front_content,
			"icon_rect": icon_rect,
			"name_lbl": name_lbl,
			"status_lbl": status_lbl,
			"swap_btn": swap_btn,
			"power_id": cur_id,
		}
		card_nodes.append(card_data)

	var update_front_view = func(cd: Dictionary, pid: String, was_swapped: bool):
		cd["power_id"] = pid
		working_loadout[cd["slot"]] = pid
		var card_front_tex := load("res://assets/ui/card_front.png") as Texture2D
		cd["card_bg"].texture = card_front_tex
		var def := POWERUP_CATALOG.get_definition(pid)
		var p_name := str(def.get("name", pid.capitalize()))
		cd["name_lbl"].text = p_name
		var icon_path := "res://ui/assets/powerups/circular/circle_%s.png" % pid
		if not ResourceLoader.exists(icon_path):
			icon_path = "res://ui/assets/powerups/%s.png" % pid
		if ResourceLoader.exists(icon_path):
			cd["icon_rect"].texture = load(icon_path)
		cd["icon_rect"].visible = true
		if pid in ["one_above_all", "super_saiyan"]:
			cd["status_lbl"].text = "👑 PASSIVE"
			cd["status_lbl"].add_theme_color_override("font_color", Color("8B4513"))
		elif was_swapped:
			cd["status_lbl"].text = "⚡ NEW POWER"
			cd["status_lbl"].add_theme_color_override("font_color", JADE_DARK)
		else:
			cd["status_lbl"].text = "✓ RECHARGED"
			cd["status_lbl"].add_theme_color_override("font_color", JADE_DARK)

	var pick_random_power = func(slot_to_fill: int) -> String:
		var pool: Array[String] = []
		var other_powers: Array[String] = []
		for s in range(3):
			if s != slot_to_fill and not str(working_loadout[s]).is_empty():
				other_powers.append(str(working_loadout[s]))
		for p in Global.unlocked_powerups:
			if other_powers.has(p):
				continue
			if other_powers.has("super_saiyan") and p in ["one_above_all", "frenzy"]:
				continue
			if other_powers.has("one_above_all") and p == "super_saiyan":
				continue
			if other_powers.has("frenzy") and p == "super_saiyan":
				continue
			pool.append(p)
		if pool.is_empty():
			pool = ["erasure", "double_score", "second_wind"]
		return pool.pick_random()

	for cd in card_nodes:
		var slot_idx: int = cd["slot"]
		var pid: String = cd["power_id"]
		var is_dep: bool = (pid.is_empty()) or (not pid in ["one_above_all", "super_saiyan"] and int(_power_charges.get(pid, 0)) <= 0)

		if is_dep:
			var card_back_tex := load("res://assets/ui/card_back.png") as Texture2D
			cd["card_bg"].texture = card_back_tex
			cd["icon_rect"].visible = false
			cd["name_lbl"].text = "???"
			cd["status_lbl"].text = "FLIPPING..."
			cd["swap_btn"].visible = false

			var delay := 0.22 * float(slot_idx + 1)
			get_tree().create_timer(delay).timeout.connect(func():
				if not is_instance_valid(cd["card_slot"]):
					return
				var new_p: String = pick_random_power.call(slot_idx)
				var tw: Tween = (cd["card_slot"] as Control).create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
				tw.tween_property(cd["card_slot"], "scale:x", 0.0, 0.18)
				tw.chain().tween_callback(func():
					AudioManager.play_ui_click()
					cd["icon_rect"].visible = true
					cd["swap_btn"].visible = true
					update_front_view.call(cd, new_p, true)
				)
				tw.tween_property(cd["card_slot"], "scale:x", 1.0, 0.22).set_ease(Tween.EASE_OUT)
			)
		else:
			update_front_view.call(cd, pid, false)

		cd["swap_btn"].pressed.connect(func():
			var new_p: String = pick_random_power.call(slot_idx)
			var tw: Tween = (cd["card_slot"] as Control).create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			tw.tween_property(cd["card_slot"], "scale:x", 0.0, 0.16)
			tw.chain().tween_callback(func():
				AudioManager.play_ui_click()
				update_front_view.call(cd, new_p, true)
			)
			tw.tween_property(cd["card_slot"], "scale:x", 1.0, 0.2).set_ease(Tween.EASE_OUT)
		)

	var resume_btn := Button.new()
	resume_btn.text = "Resume Battle ⚔"
	_apply_pixel_button_theme(resume_btn, JADE, JADE_BORDER, JADE_SHADOW, 18, WHITE, Vector2(230, 48))
	resume_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	layout.add_child(resume_btn)

	var signal_state := {"done": false}

	resume_btn.pressed.connect(func():
		if signal_state["done"]:
			return
		signal_state["done"] = true

		var final_selection: Array[String] = []
		for p in working_loadout:
			var sid := str(p).strip_edges()
			if not sid.is_empty() and not final_selection.has(sid):
				final_selection.append(sid)
		_equipped_powerups = final_selection
		Global.set_equipped_powerups(final_selection)

		_power_charges.clear()
		for p in _equipped_powerups:
			_power_charges[p] = 3 if p == "erasure" else (2 if p == "the_truth" else (0 if p in ["one_above_all", "super_saiyan"] else 1))
		_one_above_all_active = _equipped_powerups.has("one_above_all")
		_super_saiyan_active = _equipped_powerups.has("super_saiyan")
		_refresh_powerup_tray()

		AudioManager.play_ui_click()
		modal.queue_free()

		_question_timer.paused = false
		if _time_stop_active:
			_time_stop_timer.paused = false
		if _frenzy_active:
			_frenzy_timer.paused = false
	)

	_auto_play_milestone_modal = modal
	_auto_play_milestone_resume_btn = resume_btn
	_auto_play_milestone_swap_btn = (card_nodes[0]["swap_btn"] as Button) if not card_nodes.is_empty() else null
	_auto_play_milestone_timer = 0.0
	_auto_play_milestone_swapped = false

	while is_instance_valid(modal) and not signal_state["done"]:
		await get_tree().process_frame


func _populate_mistake_review_ui() -> void:
	var result_content := get_node_or_null("ResultOverlay/ResultCenter/ResultCard/ResultMargin/ResultContent") as VBoxContainer
	if not is_instance_valid(result_content):
		return
	var result_card := get_node_or_null("ResultOverlay/ResultCenter/ResultCard") as PanelContainer
	if is_instance_valid(result_card):
		result_card.custom_minimum_size = Vector2(560, 0)

	if not is_instance_valid(_mistake_review_box):
		_mistake_review_box = VBoxContainer.new()
		_mistake_review_box.name = "MistakeReviewBox"
		_mistake_review_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_mistake_review_box.add_theme_constant_override("separation", 8)
		result_content.add_child(_mistake_review_box)
		var retry_idx := %RetryButton.get_index()
		result_content.move_child(_mistake_review_box, retry_idx)

	for child in _mistake_review_box.get_children():
		child.queue_free()

	var div := ColorRect.new()
	div.custom_minimum_size = Vector2(0, 2)
	div.color = Color("D8D0BE")
	_mistake_review_box.add_child(div)

	var header := Label.new()
	header.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	header.add_theme_font_size_override("font_size", 19)
	if _mistake_words.is_empty():
		header.text = "✨ Perfect! No Mistake Words This Battle"
		header.add_theme_color_override("font_color", JADE_DARK)
		_mistake_review_box.add_child(header)
		return

	header.text = "📝 Mistake Review (%d Weak Word%s) — Tap 🔊 to Listen" % [_mistake_words.size(), "" if _mistake_words.size() == 1 else "s"]
	header.add_theme_color_override("font_color", CRIMSON)
	_mistake_review_box.add_child(header)

	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(0, mini(230, 74 * _mistake_words.size() + 8))
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_mistake_review_box.add_child(scroll)

	var list_vbox := VBoxContainer.new()
	list_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list_vbox.add_theme_constant_override("separation", 6)
	scroll.add_child(list_vbox)

	for item in _mistake_words:
		var uid := String(item.get("UniqueID", ""))
		var hanzi := String(item.get("Mandarin", ""))
		var pinyin := String(item.get("Pinyin", ""))
		var english := String(item.get("English", ""))
		var misses := int(item.get("misses", 1))

		var row_card := PanelContainer.new()
		row_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var r_style := _flat_card_style(PARCHMENT, Color("C9BCA2"), 1, 6)
		r_style.content_margin_left = 12
		r_style.content_margin_right = 10
		r_style.content_margin_top = 6
		r_style.content_margin_bottom = 6
		row_card.add_theme_stylebox_override("panel", r_style)
		list_vbox.add_child(row_card)

		var row := HBoxContainer.new()
		row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_theme_constant_override("separation", 10)
		row_card.add_child(row)

		var word_col := VBoxContainer.new()
		word_col.custom_minimum_size = Vector2(118, 0)
		word_col.add_theme_constant_override("separation", 1)
		row.add_child(word_col)

		var hz_lbl := Label.new()
		hz_lbl.text = hanzi
		hz_lbl.add_theme_font_size_override("font_size", 24)
		hz_lbl.add_theme_color_override("font_color", INK)
		word_col.add_child(hz_lbl)

		var py_lbl := Label.new()
		py_lbl.text = pinyin
		py_lbl.add_theme_font_size_override("font_size", 16)
		py_lbl.add_theme_color_override("font_color", JADE_DARK)
		word_col.add_child(py_lbl)

		var eng_col := VBoxContainer.new()
		eng_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		eng_col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		eng_col.add_theme_constant_override("separation", 2)
		row.add_child(eng_col)

		var eng_lbl := Label.new()
		eng_lbl.text = english
		eng_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		eng_lbl.add_theme_font_size_override("font_size", 17)
		eng_lbl.add_theme_color_override("font_color", INK)
		eng_col.add_child(eng_lbl)

		if misses > 1:
			var miss_lbl := Label.new()
			miss_lbl.text = "Missed %d×" % misses
			miss_lbl.add_theme_font_size_override("font_size", 14)
			miss_lbl.add_theme_color_override("font_color", CRIMSON)
			eng_col.add_child(miss_lbl)

		var audio_btn := Button.new()
		audio_btn.text = "🔊"
		audio_btn.tooltip_text = "Listen to pronunciation"
		audio_btn.custom_minimum_size = Vector2(46, 40)
		audio_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		audio_btn.focus_mode = Control.FOCUS_NONE
		_apply_action_button(audio_btn, JADE, WHITE)
		audio_btn.pressed.connect(func():
			_play_vocab_audio(uid)
		)
		row.add_child(audio_btn)


func _refresh_powerup_tray() -> void:
	if not is_instance_valid(_power_up_tray):
		return
	for child in _power_up_tray.get_children():
		child.queue_free()
	_power_buttons.clear()
	_power_up_tray.visible = not _equipped_powerups.is_empty()
	for slot_idx in range(3):
		if slot_idx >= _equipped_powerups.size():
			# Keep an invisible 1/3-width slot spacer so 1 or 2 equipped powers keep their exact individual box size without stretching
			var empty_slot_spacer := Control.new()
			empty_slot_spacer.name = "EmptyPowerSlot_%d" % slot_idx
			empty_slot_spacer.custom_minimum_size = Vector2(0, 56)
			empty_slot_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			empty_slot_spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_power_up_tray.add_child(empty_slot_spacer)
			continue
		var power_id := _equipped_powerups[slot_idx]
		var definition := POWERUP_CATALOG.get_definition(power_id)
		var button := Button.new()
		button.custom_minimum_size = Vector2(0, 56)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.tooltip_text = ""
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
		name_label.add_theme_font_size_override("font_size", 16)
		name_label.add_theme_color_override("font_color", INK)
		name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vbox.add_child(name_label)

		var status_label := Label.new()
		status_label.name = "StatusLabel"
		status_label.add_theme_font_size_override("font_size", 14)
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
	if not _battle_active or _question_locked or _revert_animating or int(_power_charges.get(power_id, 0)) <= 0:
		return
	_powerups_used = true
	_powerups_used_count += 1
	_power_charges[power_id] = int(_power_charges[power_id]) - 1
	if int(_power_charges[power_id]) <= 0:
		_spent_powerups[power_id] = true
	_update_powerup_buttons()
	match power_id:
		"erasure":
			var wrong_buttons: Array[Button] = []
			for child in _answer_grid.get_children():
				var answer_button := child as Button
				if not bool(answer_button.get_meta("is_correct", false)) and answer_button.visible and not answer_button.disabled:
					wrong_buttons.append(answer_button)
			if not wrong_buttons.is_empty():
				var target_btn: Button = wrong_buttons.pick_random()
				AudioManager.play_sfx("erasure")
				if is_instance_valid(_powerup_vfx):
					_powerup_vfx.call("play_erasure_hand_on_button", target_btn)
				else:
					target_btn.visible = false
				_feedback_label.text = "The Erasure swiped away a wrong option!"
		"second_wind":
			_second_wind_armed = true
			AudioManager.play_sfx("second_wind")
			if is_instance_valid(_powerup_vfx):
				_powerup_vfx.call("set_second_wind_aura", true)
			_show_second_wind_banner("✨ SECOND WIND ACTIVE! You can answer the same question again if you miss!")
			_feedback_label.text = "✨ Second Wind active — if you miss, you can answer the same question again!"
			_feedback_label.add_theme_color_override("font_color", Color("8C5A00"))
		"double_score":
			_double_score_armed = true
			AudioManager.play_sfx("double_score")
			if is_instance_valid(_powerup_vfx):
				var anchor: Control = _score_hud_badge if is_instance_valid(_score_hud_badge) else _score_label
				_powerup_vfx.call("play_double_score_pop", anchor)
			_on_score_changed(int(_score_manager.score), int(_score_manager.streak), float(_score_manager.multiplier), 0)
			_feedback_label.text = "Double Score is active for this question!"
		"time_stop":
			_time_stop_active = true
			_question_timer.stop()
			_time_stop_timer.paused = false
			_time_stop_timer.start(TIME_STOP_SECONDS)
			AudioManager.play_sfx("time_stop_drop")
			AudioManager.duck_bgm(-18.0, 0.20)
			AudioManager.start_loop_sfx("time_stop_drone", -4.0)
			if is_instance_valid(_powerup_vfx):
				_powerup_vfx.call("start_time_stop_vfx")
			_feedback_label.text = "Time Stop! Answer quickly during the 7-second frozen window."
		"revert":
			_revert_animating = true
			AudioManager.play_sfx("revert")
			if is_instance_valid(_powerup_vfx):
				_powerup_vfx.call("play_revert_tray_vfx")
			_feedback_label.text = "Rewinding used power-up charges…"
			await get_tree().create_timer(0.75).timeout
			_revert_animating = false
			if not _battle_active or not is_inside_tree():
				return
			for spent_id in POWERUP_CATALOG.REVERTABLE:
				if bool(_spent_powerups.get(spent_id, false)):
					_power_charges[spent_id] = int(_power_charges.get(spent_id, 0)) + 1
					_spent_powerups.erase(spent_id)
			_feedback_label.text = "Revert restored eligible used powers. The Truth is not affected."
		"frenzy":
			_frenzy_active = true
			_frenzy_timer.start(FRENZY_SECONDS)
			AudioManager.play_sfx("frenzy")
			if is_instance_valid(_powerup_vfx):
				var anchor: Control = _score_hud_badge if is_instance_valid(_score_hud_badge) else _score_label
				_powerup_vfx.call("play_frenzy_pop", anchor)
				_powerup_vfx.call("set_frenzy_aura", true)
			_on_score_changed(int(_score_manager.score), int(_score_manager.streak), float(_score_manager.multiplier), 0)
			_feedback_label.text = "Frenzy! 1.5× score multiplier active for 9 seconds!"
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
			_set_answer_button_state(button, "truth_gold")
			button.pivot_offset = button.size * 0.5
			var glow_tw := create_tween()
			glow_tw.tween_property(button, "modulate", Color(1.38, 1.32, 1.04, 1.0), 0.14)
			glow_tw.tween_property(button, "modulate", WHITE, 0.26)
		else:
			_set_answer_button_state(button, "disabled")
	_feedback_label.text = "⚡ The Truth Revealed: %s — %s" % [_current_question.get("Mandarin", ""), _current_question.get("English", "")]
	_feedback_label.add_theme_color_override("font_color", Color("8C5A00"))
	AudioManager.play_sfx("truth_thunder")
	if is_instance_valid(_powerup_vfx):
		_powerup_vfx.call("play_truth_thunder_on_enemy")
	var was_double_score := _double_score_armed
	var prev_score := int(_score_manager.score)
	_score_manager.record_correct_answer(QUESTION_SECONDS, _active_score_multiplier())
	if was_double_score:
		_show_double_score_outcome(true, maxi(0, int(_score_manager.score) - prev_score))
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
	_feedback_label.text = "Time Erasure! Erasing 3 questions from time…"
	_feedback_label.add_theme_color_override("font_color", CRIMSON)

	AudioManager.play_sfx("time_erasure")
	if is_instance_valid(_powerup_vfx):
		_powerup_vfx.call("play_time_erasure_vfx")

	# Wait for the ~1.05s King Crimson spatial distortion to conclude
	await get_tree().create_timer(1.05).timeout
	if not _battle_active or not is_inside_tree():
		return

	# Award full score for 3 skipped questions
	for index in range(3):
		if index > 0:
			_current_question = _draw_question()
			_question_number += 1
		_score_manager.record_correct_answer(QUESTION_SECONDS, _active_score_multiplier())

	_feedback_label.text = "Time Erasure! 3 questions skipped & 3 instant damage dealt!"
	_feedback_label.add_theme_color_override("font_color", JADE_DARK)

	# Deal 3 instant damage right as distortion ends (with spillover across grunts if needed)
	var remaining_dmg := 3
	while remaining_dmg > 0 and _battle_active and is_inside_tree():
		var dealt := mini(_enemy_hp, remaining_dmg)
		_enemy_hp = maxi(0, _enemy_hp - dealt)
		remaining_dmg -= dealt
		_update_enemy_status()
		_enemy_combatant.modulate = Color(2.0, 0.35, 0.42, 1.0)
		await _animate_player_attack()
		if not _battle_active or not is_inside_tree():
			return
		if _enemy_hp <= 0:
			await _defeat_current_enemy()
			if not _battle_active or not is_inside_tree():
				return
		else:
			break

	await get_tree().create_timer(0.35).timeout
	if not _battle_active or not is_inside_tree():
		return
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
	AudioManager.stop_loop_sfx(0.25)
	AudioManager.restore_bgm(0.35)
	if is_instance_valid(_powerup_vfx):
		_powerup_vfx.call("stop_time_stop_vfx", false)
	if _battle_active and not _question_locked:
		_question_timer.start(QUESTION_SECONDS)
		_timer_label.text = "Time: %.1f s" % QUESTION_SECONDS
	_feedback_label.text = "Time Stop ended. The normal question timer has resumed."
	_update_powerup_buttons()


func _on_frenzy_timeout() -> void:
	_frenzy_active = false
	if is_instance_valid(_powerup_vfx):
		_powerup_vfx.call("set_frenzy_aura", false)
	if is_instance_valid(_score_manager):
		_on_score_changed(int(_score_manager.score), int(_score_manager.streak), float(_score_manager.multiplier), 0)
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
	if is_instance_valid(_score_label):
		if _double_score_armed:
			_score_label.text = "2.00× DOUBLE SCORE  ·  Score: %s%s" % [_format_score(current_score), streak_text]
		elif _frenzy_active:
			_score_label.text = "1.50× FRENZY  ·  Score: %s%s" % [_format_score(current_score), streak_text]
		else:
			_score_label.text = "Score: %s  ·  %.2f×%s" % [_format_score(current_score), active_multiplier, streak_text]
	_update_score_hud_badge()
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
	if _time_stop_active:
		_time_stop_timer.paused = true
	if _frenzy_active:
		_frenzy_timer.paused = true
	_battle_arena.visible = false
	_player_combatant.visible = false
	_enemy_combatant.visible = false
	_sync_battle_pause_audio_controls()
	_settings_overlay.visible = true
	%SettingsButton.disabled = true


func _setup_battle_pause_audio_controls() -> void:
	if is_instance_valid(_battle_music_slider) or not has_node("%SettingsTitle"):
		return
	var content := %SettingsTitle.get_parent() as VBoxContainer
	if not is_instance_valid(content):
		return
	var audio_box := VBoxContainer.new()
	audio_box.name = "PauseAudioControls"
	audio_box.add_theme_constant_override("separation", 6)

	var m_lbl := Label.new()
	m_lbl.text = "Music Volume"
	m_lbl.add_theme_font_size_override("font_size", 17)
	m_lbl.add_theme_color_override("font_color", INK)
	audio_box.add_child(m_lbl)

	_battle_music_slider = HSlider.new()
	_battle_music_slider.min_value = 0.0
	_battle_music_slider.max_value = 100.0
	_battle_music_slider.step = 1.0
	_battle_music_slider.value = 70.0
	audio_box.add_child(_battle_music_slider)

	var s_lbl := Label.new()
	s_lbl.text = "SFX Volume"
	s_lbl.add_theme_font_size_override("font_size", 17)
	s_lbl.add_theme_color_override("font_color", INK)
	audio_box.add_child(s_lbl)

	_battle_sfx_slider = HSlider.new()
	_battle_sfx_slider.min_value = 0.0
	_battle_sfx_slider.max_value = 100.0
	_battle_sfx_slider.step = 1.0
	_battle_sfx_slider.value = 70.0
	audio_box.add_child(_battle_sfx_slider)

	var toggles_row := HBoxContainer.new()
	toggles_row.add_theme_constant_override("separation", 12)
	_battle_mute_music_chk = CheckButton.new()
	_battle_mute_music_chk.text = "Mute BGM"
	_battle_mute_music_chk.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_battle_mute_music_chk.add_theme_color_override("font_color", INK)
	_battle_mute_music_chk.add_theme_font_size_override("font_size", 17)
	toggles_row.add_child(_battle_mute_music_chk)

	_battle_mute_sfx_chk = CheckButton.new()
	_battle_mute_sfx_chk.text = "Mute SFX"
	_battle_mute_sfx_chk.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_battle_mute_sfx_chk.add_theme_color_override("font_color", INK)
	_battle_mute_sfx_chk.add_theme_font_size_override("font_size", 17)
	toggles_row.add_child(_battle_mute_sfx_chk)
	audio_box.add_child(toggles_row)

	content.add_child(audio_box)
	content.move_child(audio_box, 1)

	_sync_battle_pause_audio_controls()
	_battle_music_slider.value_changed.connect(_on_battle_pause_audio_changed)
	_battle_sfx_slider.value_changed.connect(_on_battle_pause_audio_changed)
	_battle_mute_music_chk.toggled.connect(_on_battle_pause_audio_changed)
	_battle_mute_sfx_chk.toggled.connect(_on_battle_pause_audio_changed)


func _sync_battle_pause_audio_controls() -> void:
	if not is_instance_valid(_battle_music_slider):
		return
	var cfg := ConfigFile.new()
	cfg.load("user://preferences.cfg")
	_battle_music_slider.set_value_no_signal(float(cfg.get_value("audio", "music", AudioManager.music_volume_pct)))
	_battle_sfx_slider.set_value_no_signal(float(cfg.get_value("audio", "sfx", AudioManager.sfx_volume_pct)))
	_battle_mute_music_chk.set_pressed_no_signal(bool(cfg.get_value("audio", "mute_music", AudioManager.music_muted)))
	_battle_mute_sfx_chk.set_pressed_no_signal(bool(cfg.get_value("audio", "mute_sfx", AudioManager.sfx_muted)))


func _on_battle_pause_audio_changed(_val: Variant = null) -> void:
	if not is_instance_valid(_battle_music_slider):
		return
	var cfg := ConfigFile.new()
	cfg.load("user://preferences.cfg")
	var v_val := float(cfg.get_value("audio", "voice", AudioManager.voice_volume_pct))
	var v_mute := bool(cfg.get_value("audio", "mute_voice", AudioManager.voice_muted))
	cfg.set_value("audio", "music", _battle_music_slider.value)
	cfg.set_value("audio", "sfx", _battle_sfx_slider.value)
	cfg.set_value("audio", "mute_music", _battle_mute_music_chk.button_pressed)
	cfg.set_value("audio", "mute_sfx", _battle_mute_sfx_chk.button_pressed)
	cfg.save("user://preferences.cfg")
	AudioManager.set_audio_preferences(
		_battle_music_slider.value,
		_battle_sfx_slider.value,
		v_val,
		_battle_mute_music_chk.button_pressed,
		_battle_mute_sfx_chk.button_pressed,
		v_mute
	)


func _on_resume_pressed() -> void:
	_settings_overlay.visible = false
	_battle_arena.visible = true
	_player_combatant.visible = true
	_enemy_combatant.visible = true
	_question_timer.paused = false
	if _time_stop_active:
		_time_stop_timer.paused = false
	if _frenzy_active:
		_frenzy_timer.paused = false
	%SettingsButton.disabled = false


func _on_return_pressed() -> void:
	_question_timer.stop()
	_question_timer.paused = false
	_time_stop_timer.stop()
	_time_stop_timer.paused = false
	_frenzy_timer.stop()
	_frenzy_timer.paused = false
	_time_stop_active = false
	_frenzy_active = false
	_double_score_armed = false
	_second_wind_armed = false
	_second_wind_retry_available = false
	_revert_animating = false
	_battle_active = false
	_update_score_hud_badge()
	AudioManager.restore_bgm(0.20)
	AudioManager.stop_loop_sfx(0.15)
	if is_instance_valid(_powerup_vfx):
		_powerup_vfx.call("reset_all")
	_settings_overlay.visible = false
	_countdown_overlay.visible = false
	if is_instance_valid(_tutorial_guide):
		_tutorial_guide.visible = false
	return_requested.emit()


func _load_ui_icon(icon_name: String) -> Texture2D:
	if _ui_icon_cache.has(icon_name):
		return _ui_icon_cache[icon_name] as Texture2D
	var res_path := "res://assets/ui/icons/%s.png" % icon_name
	var tex: Texture2D = null
	var global_path := ProjectSettings.globalize_path(res_path)
	if FileAccess.file_exists(global_path) or FileAccess.file_exists(res_path):
		var img := Image.load_from_file(global_path)
		if img != null and not img.is_empty():
			tex = ImageTexture.create_from_image(img)
	if tex == null and ResourceLoader.exists(res_path):
		tex = load(res_path) as Texture2D
	if tex != null:
		_ui_icon_cache[icon_name] = tex
	return tex


func _setup_custom_enemy_hud() -> void:
	if is_instance_valid(_enemy_label) and _enemy_label.get_parent() != null and not is_instance_valid(_enemy_label_icon):
		var status_box := _enemy_label.get_parent()
		var label_row := HBoxContainer.new()
		label_row.name = "EnemyLabelRow"
		label_row.add_theme_constant_override("separation", 5)
		label_row.alignment = BoxContainer.ALIGNMENT_BEGIN
		var idx := _enemy_label.get_index()
		status_box.add_child(label_row)
		status_box.move_child(label_row, idx)
		_enemy_label_icon = TextureRect.new()
		_enemy_label_icon.name = "EnemyLabelIcon"
		_enemy_label_icon.custom_minimum_size = Vector2(20, 18)
		_enemy_label_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_enemy_label_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		_enemy_label_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_enemy_label_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		label_row.add_child(_enemy_label_icon)
		status_box.remove_child(_enemy_label)
		label_row.add_child(_enemy_label)
		_enemy_label.owner = self
		_enemy_label.unique_name_in_owner = true

	if is_instance_valid(_enemy_hp_bar) and _enemy_hp_bar.get_parent() != null and not is_instance_valid(_enemy_tex_hp_bar):
		var bar_row := _enemy_hp_bar.get_parent()
		_enemy_hp_bar.visible = false
		_enemy_tex_hp_bar = TextureProgressBar.new()
		_enemy_tex_hp_bar.name = "EnemyTexHPBar"
		_enemy_tex_hp_bar.nine_patch_stretch = true
		_enemy_tex_hp_bar.min_value = 0.0
		_enemy_tex_hp_bar.max_value = 100.0
		_enemy_tex_hp_bar.step = 0.1
		_enemy_tex_hp_bar.value = 100.0
		_enemy_tex_hp_bar.custom_minimum_size = Vector2(214, 46)
		_enemy_tex_hp_bar.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		_enemy_tex_hp_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		_enemy_tex_hp_bar.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_enemy_tex_hp_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bar_row.add_child(_enemy_tex_hp_bar)
		bar_row.move_child(_enemy_tex_hp_bar, 0)

	if is_instance_valid(_score_label) and not is_instance_valid(_score_hud_badge):
		var score_lbl := _score_label
		var parent_box := score_lbl.get_parent()
		if parent_box != null:
			var idx := score_lbl.get_index()
			_score_hud_badge = PanelContainer.new()
			_score_hud_badge.name = "ScoreStreakHUDBadge"
			_score_hud_badge.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
			parent_box.add_child(_score_hud_badge)
			parent_box.move_child(_score_hud_badge, idx)

			var row := HBoxContainer.new()
			row.name = "ScoreBadgeRow"
			row.add_theme_constant_override("separation", 6)
			row.alignment = BoxContainer.ALIGNMENT_BEGIN
			_score_hud_badge.add_child(row)

			_score_hud_icon = TextureRect.new()
			_score_hud_icon.name = "ScorePowerIcon"
			_score_hud_icon.custom_minimum_size = Vector2(22, 22)
			_score_hud_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			_score_hud_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			_score_hud_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			_score_hud_icon.visible = false
			row.add_child(_score_hud_icon)

			parent_box.remove_child(score_lbl)
			row.add_child(score_lbl)
			score_lbl.owner = self
			score_lbl.unique_name_in_owner = true
			_update_score_hud_badge()


func _load_powerup_icon_tex(power_id: String) -> Texture2D:
	var circle_path := "res://ui/assets/powerups/circular/circle_%s.png" % power_id
	var std_path := "res://ui/assets/powerups/%s.png" % power_id
	if ResourceLoader.exists(circle_path):
		return load(circle_path) as Texture2D
	if ResourceLoader.exists(std_path):
		return load(std_path) as Texture2D
	return null


func _update_score_hud_badge() -> void:
	if not is_instance_valid(_score_hud_badge) or not is_instance_valid(_score_label):
		return
	var score_lbl := _score_label
	if _score_hud_pulse_tween and _score_hud_pulse_tween.is_running():
		_score_hud_pulse_tween.kill()
	_score_hud_badge.scale = Vector2.ONE
	_score_hud_badge.modulate = WHITE

	var style := StyleBoxFlat.new()
	if _double_score_armed:
		style.bg_color = Color("FFF2BD")
		style.border_color = Color("E5A823")
		style.set_border_width_all(2)
		style.set_corner_radius_all(6)
		style.content_margin_left = 8
		style.content_margin_right = 10
		style.content_margin_top = 2
		style.content_margin_bottom = 2
		_score_hud_badge.add_theme_stylebox_override("panel", style)
		score_lbl.add_theme_color_override("font_color", Color("7A4E00"))
		if is_instance_valid(_score_hud_icon):
			_score_hud_icon.texture = _load_powerup_icon_tex("double_score")
			_score_hud_icon.visible = _score_hud_icon.texture != null
		_score_hud_badge.pivot_offset = _score_hud_badge.size * 0.5
		_score_hud_pulse_tween = create_tween().set_loops().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		_score_hud_pulse_tween.tween_property(_score_hud_badge, "modulate", Color(1.16, 1.12, 0.96, 1.0), 0.45)
		_score_hud_pulse_tween.tween_property(_score_hud_badge, "modulate", WHITE, 0.45)
	elif _frenzy_active:
		style.bg_color = Color("FFE6D1")
		style.border_color = Color("E65100")
		style.set_border_width_all(2)
		style.set_corner_radius_all(6)
		style.content_margin_left = 8
		style.content_margin_right = 10
		style.content_margin_top = 2
		style.content_margin_bottom = 2
		_score_hud_badge.add_theme_stylebox_override("panel", style)
		score_lbl.add_theme_color_override("font_color", Color("8C2D00"))
		if is_instance_valid(_score_hud_icon):
			_score_hud_icon.texture = _load_powerup_icon_tex("frenzy")
			_score_hud_icon.visible = _score_hud_icon.texture != null
		_score_hud_badge.pivot_offset = _score_hud_badge.size * 0.5
		_score_hud_pulse_tween = create_tween().set_loops().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		_score_hud_pulse_tween.tween_property(_score_hud_badge, "modulate", Color(1.18, 1.06, 0.94, 1.0), 0.35)
		_score_hud_pulse_tween.tween_property(_score_hud_badge, "modulate", WHITE, 0.35)
	else:
		style.bg_color = Color(0, 0, 0, 0)
		style.set_border_width_all(0)
		style.content_margin_left = 0
		style.content_margin_right = 0
		style.content_margin_top = 0
		style.content_margin_bottom = 0
		_score_hud_badge.add_theme_stylebox_override("panel", style)
		score_lbl.add_theme_color_override("font_color", SAGE)
		if is_instance_valid(_score_hud_icon):
			_score_hud_icon.visible = false


func _show_double_score_outcome(won_bonus: bool, points_delta: int) -> void:
	_update_score_hud_badge()
	var anchor: Control = _score_hud_badge if is_instance_valid(_score_hud_badge) else _score_label
	if not is_instance_valid(anchor):
		return
	var pill := PanelContainer.new()
	pill.name = "DoubleScoreOutcomeFloater"
	pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pill.z_index = 30
	var st := StyleBoxFlat.new()
	st.bg_color = Color("FFF3C4") if won_bonus else PALE_CRIMSON
	st.border_color = AMBER_GOLD if won_bonus else CRIMSON
	st.set_border_width_all(2)
	st.set_corner_radius_all(6)
	st.content_margin_left = 10
	st.content_margin_right = 10
	st.content_margin_top = 4
	st.content_margin_bottom = 4
	pill.add_theme_stylebox_override("panel", st)

	var lbl := Label.new()
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.text = ("+2× BONUS! +%s pts" % _format_score(points_delta)) if won_bonus else "-1,000 pts (Double Score Penalty)"
	lbl.add_theme_font_size_override("font_size", 17)
	lbl.add_theme_color_override("font_color", Color("7A4E00") if won_bonus else CRIMSON)
	pill.add_child(lbl)
	add_child(pill)

	var r := anchor.get_global_rect()
	var pr := get_global_rect()
	var start_pos := (r.position - pr.position) + Vector2(0, r.size.y + 4.0)
	pill.position = start_pos
	pill.scale = Vector2(0.75, 0.75)

	var tw := create_tween()
	tw.tween_property(pill, "scale", Vector2(1.08, 1.08), 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(pill, "scale", Vector2.ONE, 0.10)
	tw.tween_property(pill, "position:y", start_pos.y - 18.0, 0.85).set_delay(0.25)
	tw.parallel().tween_property(pill, "modulate:a", 0.0, 0.45).set_delay(0.65)
	tw.tween_callback(func():
		if is_instance_valid(pill):
			pill.queue_free()
	)


func _show_second_wind_banner(message: String) -> void:
	for child in get_children():
		if str(child.name).begins_with("SecondWindBanner"):
			child.queue_free()
	var banner := PanelContainer.new()
	banner.name = "SecondWindBanner"
	banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	banner.z_index = 32
	var st := StyleBoxFlat.new()
	st.bg_color = Color("FFF6C8")
	st.border_color = Color("E5A823")
	st.set_border_width_all(2)
	st.set_corner_radius_all(8)
	st.content_margin_left = 14
	st.content_margin_right = 14
	st.content_margin_top = 6
	st.content_margin_bottom = 6
	banner.add_theme_stylebox_override("panel", st)

	var lbl := Label.new()
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.text = message
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", 17)
	lbl.add_theme_color_override("font_color", Color("6B4200"))
	banner.add_child(lbl)
	add_child(banner)

	var anchor: Control = %QuestionCard if has_node("%QuestionCard") else _battle_arena
	var pr := get_global_rect()
	var ar := anchor.get_global_rect() if is_instance_valid(anchor) else pr
	var start_pos := Vector2(clampf((pr.size.x - 460.0) * 0.5, 16.0, maxf(16.0, pr.size.x - 476.0)), maxf(170.0, (ar.position.y - pr.position.y) - 38.0))
	banner.custom_minimum_size = Vector2(minf(460.0, pr.size.x - 32.0), 0)
	banner.position = start_pos
	banner.scale = Vector2(0.85, 0.85)

	var tw := create_tween()
	tw.tween_property(banner, "scale", Vector2(1.04, 1.04), 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(banner, "scale", Vector2.ONE, 0.10)
	tw.tween_property(banner, "position:y", start_pos.y - 12.0, 1.40).set_delay(0.65)
	tw.parallel().tween_property(banner, "modulate:a", 0.0, 0.55).set_delay(1.50)
	tw.tween_callback(func():
		if is_instance_valid(banner):
			banner.queue_free()
	)


func _update_player_hp() -> void:
	if _player_heart_icons.size() != _player_max_hp:
		_configure_player_hp_display(_player_max_hp)
	var tex_full := _load_ui_icon("heart_full")
	var tex_gold := _load_ui_icon("heart_gold")
	var tex_empty := _load_ui_icon("heart_empty")
	for index in range(_player_heart_icons.size()):
		var heart_rect := _player_heart_icons[index]
		if not is_instance_valid(heart_rect):
			continue
		var is_alive := index < _player_hp
		var target_tex: Texture2D = (tex_gold if index >= 3 else tex_full) if is_alive else tex_empty
		var prev_alive := bool(heart_rect.get_meta("is_alive", true))
		heart_rect.texture = target_tex
		heart_rect.set_meta("is_alive", is_alive)
		if _player_prev_hp >= 0 and prev_alive != is_alive:
			heart_rect.pivot_offset = heart_rect.custom_minimum_size * 0.5
			var tw := create_tween()
			if not is_alive:
				heart_rect.modulate = Color(1.8, 0.5, 0.5, 1.0)
				tw.tween_property(heart_rect, "scale", Vector2(1.28, 0.78), 0.09).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
				tw.parallel().tween_property(heart_rect, "modulate", WHITE, 0.24)
				tw.tween_property(heart_rect, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			else:
				heart_rect.scale = Vector2(0.65, 0.65)
				tw.tween_property(heart_rect, "scale", Vector2(1.18, 1.18), 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
				tw.tween_property(heart_rect, "scale", Vector2.ONE, 0.12)
	_player_prev_hp = _player_hp
	if _super_saiyan_active:
		%PlayerHeading.text = "PLAYER · SUPER SAIYAN"
		%PlayerHeading.add_theme_color_override("font_color", AMBER_GOLD)
	else:
		%PlayerHeading.text = "PLAYER HP"
		%PlayerHeading.add_theme_color_override("font_color", SAGE)


func _configure_player_hp_display(max_hp: int) -> void:
	_player_max_hp = maxi(1, max_hp)
	_player_prev_hp = -1
	if not is_instance_valid(_player_hp_container):
		return
	for child in _player_hp_container.get_children():
		child.free()
	_player_hp_bars.clear()
	_player_heart_icons.clear()
	_player_hp_container.add_theme_constant_override("separation", 4)
	var heart_w := 34.0 if _player_max_hp <= 3 else (30.0 if _player_max_hp <= 5 else 27.0)
	var heart_h := roundf(heart_w * 0.88)
	var tex_full := _load_ui_icon("heart_full")
	var tex_gold := _load_ui_icon("heart_gold")
	for index in range(_player_max_hp):
		var heart_rect := TextureRect.new()
		var is_gold := index >= 3
		heart_rect.custom_minimum_size = Vector2(heart_w * (1.16 if is_gold else 1.0), heart_h * (1.12 if is_gold else 1.0))
		heart_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		heart_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		heart_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		heart_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		heart_rect.texture = tex_gold if is_gold else tex_full
		heart_rect.set_meta("is_alive", true)
		_player_hp_container.add_child(heart_rect)
		_player_heart_icons.append(heart_rect)


func _update_enemy_status() -> void:
	if _boss_encounter_active:
		_enemy_label.text = ("FINAL BOSS · %s" % _get_boss_name(_stage_level)) if _stage_level == Global.MAX_STAGES else ("BOSS · %s" % _get_boss_name(_stage_level))
		if is_instance_valid(_enemy_label_icon):
			_enemy_label_icon.texture = _load_ui_icon("icon_boss_crown")
	else:
		_enemy_label.text = "Grunt %d / %d" % [_grunt_number, GRUNTS_PER_STAGE]
		if is_instance_valid(_enemy_label_icon):
			_enemy_label_icon.texture = _load_ui_icon("stat_stages")
	_enemy_hp_bar.max_value = _enemy_max_hp
	_enemy_hp_bar.value = _enemy_hp
	_enemy_hp_label.text = "%d / %d HP" % [_enemy_hp, _enemy_max_hp]

	if is_instance_valid(_enemy_tex_hp_bar):
		var frame_tex := _load_ui_icon("boss_hp_frame" if _boss_encounter_active else "grunt_hp_frame")
		var fill_tex := _load_ui_icon("boss_hp_fill" if _boss_encounter_active else "grunt_hp_fill")
		var mode_changed := (_enemy_tex_hp_bar.texture_under != frame_tex)
		_enemy_tex_hp_bar.texture_under = frame_tex
		_enemy_tex_hp_bar.texture_progress = fill_tex
		_enemy_tex_hp_bar.custom_minimum_size = Vector2(228, 50) if _boss_encounter_active else Vector2(214, 46)
		var ratio_start := 14.22 if _boss_encounter_active else 26.54
		var ratio_end := 94.06 if _boss_encounter_active else 94.81
		var hp_ratio := clampf(float(_enemy_hp) / float(maxi(1, _enemy_max_hp)), 0.0, 1.0)
		var target_pct := 0.0 if _enemy_hp <= 0 else lerpf(ratio_start, ratio_end, hp_ratio)
		if _enemy_hp_tween != null and _enemy_hp_tween.is_valid():
			_enemy_hp_tween.kill()
		if mode_changed or _enemy_hp >= _enemy_max_hp or not is_inside_tree():
			_enemy_tex_hp_bar.value = target_pct
			_enemy_tex_hp_bar.modulate = WHITE
		else:
			_enemy_tex_hp_bar.modulate = Color(1.45, 1.25, 1.25, 1.0)
			_enemy_hp_tween = create_tween()
			_enemy_hp_tween.tween_property(_enemy_tex_hp_bar, "value", target_pct, 0.36).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
			_enemy_hp_tween.parallel().tween_property(_enemy_tex_hp_bar, "modulate", WHITE, 0.28)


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
		21: return "res://assets/characters/sovereign_dragon/sovereign_dragon_frames.tres"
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
		21: return "CELESTIAL SOVEREIGN"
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


func _get_biome_ground_layout(stage_level: int) -> Dictionary:
	match get_scenery_for_stage(stage_level):
		"meadow_village":
			# Dirt road in the foreground below the grassy bank
			return {"y_ratio": 0.75, "player_x_ratio": 0.27, "enemy_x_ratio": 0.73, "boss_y_offset": 0.0}
		"autumn_farm":
			# Dirt road in front of the wooden fence (never standing on top of fence posts)
			return {"y_ratio": 0.77, "player_x_ratio": 0.27, "enemy_x_ratio": 0.73, "boss_y_offset": 2.0}
		"beach_oasis":
			# Flat sandy beach foreground
			return {"y_ratio": 0.74, "player_x_ratio": 0.27, "enemy_x_ratio": 0.73, "boss_y_offset": 0.0}
		"market_town":
			# Cobblestone town plaza in front of the side wooden fences/stalls
			return {"y_ratio": 0.76, "player_x_ratio": 0.28, "enemy_x_ratio": 0.72, "boss_y_offset": 2.0}
		"snow_highlands":
			# Open snow clearing floor in front of the left rock wall
			return {"y_ratio": 0.75, "player_x_ratio": 0.29, "enemy_x_ratio": 0.73, "boss_y_offset": 0.0}
		"dragon_citadel":
			# Flat dark stone battle ground in the foreground below the lava ridge
			return {"y_ratio": 0.74, "player_x_ratio": 0.27, "enemy_x_ratio": 0.73, "boss_y_offset": 2.0}
		"celestial_sanctum":
			# Floating celestial temple courtyard overlooking the clouds
			return {"y_ratio": 0.74, "player_x_ratio": 0.27, "enemy_x_ratio": 0.73, "boss_y_offset": 2.0}
		_:
			return {"y_ratio": 0.75, "player_x_ratio": 0.27, "enemy_x_ratio": 0.73, "boss_y_offset": 0.0}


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
	var layout := _get_biome_ground_layout(_stage_level)
	var y_ratio := float(layout.get("y_ratio", 0.75))
	var player_x_ratio := float(layout.get("player_x_ratio", 0.27))
	var enemy_x_ratio := float(layout.get("enemy_x_ratio", 0.73))
	var boss_y_offset := float(layout.get("boss_y_offset", 0.0))

	var ground_y := clampf(arena_size.y * y_ratio, 180.0, maxf(200.0, arena_size.y - 112.0))
	_player_home = Vector2(clampf(arena_width * player_x_ratio, 72.0, arena_width * 0.42), ground_y)
	var enemy_y := ground_y
	if _boss_encounter_active:
		enemy_y -= 58.0 * (BOSS_SCALE.y - 1.0)
		enemy_y += boss_y_offset
		if has_node("%EnemyNameLabel"):
			%EnemyNameLabel.offset_top = 62.0
			%EnemyNameLabel.offset_bottom = 90.0
	else:
		if has_node("%EnemyNameLabel"):
			%EnemyNameLabel.offset_top = 77.0
			%EnemyNameLabel.offset_bottom = 105.0
	_enemy_home = Vector2(clampf(arena_width * enemy_x_ratio, arena_width * 0.58, arena_width - 72.0), enemy_y)
	if not _battle_active or force_reset or _question_locked or (is_instance_valid(_tutorial_guide) and _tutorial_guide.visible):
		_player_combatant.position = _player_home
		_enemy_combatant.position = _enemy_home
	_player_attack_marker.position = Vector2(47, -8)
	_enemy_attack_marker.position = Vector2(-47, -8)


func _get_top_safe_margin() -> float:
	var safe := DisplayServer.get_display_safe_area()
	var win_sz := DisplayServer.window_get_size()
	var vp_h := get_viewport_rect().size.y
	if vp_h <= 10.0:
		vp_h = 1280.0
	var safe_top_vp := 0.0
	if win_sz.y > 0 and safe.position.y > 0:
		safe_top_vp = float(safe.position.y) * (vp_h / float(win_sz.y))
	if OS.has_feature("mobile") or safe_top_vp > 0.0:
		return maxf(88.0, safe_top_vp + 26.0)
	return 14.0


func _apply_theme() -> void:
	%BattleBackground.color = Color("F6F4EB")
	_update_scenery_background(_stage_level)

	if has_node("%TopStatusZone"):
		%TopStatusZone.add_theme_stylebox_override("panel", _flat_card_style(CARD_BG, INK, 2, 0))
		var top_safe := _get_top_safe_margin()
		var status_margin := get_node_or_null("MainLayout/TopStatusZone/StatusMargin") as MarginContainer
		if is_instance_valid(status_margin):
			status_margin.add_theme_constant_override("margin_top", int(top_safe))
		%TopStatusZone.custom_minimum_size.y = 148.0 + top_safe
	if has_node("%QuizZone"):
		%QuizZone.add_theme_stylebox_override("panel", _flat_card_style(PARCHMENT, INK, 0, 0))

	%QuestionCard.add_theme_stylebox_override("panel", _flat_card_style(CARD_BG, INK, 2, 6))
	%ResultCard.add_theme_stylebox_override("panel", _flat_card_style(CARD_BG, INK, 3, 8))
	%SettingsCard.add_theme_stylebox_override("panel", _flat_card_style(CARD_BG, INK, 2, 6))

	# Labels
	for pixel_lbl in [
		%StageLabel, %EnemyHPLabel, %PlayerHeading, %QuestionLabel,
		%TimerLabel, %ResultTitle, %SettingsTitle, %CountdownLabel,
		%PlayerNameLabel, %EnemyNameLabel,
	]:
		if is_instance_valid(pixel_lbl):
			pixel_lbl.add_theme_font_override("font", FONT_PIXEL_BOLD)
	if is_instance_valid(_score_label):
		_score_label.add_theme_font_override("font", FONT_PIXEL_BOLD)
	elif has_node("%ScoreLabel"):
		%ScoreLabel.add_theme_font_override("font", FONT_PIXEL_BOLD)
	if is_instance_valid(_enemy_label):
		_enemy_label.add_theme_font_override("font", FONT_PIXEL_BOLD)
	elif has_node("%EnemyLabel"):
		%EnemyLabel.add_theme_font_override("font", FONT_PIXEL_BOLD)
	%HanziLabel.add_theme_font_override("font", FONT_HANZI)
	%PinyinLabel.add_theme_font_override("font", FONT_PIXEL_REGULAR)
	%FeedbackLabel.add_theme_font_override("font", FONT_PIXEL_REGULAR)
	%ResultMessage.add_theme_font_override("font", FONT_PIXEL_REGULAR)

	%StageLabel.add_theme_color_override("font_color", SAGE)
	%StageLabel.add_theme_font_size_override("font_size", 17)

	if is_instance_valid(_score_label):
		_score_label.add_theme_color_override("font_color", SAGE)
		_score_label.add_theme_font_size_override("font_size", 16)
	elif has_node("%ScoreLabel"):
		%ScoreLabel.add_theme_color_override("font_color", SAGE)
		%ScoreLabel.add_theme_font_size_override("font_size", 16)

	if is_instance_valid(_enemy_label):
		_enemy_label.add_theme_color_override("font_color", INK)
		_enemy_label.add_theme_font_size_override("font_size", 16)
	elif has_node("%EnemyLabel"):
		%EnemyLabel.add_theme_color_override("font_color", INK)
		%EnemyLabel.add_theme_font_size_override("font_size", 16)

	%EnemyHPLabel.add_theme_color_override("font_color", INK)
	%EnemyHPLabel.add_theme_font_size_override("font_size", 16)

	%PlayerHeading.add_theme_color_override("font_color", SAGE)
	%PlayerHeading.add_theme_font_size_override("font_size", 16)

	%QuestionLabel.add_theme_color_override("font_color", SAGE)
	%QuestionLabel.add_theme_font_size_override("font_size", 17)

	%HanziLabel.add_theme_color_override("font_color", INK)
	%HanziLabel.add_theme_font_size_override("font_size", 52)

	%PinyinLabel.add_theme_color_override("font_color", INK)
	%PinyinLabel.add_theme_font_size_override("font_size", 26)

	%FeedbackLabel.add_theme_color_override("font_color", INK)
	%FeedbackLabel.add_theme_font_size_override("font_size", 18)

	%TimerLabel.add_theme_color_override("font_color", INK)
	%TimerLabel.add_theme_font_size_override("font_size", 17)

	%ResultIcon.add_theme_font_size_override("font_size", 44)
	%ResultTitle.add_theme_font_size_override("font_size", 30)
	%ResultMessage.add_theme_color_override("font_color", INK)
	%ResultMessage.add_theme_font_size_override("font_size", 20)

	%SettingsTitle.add_theme_color_override("font_color", INK)
	%SettingsTitle.add_theme_font_size_override("font_size", 26)

	%CountdownLabel.add_theme_color_override("font_color", WHITE)
	%CountdownLabel.add_theme_font_size_override("font_size", 96)

	# Combatant badges
	var pill_style := _pill_label_style()
	%PlayerNameLabel.add_theme_stylebox_override("normal", pill_style)
	%PlayerNameLabel.add_theme_color_override("font_color", INK)
	%PlayerNameLabel.add_theme_font_size_override("font_size", 16)

	%EnemyNameLabel.add_theme_stylebox_override("normal", pill_style)
	%EnemyNameLabel.add_theme_color_override("font_color", INK)
	%EnemyNameLabel.add_theme_font_size_override("font_size", 16)

	# HP and Timer Bars
	%EnemyHPBar.add_theme_stylebox_override("background", _flat_card_style(Color("1C2621"), Color("1C2621"), 0, 3))
	%EnemyHPBar.add_theme_stylebox_override("fill", _flat_card_style(CRIMSON, CRIMSON, 0, 3))

	%TimerBar.add_theme_stylebox_override("background", _flat_card_style(Color("1C2621"), Color("1C2621"), 0, 2))
	%TimerBar.add_theme_stylebox_override("fill", _flat_card_style(AMBER_GOLD, AMBER_GOLD, 0, 2))

	# Settings Button (44x44 square rounded button)
	%SettingsButton.custom_minimum_size = Vector2(44, 44)
	%SettingsButton.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	%SettingsButton.add_theme_font_size_override("font_size", 24)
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
		answer.add_theme_font_override("font", FONT_PIXEL_REGULAR)
		answer.add_theme_font_size_override("font_size", 21)
		_set_answer_button_state(answer, "normal")


func get_scenery_for_stage(stage_level: int) -> String:
	if stage_level >= 21:
		return "celestial_sanctum"
	elif stage_level <= 3:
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
		"truth_gold":
			button.text = "⚡ %s  ✓" % original_text
			button.disabled = true
			button.add_theme_color_override("font_disabled_color", Color("6B4200"))
			var truth_style := _flat_card_style(Color("FFF6C8"), Color("E5A823"), 3, 6)
			button.add_theme_stylebox_override("normal", truth_style)
			button.add_theme_stylebox_override("disabled", truth_style)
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
	button.add_theme_font_size_override("font_size", 20)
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
