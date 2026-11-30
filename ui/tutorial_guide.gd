class_name TutorialGuide
extends Control
## Master Lao (Elder Sage) First-Time User Experience & Codex Guide Overlay.

signal tutorial_dismissed(tutorial_key: String)
signal action_requested(tutorial_key: String)

const INK := Color("203A32")
const PARCHMENT := Color("F5E8D3")
const CARD_BG := Color("FAF8F1")
const JADE := Color("287858")
const JADE_DARK := Color("1C5840")
const AMBER_GOLD := Color("E8B650")
const PURPLE_ACCENT := Color("6E42C1")
const CRIMSON := Color("B44B44")
const MUTED_INK := Color("566C62")
const FONT_PIXEL_BOLD: Font = preload("res://assets/fonts/font_pixel_bold.tres")

var _active_key := ""
var _persist_seen := true
var _steps: Array = []
var _step_index := 0
var _current_target_control: Control = null
var _backdrop: ColorRect
var _banner_card: PanelContainer
var _portrait_frame: PanelContainer
var _portrait_rect: TextureRect
var _speaker_badge: Label
var _title_label: Label
var _body_label: Label
var _step_counter_label: Label
var _actions_row: HBoxContainer
var _choices_row: HBoxContainer
var _next_button: Button
var _skip_button: Button
var _pointer_badge: PanelContainer
var _pointer_label: Label
var _bob_tween: Tween
var _pointer_tween: Tween
var _tex_staff: Texture2D
var _tex_front: Texture2D
var _tex_player_male: Texture2D
var _tex_player_male_angry: Texture2D
var _tex_player_female: Texture2D
var _tex_player_female_angry: Texture2D
var _full_body_text := ""
var _typing_chars := 0.0
var _is_typing := false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	z_index = 60
	if ResourceLoader.exists("res://assets/ui/master_lao_convo.png"):
		_tex_staff = load("res://assets/ui/master_lao_convo.png") as Texture2D
		_tex_front = _tex_staff
	else:
		if ResourceLoader.exists("res://assets/ui/master_lao_staff.png"):
			_tex_staff = load("res://assets/ui/master_lao_staff.png") as Texture2D
		if ResourceLoader.exists("res://assets/ui/master_lao_front.png"):
			_tex_front = load("res://assets/ui/master_lao_front.png") as Texture2D
	if ResourceLoader.exists("res://assets/characters/male/convo_calm.png"):
		_tex_player_male = load("res://assets/characters/male/convo_calm.png") as Texture2D
	elif ResourceLoader.exists("res://assets/characters/male/portrait.png"):
		_tex_player_male = load("res://assets/characters/male/portrait.png") as Texture2D
	if ResourceLoader.exists("res://assets/characters/male/convo_angry.png"):
		_tex_player_male_angry = load("res://assets/characters/male/convo_angry.png") as Texture2D
	else:
		_tex_player_male_angry = _tex_player_male
	if ResourceLoader.exists("res://assets/characters/female/convo_calm.png"):
		_tex_player_female = load("res://assets/characters/female/convo_calm.png") as Texture2D
	elif ResourceLoader.exists("res://assets/characters/female/portrait.png"):
		_tex_player_female = load("res://assets/characters/female/portrait.png") as Texture2D
	if ResourceLoader.exists("res://assets/characters/female/convo_angry.png"):
		_tex_player_female_angry = load("res://assets/characters/female/convo_angry.png") as Texture2D
	else:
		_tex_player_female_angry = _tex_player_female
	_build_ui()


func _process(delta: float) -> void:
	if not visible or not _is_typing:
		return
	_typing_chars += delta * 52.0
	var count := mini(int(_typing_chars), _full_body_text.length())
	_body_label.visible_characters = count
	if count >= _full_body_text.length():
		_finish_typing()


func _finish_typing() -> void:
	_is_typing = false
	_body_label.visible_characters = -1
	_update_choice_or_action_visibility()


