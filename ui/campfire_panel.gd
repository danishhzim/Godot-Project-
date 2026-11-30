class_name CampfirePanel
extends Control

signal battle_start_requested(stage_level: int)
signal return_requested

const PLAYER_SCENE: PackedScene = preload("res://ui/campfire_player.tscn")
const DOOR_SCENE: PackedScene = preload("res://ui/campfire_door.tscn")
const TUTORIAL_GUIDE_SCRIPT := preload("res://ui/tutorial_guide.gd")
const FONT_PIXEL_BOLD: Font = preload("res://assets/fonts/font_pixel_bold.tres")
const FONT_HANZI: Font = preload("res://assets/fonts/font_hanzi.tres")
const CAMPFIRE_CENTER := Vector2(360.0, 680.0)
const CAMPFIRE_INTERACT_RADIUS := 215.0
const PLAYER_SPAWN_POS := Vector2(360.0, 545.0)

# Battlefield UI Design Palette (matching BattlePanel)
const INK := Color("203A32")
const PARCHMENT := Color("F5E8D3")
const CARD_BG := Color("FAF8F1")
const JADE := Color("287858")
const JADE_DARK := Color("1A5840")
const AMBER_GOLD := Color("E8B650")
const AMBER_SHADOW := Color("8A630E")
const BAMBOO := Color("F3E8C7")
const BAMBOO_SHADOW := Color("9E9276")
const WHITE := Color("FFFFFF")

var _learned_ids: Dictionary = {}
var _initial_gate_complete := false
var _stage_level := 1
var _stage_words: Array[Dictionary] = []
var _current_word_index := 0
var _door: Area2D
var _player: CharacterBody2D
var _campfire_obstacle: StaticBody2D
var _door_hint_timer := 0.0
var _bubble_manually_opened := false
var _was_near_fire := false
var _words_viewed_this_visit: Dictionary = {}
var _prompted_ready_after_reading := false
var _auto_walking_to_gate := false

var _vocab_bubble: PanelContainer
var _word_counter_label: Label
var _word_status_badge: Label
var _word_card_btn: Button
var _hanzi_label: Label
var _pinyin_label: Label
var _english_label: Label
var _prev_word_btn: Button
var _listen_word_btn: Button
var _next_word_btn: Button
var _approach_fire_btn: Button
var _fight_ready_btn: Button
var _ask_lao_btn: Button
var _campfire_guide: Control
var _voice_player: AudioStreamPlayer


func _ready() -> void:
	%BackButton.pressed.connect(_on_back_pressed)
	%ReadyButton.pressed.connect(_on_ready_pressed)
	%NotYetButton.pressed.connect(_on_not_yet_pressed)
	_setup_voice_player()
	_build_campfire_vocab_bubble()
	_apply_battlefield_ui_theme()
	_set_fixed_button_width(%ReadyButton, 320)
	_set_fixed_button_width(%NotYetButton, 320)
	start_learning(1)
	%World.queue_redraw()


func _setup_voice_player() -> void:
	_voice_player = AudioStreamPlayer.new()
	_voice_player.name = "CampfireVoicePlayer"
	if AudioServer.get_bus_index("Voice") >= 0:
		_voice_player.bus = "Voice"
	add_child(_voice_player)


func _build_campfire_vocab_bubble() -> void:
	# Floating prompt pill at the bottom of the clearing when bubble is collapsed
	_approach_fire_btn = Button.new()
	_approach_fire_btn.name = "ApproachFirePrompt"
	_approach_fire_btn.text = "🔥 Walk to Campfire (or Tap Here) to Study Words"
	_approach_fire_btn.position = Vector2(80, 810)
	_approach_fire_btn.size = Vector2(560, 48)
	_approach_fire_btn.focus_mode = Control.FOCUS_NONE
	_approach_fire_btn.z_index = 25
	_style_campfire_button(_approach_fire_btn, Color("14221B"), AMBER_GOLD, Color("0B1410"), 15, WHITE)
	_approach_fire_btn.pressed.connect(func():
		_bubble_manually_opened = true
		_update_bubble_visibility(true)
		_mark_and_play_current_word()
	)
	add_child(_approach_fire_btn)

	# Dedicated Bottom Study Card Dock pinned cleanly below the walkable clearing (Y: 800..1060)
	# This ensures the character NEVER walks over or clips through the text and buttons!
	_vocab_bubble = PanelContainer.new()
	_vocab_bubble.name = "CampfireVocabBubble"
	_vocab_bubble.position = Vector2(48, 800)
	_vocab_bubble.size = Vector2(624, 258)
	_vocab_bubble.visible = false
	_vocab_bubble.z_index = 25
	var bubble_style := StyleBoxFlat.new()
	bubble_style.bg_color = Color("1A2B23", 0.96)
	bubble_style.border_color = AMBER_GOLD
	bubble_style.set_border_width_all(3)
	bubble_style.border_width_bottom = 6
	bubble_style.set_corner_radius_all(14)
	bubble_style.shadow_color = Color(0, 0, 0, 0.45)
	bubble_style.shadow_size = 12
	bubble_style.content_margin_left = 16
	bubble_style.content_margin_right = 16
	bubble_style.content_margin_top = 10
	bubble_style.content_margin_bottom = 12
	_vocab_bubble.add_theme_stylebox_override("panel", bubble_style)
	add_child(_vocab_bubble)

	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 8)
	_vocab_bubble.add_child(col)

	# Top row: Word counter + Status indicator + Minimize X
	var top_row := HBoxContainer.new()
	top_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_row.add_theme_constant_override("separation", 8)
	col.add_child(top_row)

	_word_counter_label = Label.new()
	_word_counter_label.text = "🔥 Campfire Scroll · 1 / 8"
	_word_counter_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_word_counter_label.add_theme_font_size_override("font_size", 18)
	_word_counter_label.add_theme_color_override("font_color", AMBER_GOLD)
	top_row.add_child(_word_counter_label)

	_word_status_badge = Label.new()
	_word_status_badge.text = "Tap word to hear 🔊"
	_word_status_badge.add_theme_font_size_override("font_size", 16)
	_word_status_badge.add_theme_color_override("font_color", Color("7BE495"))
	top_row.add_child(_word_status_badge)

	var close_bubble_btn := Button.new()
	close_bubble_btn.text = "✕"
	close_bubble_btn.custom_minimum_size = Vector2(34, 30)
	close_bubble_btn.focus_mode = Control.FOCUS_NONE
	_style_campfire_button(close_bubble_btn, Color("283930"), Color("3D5245"), Color("131C17"), 14, Color("D1DDD6"))
	close_bubble_btn.pressed.connect(func():
		_bubble_manually_opened = false
		_vocab_bubble.visible = false
		_approach_fire_btn.visible = true
	)
	top_row.add_child(close_bubble_btn)

	# Center Interactive Word Card (Warm Aged Parchment with Dark Ink Hanzi)
	_word_card_btn = Button.new()
	_word_card_btn.custom_minimum_size = Vector2(0, 126)
	_word_card_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_word_card_btn.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_word_card_btn.focus_mode = Control.FOCUS_NONE
	_style_campfire_button(_word_card_btn, Color("F6EEDD"), Color("D4C5A5"), Color("9A8968"), 16, INK)
	_word_card_btn.pressed.connect(_mark_and_play_current_word)
	col.add_child(_word_card_btn)

	var word_inner := VBoxContainer.new()
	word_inner.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	word_inner.alignment = BoxContainer.ALIGNMENT_CENTER
	word_inner.add_theme_constant_override("separation", 2)
	word_inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_word_card_btn.add_child(word_inner)

	_hanzi_label = Label.new()
	_hanzi_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hanzi_label.add_theme_font_override("font", FONT_HANZI)
	_hanzi_label.add_theme_font_size_override("font_size", 40)
	_hanzi_label.add_theme_color_override("font_color", Color("1F342B"))
	_hanzi_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	word_inner.add_child(_hanzi_label)

	_pinyin_label = Label.new()
	_pinyin_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_pinyin_label.add_theme_font_size_override("font_size", 22)
	_pinyin_label.add_theme_color_override("font_color", Color("1E7453"))
	_pinyin_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	word_inner.add_child(_pinyin_label)

	_english_label = Label.new()
	_english_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_english_label.add_theme_font_size_override("font_size", 19)
	_english_label.add_theme_color_override("font_color", Color("2B3A33"))
	_english_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	word_inner.add_child(_english_label)

	# Bottom Row: Tactile Prev / Listen / Next buttons
	var nav_row := HBoxContainer.new()
	nav_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nav_row.add_theme_constant_override("separation", 10)
	col.add_child(nav_row)

	_prev_word_btn = Button.new()
	_prev_word_btn.text = "◀ Prev"
	_prev_word_btn.custom_minimum_size = Vector2(130, 46)
	_prev_word_btn.focus_mode = Control.FOCUS_NONE
	_style_campfire_button(_prev_word_btn, Color("283930"), Color("3E5347"), Color("131C17"), 15, WHITE)
	_prev_word_btn.pressed.connect(_on_prev_word_pressed)
	nav_row.add_child(_prev_word_btn)

	_listen_word_btn = Button.new()
	_listen_word_btn.text = "🔊 Listen"
	_listen_word_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_listen_word_btn.custom_minimum_size = Vector2(160, 46)
	_listen_word_btn.focus_mode = Control.FOCUS_NONE
	_style_campfire_button(_listen_word_btn, AMBER_GOLD, Color("F5C563"), AMBER_SHADOW, 16, Color("1C2922"))
	_listen_word_btn.pressed.connect(_mark_and_play_current_word)
	nav_row.add_child(_listen_word_btn)

	_next_word_btn = Button.new()
	_next_word_btn.text = "Next ▶"
	_next_word_btn.custom_minimum_size = Vector2(130, 46)
	_next_word_btn.focus_mode = Control.FOCUS_NONE
	_style_campfire_button(_next_word_btn, JADE, Color("3BA57A"), JADE_DARK, 15, WHITE)
	_next_word_btn.pressed.connect(_on_next_word_pressed)
	nav_row.add_child(_next_word_btn)

	# Floating "Ready to Fight" popup button shown next to the player when they choose "Not yet"
	_fight_ready_btn = Button.new()
	_fight_ready_btn.name = "FightReadyPopupButton"
	_fight_ready_btn.text = "⚔ Fight Boss!"
	_fight_ready_btn.size = Vector2(204, 48)
	_fight_ready_btn.focus_mode = Control.FOCUS_NONE
	_fight_ready_btn.visible = false
	_fight_ready_btn.z_index = 26
	_style_campfire_button(_fight_ready_btn, JADE, AMBER_GOLD, JADE_DARK, 15, WHITE)
	_fight_ready_btn.pressed.connect(_start_walk_to_gate_and_fight)
	add_child(_fight_ready_btn)

	# Campfire Companion: Master Lao NPC button in the upper-right clearing
	_ask_lao_btn = Button.new()
	_ask_lao_btn.name = "AskMasterLaoButton"
	_ask_lao_btn.text = "👴 Master Lao"
	_ask_lao_btn.position = Vector2(534, 178)
	_ask_lao_btn.size = Vector2(162, 42)
	_ask_lao_btn.focus_mode = Control.FOCUS_NONE
	_ask_lao_btn.z_index = 25
	_style_campfire_button(_ask_lao_btn, Color("2B1E42"), Color("E8B650"), Color("181026"), 14, WHITE)
	_ask_lao_btn.pressed.connect(_on_ask_master_lao_pressed)
	add_child(_ask_lao_btn)

	_campfire_guide = TUTORIAL_GUIDE_SCRIPT.new()
	_campfire_guide.name = "CampfireStoryGuide"
	add_child(_campfire_guide)

	# Make sure ConfirmOverlay stays on top of everything
	if has_node("%ConfirmOverlay"):
		move_child(%ConfirmOverlay, get_child_count() - 1)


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
	return 18.0