func _build_ui() -> void:
	_backdrop = ColorRect.new()
	_backdrop.name = "Backdrop"
	_backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_backdrop.color = Color(0.06, 0.11, 0.09, 0.56)
	_backdrop.gui_input.connect(_on_backdrop_input)
	add_child(_backdrop)

	# Floating Pulsing Callout Pointer (for highlighting Stage 1, Powers tab, etc.)
	_pointer_badge = PanelContainer.new()
	_pointer_badge.name = "PointerBadge"
	_pointer_badge.visible = false
	_pointer_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ptr_style := StyleBoxFlat.new()
	ptr_style.bg_color = AMBER_GOLD
	ptr_style.border_color = INK
	ptr_style.set_border_width_all(2)
	ptr_style.border_width_bottom = 4
	ptr_style.set_corner_radius_all(10)
	ptr_style.content_margin_left = 12
	ptr_style.content_margin_right = 12
	ptr_style.content_margin_top = 6
	ptr_style.content_margin_bottom = 6
	_pointer_badge.add_theme_stylebox_override("panel", ptr_style)
	_pointer_label = Label.new()
	_pointer_label.add_theme_font_size_override("font_size", 18)
	_pointer_label.add_theme_color_override("font_color", INK)
	_pointer_badge.add_child(_pointer_label)
	add_child(_pointer_badge)

	# Bottom Dialog Card matching Battlefield UI palette
	_banner_card = PanelContainer.new()
	_banner_card.name = "MasterLaoBanner"
	_banner_card.anchor_left = 0.0
	_banner_card.anchor_right = 1.0
	_banner_card.anchor_top = 1.0
	_banner_card.anchor_bottom = 1.0
	_banner_card.offset_left = 18.0
	_banner_card.offset_right = -18.0
	_banner_card.offset_top = -350.0
	_banner_card.offset_bottom = -114.0

	var card_style := StyleBoxFlat.new()
	card_style.bg_color = CARD_BG
	card_style.border_color = INK
	card_style.set_border_width_all(3)
	card_style.border_width_bottom = 6
	card_style.set_corner_radius_all(14)
	card_style.shadow_color = Color(0.0, 0.0, 0.0, 0.32)
	card_style.shadow_size = 12
	card_style.content_margin_left = 16
	card_style.content_margin_right = 16
	card_style.content_margin_top = 14
	card_style.content_margin_bottom = 14
	_banner_card.add_theme_stylebox_override("panel", card_style)
	add_child(_banner_card)

	var root_row := HBoxContainer.new()
	root_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root_row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_row.add_theme_constant_override("separation", 14)
	_banner_card.add_child(root_row)

	# Left column: Dynamic Speaker Portrait Frame (Half-Body Conversation Art)
	_portrait_frame = PanelContainer.new()
	_portrait_frame.custom_minimum_size = Vector2(138, 174)
	_portrait_frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var pf_style := StyleBoxFlat.new()
	pf_style.bg_color = PARCHMENT
	pf_style.border_color = JADE_DARK
	pf_style.set_border_width_all(2)
	pf_style.border_width_bottom = 4
	pf_style.set_corner_radius_all(10)
	pf_style.content_margin_left = 6
	pf_style.content_margin_right = 6
	pf_style.content_margin_top = 6
	pf_style.content_margin_bottom = 6
	_portrait_frame.add_theme_stylebox_override("panel", pf_style)
	root_row.add_child(_portrait_frame)

	var portrait_col := VBoxContainer.new()
	portrait_col.alignment = BoxContainer.ALIGNMENT_CENTER
	portrait_col.add_theme_constant_override("separation", 4)
	_portrait_frame.add_child(portrait_col)

	_portrait_rect = TextureRect.new()
	_portrait_rect.custom_minimum_size = Vector2(120, 134)
	_portrait_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_portrait_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_portrait_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_portrait_rect.texture = _tex_staff if _tex_staff != null else _tex_front
	portrait_col.add_child(_portrait_rect)

	_speaker_badge = Label.new()
	_speaker_badge.text = "MASTER LAO"
	_speaker_badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_speaker_badge.add_theme_font_override("font", FONT_PIXEL_BOLD)
	_speaker_badge.add_theme_font_size_override("font_size", 14)
	_speaker_badge.add_theme_color_override("font_color", JADE_DARK)
	portrait_col.add_child(_speaker_badge)

	# Right column: Title, Speech Body, and Controls
	var content_col := VBoxContainer.new()
	content_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content_col.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content_col.add_theme_constant_override("separation", 8)
	root_row.add_child(content_col)

	var top_bar := HBoxContainer.new()
	top_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content_col.add_child(top_bar)

	_title_label = Label.new()
	_title_label.add_theme_font_override("font", FONT_PIXEL_BOLD)
	_title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title_label.add_theme_font_size_override("font_size", 21)
	_title_label.add_theme_color_override("font_color", INK)
	top_bar.add_child(_title_label)

	_step_counter_label = Label.new()
	_step_counter_label.add_theme_font_size_override("font_size", 16)
	_step_counter_label.add_theme_color_override("font_color", MUTED_INK)
	top_bar.add_child(_step_counter_label)

	_body_label = Label.new()
	_body_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_body_label.add_theme_font_size_override("font_size", 18)
	_body_label.add_theme_color_override("font_color", INK)
	content_col.add_child(_body_label)

	_choices_row = HBoxContainer.new()
	_choices_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_choices_row.alignment = BoxContainer.ALIGNMENT_END
	_choices_row.add_theme_constant_override("separation", 8)
	_choices_row.visible = false
	content_col.add_child(_choices_row)

	_actions_row = HBoxContainer.new()
	_actions_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_actions_row.alignment = BoxContainer.ALIGNMENT_END
	_actions_row.add_theme_constant_override("separation", 10)
	content_col.add_child(_actions_row)

	_skip_button = Button.new()
	_skip_button.text = "Dismiss"
	_style_button(_skip_button, PARCHMENT, INK, Vector2(96, 40))
	_skip_button.pressed.connect(_on_skip_pressed)
	_actions_row.add_child(_skip_button)

	_next_button = Button.new()
	_next_button.text = "Next ▸"
	_style_button(_next_button, JADE, Color.WHITE, Vector2(132, 40))
	_next_button.pressed.connect(_on_next_pressed)
	_actions_row.add_child(_next_button)