func _apply_battlefield_ui_theme() -> void:
	var top_safe := _get_top_safe_margin()
	if has_node("Background"):
		($Background as ColorRect).color = Color("0D1512")
	if has_node("Header"):
		var header := $Header as PanelContainer
		header.offset_left = 24.0
		header.offset_top = top_safe
		header.offset_right = 696.0
		header.offset_bottom = top_safe + 116.0
		var header_style := StyleBoxFlat.new()
		header_style.bg_color = Color("14221C", 0.92)
		header_style.border_color = AMBER_GOLD
		header_style.set_border_width_all(2)
		header_style.border_width_bottom = 4
		header_style.set_corner_radius_all(12)
		header_style.shadow_color = Color(0, 0, 0, 0.4)
		header_style.shadow_size = 6
		header_style.content_margin_left = 16
		header_style.content_margin_right = 16
		header_style.content_margin_top = 8
		header_style.content_margin_bottom = 8
		header.add_theme_stylebox_override("panel", header_style)
	%Title.add_theme_font_override("font", FONT_PIXEL_BOLD)
	%Title.add_theme_color_override("font_color", AMBER_GOLD)
	%Title.add_theme_font_size_override("font_size", 21)
	%Instructions.visible = false
	%ProgressLabel.add_theme_color_override("font_color", Color("D6E4DC"))
	%ProgressLabel.add_theme_font_size_override("font_size", 16)
	%DoorHint.offset_top = top_safe + 124.0
	%DoorHint.offset_bottom = top_safe + 158.0
	if is_instance_valid(_ask_lao_btn):
		_ask_lao_btn.position = Vector2(520.0, top_safe + 164.0)
		_ask_lao_btn.size = Vector2(176.0, 44.0)
	%DoorHint.add_theme_color_override("font_color", WHITE)
	%DoorHint.add_theme_color_override("font_outline_color", Color("101A16"))
	%DoorHint.add_theme_constant_override("outline_size", 6)
	_style_campfire_button(%BackButton, Color("22332A"), Color("354C3E"), Color("101915"), 14, Color("E1ECE6"))
	_style_campfire_button(%ReadyButton, JADE, Color("3BA57A"), JADE_DARK, 16, WHITE)
	_style_campfire_button(%NotYetButton, Color("22332A"), Color("354C3E"), Color("101915"), 15, Color("E1ECE6"))