func _style_button(btn: Button, bg: Color, fg: Color, min_sz: Vector2) -> void:
	btn.custom_minimum_size = min_sz
	btn.focus_mode = Control.FOCUS_NONE
	btn.add_theme_font_size_override("font_size", 18)
	btn.add_theme_color_override("font_color", fg)
	btn.add_theme_color_override("font_hover_color", fg)
	btn.add_theme_color_override("font_pressed_color", fg)
	for pair in [["normal", bg], ["hover", bg.lightened(0.08)], ["pressed", bg.darkened(0.08)]]:
		var st := StyleBoxFlat.new()
		st.bg_color = pair[1]
		st.border_color = INK
		st.set_border_width_all(2)
		st.border_width_bottom = 3
		st.set_corner_radius_all(8)
		st.content_margin_left = 12
		st.content_margin_right = 12
		btn.add_theme_stylebox_override(pair[0], st)


func show_tutorial(tutorial_key: String, steps: Array, persist_seen: bool = true) -> void:
	if steps.is_empty():
		return
	_active_key = tutorial_key
	_persist_seen = persist_seen
	_steps = steps.duplicate(true)
	_step_index = 0
	visible = true
	_render_current_step()
	_animate_entrance()


func _apply_speaker_visuals(step: Dictionary) -> void:
	var speaker := str(step.get("speaker", "master_lao")).to_lower()
	var pf_style := _portrait_frame.get_theme_stylebox("panel") as StyleBoxFlat
	if speaker == "player":
		var is_female := Global.selected_character.to_lower() == "female"
		var expr := str(step.get("expression", "")).to_lower()
		if expr.is_empty():
			var body_low := str(step.get("body", "")).to_lower()
			if body_low.contains("!") and (body_low.contains("blade") or body_low.contains("fight") or body_low.contains("clash") or body_low.contains("conquer") or body_low.contains("strike") or body_low.contains("shatter") or body_low.contains("stand aside") or body_low.contains("tricks") or body_low.contains("cold") or body_low.contains("back down")):
				expr = "angry"
			else:
				expr = "calm"
		var use_angry := expr in ["angry", "fierce", "battle", "determined"]
		if is_female:
			_portrait_rect.texture = _tex_player_female_angry if (use_angry and _tex_player_female_angry != null) else _tex_player_female
		else:
			_portrait_rect.texture = _tex_player_male_angry if (use_angry and _tex_player_male_angry != null) else _tex_player_male
		var custom_name := str(step.get("speaker_name", ""))
		if custom_name.is_empty():
			custom_name = "SWORDSWOMAN" if is_female else "SWORDSMAN"
		_speaker_badge.text = custom_name.to_upper()
		_speaker_badge.add_theme_color_override("font_color", CRIMSON if use_angry else JADE_DARK)
		if pf_style:
			pf_style.border_color = CRIMSON if use_angry else JADE
			pf_style.bg_color = Color("FDF0EC") if use_angry else Color("E6F4EC")
	elif speaker == "boss":
		var boss_tex: Texture2D = null
		var custom_portrait := str(step.get("boss_portrait", ""))
		if not custom_portrait.is_empty() and ResourceLoader.exists(custom_portrait):
			boss_tex = load(custom_portrait) as Texture2D
		if boss_tex == null:
			var frames_path := str(step.get("boss_frames", ""))
			if frames_path.contains("sovereign_dragon") and ResourceLoader.exists("res://assets/characters/sovereign_dragon/convo_closeup.png"):
				boss_tex = load("res://assets/characters/sovereign_dragon/convo_closeup.png") as Texture2D
			elif not frames_path.is_empty() and ResourceLoader.exists(frames_path):
				var sf := load(frames_path) as SpriteFrames
				if sf and sf.has_animation("idle") and sf.get_frame_count("idle") > 0:
					boss_tex = sf.get_frame_texture("idle", 0)
		_portrait_rect.texture = boss_tex if boss_tex != null else _tex_front
		_speaker_badge.text = str(step.get("speaker_name", "GUARDIAN")).to_upper()
		_speaker_badge.add_theme_color_override("font_color", CRIMSON)
		if pf_style:
			pf_style.border_color = CRIMSON
			pf_style.bg_color = Color("FBEAEA")
	else:
		var pose := str(step.get("pose", "staff"))
		if pose == "front" and _tex_front != null:
			_portrait_rect.texture = _tex_front
		elif _tex_staff != null:
			_portrait_rect.texture = _tex_staff
		_speaker_badge.text = str(step.get("speaker_name", "MASTER LAO")).to_upper()
		_speaker_badge.add_theme_color_override("font_color", JADE_DARK)
		if pf_style:
			pf_style.border_color = AMBER_GOLD
			pf_style.bg_color = PARCHMENT
		_speaker_badge.add_theme_color_override("font_color", PURPLE_ACCENT)
		if pf_style:
			pf_style.border_color = PURPLE_ACCENT
			pf_style.bg_color = PARCHMENT