func _style_campfire_button(button: Button, base_bg: Color, border_col: Color, shadow_col: Color, font_sz: int, fg_col: Color) -> void:
	button.add_theme_color_override("font_color", fg_col)
	button.add_theme_color_override("font_hover_color", fg_col)
	button.add_theme_color_override("font_pressed_color", fg_col)
	button.add_theme_font_size_override("font_size", font_sz)
	var st_normal := StyleBoxFlat.new()
	st_normal.bg_color = base_bg
	st_normal.border_color = border_col
	st_normal.set_border_width_all(2)
	st_normal.border_width_bottom = 4
	st_normal.set_corner_radius_all(6)
	button.add_theme_stylebox_override("normal", st_normal)

	var st_hover := StyleBoxFlat.new()
	st_hover.bg_color = base_bg.lightened(0.08)
	st_hover.border_color = border_col.lightened(0.12)
	st_hover.set_border_width_all(2)
	st_hover.border_width_bottom = 4
	st_hover.set_corner_radius_all(6)
	button.add_theme_stylebox_override("hover", st_hover)

	var st_pressed := StyleBoxFlat.new()
	st_pressed.bg_color = base_bg.darkened(0.06)
	st_pressed.border_color = shadow_col
	st_pressed.set_border_width_all(2)
	st_pressed.border_width_bottom = 2
	st_pressed.border_width_top = 4
	st_pressed.set_corner_radius_all(6)
	button.add_theme_stylebox_override("pressed", st_pressed)


func _process(_delta: float) -> void:
	if _door == null or not is_visible_in_tree():
		return
	var is_boss := Curriculum.is_boss_stage(_stage_level)
	var required_word_count := _stage_words.size()
	var unlocked := is_boss or (required_word_count > 0 and (_initial_gate_complete or _learned_ids.size() >= required_word_count))
	_door.call("set_unlocked", unlocked)
	if _door_hint_timer > 0.0:
		_door_hint_timer -= _delta
	else:
		if is_boss:
			%DoorHint.text = "⬆ Gate Open! Challenge the Boss anytime, or study words below."
		elif unlocked:
			%DoorHint.text = "⬆ Gate Unlocked! Walk into the archway to fight!"
		else:
			%DoorHint.text = "🔥 Study all %d words at the campfire first!" % required_word_count

	# Show the floating vocabulary bubble automatically when the player approaches the campfire
	if is_instance_valid(_player) and not _auto_walking_to_gate:
		var near_fire := _player.position.distance_to(CAMPFIRE_CENTER) <= CAMPFIRE_INTERACT_RADIUS
		if near_fire and not _was_near_fire:
			_was_near_fire = true
			_update_bubble_visibility(true)
		elif not near_fire and _was_near_fire:
			_was_near_fire = false
			if not _bubble_manually_opened:
				_update_bubble_visibility(false)

	# Keep the floating "Fight" popup button anchored right next to the player character
	if is_instance_valid(_fight_ready_btn) and _fight_ready_btn.visible and is_instance_valid(_player):
		var target_x := _player.position.x + 48.0 if _player.position.x < 440.0 else _player.position.x - 252.0
		var target_y := _player.position.y - 54.0
		_fight_ready_btn.position = Vector2(clampf(target_x, 24.0, 492.0), clampf(target_y, 175.0, 738.0))


func _update_bubble_visibility(show_bubble: bool) -> void:
	if not is_instance_valid(_vocab_bubble) or not is_instance_valid(_approach_fire_btn):
		return
	if %ConfirmOverlay.visible:
		_vocab_bubble.visible = false
		_approach_fire_btn.visible = false
		if is_instance_valid(_fight_ready_btn):
			_fight_ready_btn.visible = false
		return
	if _auto_walking_to_gate:
		_vocab_bubble.visible = false
		_approach_fire_btn.visible = false
		return
	_vocab_bubble.visible = show_bubble and not _stage_words.is_empty()
	_approach_fire_btn.visible = (not _vocab_bubble.visible) and not _stage_words.is_empty()


func start_learning(stage_level: int = 1, stage_vocabulary: Array[Dictionary] = []) -> void:
	_stage_level = clampi(stage_level, 1, Global.MAX_STAGES)
	if is_visible_in_tree():
		AudioManager.play_campfire_bgm()
	%ConfirmOverlay.visible = false
	_learned_ids.clear()
	_words_viewed_this_visit.clear()
	_prompted_ready_after_reading = false
	_auto_walking_to_gate = false
	if is_instance_valid(_fight_ready_btn):
		_fight_ready_btn.visible = false
		_fight_ready_btn.text = "⚔ Fight Boss!" if Curriculum.is_boss_stage(_stage_level) else "⚔ Ready to Fight!"
	_current_word_index = 0
	_bubble_manually_opened = false
	_was_near_fire = false
	var theme_info: Dictionary = {}
	if %World.has_method("set_theme_for_stage"):
		theme_info = %World.call("set_theme_for_stage", _stage_level)
	if has_node("Background"):
		($Background as ColorRect).color = Color("0D1512")
	if not _load_words(stage_vocabulary):
		return
	%World.queue_redraw()
	for entry in _stage_words:
		var unique_id := str(entry.get("UniqueID", ""))
		if Global.has_learned_vocabulary(unique_id):
			_learned_ids[unique_id] = true
	if _player != null:
		_player.position = PLAYER_SPAWN_POS
	var is_boss := Curriculum.is_boss_stage(_stage_level)
	_initial_gate_complete = is_boss or Global.is_stage_learning_complete(_stage_level) or _learned_ids.size() >= _stage_words.size()
	if _initial_gate_complete and not is_boss:
		Global.set_stage_learning_complete(_stage_level)
	var theme_title := str(theme_info.get("name", "Campfire Vocabulary"))
	if is_boss:
		%Title.text = "Stage %d • %s (Boss Review)" % [_stage_level, theme_title]
		%Instructions.text = "Boss Challenge: Review preceding vocabulary here, or walk through the gate to battle the Realm Guardian!"
	else:
		%Title.text = "Stage %d • %s" % [_stage_level, theme_title]
		%Instructions.text = "Walk to the campfire to open the vocabulary bubble. Click the word or 🔊 Listen to hear it, then click Next ▶!"
	_refresh_progress_labels()
	_refresh_bubble_word()
	_update_bubble_visibility(true)


func has_completed_initial_check() -> bool:
	return _initial_gate_complete