func _update_choice_or_action_visibility() -> void:
	var step: Dictionary = _steps[_step_index] if (_step_index < _steps.size() and _steps[_step_index] is Dictionary) else {}
	var choices: Variant = step.get("choices", [])
	var has_choices := choices is Array and not (choices as Array).is_empty()
	_choices_row.visible = has_choices and not _is_typing
	_actions_row.visible = not _choices_row.visible


func _render_current_step() -> void:
	var step: Dictionary = _steps[_step_index] if _steps[_step_index] is Dictionary else {}
	_apply_speaker_visuals(step)

	_title_label.text = str(step.get("title", "Elder Sage Master Lao"))
	_full_body_text = str(step.get("body", ""))
	_body_label.text = _full_body_text
	_typing_chars = 0.0
	_is_typing = not _full_body_text.is_empty()
	_body_label.visible_characters = 0 if _is_typing else -1
	_step_counter_label.text = "%d / %d" % [_step_index + 1, _steps.size()] if _steps.size() > 1 else ""

	for c in _choices_row.get_children():
		c.queue_free()
	var choices: Variant = step.get("choices", [])
	if choices is Array and not (choices as Array).is_empty():
		for i in range((choices as Array).size()):
			var ch: Dictionary = (choices as Array)[i]
			var c_btn := Button.new()
			c_btn.text = str(ch.get("label", "Continue"))
			_style_button(c_btn, JADE if i == 0 else AMBER_GOLD, Color.WHITE if i == 0 else INK, Vector2(120, 40))
			var next_idx := int(ch.get("next_index", _step_index + 1))
			c_btn.pressed.connect(_on_choice_pressed.bind(next_idx))
			_choices_row.add_child(c_btn)

	var is_last := (_step_index >= _steps.size() - 1)
	var custom_cta := str(step.get("cta", ""))
	if not custom_cta.is_empty():
		_next_button.text = custom_cta
	else:
		_next_button.text = "Got It!" if is_last else "Next ▸"
	_skip_button.visible = _steps.size() > 1 and not is_last
	_update_choice_or_action_visibility()

	var ptr_text := str(step.get("pointer_text", ""))
	var ptr_pos: Variant = step.get("pointer_pos", null)
	var target_ctrl: Variant = step.get("target_control", null)
	var pointer_inside_top := bool(step.get("pointer_inside_top", false))
	var banner_pos := str(step.get("banner_pos", "bottom"))
	_position_banner(banner_pos)

	if target_ctrl is Control and is_instance_valid(target_ctrl):
		_current_target_control = target_ctrl as Control
		call_deferred("_scroll_and_position_pointer_to_target", _current_target_control, ptr_text, pointer_inside_top)
	elif not ptr_text.is_empty() and ptr_pos is Vector2:
		_current_target_control = null
		_pointer_badge.visible = true
		_pointer_label.text = ptr_text
		_pointer_badge.position = ptr_pos
		_start_pointer_bounce(ptr_pos)
	else:
		_current_target_control = null
		_pointer_badge.visible = false
		if _pointer_tween and _pointer_tween.is_running():
			_pointer_tween.kill()