func _load_words(stage_vocabulary: Array[Dictionary]) -> bool:
	if is_instance_valid(_player):
		_player.queue_free()
		_player = null
	if is_instance_valid(_door):
		_door.queue_free()
		_door = null
	if is_instance_valid(_campfire_obstacle):
		_campfire_obstacle.queue_free()
		_campfire_obstacle = null
	_stage_words = stage_vocabulary.duplicate(true) if not stage_vocabulary.is_empty() else Curriculum.get_vocabulary_for_stage(_stage_level)
	if _stage_words.size() < 4:
		%ProgressLabel.text = "Stage %d could not load its vocabulary (%d words found)." % [_stage_level, _stage_words.size()]
		%Instructions.text = Curriculum.get_load_error() if not Curriculum.get_load_error().is_empty() else "Check the category mapping in curriculum.gd."
		return false

	# 1. Solid Physics Collision Blocker on the Campfire so the player cannot walk over the flames
	_campfire_obstacle = StaticBody2D.new()
	_campfire_obstacle.name = "CampfireCollisionObstacle"
	_campfire_obstacle.position = CAMPFIRE_CENTER
	var col_shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 92.0
	col_shape.shape = circle
	_campfire_obstacle.add_child(col_shape)
	%World.add_child(_campfire_obstacle)

	# 2. Player Character spawned in the upper clearing above the campfire collision obstacle
	# so the bottom vocabulary board never covers or blocks the player character.
	_player = PLAYER_SCENE.instantiate() as CharacterBody2D
	_player.position = PLAYER_SPAWN_POS
	%World.add_child(_player)

	# 3. Northern Archway Gate Door aligned with the painted gate in learn1..learn6
	_door = DOOR_SCENE.instantiate() as Area2D
	_door.position = Vector2(360, 320)
	_door.connect("interact_requested", _try_enter_stage)
	%World.add_child(_door)
	return true


func _refresh_bubble_word() -> void:
	if _stage_words.is_empty() or not is_instance_valid(_vocab_bubble):
		return
	_current_word_index = clampi(_current_word_index, 0, _stage_words.size() - 1)
	_words_viewed_this_visit[_current_word_index] = true
	var entry: Dictionary = _stage_words[_current_word_index]
	var unique_id := str(entry.get("UniqueID", ""))
	var is_learned := _learned_ids.has(unique_id) or Global.has_learned_vocabulary(unique_id)

	_word_counter_label.text = "🔥 Campfire Scroll · Word %d / %d" % [_current_word_index + 1, _stage_words.size()]
	_hanzi_label.text = str(entry.get("Mandarin", ""))
	_pinyin_label.text = str(entry.get("Pinyin", ""))
	_english_label.text = str(entry.get("English", ""))

	if is_learned:
		_word_status_badge.text = "✓ Learned (Tap 🔊)"
		_word_status_badge.add_theme_color_override("font_color", JADE)
	else:
		_word_status_badge.text = "• Tap Word / 🔊 to Learn"
		_word_status_badge.add_theme_color_override("font_color", Color("C8641E"))


func _mark_and_play_current_word() -> void:
	if _stage_words.is_empty():
		return
	_current_word_index = clampi(_current_word_index, 0, _stage_words.size() - 1)
	var entry: Dictionary = _stage_words[_current_word_index]
	var unique_id := str(entry.get("UniqueID", ""))
	_play_word_audio(unique_id)
	_on_word_read(unique_id)
	_refresh_bubble_word()


func _play_word_audio(unique_id: String) -> void:
	if unique_id.is_empty() or not is_instance_valid(_voice_player):
		return
	var audio_path := "res://VocabAudio/Godot_Audio/%s.mp3" % unique_id
	if not ResourceLoader.exists(audio_path):
		return
	_voice_player.stream = load(audio_path) as AudioStream
	_voice_player.play()


func _is_autoplay_enabled() -> bool:
	var config := ConfigFile.new()
	if config.load("user://preferences.cfg") == OK:
		return bool(config.get_value("study", "auto_play", false))
	return false


func _on_prev_word_pressed() -> void:
	if _stage_words.is_empty():
		return
	_current_word_index = (_current_word_index - 1 + _stage_words.size()) % _stage_words.size()
	if _is_autoplay_enabled():
		_mark_and_play_current_word()
	else:
		_refresh_bubble_word()


func _on_next_word_pressed() -> void:
	if _stage_words.is_empty():
		return
	# Ensure the current word is also marked learned before advancing
	var current_entry: Dictionary = _stage_words[_current_word_index]
	var was_last_word := (_current_word_index == _stage_words.size() - 1)
	_on_word_read(str(current_entry.get("UniqueID", "")))
	if was_last_word and not _prompted_ready_after_reading and _learned_ids.size() >= _stage_words.size():
		_prompted_ready_after_reading = true
		_show_ready_confirm_overlay()
		return
	_current_word_index = (_current_word_index + 1) % _stage_words.size()
	if _is_autoplay_enabled():
		_mark_and_play_current_word()
	else:
		_refresh_bubble_word()
	_check_prompt_ready_after_reading()


func _on_word_read(unique_id: String) -> void:
	if unique_id.is_empty():
		return
	if not _learned_ids.has(unique_id):
		_learned_ids[unique_id] = true
		Global.mark_vocabulary_learned(unique_id)
	var is_boss := Curriculum.is_boss_stage(_stage_level)
	if (_learned_ids.size() >= _stage_words.size() or is_boss) and not _initial_gate_complete:
		_initial_gate_complete = true
		if not is_boss:
			Global.set_stage_learning_complete(_stage_level)
	_refresh_progress_labels()
	_check_prompt_ready_after_reading()


func _check_prompt_ready_after_reading() -> void:
	if _prompted_ready_after_reading or _auto_walking_to_gate or _stage_words.is_empty():
		return
	if _learned_ids.size() >= _stage_words.size() and _words_viewed_this_visit.size() >= _stage_words.size():
		_prompted_ready_after_reading = true
		_show_ready_confirm_overlay()


func _show_ready_confirm_overlay() -> void:
	# Hide the campfire scroll & floating buttons so they never overlap the Ready to Fight modal
	if is_instance_valid(_vocab_bubble):
		_vocab_bubble.visible = false
	if is_instance_valid(_approach_fire_btn):
		_approach_fire_btn.visible = false
	if is_instance_valid(_fight_ready_btn):
		_fight_ready_btn.visible = false
	var is_boss := Curriculum.is_boss_stage(_stage_level)
	var confirm_title := get_node_or_null("ConfirmOverlay/ConfirmCenter/ConfirmCard/ConfirmContent/ConfirmTitle") as Label
	if is_instance_valid(confirm_title):
		confirm_title.text = "Ready to fight the Boss?" if is_boss else "Ready to fight?"
	%ReadyButton.text = "Yes, Fight!" if is_boss else "Ready to fight"
	%NotYetButton.text = "Not yet"
	%ConfirmOverlay.z_index = 40
	%ConfirmOverlay.visible = true


func _refresh_progress_labels() -> void:
	var is_boss := Curriculum.is_boss_stage(_stage_level)
	if is_boss:
		%ProgressLabel.text = "Boss Stage · Optional Review: %d / %d words explored" % [_learned_ids.size(), _stage_words.size()]
		%DoorHint.text = "⬆ Gate Open! Enter the archway to battle the Realm Guardian!"
	elif _initial_gate_complete:
		%ProgressLabel.text = "All %d words learned! Walk up to the gate to battle." % _stage_words.size()
		%DoorHint.text = "⬆ Gate Unlocked! Walk into the archway to fight!"
	else:
		%ProgressLabel.text = "Words learned: %d / %d" % [_learned_ids.size(), _stage_words.size()]
		%DoorHint.text = "🔥 Study all %d words at the campfire first!" % _stage_words.size()


func _try_enter_stage() -> void:
	if _auto_walking_to_gate:
		return
	for action_name in ["ui_up", "ui_down", "ui_left", "ui_right"]:
		Input.action_release(action_name)
	var is_boss := Curriculum.is_boss_stage(_stage_level)
	if not is_boss and not _initial_gate_complete and _learned_ids.size() < _stage_words.size():
		%DoorHint.text = "Learn all %d words at the campfire first!" % _stage_words.size()
		_door_hint_timer = 1.6
		return
	_show_ready_confirm_overlay()