func _position_banner(mode: String) -> void:
	if not is_instance_valid(_banner_card):
		return
	if mode == "top":
		_banner_card.anchor_top = 0.0
		_banner_card.anchor_bottom = 0.0
		_banner_card.offset_top = 240.0
		_banner_card.offset_bottom = 496.0
	else:
		_banner_card.anchor_top = 1.0
		_banner_card.anchor_bottom = 1.0
		_banner_card.offset_top = -360.0
		_banner_card.offset_bottom = -104.0


func _scroll_and_position_pointer_to_target(target: Control, text: String, inside_top: bool = false) -> void:
	if not is_instance_valid(target) or not target.is_inside_tree():
		return
	# Scroll parent ScrollContainer if any so the target is fully visible
	var parent_node := target.get_parent()
	while parent_node != null and not (parent_node is ScrollContainer):
		parent_node = parent_node.get_parent()
	if parent_node is ScrollContainer:
		var scroll_c := parent_node as ScrollContainer
		var target_top := target.get_global_position().y - scroll_c.get_global_position().y + scroll_c.scroll_vertical
		var target_mid := target_top - scroll_c.size.y * 0.5 + target.size.y * 0.5
		scroll_c.scroll_vertical = maxi(0, int(target_mid))
		await get_tree().process_frame
		await get_tree().process_frame

	if not is_instance_valid(target) or not is_inside_tree() or not visible:
		return
	_pointer_badge.visible = true
	_pointer_label.text = text
	_pointer_badge.reset_size()
	await get_tree().process_frame
	if not is_instance_valid(target) or not is_inside_tree() or not visible:
		return

	var t_rect := target.get_global_rect()
	var b_size := _pointer_badge.size
	if b_size.x <= 0.0:
		b_size = Vector2(220, 36)
	var vp_w := get_viewport_rect().size.x
	if vp_w <= 10.0:
		vp_w = 720.0
	var px := clampf(t_rect.position.x + (t_rect.size.x - b_size.x) * 0.5, 16.0, vp_w - b_size.x - 16.0)
	var py := t_rect.position.y - b_size.y - 10.0
	if inside_top:
		py = t_rect.position.y + 18.0
	elif py < 120.0:
		py = t_rect.position.y + t_rect.size.y + 10.0
	var final_pos := Vector2(px, py)
	_pointer_badge.position = final_pos
	_start_pointer_bounce(final_pos)