func _on_ready_pressed() -> void:
	%ConfirmOverlay.visible = false
	_start_walk_to_gate_and_fight()


func _on_not_yet_pressed() -> void:
	%ConfirmOverlay.visible = false
	_bubble_manually_opened = true
	_update_bubble_visibility(true)
	if is_instance_valid(_fight_ready_btn):
		_fight_ready_btn.text = "⚔ Fight Boss!" if Curriculum.is_boss_stage(_stage_level) else "⚔ Ready to Fight!"
		_fight_ready_btn.visible = true


func _start_walk_to_gate_and_fight() -> void:
	if _auto_walking_to_gate:
		return
	_auto_walking_to_gate = true
	%ConfirmOverlay.visible = false
	if is_instance_valid(_fight_ready_btn):
		_fight_ready_btn.visible = false
	if is_instance_valid(_vocab_bubble):
		_vocab_bubble.visible = false
	if is_instance_valid(_approach_fire_btn):
		_approach_fire_btn.visible = false
	if not is_instance_valid(_player) or not _player.has_method("start_auto_walk"):
		battle_start_requested.emit(_stage_level)
		return

	var waypoints: Array[Vector2] = []
	if _player.position.y > 570.0 and absf(_player.position.x - CAMPFIRE_CENTER.x) < 125.0:
		var side_x := 230.0 if _player.position.x <= CAMPFIRE_CENTER.x else 490.0
		waypoints.append(Vector2(side_x, 660.0))
		waypoints.append(Vector2(360.0, 480.0))
	elif _player.position.y > 480.0:
		waypoints.append(Vector2(360.0, 480.0))
	waypoints.append(Vector2(360.0, 325.0))

	if not _player.is_connected("auto_walk_finished", _on_player_reached_gate):
		_player.connect("auto_walk_finished", _on_player_reached_gate, CONNECT_ONE_SHOT)
	_player.call("start_auto_walk", waypoints)


func _on_player_reached_gate() -> void:
	_auto_walking_to_gate = false
	battle_start_requested.emit(_stage_level)


func _on_ask_master_lao_pressed() -> void:
	if not is_instance_valid(_campfire_guide):
		return
	AudioManager.play_ui_click()
	var topic := Curriculum.get_stage_display_topic(_stage_level)
	var is_boss := Curriculum.is_boss_stage(_stage_level)
	var tip_body := "Listen closely to each %s word's tone before choosing. Tones carry half the meaning in Mandarin!" % topic
	var lore_body := "The Realm Guardian ahead tests all the words you've gathered so far. Stay calm, watch the 10-second timer, and use your Power Charms!" if is_boss else "Master all %d words in %s by tapping 🔊 Listen. Once the embers glow bright, the northern archway will unlock!" % [_stage_words.size(), topic]
	_campfire_guide.call("show_tutorial", "campfire_lao_chat", [
		{
			"speaker": "master_lao",
			"pose": "staff",
			"title": "Campfire Wisdom · %s" % topic,
			"body": "Resting by the fire, young warrior? What would you like to ask before entering battle?",
			"choices": [
				{"label": "Study Tip 💡", "next_index": 1},
				{"label": "Realm Lore 📜", "next_index": 2},
			],
		},
		{
			"speaker": "master_lao",
			"pose": "front",
			"title": "Tone & Memory Tip",
			"body": tip_body,
			"cta": "Thank you, Master!",
			"next_index": -99,
		},
		{
			"speaker": "master_lao",
			"pose": "staff",
			"title": "Path Ahead",
			"body": lore_body,
			"cta": "I'm Ready! ⚔",
			"next_index": -99,
		},
	], false)


func _on_back_pressed() -> void:
	_auto_walking_to_gate = false
	if is_instance_valid(_player) and _player.has_method("stop_auto_walk"):
		_player.call("stop_auto_walk")
	for action_name in ["ui_up", "ui_down", "ui_left", "ui_right"]:
		Input.action_release(action_name)
	return_requested.emit()


func _set_fixed_button_width(button: Button, width: float) -> void:
	button.custom_minimum_size = Vector2(width, button.custom_minimum_size.y)
	button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