func _animate_entrance() -> void:
	_banner_card.modulate.a = 0.0
	_banner_card.offset_top = -310.0
	_banner_card.offset_bottom = -74.0
	var tw := create_tween().set_parallel(true)
	tw.tween_property(_banner_card, "modulate:a", 1.0, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(_banner_card, "offset_top", -350.0, 0.26).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(_banner_card, "offset_bottom", -114.0, 0.26).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	if _bob_tween and _bob_tween.is_running():
		_bob_tween.kill()
	_portrait_rect.pivot_offset = _portrait_rect.custom_minimum_size * 0.5
	_bob_tween = create_tween().set_loops().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_bob_tween.tween_property(_portrait_rect, "scale", Vector2(1.04, 0.97), 0.75)
	_bob_tween.tween_property(_portrait_rect, "scale", Vector2(0.98, 1.03), 0.75)


func _start_pointer_bounce(base_pos: Vector2) -> void:
	if _pointer_tween and _pointer_tween.is_running():
		_pointer_tween.kill()
	_pointer_tween = create_tween().set_loops().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_pointer_tween.tween_property(_pointer_badge, "position:y", base_pos.y - 8.0, 0.55)
	_pointer_tween.tween_property(_pointer_badge, "position:y", base_pos.y + 2.0, 0.55)


func _on_backdrop_input(event: InputEvent) -> void:
	if (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT) or (event is InputEventScreenTouch and event.pressed):
		_on_next_pressed()


func _on_choice_pressed(next_idx: int) -> void:
	AudioManager.play_ui_click()
	if next_idx >= 0 and next_idx < _steps.size():
		_step_index = next_idx
		_render_current_step()
		return
	var finished_key := _active_key
	_close_guide()
	tutorial_dismissed.emit(finished_key)


func _on_next_pressed() -> void:
	if _is_typing:
		_finish_typing()
		return
	var step: Dictionary = _steps[_step_index] if (_step_index < _steps.size() and _steps[_step_index] is Dictionary) else {}
	var choices: Variant = step.get("choices", [])
	if choices is Array and not (choices as Array).is_empty():
		return
	AudioManager.play_ui_click()
	var triggers_action := bool(step.get("trigger_action", false))
	var explicit_next := int(step.get("next_index", -1))
	if explicit_next >= 0 and explicit_next < _steps.size():
		_step_index = explicit_next
		_render_current_step()
		return
	if explicit_next == -99:
		var end_key := _active_key
		_close_guide()
		if triggers_action:
			action_requested.emit(end_key)
		tutorial_dismissed.emit(end_key)
		return
	if _step_index < _steps.size() - 1:
		_step_index += 1
		_render_current_step()
		return
	var finished_key := _active_key
	_close_guide()
	if triggers_action:
		action_requested.emit(finished_key)
	tutorial_dismissed.emit(finished_key)


func _on_skip_pressed() -> void:
	AudioManager.play_ui_click()
	var finished_key := _active_key
	_close_guide()
	tutorial_dismissed.emit(finished_key)


func _close_guide() -> void:
	_is_typing = false
	if _bob_tween and _bob_tween.is_running():
		_bob_tween.kill()
	if _pointer_tween and _pointer_tween.is_running():
		_pointer_tween.kill()
	visible = false
	_current_target_control = null
	if _persist_seen and not _active_key.is_empty():
		Global.mark_tutorial_seen(_active_key)
