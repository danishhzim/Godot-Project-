extends Control
## Mandarin Conquest app shell and navigation for the full 20-stage campaign.

enum FlowScreen { TITLE, AUTH, WELCOME, CHARACTER_SELECT, APP }
enum AppTab { PLAY, CODEX, POWERS, PROFILE, SETTINGS, LEADERBOARDS }

const SESSION_PATH := "user://session.cfg"
const MAX_STAGES := 21
const MAP_STAGES_COUNT := 20
const BOSS_STAGES: Array[int] = [3, 6, 9, 12, 15, 18, 20, 21]
const MAP_ART_WIDTH := 360.0
const MAP_ART_HEIGHT := 6000.0
const MAP_STAGE_POSITIONS: Array[Vector2] = [
	# Zone 1 (Meadow, Stages 1..3)
	Vector2(180.5, 5817.5), # Stage 1 (Meadow start circle)
	Vector2(264.5, 5476.5), # Stage 2 (Meadow right stone pedestal)
	Vector2(180.0, 5128.0), # Stage 3 (Boss - Meadow stone guardian dais)
	# Zone 2 (Autumn, Stages 4..6)
	Vector2(97.0, 4854.5),  # Stage 4 (Autumn bottom-left circle)
	Vector2(180.0, 4478.5), # Stage 5 (Autumn middle road circle)
	Vector2(265.0, 4120.0), # Stage 6 (Boss - Autumn windmill plaza)
	# Zone 3 (Beach / Desert, Stages 7..9)
	Vector2(190.0, 3905.0), # Stage 7 (Beach road entrance circle)
	Vector2(98.5, 3553.0),  # Stage 8 (Beach road left bend circle)
	Vector2(182.0, 3144.5), # Stage 9 (Boss - Coastal shore circle)
	# Zone 4 (Market Town, Stages 10..12)
	Vector2(190.0, 2895.5), # Stage 10 (Town entrance cobblestone circle)
	Vector2(96.5, 2554.0),  # Stage 11 (Town left bend circle)
	Vector2(181.5, 2141.0), # Stage 12 (Boss - Town upper plaza circle)
	# Zone 5 (Snowy, Stages 13..15)
	Vector2(181.0, 1867.0), # Stage 13 (Snowy road entrance circle)
	Vector2(270.0, 1514.5), # Stage 14 (Mid snow path right circle)
	Vector2(179.5, 1146.5), # Stage 15 (Boss - Mountain summit icy circle)
	# Zone 6 (Volcano / Endgame Castle, Stages 16..20)
	Vector2(179.5, 891.0),  # Stage 16 (Volcano lower entrance circle)
	Vector2(214.5, 751.5),  # Stage 17 (Volcanic lower-mid road circle)
	Vector2(266.5, 564.5),  # Stage 18 (Boss - Volcanic ridge rune circle)
	Vector2(195.5, 342.0),  # Stage 19 (Castle approach road circle)
	Vector2(98.5, 110.0),   # Stage 20 (Final Boss - Demon Castle giant plaza)
]
const MAP_NODE_REGIONS := {
	"boss_completed": Rect2(35, 48, 110, 100),
	"boss_current": Rect2(170, 18, 125, 150),
	"boss_locked": Rect2(330, 45, 112, 115),
	"normal_completed": Rect2(475, 48, 80, 83),
	"normal_current": Rect2(580, 18, 102, 130),
	"normal_locked": Rect2(708, 48, 82, 87),
}
const BATTLE_PANEL_SCENE: PackedScene = preload("res://ui/battle_panel.tscn")
const CAMPFIRE_PANEL_SCENE: PackedScene = preload("res://ui/campfire_panel.tscn")
const TUTORIAL_GUIDE_SCRIPT := preload("res://ui/tutorial_guide.gd")
const PIXEL_STYLE := preload("res://ui/pixel_style.gd")
const POWERUP_CATALOG := preload("res://combat/powerup_catalog.gd")
const STAGE_NODE_ATLAS: Texture2D = preload("res://assets/map_nodes/level_node.png")
const FONT_PIXEL_BOLD: Font = preload("res://assets/fonts/font_pixel_bold.tres")
const FONT_HANZI: Font = preload("res://assets/fonts/font_hanzi.tres")
const WELCOME_SECONDS := 1.35
const CODEX_CHUNK_SIZE := 10
const NORMAL_NODE_SIZE := Vector2(96, 96)
const BOSS_NODE_SIZE := Vector2(136, 136)
const UAT_FEEDBACK_URL := "https://mandarin-conquest.vercel.app/#feedback"
const APP_VERSION_CODE := 13
const APP_VERSION_NAME := "1.0"
const VERSION_CHECK_URL := "https://mandarin-conquest.vercel.app/version.json"

const WHITE := Color("FFFFFF")
const CHARCOAL := Color("1A241F")
const MUTED := Color("5A665E")
const RICE_PAPER := Color("F6F4EB")
const PARCHMENT_CARD := Color("FAF8F0")
const JADE_BORDER := Color("1C2B24")
const JADE_SHADOW := Color("101A15")

const YELLOW := Color("E5A823")
const YELLOW_PRESS := Color("C48A14")
const ORANGE := Color("D95A2B")
const TEAL := Color("26785E")
const NAV_YELLOW := Color("23312B")
const CARD := Color("FAF8F0")
const JADE := Color("26855F")
const JADE_DARK := Color("185A47")
const JADE_PRESS := Color("144B35")

const AMBER_GOLD := Color("E5A823")
const AMBER_SHADOW := Color("8A630E")
const BAMBOO := Color("EDE4CE")
const BAMBOO_SHADOW := Color("9E9276")
const CRIMSON := Color("C23B3B")
const CRIMSON_SHADOW := Color("6B1E1E")
const NAV_DARK := Color("1D2B24")

const ZONE_1_MIN_Y := 5000.0
const ZONE_1_MAX_Y := 5950.0
const ZONE_2_MIN_Y := 4000.0
const ZONE_2_MAX_Y := 5000.0
const ZONE_3_MIN_Y := 3000.0
const ZONE_3_MAX_Y := 4000.0
const ZONE_4_MIN_Y := 2000.0
const ZONE_4_MAX_Y := 3000.0
const ZONE_5_MIN_Y := 1000.0
const ZONE_5_MAX_Y := 2000.0
const ZONE_6_MIN_Y := 20.0
const ZONE_6_MAX_Y := 1000.0

var _auth_is_sign_up := true
var _auth_quick_chips_row: HFlowContainer = null
var _forgot_password_btn: Button = null
var _welcome_running := false
var _battle_panel: BattlePanel
var _campfire_panel: CampfirePanel
var _current_displayed_stage := 1
var _pending_stage_choice := 1
var _pending_stage_vocabulary: Array[Dictionary] = []
var _stage_buttons: Array[TextureButton] = []
var _stage_score_labels: Array[Label] = []
var _stage_button_tweens: Dictionary = {}
var _stage_indicator: Control = null
var _stage_indicator_tween: Tween = null
var _zone1_clouds_container: Control = null
var _zone1_clouds: Array[Dictionary] = []
var _clouds_time: float = 0.0
var _zone2_leaves_container: Control = null
var _zone2_leaves: Array[Dictionary] = []
var _leaves_time: float = 0.0
var _zone3_weather_container: Control = null
var _zone3_weather_sprites: Array[Dictionary] = []
var _zone3_time: float = 0.0
var _zone4_petals_container: Control = null
var _zone4_petals: Array[Dictionary] = []
var _zone4_time: float = 0.0
var _zone5_snow_container: Control = null
var _zone5_snow_sprites: Array[Dictionary] = []
var _zone5_time: float = 0.0
var _zone6_fiery_container: Control = null
var _zone6_fiery_sprites: Array[Dictionary] = []
var _zone6_time: float = 0.0
var _map_life_time: float = 0.0
var _map_road_container: Control = null
var _map_road_dots: Array[Dictionary] = []
var _map_road_sparks: Array[Dictionary] = []
var _map_ambient_glows_container: Control = null
var _map_ambient_glows: Array[Dictionary] = []
var _map_birds_container: Control = null
var _map_birds: Array[Dictionary] = []
var _map_mini_hero_container: Control = null
var _map_mini_hero_sprite: TextureRect = null
var _map_mini_hero_aura: TextureRect = null
var _map_mini_hero_shadow: Panel = null
var _map_mini_hero_tag: PanelContainer = null
var _map_mini_hero_sparks: Array[Dictionary] = []
var _map_mini_hero_frames: Array[Texture2D] = []
var _map_mini_hero_gender: String = ""
var _map_mini_hero_base_pos: Vector2 = Vector2.ZERO
var _map_fx_sprites_container: Control = null
var _map_fx_sprites: Array[Dictionary] = []
var _map_glow_texture: Texture2D = null
var _map_bird_textures: Array[Texture2D] = []
var _map_flame_textures: Array[Texture2D] = []
var _map_butterfly_textures: Array[Texture2D] = []
var _map_sparkle_textures: Array[Texture2D] = []
var _custom_zone_map_rects: Array[Dictionary] = []
var _saved_map_scroll_v: int = -1
var _return_stage_focus: int = -1
var _world_nav_rail: PanelContainer = null
var _world_nav_buttons: Array[Button] = []
var _world_nav_tween: Tween = null
var _map_touch_active := false
var _active_touch_scroll: ScrollContainer = null
var _touch_drag_accum := 0.0
var _title_logo: Control = null
var _title_mandarin_rect: TextureRect = null
var _title_conquest_rect: TextureRect = null
var _title_mandarin_banner: PanelContainer = null
var _title_flash_rect: ColorRect = null
var _title_shake_tween: Tween = null
var _auth_title_logo: TextureRect = null
var _title_logo_tween: Tween = null
var _start_label_tween: Tween = null
var _title_leaving := false
var _codex_page: Control
var _codex_scroll: ScrollContainer
var _codex_list: VBoxContainer
var _codex_rows_container: VBoxContainer
var _codex_empty_label: Label
var _codex_search: LineEdit
var _codex_category: OptionButton
var _codex_audio: AudioStreamPlayer
var _codex_row_pool: Array[PanelContainer] = []
var _codex_row_style: StyleBoxFlat
var _codex_filtered_entries: Array[Dictionary] = []
var _codex_rendered_count := 0
var _codex_loading_chunk := false
var _codex_dirty := true
var _current_app_tab: int = -1
var _switching_tab := false
var _map_dirty := true
var _last_map_layout_width: float = -1.0
var _powers_dirty := true
var _profile_dirty := true
var _nav_style_cache: Dictionary = {}
var _powerups_page: Control
var _powerups_list: VBoxContainer
var _power_loadout_slots: HBoxContainer
var _powerup_equip_buttons: Dictionary = {}
var _equip_overlay: Control
var _equip_title_label: Label
var _equip_power_list: VBoxContainer
var _equip_buttons: Dictionary = {}
var _pending_battle_vocabulary: Array[Dictionary] = []
var _voice_slider: HSlider
var _autoplay_toggle: CheckButton
var _mute_music_toggle: CheckButton
var _mute_sfx_toggle: CheckButton
var _mute_voice_toggle: CheckButton
var _header_name: Label
var _header_score: Label
var _floating_hud: Control
var _floating_settings_btn: Button
var _floating_side_trophy: Control
var _striped_app_backdrop: ColorRect
var _profile_settings_button: Button
var _profile_progress_label: Label
var _profile_email_label: Label
var _profile_avatar_rect: TextureRect
var _profile_idle_frames: Array[Texture2D] = []
var _profile_idle_idx: int = 0
var _profile_idle_sprite_rect: TextureRect = null
var _profile_idle_timer: Timer = null
var _profile_idle_loaded_gender: String = ""
var _profile_rank_crest_lbl: Label = null
var _profile_rank_badge: Label
var _profile_rank_progress: ProgressBar
var _profile_rank_subtext: Label
var _profile_stat_words_val: Label
var _profile_stat_stages_val: Label
var _profile_stat_score_val: Label
var _profile_stat_raid_clears_val: Label
var _profile_stat_raid_val: Label
var _profile_stat_streak_val: Label
var _profile_stat_accuracy_val: Label
var _profile_guest_banner: PanelContainer
var _profile_realm_badges: Array[PanelContainer] = []
var _rank_roadmap_overlay: Control = null
var _avatar_selection_overlay: Control = null
var _settings_rank_button: Button = null
var _sync_status_label: Label
var _settings_sync_button: Button
var _raid_boss_side_card: PanelContainer = null
var _raid_boss_side_btn: Button = null
var _raid_boss_side_badge: Label = null
var _raid_boss_side_tween: Tween = null
var _raid_modal_overlay: Control = null
var _raid_modal_scroll: ScrollContainer = null
var _raid_modal_list: VBoxContainer = null
var _uat_feedback_overlay: Control = null
var _update_check_done := false
var _update_modal_overlay: Control = null
var _last_active_nav_tab: int = -1
var _nav_scale_tweens: Dictionary = {}
var _nav_dot_tweens: Dictionary = {}
var _codex_entries: Array[Dictionary] = []
var _codex_mastery_filter: String = "all"
var _codex_filter_buttons: Dictionary = {}
var _codex_mastery_label: Label = null
var _codex_mastery_bar: ProgressBar = null
var _codex_flashcard_mode: bool = false
var _codex_flashcard_toggle_btn: Button = null
var _codex_weak_guide_bar: PanelContainer = null
var _codex_dismiss_all_btn: Button = null
var _codex_revealed_ids: Dictionary = {}
var _board_mode := 0
var _leaderboard_entries: Array[Dictionary] = []
var _leaderboard_request_pending := false
var _leaderboard_attempted_fetch := false
var _leaderboard_refresh_btn: Button = null
var _powerups_scroll: ScrollContainer = null
var _equip_scroll: ScrollContainer = null

var _character_select_screen: Control
var _selected_character_choice: String = "male"
var _char_select_opened_from_settings := false
var _char_select_male_card: PanelContainer
var _char_select_female_card: PanelContainer
var _char_select_male_badge: Label
var _char_select_female_badge: Label
var _confirm_character_btn: Button
var _from_auth_flow := false
var _tutorial_guide: Control = null
var _pending_stage_choice_after_tutorial := false
var _ui_icon_cache: Dictionary = {}
var _cloud_transition_layer: Control = null
var _cloud_backdrop_rect: ColorRect = null
var _cloud_left_rect: TextureRect = null
var _cloud_right_rect: TextureRect = null
var _cloud_transition_tween: Tween = null
var _cloud_transition_active := false
var _auto_demo_active := false
var _auto_demo_stage := 1
var _auto_demo_generation := 0
var _auto_demo_btn: Button = null
var _auto_demo_scroll_tween: Tween = null


func _build_updated_app_ui() -> void:
	# Convert the old three-action dock into the four-tab app navigation.
	%HeaderMandarin.add_theme_font_size_override("font_size", 24)
	%HeaderConquest.add_theme_font_size_override("font_size", 22)
	%TitleBlock.custom_minimum_size.x = 164
	%TitleBlock.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	%HeaderBar.visible = false

	# Subtle warm diagonal striped backdrop for secondary app tabs
	_striped_app_backdrop = ColorRect.new()
	_striped_app_backdrop.name = "StripedAppBackdrop"
	_striped_app_backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_striped_app_backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_striped_app_backdrop.color = RICE_PAPER
	var stripe_shader := Shader.new()
	stripe_shader.code = """
shader_type canvas_item;
void fragment() {
	vec2 px = FRAGCOORD.xy;
	float diag = mod(px.x + px.y * 1.15, 36.0);
	float stripe = smoothstep(16.0, 17.5, diag) - smoothstep(34.0, 35.5, diag);
	vec3 col_a = vec3(0.965, 0.957, 0.922);
	vec3 col_b = vec3(0.929, 0.906, 0.847);
	vec3 base = mix(col_a, col_b, stripe * 0.65);
	base *= mix(1.01, 0.96, UV.y);
	COLOR = vec4(base, 1.0);
}
	"""
	var stripe_mat := ShaderMaterial.new()
	stripe_mat.shader = stripe_shader
	_striped_app_backdrop.material = stripe_mat
	%AppShell.add_child(_striped_app_backdrop)
	%AppShell.move_child(_striped_app_backdrop, 0)

	var play_button := %NavPlayButton as Button
	play_button.get_parent().remove_child(play_button)
	var nav_row := %NavBar.get_node("NavRow") as HBoxContainer
	nav_row.add_child(play_button)
	play_button.owner = self
	play_button.unique_name_in_owner = true
	nav_row.move_child(play_button, 1)
	play_button.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	play_button.custom_minimum_size = Vector2.ZERO
	play_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	%NavBar.get_node("NavRow/PlaySlot").queue_free()
	var powers_button := Button.new()
	powers_button.name = "NavPowersButton"
	powers_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nav_row.add_child(powers_button)
	powers_button.owner = self
	powers_button.unique_name_in_owner = true
	nav_row.move_child(powers_button, 2)
	%NavMenusButton.custom_minimum_size = Vector2.ZERO
	%NavProfileButton.custom_minimum_size = Vector2.ZERO
	%NavMenusButton.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	%NavProfileButton.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	%LeaderboardsBlock.visible = false

	# Sleek Wuxia dark-jade & brushed-gold bottom dock (Color("14211B") with 2px top gold trim)
	%NavBar.color = Color("14211B")
	nav_row.offset_left = 10.0
	nav_row.offset_right = -10.0
	nav_row.offset_top = 10.0
	nav_row.offset_bottom = -8.0
	nav_row.add_theme_constant_override("separation", 8)
	if %NavBar.get_node_or_null("NavTopGoldTrim") == null:
		var gold_trim := ColorRect.new()
		gold_trim.name = "NavTopGoldTrim"
		gold_trim.anchor_left = 0.0
		gold_trim.anchor_right = 1.0
		gold_trim.anchor_top = 0.0
		gold_trim.anchor_bottom = 0.0
		gold_trim.offset_top = 0.0
		gold_trim.offset_bottom = 2.0
		gold_trim.color = AMBER_GOLD
		gold_trim.mouse_filter = Control.MOUSE_FILTER_IGNORE
		%NavBar.add_child(gold_trim)
		var trim_bevel := ColorRect.new()
		trim_bevel.name = "NavTopTrimBevel"
		trim_bevel.anchor_left = 0.0
		trim_bevel.anchor_right = 1.0
		trim_bevel.anchor_top = 0.0
		trim_bevel.anchor_bottom = 0.0
		trim_bevel.offset_top = 2.0
		trim_bevel.offset_bottom = 3.0
		trim_bevel.color = Color("0B130F")
		trim_bevel.mouse_filter = Control.MOUSE_FILTER_IGNORE
		%NavBar.add_child(trim_bevel)

	# Setup vertical stack layout inside each nav button: Icon directly ABOVE text (not on the side)
	_setup_vertical_nav_button(%NavMenusButton, "Codex", "nav_codex")
	_setup_vertical_nav_button(play_button, "Map", "nav_map")
	_setup_vertical_nav_button(powers_button, "Powers", "nav_powers")
	_setup_vertical_nav_button(%NavProfileButton, "Profile", "nav_profile")

	# Build Floating Top HUD & Side-Mounted Trophy Overlay (Reference 1 Layout)
	_floating_hud = Control.new()
	_floating_hud.name = "FloatingHUD"
	_floating_hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_floating_hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_floating_hud.z_index = 25
	%AppShell.add_child(_floating_hud)

	# Clean Top Header Row (Left: Player Pill + Score Pill stacked; Center: clear for camera island; Right: Rankings Button)
	var top_safe := _get_top_safe_margin()
	var pills_row := HBoxContainer.new()
	pills_row.name = "TopFloatingPills"
	pills_row.anchor_left = 0.0
	pills_row.anchor_right = 1.0
	pills_row.offset_left = 18.0
	pills_row.offset_top = top_safe
	pills_row.offset_right = -18.0
	pills_row.offset_bottom = top_safe + 106.0
	pills_row.alignment = BoxContainer.ALIGNMENT_BEGIN
	pills_row.add_theme_constant_override("separation", 10)
	pills_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_floating_hud.add_child(pills_row)

	var left_pills_col := VBoxContainer.new()
	left_pills_col.name = "LeftPillsCol"
	left_pills_col.add_theme_constant_override("separation", 8)
	left_pills_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pills_row.add_child(left_pills_col)

	var center_camera_spacer := Control.new()
	center_camera_spacer.name = "CenterCameraSpacer"
	center_camera_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center_camera_spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pills_row.add_child(center_camera_spacer)

	var pill_style := StyleBoxFlat.new()
	pill_style.bg_color = Color("13241D", 0.92)
	pill_style.border_color = AMBER_GOLD
	pill_style.set_border_width_all(2)
	pill_style.border_width_bottom = 4
	pill_style.set_corner_radius_all(22)
	pill_style.content_margin_left = 14
	pill_style.content_margin_right = 14
	pill_style.content_margin_top = 6
	pill_style.content_margin_bottom = 6
	pill_style.shadow_color = Color(0, 0, 0, 0.35)
	pill_style.shadow_size = 4
	pill_style.shadow_offset = Vector2(0, 2)

	# 1. Player Identity Pill (Clickable -> Opens Profile)
	var player_pill := Button.new()
	player_pill.name = "PlayerIdentityPill"
	player_pill.custom_minimum_size = Vector2(170, 46)
	_apply_pixel_button_theme(player_pill, Color("18261F"), AMBER_GOLD, Color("0C1510"), 15, WHITE, Vector2(170, 46))
	var p_row := HBoxContainer.new()
	p_row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	p_row.alignment = BoxContainer.ALIGNMENT_CENTER
	p_row.add_theme_constant_override("separation", 6)
	p_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var p_icon := TextureRect.new()
	p_icon.texture = _load_ui_icon("icon_boss_crown")
	p_icon.custom_minimum_size = Vector2(20, 20)
	p_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	p_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	p_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	p_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p_row.add_child(p_icon)
	_header_name = Label.new()
	_header_name.text = "Guest"
	_header_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_header_name.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_header_name.add_theme_font_size_override("font_size", 18)
	_header_name.add_theme_color_override("font_color", WHITE)
	_header_name.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p_row.add_child(_header_name)
	player_pill.add_child(p_row)
	player_pill.pressed.connect(show_app_tab.bind(AppTab.PROFILE))
	left_pills_col.add_child(player_pill)

	# 2. Total Score Pill (stacked on the left below Player Pill, never covered by center camera island)
	var score_pill := PanelContainer.new()
	score_pill.name = "ScorePill"
	score_pill.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	score_pill.add_theme_stylebox_override("panel", pill_style.duplicate())
	score_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var score_pill_row := HBoxContainer.new()
	score_pill_row.add_theme_constant_override("separation", 6)
	score_pill_row.alignment = BoxContainer.ALIGNMENT_CENTER
	var star_icon_rect := TextureRect.new()
	star_icon_rect.texture = _load_ui_icon("stat_accuracy")
	star_icon_rect.custom_minimum_size = Vector2(18, 18)
	star_icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	star_icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	star_icon_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	star_icon_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	score_pill_row.add_child(star_icon_rect)
	_header_score = Label.new()
	_header_score.text = "0 pts"
	_header_score.add_theme_font_size_override("font_size", 18)
	_header_score.add_theme_color_override("font_color", Color("FFD966"))
	score_pill_row.add_child(_header_score)
	score_pill.add_child(score_pill_row)
	left_pills_col.add_child(score_pill)

	# 3. Right column: Leaderboards Button Pill + Auto-Play Showcase Demo toggle
	var right_pills_col := VBoxContainer.new()
	right_pills_col.name = "RightPillsCol"
	right_pills_col.add_theme_constant_override("separation", 8)
	right_pills_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pills_row.add_child(right_pills_col)

	var lb_btn := %LeaderboardsButton as Button
	lb_btn.get_parent().remove_child(lb_btn)
	lb_btn.text = "Rankings"
	lb_btn.icon = _load_ui_icon("icon_boss_crown")
	lb_btn.expand_icon = true
	lb_btn.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	lb_btn.tooltip_text = "Leaderboard Rankings"
	_apply_pixel_button_theme(lb_btn, AMBER_GOLD, AMBER_SHADOW, JADE_SHADOW, 15, CHARCOAL, Vector2(138, 46))
	right_pills_col.add_child(lb_btn)
	lb_btn.owner = self
	lb_btn.unique_name_in_owner = true

	_auto_demo_btn = Button.new()
	_auto_demo_btn.name = "AutoDemoToggleBtn"
	_auto_demo_btn.text = "▶ AUTO DEMO"
	_auto_demo_btn.tooltip_text = "Watch full automated playthrough (Stage 1 -> 20 -> Raid)"
	_apply_pixel_button_theme(_auto_demo_btn, Color("18261F"), AMBER_GOLD, Color("0C1510"), 13, Color("FFE88A"), Vector2(138, 38))
	_auto_demo_btn.pressed.connect(_toggle_auto_demo)
	_auto_demo_btn.visible = false # Hidden for public UAT / v1.0 release
	right_pills_col.add_child(_auto_demo_btn)

	_build_world_nav_rail()
	_setup_side_raid_button()

	var codex_parts := _create_scroll_page("CodexPage", "Vocabulary Codex")
	_codex_page = codex_parts[0] as Control
	_codex_list = codex_parts[1] as VBoxContainer
	_codex_scroll = _codex_list.get_parent() as ScrollContainer
	if is_instance_valid(_codex_scroll) and is_instance_valid(_codex_scroll.get_v_scroll_bar()):
		_codex_scroll.get_v_scroll_bar().value_changed.connect(_on_codex_scroll_changed)
	%ContentHost.add_child(_codex_page)

	# Master Lao Elder Sage Banner inside Codex (Reference 2 Guide Card)
	var sage_banner := PanelContainer.new()
	sage_banner.name = "MasterLaoCodexBanner"
	sage_banner.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var sage_style := StyleBoxFlat.new()
	sage_style.bg_color = Color("F5E8D3")
	sage_style.border_color = Color("203A32")
	sage_style.set_border_width_all(2)
	sage_style.border_width_bottom = 4
	sage_style.set_corner_radius_all(12)
	sage_style.content_margin_left = 12
	sage_style.content_margin_right = 12
	sage_style.content_margin_top = 10
	sage_style.content_margin_bottom = 10
	sage_banner.add_theme_stylebox_override("panel", sage_style)
	var sage_row := HBoxContainer.new()
	sage_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sage_row.add_theme_constant_override("separation", 12)
	sage_banner.add_child(sage_row)
	if ResourceLoader.exists("res://assets/ui/master_lao_staff.png"):
		var sage_icon := TextureRect.new()
		sage_icon.texture = load("res://assets/ui/master_lao_staff.png") as Texture2D
		sage_icon.custom_minimum_size = Vector2(56, 68)
		sage_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		sage_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		sage_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		sage_row.add_child(sage_icon)
	var sage_text_col := VBoxContainer.new()
	sage_text_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sage_text_col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	sage_text_col.add_theme_constant_override("separation", 2)
	var sage_title := Label.new()
	sage_title.text = "Master Lao · Grand Scroll Keeper"
	sage_title.add_theme_font_size_override("font_size", 19)
	sage_title.add_theme_color_override("font_color", Color("6E42C1"))
	sage_text_col.add_child(sage_title)
	var sage_tip := Label.new()
	sage_tip.text = "Every word you study at the Campfire is recorded here. Tap 🔊 Listen to hear its true pronunciation!"
	sage_tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sage_tip.add_theme_font_size_override("font_size", 17)
	sage_tip.add_theme_color_override("font_color", Color("203A32"))
	sage_text_col.add_child(sage_tip)
	sage_row.add_child(sage_text_col)
	var ask_sage_btn := Button.new()
	ask_sage_btn.text = "💬 Guide"
	ask_sage_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_apply_pixel_button_theme(ask_sage_btn, AMBER_GOLD, AMBER_SHADOW, JADE_SHADOW, 14, CHARCOAL, Vector2(88, 42))
	ask_sage_btn.pressed.connect(_show_codex_guide_popup.bind(true))
	sage_row.add_child(ask_sage_btn)
	_codex_list.add_child(sage_banner)

	var controls := HBoxContainer.new()
	controls.add_theme_constant_override("separation", 8)
	_codex_list.add_child(controls)
	_codex_search = LineEdit.new()
	_codex_search.placeholder_text = "Search Mandarin, pinyin, or meaning"
	_codex_search.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_style_line_edit(_codex_search)
	_codex_search.text_changed.connect(_refresh_codex)
	controls.add_child(_codex_search)
	_codex_category = OptionButton.new()
	_codex_category.custom_minimum_size = Vector2(150, 48)
	_codex_category.item_selected.connect(_on_codex_category_selected)
	controls.add_child(_codex_category)

	# 1. Mastery Filter Chips Row (All, Learned ✓, Unlearned, Weak Words ⚠)
	var chips_row := HBoxContainer.new()
	chips_row.name = "CodexMasteryFilterChips"
	chips_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	chips_row.add_theme_constant_override("separation", 8)
	_codex_list.add_child(chips_row)
	var chip_defs := [
		{"id": "all", "label": "All"},
		{"id": "learned", "label": "Learned ✓"},
		{"id": "unlearned", "label": "Unlearned"},
		{"id": "weak", "label": "Weak Words ⚠"},
	]
	_codex_filter_buttons.clear()
	for c_def in chip_defs:
		var cid: String = String(c_def["id"])
		var chip_btn := Button.new()
		chip_btn.name = "FilterChip_%s" % cid
		chip_btn.text = String(c_def["label"])
		chip_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		chip_btn.focus_mode = Control.FOCUS_NONE
		chip_btn.pressed.connect(_on_codex_filter_chip_pressed.bind(cid))
		chips_row.add_child(chip_btn)
		_codex_filter_buttons[cid] = chip_btn

	# 2. Category Mastery Progress Bar Header + Global Flashcard Study Mode Toggle
	var mastery_card := PanelContainer.new()
	mastery_card.name = "CategoryMasteryHeaderCard"
	mastery_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var mc_style := StyleBoxFlat.new()
	mc_style.bg_color = Color("F5E8D3")
	mc_style.border_color = AMBER_GOLD
	mc_style.set_border_width_all(2)
	mc_style.border_width_bottom = 4
	mc_style.set_corner_radius_all(10)
	mc_style.content_margin_left = 12
	mc_style.content_margin_right = 12
	mc_style.content_margin_top = 8
	mc_style.content_margin_bottom = 8
	mastery_card.add_theme_stylebox_override("panel", mc_style)
	var mc_col := VBoxContainer.new()
	mc_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mc_col.add_theme_constant_override("separation", 6)
	mastery_card.add_child(mc_col)

	var mc_top_row := HBoxContainer.new()
	mc_top_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mc_top_row.add_theme_constant_override("separation", 8)
	mc_col.add_child(mc_top_row)

	_codex_mastery_label = Label.new()
	_codex_mastery_label.name = "CategoryMasteryLabel"
	_codex_mastery_label.text = "All Categories · 0 / 140 Mastered (0%)"
	_codex_mastery_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_codex_mastery_label.add_theme_font_size_override("font_size", 17)
	_codex_mastery_label.add_theme_color_override("font_color", CHARCOAL)
	mc_top_row.add_child(_codex_mastery_label)

	_codex_flashcard_toggle_btn = Button.new()
	_codex_flashcard_toggle_btn.name = "FlashcardStudyToggleBtn"
	_codex_flashcard_toggle_btn.text = "🃏 Hide English: OFF"
	_codex_flashcard_toggle_btn.focus_mode = Control.FOCUS_NONE
	_codex_flashcard_toggle_btn.tooltip_text = "Toggle Flashcard Study Mode to hide English meanings and quiz yourself"
	_apply_pixel_button_theme(_codex_flashcard_toggle_btn, BAMBOO, BAMBOO_SHADOW, JADE_SHADOW, 12, CHARCOAL, Vector2(154, 30))
	_codex_flashcard_toggle_btn.pressed.connect(_on_codex_flashcard_mode_toggled)
	mc_top_row.add_child(_codex_flashcard_toggle_btn)

	_codex_mastery_bar = ProgressBar.new()
	_codex_mastery_bar.name = "CategoryMasteryProgressBar"
	_codex_mastery_bar.custom_minimum_size = Vector2(0, 14)
	_codex_mastery_bar.show_percentage = false
	_codex_mastery_bar.max_value = 100.0
	var cmb_bg := StyleBoxFlat.new()
	cmb_bg.bg_color = Color("1D2B24")
	cmb_bg.border_color = JADE_BORDER
	cmb_bg.set_border_width_all(1)
	cmb_bg.set_corner_radius_all(7)
	var cmb_fill := StyleBoxFlat.new()
	cmb_fill.bg_color = JADE
	cmb_fill.border_color = AMBER_GOLD
	cmb_fill.border_width_top = 1
	cmb_fill.set_corner_radius_all(7)
	_codex_mastery_bar.add_theme_stylebox_override("background", cmb_bg)
	_codex_mastery_bar.add_theme_stylebox_override("fill", cmb_fill)
	mc_col.add_child(_codex_mastery_bar)
	_codex_list.add_child(mastery_card)

	_codex_row_style = _panel_style(WHITE, Color("D5DED7"), 12)
	_codex_rows_container = VBoxContainer.new()
	_codex_rows_container.name = "CodexRowsContainer"
	_codex_rows_container.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_codex_rows_container.add_theme_constant_override("separation", 12)
	_codex_list.add_child(_codex_rows_container)
	_codex_empty_label = Label.new()
	_codex_empty_label.text = "No matching vocabulary found."
	_codex_empty_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_codex_empty_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_codex_empty_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_codex_empty_label.custom_minimum_size = Vector2(0, 48)
	_codex_empty_label.add_theme_color_override("font_color", MUTED)
	_codex_empty_label.visible = false
	_codex_list.add_child(_codex_empty_label)
	_prewarm_codex_pool(CODEX_CHUNK_SIZE)
	_codex_audio = AudioStreamPlayer.new()
	_codex_audio.name = "CodexAudioPlayer"
	if AudioServer.get_bus_index("Voice") >= 0:
		_codex_audio.bus = "Voice"
	add_child(_codex_audio)

	var power_parts := _create_scroll_page("PowerupsPage", "Power-Ups & Armory")
	_powerups_page = power_parts[0] as Control
	_powerups_list = power_parts[1] as VBoxContainer

	# Equipped Battle Altar (3 Slots) Card pinned at the top of the Powers page
	var altar_card := PanelContainer.new()
	altar_card.name = "EquippedBattleAltarCard"
	altar_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var altar_style := StyleBoxFlat.new()
	altar_style.bg_color = Color("16261E")
	altar_style.border_color = AMBER_GOLD
	altar_style.set_border_width_all(2)
	altar_style.border_width_bottom = 5
	altar_style.set_corner_radius_all(14)
	altar_style.content_margin_left = 14
	altar_style.content_margin_right = 14
	altar_style.content_margin_top = 12
	altar_style.content_margin_bottom = 12
	altar_card.add_theme_stylebox_override("panel", altar_style)
	var altar_vbox := VBoxContainer.new()
	altar_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	altar_vbox.add_theme_constant_override("separation", 8)
	altar_card.add_child(altar_vbox)

	var altar_header_col := VBoxContainer.new()
	altar_header_col.add_theme_constant_override("separation", 2)
	altar_vbox.add_child(altar_header_col)

	var loadout_heading := Label.new()
	loadout_heading.text = "⚡ Equipped Battle Altar (3 Slots)"
	loadout_heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	loadout_heading.add_theme_font_size_override("font_size", 21)
	loadout_heading.add_theme_color_override("font_color", Color("FFD966"))
	altar_header_col.add_child(loadout_heading)

	var loadout_sub := Label.new()
	loadout_sub.text = "Tap any active altar slot below for one-tap unequip"
	loadout_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	loadout_sub.add_theme_font_size_override("font_size", 15)
	loadout_sub.add_theme_color_override("font_color", Color("9BB0A5"))
	altar_header_col.add_child(loadout_sub)

	_power_loadout_slots = HBoxContainer.new()
	_power_loadout_slots.name = "EquippedLoadoutSlots"
	_power_loadout_slots.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_power_loadout_slots.add_theme_constant_override("separation", 10)
	for slot_index in range(3):
		var slot := PanelContainer.new()
		slot.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		slot.custom_minimum_size = Vector2(0, 118)
		_power_loadout_slots.add_child(slot)
	altar_vbox.add_child(_power_loadout_slots)
	_powerups_list.add_child(altar_card)
	%ContentHost.add_child(_powerups_page)
	_create_settings_controls()
	_create_profile_controls()
	_build_leaderboard_page()
	_create_equip_overlay()
	_tutorial_guide = TUTORIAL_GUIDE_SCRIPT.new()
	_tutorial_guide.name = "TutorialGuideOverlay"
	_tutorial_guide.action_requested.connect(_on_tutorial_action_requested)
	_tutorial_guide.tutorial_dismissed.connect(_on_map_tutorial_dismissed)
	%AppShell.add_child(_tutorial_guide)
	_refresh_header()
	_menus_page.visible = false
	_profile_page.visible = false
	_codex_page.visible = false
	_powerups_page.visible = false
	_leaderboards_page.visible = false


func _create_scroll_page(page_name: String, heading: String) -> Array[Node]:
	var page := Control.new()
	page.name = page_name
	page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var card := PanelContainer.new()
	card.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	card.offset_left = 14
	card.offset_top = 12
	card.offset_right = -14
	card.offset_bottom = -12
	card.clip_contents = true
	card.add_theme_stylebox_override("panel", _pixel_card_style(CARD, JADE_BORDER, JADE_SHADOW))
	page.add_child(card)
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	margin.size_flags_vertical = Control.SIZE_EXPAND_FILL
	margin.add_theme_constant_override("margin_left", 18)
	margin.add_theme_constant_override("margin_right", 18)
	margin.add_theme_constant_override("margin_top", 16)
	margin.add_theme_constant_override("margin_bottom", 16)
	card.add_child(margin)
	var scroll := ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	scroll.clip_contents = true
	scroll.follow_focus = true
	margin.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.mouse_filter = Control.MOUSE_FILTER_PASS
	list.add_theme_constant_override("separation", 12)
	scroll.add_child(list)
	var title := Label.new()
	title.text = heading
	title.add_theme_font_override("font", FONT_PIXEL_BOLD)
	title.add_theme_font_size_override("font_size", 27)
	title.add_theme_color_override("font_color", CHARCOAL)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	list.add_child(title)
	return [page, list]


func _create_settings_controls() -> void:
	%MenusHeading.text = "Settings"
	var back_button := Button.new()
	back_button.name = "BackToProfileButton"
	back_button.text = "← Back to Profile"
	back_button.pressed.connect(show_app_tab.bind(AppTab.PROFILE))
	_apply_pixel_button_theme(back_button, BAMBOO, BAMBOO_SHADOW, JADE_SHADOW, 16, CHARCOAL, Vector2(0, 48))
	%MenusList.add_child(back_button)
	%MenusList.move_child(back_button, 0)
	var menus_scroll := %MenusPage.get_node("MenusMargin/MenusCard/MenusInner/MenusScroll") as ScrollContainer
	menus_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	menus_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_voice_slider = HSlider.new()
	_voice_slider.name = "VoiceVolumeSlider"
	_voice_slider.min_value = 0.0
	_voice_slider.max_value = 100.0
	_voice_slider.step = 1.0
	_voice_slider.value = 70.0
	%MusicVolumeSlider.min_value = 0.0
	%MusicVolumeSlider.max_value = 100.0
	%MusicVolumeSlider.step = 1.0
	%SfxVolumeSlider.min_value = 0.0
	%SfxVolumeSlider.max_value = 100.0
	%SfxVolumeSlider.step = 1.0
	_add_settings_row("Pronunciation Volume", _voice_slider)
	_mute_music_toggle = CheckButton.new()
	_mute_music_toggle.text = "Mute BGM"
	_add_settings_row("", _mute_music_toggle)
	_mute_sfx_toggle = CheckButton.new()
	_mute_sfx_toggle.text = "Mute SFX"
	_add_settings_row("", _mute_sfx_toggle)
	_mute_voice_toggle = CheckButton.new()
	_mute_voice_toggle.text = "Mute pronunciation"
	_add_settings_row("", _mute_voice_toggle)
	_autoplay_toggle = CheckButton.new()
	_autoplay_toggle.text = "Auto-play pronunciation"
	_add_settings_row("", _autoplay_toggle)
	var tutorial := Button.new()
	tutorial.text = "How to Play"
	tutorial.pressed.connect(_show_tutorial)
	_apply_pixel_button_theme(tutorial, BAMBOO, BAMBOO_SHADOW, JADE_SHADOW, 16, CHARCOAL, Vector2(0, 48))
	_add_settings_row("Tutorial", tutorial)
	var uat_btn := Button.new()
	uat_btn.text = "📝 Rate & Give UAT Feedback"
	uat_btn.pressed.connect(func() -> void:
		AudioManager.play_ui_click()
		OS.shell_open(UAT_FEEDBACK_URL)
	)
	_apply_pixel_button_theme(uat_btn, JADE, JADE_BORDER, JADE_SHADOW, 16, WHITE, Vector2(0, 48))
	_add_settings_row("UAT Feedback (FYP)", uat_btn)
	var credits := Label.new()
	credits.text = "Mandarin Conquest v%s · Final Year Project\nUniversiti Teknologi MARA (UiTM) Mandarin Syllabus" % APP_VERSION_NAME
	credits.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	credits.add_theme_color_override("font_color", CHARCOAL)
	_add_settings_row("Credits", credits)
	var account_label := Label.new()
	account_label.name = "AccountStateLabel"
	_add_settings_row("Account & Cloud Sync", account_label)
	_sync_status_label = Label.new()
	_sync_status_label.name = "SyncStatusLabel"
	_sync_status_label.text = "Your progress is saved locally and synced to your account when online."
	_sync_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_sync_status_label.add_theme_color_override("font_color", CHARCOAL)
	_add_settings_row("", _sync_status_label)
	_settings_sync_button = Button.new()
	_settings_sync_button.name = "SyncAccountDataButton"
	_settings_sync_button.text = "Sync Account Data"
	var sync_icon_tex := _load_ui_icon("icon_cloud_sync")
	if sync_icon_tex != null:
		_settings_sync_button.icon = sync_icon_tex
		_settings_sync_button.expand_icon = true
	_settings_sync_button.pressed.connect(_sync_account_data)
	_apply_pixel_button_theme(_settings_sync_button, JADE, JADE_BORDER, JADE_SHADOW, 16, WHITE, Vector2(0, 48))
	_add_settings_row("", _settings_sync_button)
	for control in [_mute_music_toggle, _mute_sfx_toggle, _mute_voice_toggle, _autoplay_toggle]:
		_style_check_button(control as CheckButton)
	%MenusHeading.add_theme_color_override("font_color", CHARCOAL)
	# Load saved settings BEFORE connecting value_changed/toggled so startup load never overwrites preferences.cfg
	_load_app_settings()
	for row in [%MusicVolumeSlider, %SfxVolumeSlider, _voice_slider]:
		(row as HSlider).value_changed.connect(_save_app_settings)
		_style_slider(row as HSlider)
	_autoplay_toggle.toggled.connect(_save_app_settings)
	_mute_music_toggle.toggled.connect(_save_app_settings)
	_mute_sfx_toggle.toggled.connect(_save_app_settings)
	_mute_voice_toggle.toggled.connect(_save_app_settings)
	%QuitButton.add_theme_color_override("font_color", CHARCOAL)
	_refresh_settings_page()


func _create_profile_controls() -> void:
	# Keep %ProfileList directly inside ProfileInner (no ScrollContainer / no scrollbar UI)
	var profile_list := %ProfileList as VBoxContainer
	var avatar_node := %Avatar as ColorRect
	var name_lbl := %ProfileNameLabel as Label
	var role_lbl := %ProfileRoleLabel as Label
	var hint_lbl := %ProfileHint as Label
	var profile_margin := %ProfilePage.get_node_or_null("ProfileMargin") as MarginContainer
	if is_instance_valid(profile_margin):
		profile_margin.add_theme_constant_override("margin_left", 16)
		profile_margin.add_theme_constant_override("margin_right", 16)
		profile_margin.add_theme_constant_override("margin_top", 10)
		profile_margin.add_theme_constant_override("margin_bottom", 10)
	var profile_inner := profile_list.get_parent() as Control
	if is_instance_valid(profile_inner):
		if profile_inner is MarginContainer:
			(profile_inner as MarginContainer).add_theme_constant_override("margin_left", 18)
			(profile_inner as MarginContainer).add_theme_constant_override("margin_right", 18)
			(profile_inner as MarginContainer).add_theme_constant_override("margin_top", 14)
			(profile_inner as MarginContainer).add_theme_constant_override("margin_bottom", 14)
		var guild_border := Panel.new()
		guild_border.name = "GuildCardBorder"
		guild_border.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		guild_border.mouse_filter = Control.MOUSE_FILTER_IGNORE
		guild_border.add_theme_stylebox_override("panel", PIXEL_STYLE.frame(JADE_BORDER, 6))
		%ProfileCard.add_child(guild_border)
		profile_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		profile_list.size_flags_vertical = Control.SIZE_EXPAND_FILL
		profile_list.add_theme_constant_override("separation", 14)

	%ProfileHeading.text = "MARTIAL SCHOLAR GUILD CARD"
	%ProfileHeading.add_theme_font_override("font", FONT_PIXEL_BOLD)
	%ProfileHeading.add_theme_font_size_override("font_size", 22)
	%ProfileHeading.add_theme_color_override("font_color", JADE_DARK)

	# 1. Hero Header Banner: Circular Avatar Portrait + Identity & Rank Crest
	var hero_banner := PanelContainer.new()
	hero_banner.name = "HeroHeaderBanner"
	hero_banner.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hero_banner.add_theme_stylebox_override("panel", PIXEL_STYLE.panel(PIXEL_STYLE.DARK_JADE, AMBER_GOLD, 4, 14, 10))
	profile_list.add_child(hero_banner)
	profile_list.move_child(hero_banner, 1)

	var hb_row := HBoxContainer.new()
	hb_row.name = "HeroHeaderRow"
	hb_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb_row.alignment = BoxContainer.ALIGNMENT_CENTER
	hb_row.add_theme_constant_override("separation", 14)
	hero_banner.add_child(hb_row)

	# Left Column: Circular Avatar Frame + Change Photo button
	var avatar_col := VBoxContainer.new()
	avatar_col.name = "AvatarCol"
	avatar_col.alignment = BoxContainer.ALIGNMENT_CENTER
	avatar_col.add_theme_constant_override("separation", 4)
	hb_row.add_child(avatar_col)

	var avatar_ring := PanelContainer.new()
	avatar_ring.name = "AvatarRingFrame"
	avatar_ring.custom_minimum_size = Vector2(88, 88)
	avatar_ring.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var avatar_style := StyleBoxFlat.new()
	avatar_style.bg_color = Color("101C16")
	avatar_style.border_color = AMBER_GOLD
	avatar_style.set_border_width_all(3)
	avatar_style.set_corner_radius_all(44)
	avatar_ring.add_theme_stylebox_override("panel", avatar_style)
	avatar_ring.clip_contents = true
	avatar_col.add_child(avatar_ring)

	avatar_node.reparent(avatar_ring)
	avatar_node.owner = self
	avatar_node.custom_minimum_size = Vector2(82, 82)
	avatar_node.color = Color("101C16")
	avatar_node.clip_contents = true
	avatar_node.mouse_filter = Control.MOUSE_FILTER_STOP
	avatar_node.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	avatar_node.tooltip_text = "Click to change your profile avatar"
	avatar_node.gui_input.connect(func(ev: InputEvent):
		if (ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT) or (ev is InputEventScreenTouch and ev.pressed):
			_open_avatar_selection_modal()
	)

	_profile_avatar_rect = TextureRect.new()
	_profile_avatar_rect.name = "HeroPortrait"
	_profile_avatar_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_profile_avatar_rect.offset_left = 2
	_profile_avatar_rect.offset_top = 2
	_profile_avatar_rect.offset_right = -2
	_profile_avatar_rect.offset_bottom = -2
	_profile_avatar_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_profile_avatar_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_profile_avatar_rect.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_profile_avatar_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	avatar_node.add_child(_profile_avatar_rect)

	var change_pfp_btn := Button.new()
	change_pfp_btn.name = "ChangeAvatarButton"
	change_pfp_btn.text = "Change"
	change_pfp_btn.tooltip_text = "Choose your profile avatar (Male / Female)"
	change_pfp_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	change_pfp_btn.custom_minimum_size = Vector2(88, 26)
	_apply_pixel_button_theme(change_pfp_btn, BAMBOO, BAMBOO_SHADOW, JADE_SHADOW, 12, CHARCOAL, Vector2(88, 26))
	change_pfp_btn.pressed.connect(_open_avatar_selection_modal)
	avatar_col.add_child(change_pfp_btn)

	# Center Column: Player Name, Guild Role, Account Email, and Rank Crest Badge
	var identity_col := VBoxContainer.new()
	identity_col.name = "IdentityCol"
	identity_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	identity_col.alignment = BoxContainer.ALIGNMENT_CENTER
	identity_col.add_theme_constant_override("separation", 4)
	hb_row.add_child(identity_col)

	name_lbl.reparent(identity_col)
	name_lbl.owner = self
	name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	name_lbl.add_theme_font_size_override("font_size", 24)
	name_lbl.add_theme_color_override("font_color", WHITE)

	role_lbl.reparent(identity_col)
	role_lbl.owner = self
	role_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	role_lbl.add_theme_font_size_override("font_size", 18)
	role_lbl.add_theme_color_override("font_color", Color("A9E5C7"))

	hint_lbl.reparent(identity_col)
	hint_lbl.owner = self
	hint_lbl.text = "Account email"
	_profile_email_label = hint_lbl
	_profile_email_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_profile_email_label.add_theme_font_size_override("font_size", 16)
	_profile_email_label.add_theme_color_override("font_color", Color("9BB0A5"))

	_profile_rank_crest_lbl = Label.new()
	_profile_rank_crest_lbl.name = "RankCrestLabel"
	_profile_rank_crest_lbl.text = "Rank: Wandering Initiate"
	_profile_rank_crest_lbl.add_theme_font_size_override("font_size", 17)
	_profile_rank_crest_lbl.add_theme_color_override("font_color", PIXEL_STYLE.GOLD_LIGHT)
	_profile_rank_crest_lbl.mouse_filter = Control.MOUSE_FILTER_STOP
	_profile_rank_crest_lbl.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_profile_rank_crest_lbl.tooltip_text = "Tap to view Martial Scholar Rank Roadmap"
	_profile_rank_crest_lbl.gui_input.connect(func(ev: InputEvent):
		if (ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT) or (ev is InputEventScreenTouch and ev.pressed):
			_open_rank_roadmap_overlay()
	)
	identity_col.add_child(_profile_rank_crest_lbl)

	# 2. Mastery & Rank Progress Bar Card (clean gold-filled progress bar + View Rank Roadmap button)
	var rank_pill := PanelContainer.new()
	rank_pill.name = "MasteryProgressCard"
	rank_pill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rank_pill.mouse_filter = Control.MOUSE_FILTER_STOP
	rank_pill.add_theme_stylebox_override("panel", PIXEL_STYLE.panel(PIXEL_STYLE.PARCHMENT, AMBER_GOLD, 4, 14, 10))
	var rank_col := VBoxContainer.new()
	rank_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rank_col.add_theme_constant_override("separation", 6)
	rank_pill.add_child(rank_col)

	var rank_header_row := HBoxContainer.new()
	rank_header_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rank_header_row.add_theme_constant_override("separation", 8)
	rank_col.add_child(rank_header_row)

	_profile_rank_badge = Label.new()
	_profile_rank_badge.text = "Mastery"
	_profile_rank_badge.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_profile_rank_badge.add_theme_font_size_override("font_size", 17)
	_profile_rank_badge.add_theme_color_override("font_color", CHARCOAL)
	rank_header_row.add_child(_profile_rank_badge)

	var view_ranks_btn := Button.new()
	view_ranks_btn.text = "Rank Roadmap"
	view_ranks_btn.focus_mode = Control.FOCUS_NONE
	_apply_pixel_button_theme(view_ranks_btn, AMBER_GOLD, AMBER_SHADOW, JADE_SHADOW, 12, CHARCOAL, Vector2(148, 32))
	view_ranks_btn.pressed.connect(_open_rank_roadmap_overlay)
	rank_header_row.add_child(view_ranks_btn)

	_profile_rank_progress = ProgressBar.new()
	_profile_rank_progress.custom_minimum_size = Vector2(0, 18)
	_profile_rank_progress.show_percentage = false
	_profile_rank_progress.max_value = 140.0
	_profile_rank_progress.add_theme_stylebox_override("background", PIXEL_STYLE.bar_background())
	_profile_rank_progress.add_theme_stylebox_override("fill", PIXEL_STYLE.bar_fill(AMBER_GOLD))
	rank_col.add_child(_profile_rank_progress)

	_profile_rank_subtext = Label.new()
	_profile_rank_subtext.text = "Master 21 more words to reach Bronze Scholar"
	_profile_rank_subtext.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_profile_rank_subtext.add_theme_font_size_override("font_size", 16)
	_profile_rank_subtext.add_theme_color_override("font_color", MUTED)
	rank_col.add_child(_profile_rank_subtext)

	rank_pill.gui_input.connect(func(ev: InputEvent):
		if (ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT) or (ev is InputEventScreenTouch and ev.pressed):
			_open_rank_roadmap_overlay()
	)
	%ProfileList.add_child(rank_pill)

	# 3. 2x3 Stat Grid Tiles (Words Mastered, Stages Cleared, Total Score, Best Streak, Combat Accuracy, Raid Clears / Fastest Boss)
	var stats_grid := GridContainer.new()
	stats_grid.name = "ProfileStatsGrid"
	stats_grid.columns = 2
	stats_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stats_grid.add_theme_constant_override("h_separation", 12)
	stats_grid.add_theme_constant_override("v_separation", 12)
	%ProfileList.add_child(stats_grid)

	_profile_stat_words_val = _create_profile_stat_tile(stats_grid, "Words", "0 / 140", "stat_words")
	_profile_stat_stages_val = _create_profile_stat_tile(stats_grid, "Stages", "0 / 21", "stat_stages")
	_profile_stat_score_val = _create_profile_stat_tile(stats_grid, "Total Score", "0 pts", "icon_boss_crown")
	_profile_stat_streak_val = _create_profile_stat_tile(stats_grid, "Best Streak", "0", "stat_streak")
	_profile_stat_accuracy_val = _create_profile_stat_tile(stats_grid, "Accuracy", "0%", "stat_accuracy")
	_profile_stat_raid_clears_val = _create_profile_stat_tile(stats_grid, "Raid Clears", "0", "stat_boss_time")

	# Dedicated Full-Width Celestial Raid Achievement Card with proper, clear text
	var raid_ach_card := PanelContainer.new()
	raid_ach_card.name = "CelestialRaidAchievementCard"
	raid_ach_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	raid_ach_card.add_theme_stylebox_override("panel", PIXEL_STYLE.panel(PIXEL_STYLE.PARCHMENT, AMBER_GOLD, 4, 12, 7))
	var rac_row := HBoxContainer.new()
	rac_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rac_row.alignment = BoxContainer.ALIGNMENT_CENTER
	rac_row.add_theme_constant_override("separation", 10)
	raid_ach_card.add_child(rac_row)
	if ResourceLoader.exists("res://assets/characters/sovereign_dragon/portrait.png"):
		var drag_ico := TextureRect.new()
		drag_ico.texture = load("res://assets/characters/sovereign_dragon/portrait.png") as Texture2D
		drag_ico.custom_minimum_size = Vector2(40, 40)
		drag_ico.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		drag_ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		drag_ico.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		rac_row.add_child(drag_ico)
	var rac_col := VBoxContainer.new()
	rac_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rac_col.add_theme_constant_override("separation", 1)
	rac_row.add_child(rac_col)
	var rac_title := Label.new()
	rac_title.text = "Celestial Raid"
	rac_title.add_theme_font_size_override("font_size", 16)
	rac_title.add_theme_color_override("font_color", CHARCOAL)
	rac_col.add_child(rac_title)
	_profile_stat_raid_val = Label.new()
	_profile_stat_raid_val.text = "Locked · Clear Stage 20"
	_profile_stat_raid_val.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_profile_stat_raid_val.add_theme_font_size_override("font_size", 16)
	_profile_stat_raid_val.add_theme_color_override("font_color", JADE_DARK)
	rac_col.add_child(_profile_stat_raid_val)
	%ProfileList.add_child(raid_ach_card)

	# 4. Six Realms Conquest Seals Card (fills tall mobile screen cleanly with meaningful progression)
	var realms_card := PanelContainer.new()
	realms_card.name = "SixRealmsConquestCard"
	realms_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	realms_card.add_theme_stylebox_override("panel", PIXEL_STYLE.panel(PIXEL_STYLE.PARCHMENT, JADE_BORDER, 3, 14, 12))
	var rc_col := VBoxContainer.new()
	rc_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rc_col.add_theme_constant_override("separation", 10)
	realms_card.add_child(rc_col)

	var rc_hdr := Label.new()
	rc_hdr.text = "SIX REALMS CONQUEST SEALS"
	rc_hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rc_hdr.add_theme_font_override("font", FONT_PIXEL_BOLD)
	rc_hdr.add_theme_font_size_override("font_size", 16)
	rc_hdr.add_theme_color_override("font_color", JADE_DARK)
	rc_col.add_child(rc_hdr)

	var rc_grid := GridContainer.new()
	rc_grid.columns = 3
	rc_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rc_grid.add_theme_constant_override("h_separation", 8)
	rc_grid.add_theme_constant_override("v_separation", 8)
	rc_col.add_child(rc_grid)

	_profile_realm_badges.clear()
	var realm_defs: Array[Dictionary] = [
		{"name": "W1 Meadow", "boss_stage": 3},
		{"name": "W2 Autumn", "boss_stage": 6},
		{"name": "W3 Beach", "boss_stage": 9},
		{"name": "W4 Town", "boss_stage": 12},
		{"name": "W5 Snow", "boss_stage": 15},
		{"name": "W6 Castle", "boss_stage": 20},
	]
	for r_def in realm_defs:
		var badge := PanelContainer.new()
		badge.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		badge.custom_minimum_size = Vector2(0, 62)
		badge.set_meta("boss_stage", int(r_def["boss_stage"]))
		badge.set_meta("realm_name", String(r_def["name"]))
		var b_col := VBoxContainer.new()
		b_col.alignment = BoxContainer.ALIGNMENT_CENTER
		b_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b_col.add_theme_constant_override("separation", 2)
		badge.add_child(b_col)
		var b_state := Label.new()
		b_state.name = "SealState"
		b_state.text = "🔒 Sealed"
		b_state.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b_state.add_theme_font_override("font", FONT_PIXEL_BOLD)
		b_state.add_theme_font_size_override("font_size", 14)
		b_col.add_child(b_state)
		var b_title := Label.new()
		b_title.name = "SealTitle"
		b_title.text = String(r_def["name"])
		b_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b_title.add_theme_font_size_override("font_size", 13)
		b_col.add_child(b_title)
		rc_grid.add_child(badge)
		_profile_realm_badges.append(badge)
	%ProfileList.add_child(realms_card)

	# Guest -> Cloud Account Callout Banner with Interactive Link Action
	_profile_guest_banner = PanelContainer.new()
	_profile_guest_banner.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_profile_guest_banner.add_theme_stylebox_override("panel", PIXEL_STYLE.panel(Color("FFF3D6"), AMBER_GOLD, 3, 12, 8))
	var gb_col := VBoxContainer.new()
	gb_col.add_theme_constant_override("separation", 6)
	_profile_guest_banner.add_child(gb_col)
	var gb_top_row := HBoxContainer.new()
	gb_top_row.add_theme_constant_override("separation", 8)
	gb_top_row.alignment = BoxContainer.ALIGNMENT_CENTER
	gb_col.add_child(gb_top_row)
	var cloud_tex := _load_ui_icon("icon_cloud_sync")
	if cloud_tex != null:
		var gb_icon := TextureRect.new()
		gb_icon.texture = cloud_tex
		gb_icon.custom_minimum_size = Vector2(30, 22)
		gb_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		gb_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		gb_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		gb_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		gb_top_row.add_child(gb_icon)
	var gb_lbl := Label.new()
	gb_lbl.text = "Guest · Sign in to back up your progress."
	gb_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	gb_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	gb_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	gb_lbl.add_theme_font_size_override("font_size", 16)
	gb_lbl.add_theme_color_override("font_color", CHARCOAL)
	gb_top_row.add_child(gb_lbl)
	var link_acc_btn := Button.new()
	link_acc_btn.text = "Sign In"
	if cloud_tex != null:
		link_acc_btn.icon = cloud_tex
		link_acc_btn.expand_icon = true
	_apply_pixel_button_theme(link_acc_btn, JADE, JADE_BORDER, JADE_SHADOW, 14, WHITE, Vector2(0, 38))
	link_acc_btn.pressed.connect(func():
		_set_auth_mode(true)
		show_flow(FlowScreen.AUTH)
	)
	gb_col.add_child(link_acc_btn)
	%ProfileList.add_child(_profile_guest_banner)

	_profile_progress_label = Label.new()
	_profile_progress_label.name = "ProfileProgressLabel"
	_profile_progress_label.visible = false
	%ProfileList.add_child(_profile_progress_label)

	# Expandable spacer anchors the action bar cleanly to the bottom of the Guild Card on tall phones
	var profile_bottom_spacer := Control.new()
	profile_bottom_spacer.name = "ProfileBottomSpacer"
	profile_bottom_spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	profile_bottom_spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	%ProfileList.add_child(profile_bottom_spacer)

	# Side-by-side Settings & Switch Warrior row so the entire Profile page fits without scrolling
	var profile_actions_row := HBoxContainer.new()
	profile_actions_row.name = "ProfileActionsRow"
	profile_actions_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	profile_actions_row.add_theme_constant_override("separation", 10)
	%ProfileList.add_child(profile_actions_row)

	_profile_settings_button = Button.new()
	_profile_settings_button.name = "OpenSettingsButton"
	_profile_settings_button.text = "Settings"
	_profile_settings_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_profile_settings_button.pressed.connect(show_app_tab.bind(AppTab.SETTINGS))
	_apply_pixel_button_theme(_profile_settings_button, BAMBOO, BAMBOO_SHADOW, JADE_SHADOW, 16, CHARCOAL, Vector2(0, 54))
	profile_actions_row.add_child(_profile_settings_button)

	var change_char_btn := Button.new()
	change_char_btn.name = "ChangeCharacterButton"
	change_char_btn.text = "Switch Warrior"
	change_char_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var stages_icon_tex := _load_ui_icon("stat_stages")
	if stages_icon_tex != null:
		change_char_btn.icon = stages_icon_tex
		change_char_btn.expand_icon = true
	change_char_btn.pressed.connect(func():
		_char_select_opened_from_settings = true
		_selected_character_choice = Global.selected_character if not Global.selected_character.is_empty() else "male"
		show_flow(FlowScreen.CHARACTER_SELECT)
	)
	_apply_pixel_button_theme(change_char_btn, BAMBOO, BAMBOO_SHADOW, JADE_SHADOW, 16, CHARCOAL, Vector2(0, 54))
	profile_actions_row.add_child(change_char_btn)

	var sign_out_btn: Button = %SignOutButton
	sign_out_btn.reparent(profile_actions_row)
	sign_out_btn.owner = self
	sign_out_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_apply_pixel_button_theme(sign_out_btn, CRIMSON, CRIMSON_SHADOW, JADE_SHADOW, 16, WHITE, Vector2(0, 54))
	_refresh_profile()


func _create_profile_stat_tile(parent: GridContainer, title_text: String, default_val: String, icon_res: String = "") -> Label:
	var tile := PanelContainer.new()
	tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tile.custom_minimum_size = Vector2(0, 82)
	tile.add_theme_stylebox_override("panel", PIXEL_STYLE.panel(PIXEL_STYLE.PARCHMENT, JADE_BORDER, 3, 12, 10))
	var row := HBoxContainer.new()
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 10)
	tile.add_child(row)
	if not icon_res.is_empty():
		var icon_tex := _load_ui_icon(icon_res)
		if icon_tex != null:
			var icon_rect := TextureRect.new()
			icon_rect.texture = icon_tex
			icon_rect.custom_minimum_size = Vector2(44, 44)
			icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			icon_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			icon_rect.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			icon_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
			row.add_child(icon_rect)
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 2)
	row.add_child(col)
	var val_lbl := Label.new()
	val_lbl.text = default_val
	val_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT if not icon_res.is_empty() else HORIZONTAL_ALIGNMENT_CENTER
	val_lbl.add_theme_font_size_override("font_size", 21)
	val_lbl.add_theme_color_override("font_color", JADE_DARK)
	col.add_child(val_lbl)
	var cap_lbl := Label.new()
	cap_lbl.text = title_text
	cap_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT if not icon_res.is_empty() else HORIZONTAL_ALIGNMENT_CENTER
	cap_lbl.add_theme_font_size_override("font_size", 15)
	cap_lbl.add_theme_color_override("font_color", CHARCOAL)
	col.add_child(cap_lbl)
	parent.add_child(tile)
	return val_lbl


func _add_settings_row(caption: String, control: Control) -> void:
	if not caption.is_empty():
		var label := Label.new()
		label.text = caption
		label.add_theme_font_size_override("font_size", 20)
		label.add_theme_color_override("font_color", CHARCOAL)
		%MenusList.add_child(label)
	%MenusList.add_child(control)
	if control is Label:
		(control as Label).add_theme_font_size_override("font_size", 18)
		(control as Label).add_theme_color_override("font_color", CHARCOAL)
	elif control is CheckButton:
		_style_check_button(control as CheckButton)


func _style_check_button(button: CheckButton) -> void:
	for color_name in ["font_color", "font_hover_color", "font_pressed_color", "font_disabled_color"]:
		button.add_theme_color_override(color_name, CHARCOAL)
	button.add_theme_font_size_override("font_size", 19)


func _build_leaderboard_page() -> void:
	for child in %BoardList.get_children():
		child.queue_free()
	var header_bar := HBoxContainer.new()
	header_bar.name = "LeaderboardHeaderBar"
	header_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var back_btn := Button.new()
	back_btn.name = "LeaderboardBackBtn"
	back_btn.text = "◀ Map"
	back_btn.custom_minimum_size = Vector2(80, 36)
	back_btn.pressed.connect(show_app_tab.bind(AppTab.PLAY))
	_apply_pixel_button_theme(back_btn, BAMBOO, BAMBOO_SHADOW, JADE_SHADOW, 14, CHARCOAL, Vector2(80, 36))
	header_bar.add_child(back_btn)

	var title := Label.new()
	title.text = "Hall of Scholars"
	title.add_theme_font_size_override("font_size", 24)
	title.add_theme_color_override("font_color", CHARCOAL)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header_bar.add_child(title)

	var dummy_spacer := Control.new()
	dummy_spacer.custom_minimum_size = Vector2(80, 36)
	header_bar.add_child(dummy_spacer)

	%BoardList.add_child(header_bar)
	var board_tabs := HBoxContainer.new()
	board_tabs.name = "LeaderboardTabs"
	board_tabs.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	board_tabs.add_theme_constant_override("separation", 10)
	var scores_tab := Button.new()
	scores_tab.name = "ScoresTabBtn"
	scores_tab.text = "Campaign"
	scores_tab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scores_tab.pressed.connect(_set_board_mode.bind(0))
	board_tabs.add_child(scores_tab)
	var raid_tab := Button.new()
	raid_tab.name = "RaidTabBtn"
	raid_tab.text = "Celestial Raid"
	raid_tab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	raid_tab.pressed.connect(_set_board_mode.bind(1))
	board_tabs.add_child(raid_tab)
	%BoardList.add_child(board_tabs)
	var message := Label.new()
	message.name = "LeaderboardStatus"
	message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	message.add_theme_color_override("font_color", MUTED)
	message.add_theme_font_size_override("font_size", 16)
	%BoardList.add_child(message)
	var refresh_center := CenterContainer.new()
	refresh_center.name = "LeaderboardRefreshCenter"
	refresh_center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_leaderboard_refresh_btn = Button.new()
	_leaderboard_refresh_btn.name = "LeaderboardRefreshBtn"
	_leaderboard_refresh_btn.text = "Refresh Rankings"
	_leaderboard_refresh_btn.custom_minimum_size = Vector2(210, 42)
	_leaderboard_refresh_btn.pressed.connect(_on_leaderboard_refresh_pressed)
	_apply_pixel_button_theme(_leaderboard_refresh_btn, BAMBOO, JADE_BORDER, BAMBOO_SHADOW, 14, CHARCOAL, Vector2(210, 42))
	refresh_center.add_child(_leaderboard_refresh_btn)
	%BoardList.add_child(refresh_center)
	var rows_scroll := ScrollContainer.new()
	rows_scroll.name = "LeaderboardRowsScroll"
	rows_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rows_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rows_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	rows_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	var rows := VBoxContainer.new()
	rows.name = "LeaderboardRows"
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rows.add_theme_constant_override("separation", 8)
	rows_scroll.add_child(rows)
	%BoardList.add_child(rows_scroll)
	var standing := PanelContainer.new()
	standing.name = "MyStandingCard"
	standing.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	standing.add_theme_stylebox_override("panel", _pixel_card_style(Color("E5F2EA"), JADE_BORDER, JADE_SHADOW))
	var standing_label := Label.new()
	standing_label.name = "MyStandingLabel"
	standing_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	standing_label.add_theme_color_override("font_color", CHARCOAL)
	standing_label.add_theme_font_size_override("font_size", 17)
	standing.add_child(standing_label)
	%BoardList.add_child(standing)


func _create_equip_overlay() -> void:
	_equip_overlay = Control.new()
	_equip_overlay.name = "PreBattleEquipOverlay"
	_equip_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_equip_overlay.z_index = 50
	_equip_overlay.visible = false
	var dimmer := ColorRect.new()
	dimmer.name = "Dimmer"
	dimmer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dimmer.color = Color("102019", 0.75)
	dimmer.mouse_filter = Control.MOUSE_FILTER_STOP
	_equip_overlay.add_child(dimmer)
	var center := CenterContainer.new()
	center.name = "CenterWrap"
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_equip_overlay.add_child(center)
	var card := PanelContainer.new()
	card.name = "EquipDialogCard"
	card.custom_minimum_size = Vector2(620, 820)
	card.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	card.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	card.add_theme_stylebox_override("panel", _pixel_card_style(RICE_PAPER, JADE_BORDER, JADE_SHADOW))
	center.add_child(card)
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	margin.size_flags_vertical = Control.SIZE_EXPAND_FILL
	margin.add_theme_constant_override("margin_left", 20)
	margin.add_theme_constant_override("margin_right", 20)
	margin.add_theme_constant_override("margin_top", 18)
	margin.add_theme_constant_override("margin_bottom", 18)
	card.add_child(margin)
	var column := VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_theme_constant_override("separation", 12)
	margin.add_child(column)
	var header := HBoxContainer.new()
	header.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var title_box := VBoxContainer.new()
	title_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_box.add_theme_constant_override("separation", 2)
	var title := Label.new()
	title.name = "EquipTitle"
	_equip_title_label = title
	title.text = "Equip Powers"
	title.add_theme_font_size_override("font_size", 24)
	title.add_theme_color_override("font_color", CHARCOAL)
	title_box.add_child(title)
	var hint := Label.new()
	hint.name = "EquipSubtitle"
	hint.text = "Choose up to 3 powers for battle"
	hint.add_theme_font_size_override("font_size", 16)
	hint.add_theme_color_override("font_color", MUTED)
	title_box.add_child(hint)
	header.add_child(title_box)
	var close_btn := Button.new()
	close_btn.name = "EquipCloseXButton"
	close_btn.text = "✕"
	_apply_pixel_button_theme(close_btn, BAMBOO, JADE_BORDER, BAMBOO_SHADOW, 16, CHARCOAL, Vector2(40, 40))
	close_btn.pressed.connect(func(): _equip_overlay.visible = false)
	header.add_child(close_btn)
	column.add_child(header)
	var scroll := ScrollContainer.new()
	scroll.name = "EquipScrollContainer"
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	scroll.clip_contents = true
	_equip_scroll = scroll
	var list := VBoxContainer.new()
	list.name = "EquipPowerList"
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.mouse_filter = Control.MOUSE_FILTER_PASS
	list.add_theme_constant_override("separation", 8)
	_equip_power_list = list
	scroll.add_child(list)
	column.add_child(scroll)
	var actions := HBoxContainer.new()
	actions.name = "EquipActionsRow"
	actions.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	actions.add_theme_constant_override("separation", 12)
	var back_btn := Button.new()
	back_btn.name = "EquipBackButton"
	back_btn.text = "Back"
	back_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_apply_pixel_button_theme(back_btn, BAMBOO, JADE_BORDER, BAMBOO_SHADOW, 15, CHARCOAL, Vector2(0, 46))
	back_btn.pressed.connect(func(): _equip_overlay.visible = false)
	actions.add_child(back_btn)
	var confirm_btn := Button.new()
	confirm_btn.name = "StartEquippedStage"
	confirm_btn.text = "Confirm & Start"
	confirm_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_apply_pixel_button_theme(confirm_btn, JADE, JADE_BORDER, JADE_SHADOW, 15, WHITE, Vector2(0, 46))
	confirm_btn.pressed.connect(_confirm_equipped_stage)
	actions.add_child(confirm_btn)
	column.add_child(actions)
	%AppShell.add_child(_equip_overlay)


func _open_equip_modal(stage: int, vocabulary: Array[Dictionary]) -> void:
	_app_shell.visible = true
	_pending_stage_choice = stage
	_pending_battle_vocabulary = vocabulary.duplicate(true)
	_equip_title_label.text = "Stage %d · Equip Powers" % stage
	var list := _equip_power_list
	for child in list.get_children():
		list.remove_child(child)
		child.queue_free()
	_equip_buttons.clear()
	var unlocked: Array[String] = []
	for id in POWERUP_CATALOG.POWER_ORDER:
		if Global.unlocked_powerups.has(id):
			unlocked.append(id)
	if unlocked.is_empty():
		var none_panel := PanelContainer.new()
		none_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		none_panel.add_theme_stylebox_override("panel", _pixel_card_style(WHITE, JADE_BORDER, JADE_SHADOW))
		var none := Label.new()
		none.text = "No powers unlocked yet.\nDefeat stage bosses to earn special battle powers!"
		none.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		none.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		none.add_theme_font_size_override("font_size", 17)
		none.add_theme_color_override("font_color", MUTED)
		none_panel.add_child(none)
		list.add_child(none_panel)
	else:
		for id in unlocked:
			var def: Dictionary = POWERUP_CATALOG.get_definition(id)
			var item_card := PanelContainer.new()
			item_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			item_card.mouse_filter = Control.MOUSE_FILTER_PASS
			item_card.add_theme_stylebox_override("panel", _panel_style(WHITE, Color("D5DED7"), 4))

			var item_row := HBoxContainer.new()
			item_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			item_row.mouse_filter = Control.MOUSE_FILTER_PASS
			item_row.add_theme_constant_override("separation", 10)
			item_card.add_child(item_row)

			var icon_wrap := Control.new()
			icon_wrap.custom_minimum_size = Vector2(48, 48)
			icon_wrap.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			icon_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
			var icon := TextureRect.new()
			icon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
			var icon_path := "res://ui/assets/powerups/circular/circle_%s.png" % id
			if not ResourceLoader.exists(icon_path):
				icon_path = "res://ui/assets/powerups/%s.png" % id
			if not ResourceLoader.exists(icon_path):
				icon_path = "res://ui/assets/powerups/%s_placeholder.svg" % id
			if ResourceLoader.exists(icon_path):
				icon.texture = load(icon_path) as Texture2D
			icon_wrap.add_child(icon)
			item_row.add_child(icon_wrap)

			var text_box := VBoxContainer.new()
			text_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			text_box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			text_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
			text_box.add_theme_constant_override("separation", 2)

			var name_label := Label.new()
			name_label.text = str(def.get("name", id))
			name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
			name_label.add_theme_font_size_override("font_size", 21)
			name_label.add_theme_color_override("font_color", CHARCOAL)
			text_box.add_child(name_label)

			var desc_label := Label.new()
			desc_label.text = str(def.get("description", ""))
			desc_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			desc_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
			desc_label.add_theme_font_size_override("font_size", 18)
			desc_label.add_theme_color_override("font_color", MUTED)
			text_box.add_child(desc_label)
			item_row.add_child(text_box)

			var toggle_btn := Button.new()
			toggle_btn.custom_minimum_size = Vector2(104, 48)
			toggle_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			var is_eq := Global.equipped_powerups.has(id)
			toggle_btn.text = "Equipped" if is_eq else "Equip"
			if is_eq:
				_apply_pixel_button_theme(toggle_btn, JADE, JADE_BORDER, JADE_SHADOW, 15, WHITE, Vector2(104, 48))
			else:
				_apply_pixel_button_theme(toggle_btn, BAMBOO, JADE_BORDER, BAMBOO_SHADOW, 15, CHARCOAL, Vector2(104, 48))
			toggle_btn.pressed.connect(func():
				_on_equip_toggle(not Global.equipped_powerups.has(id), id)
			)
			item_row.add_child(toggle_btn)
			_equip_buttons[id] = toggle_btn
			list.add_child(item_card)
	if is_instance_valid(_equip_scroll):
		_equip_scroll.scroll_vertical = 0
	_refresh_equip_checks()
	_equip_overlay.visible = true


func _on_equip_toggle(pressed: bool, power_id: String) -> void:
	var selection := Global.equipped_powerups.duplicate()
	if pressed:
		if not selection.has(power_id) and selection.size() >= 3:
			_refresh_equip_checks()
			return
		if not selection.has(power_id):
			selection.append(power_id)
		if power_id == "super_saiyan":
			selection.erase("one_above_all")
			selection.erase("frenzy")
		elif power_id in ["one_above_all", "frenzy"] and selection.has("super_saiyan"):
			selection.erase("super_saiyan")
	else:
		selection.erase(power_id)
	Global.set_equipped_powerups(selection)
	_refresh_equip_checks()
	if is_instance_valid(_powerups_page) and _powerups_page.visible:
		_refresh_powerups_page()


func _refresh_equip_checks() -> void:
	for power_id in _equip_buttons:
		var btn := _equip_buttons[power_id] as Button
		if not is_instance_valid(btn):
			continue
		var is_eq := Global.equipped_powerups.has(power_id)
		btn.text = "Equipped" if is_eq else "Equip"
		if is_eq:
			_apply_pixel_button_theme(btn, JADE, JADE_BORDER, JADE_SHADOW, 15, WHITE, Vector2(104, 48))
		else:
			_apply_pixel_button_theme(btn, BAMBOO, JADE_BORDER, BAMBOO_SHADOW, 15, CHARCOAL, Vector2(104, 48))
	_update_equip_modal_controls()
	var hint := _equip_overlay.get_node_or_null("CenterWrap/EquipDialogCard/MarginContainer/VBoxContainer/HBoxContainer/VBoxContainer/EquipSubtitle") as Label
	if hint:
		hint.text = "Choose up to 3 powers (%d/3 equipped)" % Global.equipped_powerups.size()


func _update_equip_modal_controls() -> void:
	var full := Global.equipped_powerups.size() >= 3
	for power_id in _equip_buttons:
		var btn := _equip_buttons[power_id] as Button
		if not is_instance_valid(btn):
			continue
		var is_eq := Global.equipped_powerups.has(power_id)
		var ss_equipped := Global.equipped_powerups.has("super_saiyan")
		var is_disabled := false
		if ss_equipped and power_id in ["one_above_all", "frenzy"]:
			is_disabled = true
		elif power_id == "super_saiyan" and (Global.equipped_powerups.has("one_above_all") or Global.equipped_powerups.has("frenzy")):
			is_disabled = true
		elif not is_eq and full:
			is_disabled = true
		btn.disabled = is_disabled


func _confirm_equipped_stage() -> void:
	_equip_overlay.visible = false
	_start_battle(_pending_stage_choice, _pending_battle_vocabulary)


func _refresh_header() -> void:
	if not is_instance_valid(_header_name):
		return
	var session := _load_session()
	_header_name.text = str(session.get("username", "Guest"))
	var cumulative := Global.get_total_score()
	_header_score.text = "%s pts" % _format_score(cumulative)


func _prewarm_codex_pool(count: int) -> void:
	if not is_instance_valid(_codex_rows_container):
		return
	while _codex_row_pool.size() < count:
		var row := _create_codex_row()
		row.visible = false
		_codex_rows_container.add_child(row)
		_codex_row_pool.append(row)


func _ensure_codex_entries_cached() -> void:
	if not _codex_entries.is_empty():
		return
	var raw_entries := Curriculum.get_all_vocabulary()
	_codex_entries.clear()
	for raw in raw_entries:
		var entry := raw.duplicate()
		var cat := str(entry.get("Category", ""))
		entry["_category_lower"] = cat.to_lower()
		entry["_category_title"] = cat.capitalize()
		entry["_search_key"] = ("%s %s %s" % [
			entry.get("Mandarin", ""),
			entry.get("Pinyin", ""),
			entry.get("English", "")
		]).to_lower()
		_codex_entries.append(entry)


func _on_codex_filter_chip_pressed(filter_id: String) -> void:
	AudioManager.play_ui_click()
	_codex_mastery_filter = filter_id
	if is_instance_valid(_codex_scroll):
		_codex_scroll.scroll_vertical = 0
	_refresh_codex()


func _on_codex_flashcard_mode_toggled() -> void:
	AudioManager.play_ui_click()
	_codex_flashcard_mode = not _codex_flashcard_mode
	_codex_revealed_ids.clear()
	if is_instance_valid(_codex_flashcard_toggle_btn):
		if _codex_flashcard_mode:
			_codex_flashcard_toggle_btn.text = "🃏 Hide English: ON"
			_apply_pixel_button_theme(_codex_flashcard_toggle_btn, AMBER_GOLD, AMBER_SHADOW, JADE_SHADOW, 12, CHARCOAL, Vector2(154, 30))
		else:
			_codex_flashcard_toggle_btn.text = "🃏 Hide English: OFF"
			_apply_pixel_button_theme(_codex_flashcard_toggle_btn, BAMBOO, BAMBOO_SHADOW, JADE_SHADOW, 12, CHARCOAL, Vector2(154, 30))
	_refresh_codex()


func _update_codex_filter_chip_styles() -> void:
	var weak_count := Global.weak_vocabulary_ids.size()
	for cid: String in _codex_filter_buttons:
		var btn := _codex_filter_buttons[cid] as Button
		if not is_instance_valid(btn):
			continue
		if cid == "weak":
			btn.text = "Weak Words ⚠ (%d)" % weak_count if weak_count > 0 else "Weak Words ⚠"
		var is_active: bool = (_codex_mastery_filter == cid)
		if is_active:
			var base_col := Color("C23B3B") if cid == "weak" else JADE
			var border_col := AMBER_GOLD
			_apply_pixel_button_theme(btn, base_col, border_col, JADE_SHADOW, 13, WHITE, Vector2(0, 36))
		else:
			_apply_pixel_button_theme(btn, BAMBOO, BAMBOO_SHADOW, JADE_SHADOW, 13, CHARCOAL, Vector2(0, 36))


func _refresh_codex(_query: Variant = null) -> void:
	if not is_instance_valid(_codex_list) or not _codex_page.visible:
		return
	if _codex_category.item_count == 0:
		_codex_category.add_item("All categories")
		for category in Curriculum.get_all_categories():
			_codex_category.add_item(category.capitalize())
	_ensure_codex_entries_cached()
	_ensure_codex_weak_guide_bar()
	_update_codex_filter_chip_styles()
	if is_instance_valid(_codex_weak_guide_bar):
		var show_weak_guide := (_codex_mastery_filter == "weak" and not Global.weak_vocabulary_ids.is_empty())
		_codex_weak_guide_bar.visible = show_weak_guide
		if is_instance_valid(_codex_dismiss_all_btn):
			_codex_dismiss_all_btn.text = "✓ Dismiss All (%d)" % Global.weak_vocabulary_ids.size()

	var filter_text := _codex_search.text.strip_edges().to_lower()
	var selected_category := ""
	var selected_category_title := "All Categories"
	if _codex_category.selected > 0:
		selected_category_title = _codex_category.get_item_text(_codex_category.selected)
		selected_category = selected_category_title.to_lower()

	var cat_total := 0
	var cat_learned := 0
	_codex_filtered_entries.clear()
	for entry in _codex_entries:
		if not selected_category.is_empty() and str(entry.get("_category_lower", "")) != selected_category:
			continue
		cat_total += 1
		var uid := str(entry.get("UniqueID", ""))
		var is_learned := Global.has_learned_vocabulary(uid)
		var is_weak := Global.is_weak_vocabulary(uid)
		if is_learned:
			cat_learned += 1

		if _codex_mastery_filter == "learned" and not is_learned:
			continue
		elif _codex_mastery_filter == "unlearned" and is_learned:
			continue
		elif _codex_mastery_filter == "weak" and not is_weak:
			continue

		if not filter_text.is_empty() and not str(entry.get("_search_key", "")).contains(filter_text):
			continue
		_codex_filtered_entries.append(entry)

	if is_instance_valid(_codex_mastery_label):
		var pct := int(round((float(cat_learned) / float(maxi(1, cat_total))) * 100.0)) if cat_total > 0 else 0
		_codex_mastery_label.text = "%s · %d / %d Mastered (%d%%)" % [selected_category_title, cat_learned, cat_total, pct]
	if is_instance_valid(_codex_mastery_bar):
		_codex_mastery_bar.max_value = float(maxi(1, cat_total))
		_codex_mastery_bar.value = float(cat_learned)

	_codex_rendered_count = 0
	if _query != null and is_instance_valid(_codex_scroll):
		_codex_scroll.scroll_vertical = 0

	_codex_dirty = false
	_render_next_codex_chunk()
	if is_instance_valid(_codex_empty_label):
		if _codex_filtered_entries.is_empty():
			if _codex_mastery_filter == "weak":
				_codex_empty_label.text = "No weak words recorded yet! Words missed in battle will appear here for review."
			else:
				_codex_empty_label.text = "No matching vocabulary found."
			_codex_empty_label.visible = true
		else:
			_codex_empty_label.visible = false


func _render_next_codex_chunk() -> void:
	if not is_instance_valid(_codex_rows_container):
		return
	var target_count := mini(_codex_rendered_count + CODEX_CHUNK_SIZE, _codex_filtered_entries.size())
	_prewarm_codex_pool(target_count)

	for i in range(_codex_rendered_count, target_count):
		var row := _codex_row_pool[i]
		_bind_codex_row(row, _codex_filtered_entries[i])
		row.visible = true

	for i in range(target_count, _codex_row_pool.size()):
		if _codex_row_pool[i].visible:
			_codex_row_pool[i].visible = false

	_codex_rendered_count = target_count


func _on_codex_scroll_changed(scroll_value: float) -> void:
	if not is_instance_valid(_codex_page) or not _codex_page.visible:
		return
	if _codex_loading_chunk or _codex_rendered_count >= _codex_filtered_entries.size():
		return
	if not is_instance_valid(_codex_scroll) or not is_instance_valid(_codex_list):
		return
	var viewport_bottom := scroll_value + _codex_scroll.size.y
	if viewport_bottom >= _codex_list.size.y - 380.0:
		_codex_loading_chunk = true
		_render_next_codex_chunk()
		_codex_loading_chunk = false


func _prewarm_codex_background() -> void:
	_ensure_codex_entries_cached()
	while is_inside_tree() and _codex_row_pool.size() < CODEX_CHUNK_SIZE:
		_prewarm_codex_pool(mini(CODEX_CHUNK_SIZE, _codex_row_pool.size() + 2))
		await get_tree().process_frame


func _on_codex_category_selected(_index: int) -> void:
	if is_instance_valid(_codex_scroll):
		_codex_scroll.scroll_vertical = 0
	_refresh_codex()


func _create_codex_row() -> PanelContainer:
	var row := PanelContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_PASS
	var row_style := StyleBoxFlat.new()
	row_style.bg_color = Color("FAF6EE")
	row_style.border_color = Color("DCD4C4")
	row_style.set_border_width_all(2)
	row_style.border_width_bottom = 3
	row_style.set_corner_radius_all(8)
	row_style.content_margin_left = 14
	row_style.content_margin_right = 14
	row_style.content_margin_top = 10
	row_style.content_margin_bottom = 10
	row.add_theme_stylebox_override("panel", row_style)
	var body := HBoxContainer.new()
	body.mouse_filter = Control.MOUSE_FILTER_PASS
	body.add_theme_constant_override("separation", 12)
	body.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(body)
	var word := VBoxContainer.new()
	word.mouse_filter = Control.MOUSE_FILTER_PASS
	word.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	word.add_theme_constant_override("separation", 2)
	body.add_child(word)
	var hanzi := Label.new()
	hanzi.add_theme_font_override("font", FONT_HANZI)
	hanzi.add_theme_font_size_override("font_size", 32)
	word.add_child(hanzi)
	var pinyin := Label.new()
	pinyin.add_theme_font_size_override("font_size", 21)
	pinyin.add_theme_color_override("font_color", CHARCOAL)
	word.add_child(pinyin)
	var english := Label.new()
	english.add_theme_font_size_override("font_size", 19)
	english.add_theme_color_override("font_color", CHARCOAL)
	word.add_child(english)
	var category_label := Label.new()
	category_label.add_theme_font_size_override("font_size", 16)
	category_label.add_theme_color_override("font_color", MUTED)
	word.add_child(category_label)
	var status := Label.new()
	status.add_theme_font_size_override("font_size", 16)
	word.add_child(status)

	var actions_col := VBoxContainer.new()
	actions_col.alignment = BoxContainer.ALIGNMENT_CENTER
	actions_col.add_theme_constant_override("separation", 6)
	body.add_child(actions_col)

	var speaker := Button.new()
	speaker.text = "🔊 Listen"
	speaker.custom_minimum_size = Vector2(104, 38)
	speaker.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_apply_pixel_button_theme(speaker, BAMBOO, BAMBOO_SHADOW, JADE_SHADOW, 13, CHARCOAL, Vector2(104, 38))
	speaker.tooltip_text = "Play Mandarin pronunciation"
	actions_col.add_child(speaker)

	var flashcard_btn := Button.new()
	flashcard_btn.name = "CardFlashcardToggleBtn"
	flashcard_btn.text = "🃏 Quiz"
	flashcard_btn.custom_minimum_size = Vector2(104, 32)
	flashcard_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_apply_pixel_button_theme(flashcard_btn, Color("EFE8D8"), BAMBOO_SHADOW, JADE_SHADOW, 12, CHARCOAL, Vector2(104, 32))
	flashcard_btn.tooltip_text = "Hide or reveal English meaning for self-study"
	actions_col.add_child(flashcard_btn)

	row.set_meta("unique_id", "")
	row.set_meta("english_full", "")
	row.set_meta("hanzi_label", hanzi)
	row.set_meta("pinyin_label", pinyin)
	row.set_meta("english_label", english)
	row.set_meta("category_label", category_label)
	row.set_meta("status_label", status)
	row.set_meta("flashcard_btn", flashcard_btn)
	speaker.pressed.connect(func() -> void:
		var uid := str(row.get_meta("unique_id", ""))
		if not uid.is_empty():
			_play_vocabulary_audio(uid)
	)
	flashcard_btn.pressed.connect(func() -> void:
		var uid := str(row.get_meta("unique_id", ""))
		if uid.is_empty():
			return
		AudioManager.play_ui_click()
		var currently_hidden := _is_codex_card_english_hidden(uid)
		if _codex_flashcard_mode:
			_codex_revealed_ids[uid] = currently_hidden
		else:
			_codex_revealed_ids[uid] = not currently_hidden
		_apply_codex_row_flashcard_state(row)
	)
	return row


func _is_codex_card_english_hidden(unique_id: String) -> bool:
	if _codex_flashcard_mode:
		return not bool(_codex_revealed_ids.get(unique_id, false))
	return bool(_codex_revealed_ids.get(unique_id, false))


func _apply_codex_row_flashcard_state(row: PanelContainer) -> void:
	var uid := str(row.get_meta("unique_id", ""))
	var full_eng := str(row.get_meta("english_full", ""))
	var english := row.get_meta("english_label") as Label
	var flashcard_btn := row.get_meta("flashcard_btn") as Button
	var hidden := _is_codex_card_english_hidden(uid)
	if is_instance_valid(english):
		if hidden:
			english.text = "❓ [Hidden — Tap '👁 Reveal' to check]"
			english.add_theme_color_override("font_color", Color("8C5A00"))
		else:
			english.text = full_eng
			english.add_theme_color_override("font_color", CHARCOAL)
	if is_instance_valid(flashcard_btn):
		if hidden:
			flashcard_btn.text = "👁 Reveal"
			_apply_pixel_button_theme(flashcard_btn, AMBER_GOLD, AMBER_SHADOW, JADE_SHADOW, 12, CHARCOAL, Vector2(104, 32))
		else:
			flashcard_btn.text = "🃏 Hide"
			_apply_pixel_button_theme(flashcard_btn, Color("EFE8D8"), BAMBOO_SHADOW, JADE_SHADOW, 12, CHARCOAL, Vector2(104, 32))


func _bind_codex_row(row: PanelContainer, entry: Dictionary) -> void:
	var unique_id := str(entry.get("UniqueID", ""))
	var learned := Global.has_learned_vocabulary(unique_id)
	var weak := Global.is_weak_vocabulary(unique_id)
	var miss_count := int(Global.weak_vocabulary_ids.get(unique_id, 0))
	row.set_meta("unique_id", unique_id)
	row.set_meta("english_full", str(entry.get("English", "")))

	var hanzi := row.get_meta("hanzi_label") as Label
	hanzi.text = str(entry.get("Mandarin", ""))
	hanzi.add_theme_color_override("font_color", CRIMSON if weak else (JADE if learned else Color("738078")))

	var pinyin := row.get_meta("pinyin_label") as Label
	pinyin.text = str(entry.get("Pinyin", ""))

	var category_label := row.get_meta("category_label") as Label
	category_label.text = str(entry.get("_category_title", str(entry.get("Category", "")).capitalize()))

	var status := row.get_meta("status_label") as Label
	if weak and learned:
		status.text = "✓ Learned  •  ⚠ Weak (%dx) · Tap 🔊 Listen to dismiss" % maxi(1, miss_count)
		status.add_theme_color_override("font_color", CRIMSON)
	elif weak:
		status.text = "⚠ Weak Word (%dx) · Tap 🔊 Listen to dismiss" % maxi(1, miss_count)
		status.add_theme_color_override("font_color", CRIMSON)
	elif learned:
		status.text = "✓ Learned"
		status.add_theme_color_override("font_color", JADE)
	else:
		status.text = "Unlearned"
		status.add_theme_color_override("font_color", MUTED)

	_apply_codex_row_flashcard_state(row)


func _make_codex_entry(entry: Dictionary) -> Control:
	var row := _create_codex_row()
	_bind_codex_row(row, entry)
	return row


func _ensure_codex_weak_guide_bar() -> void:
	if is_instance_valid(_codex_weak_guide_bar) or not is_instance_valid(_codex_list):
		return
	_codex_weak_guide_bar = PanelContainer.new()
	_codex_weak_guide_bar.name = "CodexWeakWordsGuideBar"
	_codex_weak_guide_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_codex_weak_guide_bar.visible = false
	var st := StyleBoxFlat.new()
	st.bg_color = Color("FDF0EE")
	st.border_color = CRIMSON
	st.set_border_width_all(2)
	st.border_width_bottom = 4
	st.set_corner_radius_all(10)
	st.content_margin_left = 12
	st.content_margin_right = 12
	st.content_margin_top = 10
	st.content_margin_bottom = 10
	_codex_weak_guide_bar.add_theme_stylebox_override("panel", st)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 8)
	_codex_weak_guide_bar.add_child(vbox)

	var guide_lbl := Label.new()
	guide_lbl.text = "⚠ Weak Words Guide: Tap 🔊 Listen on any word to review & dismiss it automatically, or tap Dismiss All below."
	guide_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	guide_lbl.add_theme_font_size_override("font_size", 15)
	guide_lbl.add_theme_color_override("font_color", CHARCOAL)
	vbox.add_child(guide_lbl)

	_codex_dismiss_all_btn = Button.new()
	_codex_dismiss_all_btn.name = "CodexDismissAllWeakBtn"
	_codex_dismiss_all_btn.text = "✓ Dismiss All"
	_codex_dismiss_all_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_apply_pixel_button_theme(_codex_dismiss_all_btn, CRIMSON, CRIMSON_SHADOW, JADE_SHADOW, 15, WHITE, Vector2(0, 42))
	_codex_dismiss_all_btn.pressed.connect(func() -> void:
		AudioManager.play_ui_click()
		Global.dismiss_all_weak_vocabulary()
		_codex_dirty = true
		_refresh_codex()
		_update_nav_notification_badges()
	)
	vbox.add_child(_codex_dismiss_all_btn)

	_codex_list.add_child(_codex_weak_guide_bar)
	if is_instance_valid(_codex_rows_container):
		_codex_list.move_child(_codex_weak_guide_bar, _codex_rows_container.get_index())


func _play_vocabulary_audio(unique_id: String) -> void:
	var audio_path := "res://VocabAudio/Godot_Audio/%s.mp3" % unique_id
	if ResourceLoader.exists(audio_path):
		_codex_audio.stream = load(audio_path) as AudioStream
		_codex_audio.play()
	else:
		push_warning("Pronunciation audio is missing for %s." % unique_id)
	# Listening to a Weak Word in Codex reviews & dismisses it automatically!
	if Global.is_weak_vocabulary(unique_id):
		Global.dismiss_weak_vocabulary(unique_id)
		_codex_dirty = true
		_update_nav_notification_badges()
		get_tree().create_timer(0.45).timeout.connect(func() -> void:
			if is_instance_valid(_codex_page) and _codex_page.visible:
				_refresh_codex()
		)


func _get_powerup_rarity_info(power_id: String) -> Dictionary:
	match power_id:
		"one_above_all", "time_erasure", "super_saiyan":
			return {
				"tier": "MYTHIC",
				"color": Color("D99B1E"),
				"border": AMBER_GOLD,
				"bg_tint": Color("FFF8E6"),
				"badge_bg": Color("FFF0C2"),
				"badge_text": Color("7A4B00"),
			}
		"time_stop", "revert", "frenzy", "the_truth":
			return {
				"tier": "EPIC",
				"color": Color("8E3B96"),
				"border": Color("7A2E82"),
				"bg_tint": Color("FAF2FB"),
				"badge_bg": Color("F0D9F2"),
				"badge_text": Color("5E1F66"),
			}
		_:
			return {
				"tier": "COMMON",
				"color": JADE,
				"border": JADE_BORDER,
				"bg_tint": Color("F4FAF6"),
				"badge_bg": Color("DCF0E5"),
				"badge_text": JADE_DARK,
			}


func _get_powerup_synergy_tag(power_id: String) -> Dictionary:
	match power_id:
		"super_saiyan":
			return {
				"text": "⚡ PASSIVE · Exclusive (Cannot pair with One Above All or Frenzy)",
				"bg": Color("FDE6E6"),
				"fg": CRIMSON,
				"border": CRIMSON,
			}
		"one_above_all":
			return {
				"text": "🛡 PASSIVE · Exclusive (Cannot pair with Super Saiyan)",
				"bg": Color("FFF2D6"),
				"fg": Color("8C5A00"),
				"border": AMBER_GOLD,
			}
		"frenzy":
			return {
				"text": "🔥 ACTIVE · 1 Charge · Conflict (Cannot pair with Super Saiyan)",
				"bg": Color("FDE6E6"),
				"fg": CRIMSON,
				"border": CRIMSON,
			}
		"erasure":
			return {
				"text": "🎯 ACTIVE · 3 Charges per stage",
				"bg": Color("E5F2EA"),
				"fg": JADE_DARK,
				"border": JADE_BORDER,
			}
		"the_truth":
			return {
				"text": "👁 ACTIVE · 2 Charges per stage",
				"bg": Color("E5F2EA"),
				"fg": JADE_DARK,
				"border": JADE_BORDER,
			}
		_:
			return {
				"text": "✨ ACTIVE · 1 Charge per stage",
				"bg": Color("E5F2EA"),
				"fg": JADE_DARK,
				"border": JADE_BORDER,
			}


func _load_powerup_icon_texture(power_id: String) -> Texture2D:
	var candidates := [
		"res://ui/assets/powerups/circular/circle_%s.png" % power_id,
		"res://ui/assets/powerups/%s.png" % power_id,
		"res://ui/assets/powerups/%s_placeholder.svg" % power_id,
	]
	for path in candidates:
		if ResourceLoader.exists(path):
			return load(path) as Texture2D
	return null


func _refresh_powerups_page() -> void:
	if not is_instance_valid(_powerups_list) or not _powerups_page.visible:
		return
	_powers_dirty = false
	for index in range(_powerups_list.get_child_count() - 1, 1, -1):
		var old_child := _powerups_list.get_child(index)
		_powerups_list.remove_child(old_child)
		old_child.queue_free()
	_powerup_equip_buttons.clear()

	# Populate the 3-Slot Equipped Battle Altar with circular icons & one-tap unequip
	for slot_index in range(3):
		var slot := _power_loadout_slots.get_child(slot_index) as PanelContainer
		for ch in slot.get_children():
			slot.remove_child(ch)
			ch.queue_free()

		var slot_col := VBoxContainer.new()
		slot_col.alignment = BoxContainer.ALIGNMENT_CENTER
		slot_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		slot_col.size_flags_vertical = Control.SIZE_EXPAND_FILL
		slot_col.add_theme_constant_override("separation", 4)
		slot.add_child(slot_col)

		if slot_index < Global.equipped_powerups.size():
			var equipped_id := Global.equipped_powerups[slot_index]
			var def: Dictionary = POWERUP_CATALOG.get_definition(equipped_id)
			var rarity := _get_powerup_rarity_info(equipped_id)
			var slot_style := StyleBoxFlat.new()
			slot_style.bg_color = Color("1E3329")
			slot_style.border_color = rarity["border"]
			slot_style.set_border_width_all(2)
			slot_style.border_width_bottom = 4
			slot_style.set_corner_radius_all(10)
			slot_style.content_margin_left = 6
			slot_style.content_margin_right = 6
			slot_style.content_margin_top = 6
			slot_style.content_margin_bottom = 6
			slot.add_theme_stylebox_override("panel", slot_style)

			var icon_tex := _load_powerup_icon_texture(equipped_id)
			if icon_tex != null:
				var ico := TextureRect.new()
				ico.texture = icon_tex
				ico.custom_minimum_size = Vector2(44, 44)
				ico.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
				ico.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
				ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
				slot_col.add_child(ico)

			var name_lbl := Label.new()
			name_lbl.text = str(def.get("name", equipped_id))
			name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			name_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			name_lbl.add_theme_font_size_override("font_size", 15)
			name_lbl.add_theme_color_override("font_color", WHITE)
			slot_col.add_child(name_lbl)

			var unequip_btn := Button.new()
			unequip_btn.text = "✕ Unequip"
			unequip_btn.focus_mode = Control.FOCUS_NONE
			_apply_pixel_button_theme(unequip_btn, CRIMSON, CRIMSON_SHADOW, JADE_SHADOW, 11, WHITE, Vector2(0, 24))
			var eq_id_copy := equipped_id
			unequip_btn.pressed.connect(func():
				AudioManager.play_ui_click()
				_toggle_powerup_equipped(false, eq_id_copy)
			)
			slot_col.add_child(unequip_btn)
		else:
			var empty_style := StyleBoxFlat.new()
			empty_style.bg_color = Color("101A15")
			empty_style.border_color = Color("2A4035")
			empty_style.set_border_width_all(1)
			empty_style.border_width_bottom = 2
			empty_style.set_corner_radius_all(10)
			empty_style.content_margin_left = 6
			empty_style.content_margin_right = 6
			empty_style.content_margin_top = 6
			empty_style.content_margin_bottom = 6
			slot.add_theme_stylebox_override("panel", empty_style)

			var ring := PanelContainer.new()
			ring.custom_minimum_size = Vector2(42, 42)
			ring.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			var r_st := StyleBoxFlat.new()
			r_st.bg_color = Color("16241D")
			r_st.border_color = Color("344E41")
			r_st.set_border_width_all(1)
			r_st.set_corner_radius_all(21)
			ring.add_theme_stylebox_override("panel", r_st)
			var plus_lbl := Label.new()
			plus_lbl.text = "＋"
			plus_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			plus_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			plus_lbl.add_theme_font_size_override("font_size", 21)
			plus_lbl.add_theme_color_override("font_color", Color("5B7869"))
			ring.add_child(plus_lbl)
			slot_col.add_child(ring)

			var slot_label := Label.new()
			slot_label.text = "Empty Slot %d" % (slot_index + 1)
			slot_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			slot_label.add_theme_color_override("font_color", Color("6E877A"))
			slot_label.add_theme_font_size_override("font_size", 15)
			slot_col.add_child(slot_label)

	var is_loadout_full := Global.equipped_powerups.size() >= 3
	for power_id in POWERUP_CATALOG.POWER_ORDER:
		var definition: Dictionary = POWERUP_CATALOG.get_definition(power_id)
		var unlock_stage := int(definition.get("stage", 1))
		var unlocked := Global.unlocked_powerups.has(power_id)
		var revealed := Global.highest_unlocked_stage >= unlock_stage
		var is_equipped := Global.equipped_powerups.has(power_id)
		var rarity := _get_powerup_rarity_info(power_id)
		var synergy := _get_powerup_synergy_tag(power_id)

		var card := PanelContainer.new()
		card.mouse_filter = Control.MOUSE_FILTER_PASS
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var c_style := StyleBoxFlat.new()
		c_style.bg_color = rarity["bg_tint"] if unlocked else Color("ECE7DD")
		c_style.border_color = rarity["border"] if unlocked else Color("C8C0B0")
		c_style.set_border_width_all(2)
		c_style.border_width_bottom = 5 if unlocked else 3
		c_style.set_corner_radius_all(12)
		c_style.content_margin_left = 14
		c_style.content_margin_right = 14
		c_style.content_margin_top = 12
		c_style.content_margin_bottom = 12
		card.add_theme_stylebox_override("panel", c_style)

		var row := HBoxContainer.new()
		row.mouse_filter = Control.MOUSE_FILTER_PASS
		row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_theme_constant_override("separation", 12)
		card.add_child(row)

		# Rarity-framed circular icon (60x60)
		var icon_frame := PanelContainer.new()
		icon_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
		icon_frame.custom_minimum_size = Vector2(60, 60)
		icon_frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var if_style := StyleBoxFlat.new()
		if_style.bg_color = Color("16241D") if unlocked else Color("D5CFC2")
		if_style.border_color = rarity["border"] if unlocked else Color("ADA595")
		if_style.set_border_width_all(2)
		if_style.set_corner_radius_all(30)
		icon_frame.add_theme_stylebox_override("panel", if_style)
		var icon := TextureRect.new()
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		icon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.texture = _load_powerup_icon_texture(power_id)
		if not unlocked:
			icon.modulate = Color(0.4, 0.4, 0.4, 0.5)
		icon_frame.add_child(icon)
		row.add_child(icon_frame)

		# Details Column (Title + Rarity Badge + Stage Tag, Synergy/Exclusivity Tag, Description, Unlock Hint)
		var details := VBoxContainer.new()
		details.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		details.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		details.add_theme_constant_override("separation", 4)
		row.add_child(details)

		var header_flow := HFlowContainer.new()
		header_flow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		header_flow.add_theme_constant_override("h_separation", 6)
		header_flow.add_theme_constant_override("v_separation", 4)
		details.add_child(header_flow)

		var title := Label.new()
		title.add_theme_font_override("font", FONT_PIXEL_BOLD)
		title.add_theme_font_size_override("font_size", 20)
		title.add_theme_color_override("font_color", CHARCOAL)
		if unlocked:
			title.text = str(definition.get("name", "Power"))
		elif revealed:
			title.text = "Unknown Power"
		else:
			title.text = "Locked Power"
		header_flow.add_child(title)

		var rarity_pill := PanelContainer.new()
		var rp_style := StyleBoxFlat.new()
		rp_style.bg_color = rarity["badge_bg"]
		rp_style.border_color = rarity["border"]
		rp_style.set_border_width_all(1)
		rp_style.set_corner_radius_all(6)
		rp_style.content_margin_left = 6
		rp_style.content_margin_right = 6
		rp_style.content_margin_top = 1
		rp_style.content_margin_bottom = 1
		rarity_pill.add_theme_stylebox_override("panel", rp_style)
		var rarity_lbl := Label.new()
		rarity_lbl.text = String(rarity["tier"])
		rarity_lbl.add_theme_font_size_override("font_size", 12)
		rarity_lbl.add_theme_color_override("font_color", rarity["badge_text"])
		rarity_pill.add_child(rarity_lbl)
		header_flow.add_child(rarity_pill)

		var stage_pill := PanelContainer.new()
		var sp_style := StyleBoxFlat.new()
		sp_style.bg_color = Color("EFE8D8")
		sp_style.border_color = BAMBOO_SHADOW
		sp_style.set_border_width_all(1)
		sp_style.set_corner_radius_all(6)
		sp_style.content_margin_left = 6
		sp_style.content_margin_right = 6
		sp_style.content_margin_top = 1
		sp_style.content_margin_bottom = 1
		stage_pill.add_theme_stylebox_override("panel", sp_style)
		var stage_lbl := Label.new()
		stage_lbl.text = "Boss St.%d" % unlock_stage
		stage_lbl.add_theme_font_size_override("font_size", 13)
		stage_lbl.add_theme_color_override("font_color", CHARCOAL)
		stage_pill.add_child(stage_lbl)
		header_flow.add_child(stage_pill)

		# Passive Synergy / Exclusivity Badge
		var syn_pill := PanelContainer.new()
		syn_pill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var syn_style := StyleBoxFlat.new()
		syn_style.bg_color = synergy["bg"]
		syn_style.border_color = synergy["border"]
		syn_style.set_border_width_all(1)
		syn_style.set_corner_radius_all(6)
		syn_style.content_margin_left = 8
		syn_style.content_margin_right = 8
		syn_style.content_margin_top = 2
		syn_style.content_margin_bottom = 2
		syn_pill.add_theme_stylebox_override("panel", syn_style)
		var syn_lbl := Label.new()
		syn_lbl.text = String(synergy["text"])
		syn_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		syn_lbl.add_theme_font_size_override("font_size", 14)
		syn_lbl.add_theme_color_override("font_color", synergy["fg"])
		syn_pill.add_child(syn_lbl)
		details.add_child(syn_pill)

		if unlocked or revealed:
			var description := Label.new()
			description.text = str(definition.get("description", ""))
			description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			description.add_theme_font_size_override("font_size", 17)
			description.add_theme_color_override("font_color", CHARCOAL if unlocked else MUTED)
			details.add_child(description)

		var hint := Label.new()
		hint.text = "Requirement: %s" % str(definition.get("unlock_hint", "Complete the stage requirements."))
		hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		hint.add_theme_font_size_override("font_size", 15)
		hint.add_theme_color_override("font_color", JADE_DARK if unlocked else MUTED)
		details.add_child(hint)

		# Equip / Equipped / Locked Action Button
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(96, 46)
		btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		if unlocked:
			var ss_equipped := Global.equipped_powerups.has("super_saiyan")
			var has_conflict := false
			if not is_equipped:
				if ss_equipped and power_id in ["one_above_all", "frenzy"]:
					has_conflict = true
				elif power_id == "super_saiyan" and (Global.equipped_powerups.has("one_above_all") or Global.equipped_powerups.has("frenzy")):
					has_conflict = true

			if is_equipped:
				btn.text = "✓ Equipped"
				_apply_pixel_button_theme(btn, JADE, JADE_BORDER, JADE_SHADOW, 14, WHITE, Vector2(108, 48))
			elif has_conflict:
				btn.text = "Exclusive"
				_apply_pixel_button_theme(btn, Color("E5D5D5"), CRIMSON, CRIMSON_SHADOW, 13, CRIMSON, Vector2(108, 48))
			else:
				btn.text = "Equip"
				_apply_pixel_button_theme(btn, AMBER_GOLD, AMBER_SHADOW, JADE_SHADOW, 14, CHARCOAL, Vector2(108, 48))

			var disabled := false
			if has_conflict:
				disabled = true
			elif is_loadout_full and not is_equipped:
				disabled = true
			btn.disabled = disabled
			btn.pressed.connect(func():
				AudioManager.play_ui_click()
				_toggle_powerup_equipped(not Global.equipped_powerups.has(power_id), power_id)
			)
		else:
			btn.text = "🔒 Locked"
			btn.disabled = true
			_apply_pixel_button_theme(btn, Color("DDD7CA"), Color("A69E8D"), Color("8A8272"), 14, Color("8A8272"), Vector2(108, 48))
		row.add_child(btn)
		_powerup_equip_buttons[power_id] = btn
		_powerups_list.add_child(card)


func _toggle_powerup_equipped(pressed: bool, power_id: String) -> void:
	var selection := Global.equipped_powerups.duplicate()
	if pressed:
		if not selection.has(power_id) and selection.size() >= 3:
			_refresh_powerups_page()
			return
		if not selection.has(power_id):
			selection.append(power_id)
		if power_id == "super_saiyan":
			selection.erase("one_above_all")
			selection.erase("frenzy")
		elif power_id in ["one_above_all", "frenzy"] and selection.has("super_saiyan"):
			selection.erase("super_saiyan")
	else:
		selection.erase(power_id)
	Global.set_equipped_powerups(selection)
	_refresh_powerups_page()
	if is_instance_valid(_equip_overlay) and _equip_overlay.visible:
		_refresh_equip_checks()


func _refresh_settings_page() -> void:
	if not is_instance_valid(_voice_slider):
		return
	_load_app_settings()
	var label := %MenusList.get_node_or_null("AccountStateLabel") as Label
	var sync_button := _settings_sync_button
	var session := _load_session()
	if label:
		label.text = "Signed-in account · Progress syncs to your account when online." if not bool(session.get("is_guest", true)) else "Guest · Progress stays on this device and is not uploaded."
	if sync_button:
		sync_button.disabled = bool(session.get("is_guest", true))
	if is_instance_valid(_settings_rank_button):
		_settings_rank_button.text = "🎖 Rank: %s (View All)" % _get_scholar_rank_name()


func _sync_account_data() -> void:
	if bool(_load_session().get("is_guest", true)):
		_sync_status_label.text = "Guest progress stays on this device and cannot be synced to an account."
		return
	_settings_sync_button.disabled = true
	_settings_sync_button.text = "Syncing…"
	_sync_status_label.text = "Syncing your campaign progress to your account…"
	var saved := await DatabaseManager.sync_now()
	_settings_sync_button.disabled = false
	_settings_sync_button.text = "Sync Account Data"
	_sync_status_label.text = "Progress saved to your account." if saved else "Sync could not finish. Offline progress will upload automatically once internet and Firebase permissions are available."


func _show_tutorial() -> void:
	var overlay := Control.new()
	overlay.name = "TutorialOverlay"
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.z_index = 50
	var dimmer := ColorRect.new()
	dimmer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dimmer.color = Color("101A15", 0.66)
	dimmer.mouse_filter = Control.MOUSE_FILTER_STOP
	overlay.add_child(dimmer)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(center)
	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(460, 0)
	card.add_theme_stylebox_override("panel", _pixel_card_style(PARCHMENT_CARD, JADE_BORDER, JADE_SHADOW))
	center.add_child(card)
	var margin := MarginContainer.new()
	for side in ["left", "right"]:
		margin.add_theme_constant_override("margin_%s" % side, 22)
	for side in ["top", "bottom"]:
		margin.add_theme_constant_override("margin_%s" % side, 18)
	card.add_child(margin)
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 14)
	margin.add_child(content)
	var heading := Label.new()
	heading.text = "How to Play"
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.add_theme_font_size_override("font_size", 25)
	heading.add_theme_color_override("font_color", CHARCOAL)
	content.add_child(heading)
	var body := Label.new()
	body.text = "Choose a stage from the campaign map. Learn vocabulary first or go straight to battle.\n\nChoose the English meaning before the 10-second timer expires. Correct answers damage the enemy and build your streak. Wrong answers cost HP and reveal the correct answer. Faster correct answers earn more points.\n\nEquip up to three unlocked powers before battle. Defeat the enemy or boss to clear a stage."
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_theme_color_override("font_color", CHARCOAL)
	content.add_child(body)
	var close := Button.new()
	close.text = "Got it"
	_apply_pixel_button_theme(close, JADE, JADE_BORDER, JADE_SHADOW, 17, WHITE, Vector2(0, 50))
	close.pressed.connect(overlay.queue_free)
	content.add_child(close)
	%AppShell.add_child(overlay)


func _save_app_settings(_value: Variant = null) -> void:
	var config := ConfigFile.new()
	config.set_value("audio", "music", %MusicVolumeSlider.value)
	config.set_value("audio", "sfx", %SfxVolumeSlider.value)
	config.set_value("audio", "voice", _voice_slider.value)
	config.set_value("study", "auto_play", _autoplay_toggle.button_pressed)
	config.set_value("audio", "mute_music", _mute_music_toggle.button_pressed)
	config.set_value("audio", "mute_sfx", _mute_sfx_toggle.button_pressed)
	config.set_value("audio", "mute_voice", _mute_voice_toggle.button_pressed)
	config.save("user://preferences.cfg")
	_apply_audio_volumes()


func _load_app_settings() -> void:
	var config := ConfigFile.new()
	config.load("user://preferences.cfg")
	%MusicVolumeSlider.set_value_no_signal(float(config.get_value("audio", "music", 70.0)))
	%SfxVolumeSlider.set_value_no_signal(float(config.get_value("audio", "sfx", 70.0)))
	_voice_slider.set_value_no_signal(float(config.get_value("audio", "voice", 70.0)))
	_autoplay_toggle.set_pressed_no_signal(bool(config.get_value("study", "auto_play", false)))
	_mute_music_toggle.set_pressed_no_signal(bool(config.get_value("audio", "mute_music", false)))
	_mute_sfx_toggle.set_pressed_no_signal(bool(config.get_value("audio", "mute_sfx", false)))
	_mute_voice_toggle.set_pressed_no_signal(bool(config.get_value("audio", "mute_voice", false)))
	_apply_audio_volumes()


func _apply_audio_volumes() -> void:
	AudioManager.set_audio_preferences(
		float(%MusicVolumeSlider.value),
		float(%SfxVolumeSlider.value),
		float(_voice_slider.value),
		_mute_music_toggle.button_pressed,
		_mute_sfx_toggle.button_pressed,
		_mute_voice_toggle.button_pressed
	)


func _refresh_leaderboard_page() -> void:
	if not _leaderboards_page.visible:
		return
	var session := _load_session()
	var status := %BoardList.get_node_or_null("LeaderboardStatus") as Label
	var rows := %BoardList.get_node_or_null("LeaderboardRowsScroll/LeaderboardRows") as VBoxContainer
	var standing := %BoardList.get_node_or_null("MyStandingCard/MyStandingLabel") as Label
	if not status or not rows or not standing:
		return

	var scores_btn := %BoardList.get_node_or_null("LeaderboardTabs/ScoresTabBtn") as Button
	var prog_btn := %BoardList.get_node_or_null("LeaderboardTabs/RaidTabBtn") as Button
	if scores_btn and prog_btn:
		if _board_mode == 0:
			_apply_pixel_button_theme(scores_btn, JADE, JADE_BORDER, JADE_SHADOW, 15, WHITE, Vector2(0, 48))
			_apply_pixel_button_theme(prog_btn, BAMBOO, JADE_BORDER, BAMBOO_SHADOW, 15, CHARCOAL, Vector2(0, 48))
		else:
			_apply_pixel_button_theme(scores_btn, BAMBOO, JADE_BORDER, BAMBOO_SHADOW, 15, CHARCOAL, Vector2(0, 48))
			_apply_pixel_button_theme(prog_btn, JADE, JADE_BORDER, JADE_SHADOW, 15, WHITE, Vector2(0, 48))

	for child in rows.get_children():
		rows.remove_child(child)
		child.queue_free()

	if is_instance_valid(_leaderboard_refresh_btn):
		_leaderboard_refresh_btn.disabled = _leaderboard_request_pending
		_leaderboard_refresh_btn.text = "Refreshing…" if _leaderboard_request_pending else "Refresh Rankings"

	var is_guest_session := bool(session.get("is_guest", true))
	var is_hidden_account := not is_guest_session and DatabaseManager.is_hidden_leaderboard_account(
		str(session.get("email", DatabaseManager.player_email)),
		str(session.get("username", DatabaseManager.player_username))
	)
	var my_stage := clampi(Global.highest_unlocked_stage, 1, MAX_STAGES)
	if is_guest_session:
		if _leaderboard_request_pending:
			status.text = "Loading online rankings…"
		elif not DatabaseManager.last_leaderboard_error.is_empty():
			status.text = "Online rankings unavailable right now."
		else:
			status.text = "Online rankings (Guests can view but are not listed)"
		standing.text = "GUEST VIEW ONLY · Stage %d · %s pts (Sign in to join)" % [my_stage, _format_score(_local_best_score())]
	elif is_hidden_account:
		if _leaderboard_request_pending:
			status.text = "Loading online rankings…"
		elif not DatabaseManager.last_leaderboard_error.is_empty():
			status.text = "Online rankings unavailable right now."
		else:
			status.text = "Viewing Live Leaderboard (Above All is excluded from public rankings)"
		standing.text = "VIEW ONLY · %s · Stage %d · %s pts" % [str(session.get("username", "Above All")), my_stage, _format_score(_local_best_score())]
	else:
		if _leaderboard_request_pending:
			status.text = "Syncing progress & loading online rankings…" if DatabaseManager.has_pending_offline_sync() else "Loading online rankings…"
		elif DatabaseManager.has_pending_offline_sync():
			status.text = "Offline progress queued — will auto-upload as soon as online."
		elif not DatabaseManager.last_leaderboard_error.is_empty():
			status.text = "Online rankings unavailable right now."
		else:
			status.text = "Online rankings (Live)"
		standing.text = "YOUR STANDING · %s · Stage %d · %s pts" % [str(session.get("username", "Player")), my_stage, _format_score(_local_best_score())]

	var is_raid_board := _board_mode == 1
	if is_raid_board:
		status.text += "\nRanked by highest points · faster clear breaks ties"

	var ranked: Array[Dictionary] = []
	for entry in _leaderboard_entries:
		var uname := str(entry.get("username", "")).strip_edges()
		var uemail := str(entry.get("email", "")).strip_edges().to_lower()
		if bool(entry.get("is_guest", false)) or uname.to_lower() == "guest":
			continue
		if DatabaseManager.is_hidden_leaderboard_account(uemail, uname):
			continue
		ranked.append(entry.duplicate(true))

	if is_raid_board:
		var raid_ranked: Array[Dictionary] = []
		for raid_entry in ranked:
			if int(raid_entry.get("raid_best_score", 0)) > 0:
				raid_ranked.append(raid_entry)
		ranked = raid_ranked

	ranked.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if is_raid_board:
			var raid_a := int(a.get("raid_best_score", 0))
			var raid_b := int(b.get("raid_best_score", 0))
			if raid_a != raid_b:
				return raid_a > raid_b
			var time_a := float(a.get("raid_best_time_seconds", 0.0))
			var time_b := float(b.get("raid_best_time_seconds", 0.0))
			if (time_a > 0.0) != (time_b > 0.0):
				return time_a > 0.0
			return time_a < time_b
		var score_a := int(a.get("total_score", 0))
		var score_b := int(b.get("total_score", 0))
		if score_a != score_b:
			return score_a > score_b
		return int(a.get("highest_cleared_stage", 0)) > int(b.get("highest_cleared_stage", 0))
	)

	var current_uid := str(DatabaseManager.player_uid) if not is_guest_session else ""
	var current_rank := -1
	var row_rank := 0
	for entry in ranked:
		row_rank += 1
		var row := PanelContainer.new()
		row.mouse_filter = Control.MOUSE_FILTER_PASS
		row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_theme_stylebox_override("panel", _panel_style(WHITE, Color("D5DED7"), 4))

		var row_box := HBoxContainer.new()
		row_box.mouse_filter = Control.MOUSE_FILTER_PASS
		row_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row_box.add_theme_constant_override("separation", 10)

		# Rank
		var rank_label := Label.new()
		rank_label.custom_minimum_size = Vector2(44, 0)
		rank_label.text = "#%d" % row_rank
		rank_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		rank_label.add_theme_font_size_override("font_size", 19)
		if row_rank == 1:
			rank_label.add_theme_color_override("font_color", AMBER_GOLD)
		elif row_rank == 2:
			rank_label.add_theme_color_override("font_color", Color("7A8E85"))
		elif row_rank == 3:
			rank_label.add_theme_color_override("font_color", Color("B87333"))
		else:
			rank_label.add_theme_color_override("font_color", MUTED)
		row_box.add_child(rank_label)

		# Username
		var name_label := Label.new()
		name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_label.text = str(entry.get("username", "Player"))
		name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		name_label.add_theme_font_size_override("font_size", 18)
		name_label.add_theme_color_override("font_color", CHARCOAL)
		row_box.add_child(name_label)

		# Current Level + Current Points
		var player_stage := int(entry.get("highest_unlocked_stage", 0))
		if player_stage <= 0:
			player_stage = clampi(int(entry.get("highest_cleared_stage", 0)) + 1, 1, MAX_STAGES)
		else:
			player_stage = clampi(player_stage, 1, MAX_STAGES)
		var score_label := Label.new()
		score_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		score_label.add_theme_font_size_override("font_size", 17)
		if is_raid_board:
			score_label.text = "%s pts  ·  %s" % [_format_score(int(entry.get("raid_best_score", 0))), _format_clear_time(float(entry.get("raid_best_time_seconds", 0.0)))]
		else:
			score_label.text = "Lv.%d  ·  %s pts" % [player_stage, _format_score(int(entry.get("total_score", 0)))]
		score_label.add_theme_color_override("font_color", JADE)
		row_box.add_child(score_label)

		row.add_child(row_box)
		rows.add_child(row)

		if not is_hidden_account and not current_uid.is_empty() and str(entry.get("uid", "")) == current_uid:
			current_rank = row_rank

	if ranked.is_empty():
		var empty := Label.new()
		if _leaderboard_request_pending:
			empty.text = "Fetching live player rankings from Firestore…"
		elif not DatabaseManager.last_leaderboard_error.is_empty():
			empty.text = DatabaseManager.last_leaderboard_error
		elif is_raid_board:
			empty.text = "No Celestial Raid clears have been published yet."
		else:
			empty.text = "No signed-in player scores have been published yet."
		empty.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		empty.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		empty.add_theme_color_override("font_color", MUTED)
		rows.add_child(empty)

	if is_raid_board:
		var my_raid_text := "No raid clear yet"
		if Global.raid_boss_best_score > 0:
			my_raid_text = "%s pts  |  %s" % [_format_score(Global.raid_boss_best_score), _format_clear_time(Global.raid_boss_best_time)]
		if is_guest_session:
			standing.text = "GUEST VIEW ONLY · Raid: %s" % my_raid_text
		elif is_hidden_account:
			standing.text = "VIEW ONLY · Raid: %s" % my_raid_text
		elif current_rank > 0:
			standing.text = "YOUR RANK: #%d  |  %s" % [current_rank, my_raid_text]
		else:
			standing.text = "YOUR RAID BEST · %s · Not ranked yet" % my_raid_text
	elif is_guest_session or is_hidden_account:
		pass
	elif current_rank > 0:
		standing.text = "YOUR RANK: #%d  |  %s  |  Lv.%d  |  %s pts" % [current_rank, str(session.get("username", "Player")), my_stage, _format_score(_local_best_score())]
	elif not current_uid.is_empty():
		standing.text += " · Not ranked yet"

	if not _leaderboard_request_pending and not _leaderboard_attempted_fetch:
		_leaderboard_attempted_fetch = true
		_leaderboard_request_pending = true
		call_deferred("_fetch_leaderboard_entries")


func _on_leaderboard_refresh_pressed() -> void:
	if _leaderboard_request_pending:
		return
	_leaderboard_attempted_fetch = true
	_leaderboard_request_pending = true
	_refresh_leaderboard_page()
	call_deferred("_fetch_leaderboard_entries")


func _fetch_leaderboard_entries() -> void:
	_leaderboard_entries = await DatabaseManager.load_public_leaderboard()
	_leaderboard_request_pending = false
	if is_inside_tree() and _app_shell.visible and _leaderboards_page.visible:
		_refresh_leaderboard_page()


func _set_board_mode(mode: int) -> void:
	_board_mode = mode
	_refresh_leaderboard_page()


func _local_best_score() -> int:
	return Global.get_total_score()


func _find_child_named(root: Node, text: String) -> Node:
	for child in root.get_children():
		if child is Button and (child as Button).text == text:
			return child
		var found := _find_child_named(child, text)
		if found:
			return found
	return null

@onready var _title_card: Control = %TitleCard
@onready var _auth_screen: Control = %AuthScreen
@onready var _welcome_screen: Control = %WelcomeScreen
@onready var _app_shell: Control = %AppShell
@onready var _menus_page: Control = %MenusPage
@onready var _play_page: Control = %PlayPage
@onready var _profile_page: Control = %ProfilePage
@onready var _leaderboards_page: Control = %LeaderboardsPage


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_build_updated_app_ui()
	_create_character_select_screen()
	_apply_theme()
	_setup_title_logo()
	_connect_signals()
	_create_campfire_panel()
	_create_battle_panel()
	_set_auth_mode(true)
	_setup_custom_zone_maps()
	_create_stage_nodes()
	_setup_zone1_clouds()
	_setup_zone2_leaves()
	_setup_zone3_weather()
	_setup_zone4_petals()
	_setup_zone5_snow()
	_setup_zone6_fiery()
	_setup_map_road_trail()
	_setup_map_ambient_glows()
	_setup_map_fx_sprites()
	_setup_map_birds()
	_setup_map_mini_hero()
	%MapContent.resized.connect(_layout_stage_nodes)
	call_deferred("_layout_stage_nodes")
	_refresh_stage_map()
	_setup_cloud_transition_overlay()
	call_deferred("_prewarm_codex_background")
	show_flow(FlowScreen.TITLE)


func show_flow(screen: FlowScreen) -> void:
	_title_card.visible = screen == FlowScreen.TITLE
	_auth_screen.visible = screen == FlowScreen.AUTH
	_welcome_screen.visible = screen == FlowScreen.WELCOME
	if is_instance_valid(_character_select_screen):
		_character_select_screen.visible = screen == FlowScreen.CHARACTER_SELECT
	_app_shell.visible = screen == FlowScreen.APP
	AudioManager.play_menu_bgm()
	if screen == FlowScreen.TITLE:
		_title_leaving = false
		_start_title_animations()
	elif screen == FlowScreen.CHARACTER_SELECT:
		_refresh_character_select_ui()
	elif screen == FlowScreen.APP:
		_map_dirty = true
		_powers_dirty = true
		_profile_dirty = true
		_codex_dirty = true
		_refresh_header()
		show_app_tab(AppTab.PLAY, true)
		if not _update_check_done:
			call_deferred("_check_for_app_update")
	else:
		_current_app_tab = -1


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
		# Generous clearance for punch-hole cameras, wide notches, and tall/long Dynamic Islands
		return maxf(88.0, safe_top_vp + 26.0)
	return 22.0


func _is_tab_page_visible(tab: AppTab) -> bool:
	if not _app_shell.visible:
		return false
	match tab:
		AppTab.SETTINGS:
			return _menus_page.visible
		AppTab.PLAY:
			return _play_page.visible
		AppTab.PROFILE:
			return _profile_page.visible
		AppTab.CODEX:
			return _codex_page.visible
		AppTab.POWERS:
			return _powerups_page.visible
		AppTab.LEADERBOARDS:
			return _leaderboards_page.visible
	return false


func show_app_tab(tab: AppTab, force: bool = false) -> void:
	if not force and _current_app_tab == int(tab) and _is_tab_page_visible(tab):
		return
	_current_app_tab = int(tab)
	_switching_tab = true
	if _app_shell.visible:
		AudioManager.play_menu_bgm()
	_close_avatar_selection_modal()
	_close_rank_roadmap_overlay()
	_close_raid_boss_modal()
	_close_uat_feedback_modal()
	%HeaderBar.visible = false
	%NavBar.z_index = 20
	%NavBar.offset_top = -156.0
	%ContentHost.offset_top = 0.0 if tab == AppTab.PLAY else _get_top_safe_margin()
	%ContentHost.offset_bottom = -156.0
	if is_instance_valid(_floating_hud):
		_floating_hud.visible = (tab == AppTab.PLAY)
	if is_instance_valid(_floating_side_trophy):
		_floating_side_trophy.visible = false
	if is_instance_valid(_striped_app_backdrop):
		_striped_app_backdrop.visible = (tab != AppTab.PLAY)
	_menus_page.visible = tab == AppTab.SETTINGS
	_play_page.visible = tab == AppTab.PLAY
	_profile_page.visible = tab == AppTab.PROFILE
	_codex_page.visible = tab == AppTab.CODEX
	_powerups_page.visible = tab == AppTab.POWERS
	_leaderboards_page.visible = tab == AppTab.LEADERBOARDS
	if tab == AppTab.CODEX and Global.has_unseen_weak_words:
		Global.mark_weak_words_seen()
	elif tab == AppTab.POWERS and Global.has_unseen_powerups():
		Global.mark_all_powerups_seen()
	_switching_tab = false
	_refresh_nav_visuals(tab)
	if tab == AppTab.PLAY:
		var map_w := (%MapContent as Control).size.x if has_node("%MapContent") else 0.0
		if force or not is_equal_approx(_last_map_layout_width, map_w):
			_layout_stage_nodes()
		var needs_scroll := force or _map_dirty or _return_stage_focus > 0 or _saved_map_scroll_v < 0
		if force or _map_dirty:
			_refresh_stage_map()
		if needs_scroll:
			call_deferred("_scroll_to_current_stage")
	elif tab == AppTab.CODEX:
		if force or _codex_dirty or (_codex_rendered_count == 0 and not (is_instance_valid(_codex_empty_label) and _codex_empty_label.visible)):
			call_deferred("_refresh_codex")
	elif tab == AppTab.POWERS:
		if force or _powers_dirty:
			_refresh_powerups_page()
	elif tab == AppTab.SETTINGS:
		_refresh_settings_page()
	elif tab == AppTab.PROFILE:
		if force or _profile_dirty:
			_refresh_profile()
	elif tab == AppTab.LEADERBOARDS:
		_leaderboard_attempted_fetch = false
		_refresh_leaderboard_page()
	call_deferred("_check_tutorial_triggers", tab)


func _check_tutorial_triggers(tab: AppTab) -> void:
	if not is_instance_valid(_tutorial_guide) or _tutorial_guide.visible:
		return
	if not _app_shell.visible or _cloud_transition_active:
		return
	if %StageChoicePrompt.visible or (is_instance_valid(_equip_overlay) and _equip_overlay.visible):
		return
	if tab == AppTab.PLAY:
		var cur_unlocked := Global.highest_unlocked_stage
		var cur_cleared := Global.highest_cleared_stage

		# Silently mark early-game onboarding dialogues as seen if the player is already past World 1
		if cur_unlocked > 3:
			if not Global.has_seen_tutorial("story_prologue"):
				Global.mark_tutorial_seen("story_prologue")
			if not Global.has_seen_tutorial("intro_done"):
				Global.mark_tutorial_seen("intro_done")
		# Silently mark Stage 3 Meadow Boss power-up intro as seen if the player has already progressed past Stage 4
		if cur_cleared > 3 or cur_unlocked > 4:
			if not Global.has_seen_tutorial("powers_intro"):
				Global.mark_tutorial_seen("powers_intro")

		# 1. Brand-new player intro (World 1, Stage 1-3): Master Lao introduces himself
		if cur_unlocked <= 3 and not Global.has_seen_tutorial("story_prologue"):
			var warrior_name := _get_story_warrior_name()
			_tutorial_guide.call("show_tutorial", "story_prologue", [
				{
					"speaker": "master_lao",
					"pose": "staff",
					"title": "Master Lao's Greeting",
					"body": "Greetings, %s! I am Master Lao, keeper of the Grand Mandarin Lexicon. You arrived just in time—the Red Dragon has shattered our Six Sealed Scrolls across the realms!" % warrior_name,
					"cta": "Next ▸",
				},
				{
					"speaker": "player",
					"speaker_name": warrior_name,
					"title": "The Apprentice's Oath",
					"body": "Master Lao! Without those scrolls, no one across the six lands can understand one another. How do I break the Dragon's seal?",
					"choices": [
						{"label": "Teach me your ways, Master!", "next_index": 2},
						{"label": "Where does my journey begin?", "next_index": 3},
					],
				},
				{
					"speaker": "master_lao",
					"pose": "front",
					"title": "Words Are Your Blade",
					"body": "Your spirit is fierce, %s! In this world, Mandarin mastery sharpens your sword. Come—let me show you your very first step on the Meadow road." % warrior_name,
					"cta": "Show Me ▸",
					"next_index": -99,
				},
				{
					"speaker": "master_lao",
					"pose": "staff",
					"title": "The Path Ahead",
					"body": "Look right before us at the Meadow entrance, %s. Every stage follows a sacred ritual before battle—let me guide you through your first step." % warrior_name,
					"cta": "Show Me ▸",
					"next_index": -99,
				},
			])
			return

		# 2. Chained immediately after Master Lao's intro: guide to Stage 1 & entering the Campfire first
		if cur_unlocked <= 3 and not Global.has_seen_tutorial("intro_done"):
			var warrior_name := _get_story_warrior_name()
			var stage1_btn: Control = null
			if not _stage_buttons.is_empty() and is_instance_valid(_stage_buttons[0]):
				stage1_btn = _stage_buttons[0]
			_tutorial_guide.call("show_tutorial", "intro_done", [
				{
					"speaker": "master_lao",
					"pose": "staff",
					"title": "First Step: Enter the Campfire!",
					"body": "Now then, %s—see Stage 1 right here on the Meadow path? Before you can fight the enemies of Stage 1, you must ALWAYS enter the Campfire first!" % warrior_name,
					"cta": "Next ▸",
					"pointer_text": "👆 Stage 1 · Meadow Entrance",
					"target_control": stage1_btn,
					"pointer_pos": Vector2(246, 560),
				},
				{
					"speaker": "master_lao",
					"pose": "front",
					"title": "Play Stage 1 via the Campfire",
					"body": "Tap Stage 1 now and select 'Learn Vocabulary' to enter the Campfire first. Study the Mandarin words and listen to their pronunciation by the fire—once you master them, walk through the gate into battle!",
					"cta": "Play Stage 1!",
					"pointer_text": "👆 Tap Stage 1 & Enter Campfire First",
					"target_control": stage1_btn,
					"pointer_pos": Vector2(246, 560),
				}
			])
			return

		# 3. Right after defeating Stage 3 Meadow Boss (and before advancing past Stage 4): Battle Power unlocked!
		if cur_cleared == 3 and cur_unlocked == 4 and not Global.has_seen_tutorial("powers_intro"):
			_tutorial_guide.call("show_tutorial", "powers_intro", [
				{
					"pose": "staff",
					"title": "Spiritual Energy Awakened!",
					"body": "Incredible victory! By defeating the Meadow Guardian on Stage 3, you have unlocked your first Battle Power! Tap the ⚡ Powers tab below to equip combat charms before entering the Autumn Harvest grove.",
					"cta": "Open Powers ⚡",
					"trigger_action": true,
					"pointer_text": "⬇ Tap Powers Tab to Equip Charms",
					"target_control": %NavPowersButton if has_node("%NavPowersButton") else null,
					"pointer_pos": Vector2(360, 1126),
				}
			])
			return

		# 4. Realm intro dialogue matching ONLY the exact newly unlocked realm (Worlds 2..6)
		var biome_cutin := _get_pending_biome_story()
		if not biome_cutin.is_empty():
			_tutorial_guide.call("show_tutorial", String(biome_cutin["key"]), biome_cutin["steps"])
			return

		# 5. Post-Boss-1 (Stage 3 cleared) one-time Master Lao UAT Feedback invitation
		if cur_cleared >= 3 and not _auto_demo_active and not Global.has_seen_tutorial("uat_feedback_prompted"):
			Global.mark_tutorial_seen("uat_feedback_prompted")
			_open_uat_feedback_modal()
			return
	elif tab == AppTab.POWERS:
		if not Global.has_seen_tutorial("powers_guidance"):
			_tutorial_guide.call("show_tutorial", "powers_guidance", [
				{
					"pose": "staff",
					"title": "Equip Your Battle Charms",
					"body": "You can equip up to 3 battle powers simultaneously! Tap 'Equip' next to unlocked powers to bring them into combat against stage guardians.",
					"cta": "Got It!",
				}
			])
			return
	elif tab == AppTab.CODEX:
		if not Global.has_seen_tutorial("codex_intro"):
			_show_codex_guide_popup(false)


func _show_codex_guide_popup(force: bool = false) -> void:
	if not is_instance_valid(_tutorial_guide):
		return
	if not force and Global.has_seen_tutorial("codex_intro"):
		return
	_tutorial_guide.call("show_tutorial", "codex_intro", [
		{
			"pose": "staff",
			"title": "The Grand Vocabulary Codex",
			"body": "Every Mandarin word across all 20 stages is archived here! Words turn from 'New' to 'Learned' once you study them at the Campfire.",
			"cta": "Next ▸",
		},
		{
			"pose": "front",
			"title": "Master the Pronunciation",
			"body": "Use the search bar or category filter above to find any phrase, and tap '🔊 Listen' on any card to hear its authentic Mandarin pronunciation anytime!",
			"cta": "Got It!",
		}
	])


func _on_tutorial_action_requested(tutorial_key: String) -> void:
	if tutorial_key == "powers_intro":
		show_app_tab(AppTab.POWERS)


func _on_map_tutorial_dismissed(tutorial_key: String) -> void:
	if tutorial_key == "boss_intro" and _pending_stage_choice_after_tutorial:
		_pending_stage_choice_after_tutorial = false
		if _app_shell.visible and not _battle_panel.visible:
			%StageChoicePrompt.visible = true
		return
	if tutorial_key == "story_prologue" or tutorial_key == "powers_intro" or tutorial_key == "story_biome_2":
		# Chain the next sequenced Map dialogue cleanly (story_prologue -> intro_done, powers_intro -> World 2 intro -> UAT feedback)
		if _app_shell.visible and _play_page.visible and not _battle_panel.visible:
			call_deferred("_check_tutorial_triggers", AppTab.PLAY)


func _close_uat_feedback_modal() -> void:
	if is_instance_valid(_uat_feedback_overlay):
		_uat_feedback_overlay.visible = false


func _open_uat_feedback_modal() -> void:
	if not is_instance_valid(_uat_feedback_overlay):
		_uat_feedback_overlay = Control.new()
		_uat_feedback_overlay.name = "UatFeedbackOverlay"
		_uat_feedback_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_uat_feedback_overlay.z_index = 50
		%AppShell.add_child(_uat_feedback_overlay)

		var dimmer := ColorRect.new()
		dimmer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		dimmer.color = Color(0.05, 0.09, 0.07, 0.78)
		dimmer.mouse_filter = Control.MOUSE_FILTER_STOP
		_uat_feedback_overlay.add_child(dimmer)

		var center := CenterContainer.new()
		center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		center.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_uat_feedback_overlay.add_child(center)

		var card := PanelContainer.new()
		card.custom_minimum_size = Vector2(620, 0)
		card.mouse_filter = Control.MOUSE_FILTER_STOP
		card.add_theme_stylebox_override("panel", _pixel_card_style(PARCHMENT_CARD, AMBER_GOLD, JADE_SHADOW))
		center.add_child(card)

		var inner := MarginContainer.new()
		inner.add_theme_constant_override("margin_left", 24)
		inner.add_theme_constant_override("margin_right", 24)
		inner.add_theme_constant_override("margin_top", 22)
		inner.add_theme_constant_override("margin_bottom", 22)
		card.add_child(inner)

		var col := VBoxContainer.new()
		col.alignment = BoxContainer.ALIGNMENT_CENTER
		col.add_theme_constant_override("separation", 14)
		inner.add_child(col)

		var hdr_row := HBoxContainer.new()
		hdr_row.alignment = BoxContainer.ALIGNMENT_CENTER
		hdr_row.add_theme_constant_override("separation", 14)
		col.add_child(hdr_row)

		var lao_path := "res://assets/ui/master_lao_front.png"
		if ResourceLoader.exists(lao_path):
			var lao_frame := PanelContainer.new()
			lao_frame.custom_minimum_size = Vector2(82, 82)
			lao_frame.clip_contents = true
			var lsb := StyleBoxFlat.new()
			lsb.bg_color = Color("14221D")
			lsb.border_color = AMBER_GOLD
			lsb.set_border_width_all(3)
			lsb.set_corner_radius_all(41)
			lao_frame.add_theme_stylebox_override("panel", lsb)
			var lao_img := TextureRect.new()
			lao_img.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			lao_img.texture = load(lao_path) as Texture2D
			lao_img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			lao_img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			lao_frame.add_child(lao_img)
			hdr_row.add_child(lao_frame)

		var title_lbl := Label.new()
		title_lbl.text = "Master Lao's UAT Scroll"
		title_lbl.add_theme_font_override("font", FONT_PIXEL_BOLD)
		title_lbl.add_theme_font_size_override("font_size", 24)
		title_lbl.add_theme_color_override("font_color", JADE_DARK)
		hdr_row.add_child(title_lbl)

		var body_lbl := Label.new()
		body_lbl.text = "Well fought, young warrior! You have conquered the first Realm Guardian.\n\nWould you spare 2 minutes to share your feedback on Mandarin Conquest for our Final Year Project?"
		body_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		body_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		body_lbl.add_theme_font_size_override("font_size", 17)
		body_lbl.add_theme_color_override("font_color", CHARCOAL)
		col.add_child(body_lbl)

		var open_btn := Button.new()
		open_btn.text = "📝 Open UAT Feedback Scroll"
		open_btn.focus_mode = Control.FOCUS_NONE
		open_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_apply_pixel_button_theme(open_btn, AMBER_GOLD, AMBER_SHADOW, JADE_SHADOW, 18, CHARCOAL, Vector2(0, 56))
		open_btn.pressed.connect(func() -> void:
			AudioManager.play_ui_click()
			_close_uat_feedback_modal()
			OS.shell_open(UAT_FEEDBACK_URL)
		)
		col.add_child(open_btn)

		var later_btn := Button.new()
		later_btn.text = "Maybe Later (Available in Settings)"
		later_btn.focus_mode = Control.FOCUS_NONE
		later_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_apply_pixel_button_theme(later_btn, BAMBOO, BAMBOO_SHADOW, JADE_SHADOW, 15, MUTED, Vector2(0, 46))
		later_btn.pressed.connect(func() -> void:
			AudioManager.play_ui_click()
			_close_uat_feedback_modal()
		)
		col.add_child(later_btn)

	_uat_feedback_overlay.visible = true


func _check_for_app_update() -> void:
	if _update_check_done or not is_inside_tree():
		return
	_update_check_done = true
	var http := HTTPRequest.new()
	http.timeout = 5.0
	add_child(http)
	var err := http.request(VERSION_CHECK_URL, PackedStringArray(), HTTPClient.METHOD_GET)
	if err != OK:
		http.queue_free()
		return
	var response: Array = await http.request_completed
	if is_instance_valid(http):
		http.queue_free()
	var result_code := int(response[0])
	var http_code := int(response[1])
	if result_code != HTTPRequest.RESULT_SUCCESS or http_code != 200:
		return
	var body_text := (response[3] as PackedByteArray).get_string_from_utf8()
	var parsed: Variant = JSON.parse_string(body_text)
	if not (parsed is Dictionary):
		return
	var data: Dictionary = parsed as Dictionary
	var remote_code := int(data.get("version_code", 0))
	if remote_code <= APP_VERSION_CODE:
		return
	var remote_name := str(data.get("version_name", "New Version")).strip_edges()
	var dl_url := str(data.get("download_url", "https://mandarin-conquest.vercel.app/#download")).strip_edges()
	var notes := str(data.get("notes", "A newer version of Mandarin Conquest is ready to download!")).strip_edges()
	if _app_shell.visible and not _battle_panel.visible and not _campfire_panel.visible:
		_show_app_update_modal(remote_name, notes, dl_url)


func _show_app_update_modal(remote_name: String, notes: String, dl_url: String) -> void:
	if is_instance_valid(_update_modal_overlay):
		_update_modal_overlay.queue_free()
	_update_modal_overlay = Control.new()
	_update_modal_overlay.name = "AppUpdateOverlay"
	_update_modal_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_update_modal_overlay.z_index = 55
	%AppShell.add_child(_update_modal_overlay)

	var dimmer := ColorRect.new()
	dimmer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dimmer.color = Color(0.05, 0.09, 0.07, 0.78)
	dimmer.mouse_filter = Control.MOUSE_FILTER_STOP
	_update_modal_overlay.add_child(dimmer)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_update_modal_overlay.add_child(center)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(600, 0)
	card.mouse_filter = Control.MOUSE_FILTER_STOP
	card.add_theme_stylebox_override("panel", _pixel_card_style(PARCHMENT_CARD, AMBER_GOLD, JADE_SHADOW))
	center.add_child(card)

	var inner := MarginContainer.new()
	inner.add_theme_constant_override("margin_left", 24)
	inner.add_theme_constant_override("margin_right", 24)
	inner.add_theme_constant_override("margin_top", 22)
	inner.add_theme_constant_override("margin_bottom", 22)
	card.add_child(inner)

	var col := VBoxContainer.new()
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 14)
	inner.add_child(col)

	var title_lbl := Label.new()
	title_lbl.text = "✨ Update Available (v%s)" % remote_name
	title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_lbl.add_theme_font_override("font", FONT_PIXEL_BOLD)
	title_lbl.add_theme_font_size_override("font_size", 24)
	title_lbl.add_theme_color_override("font_color", JADE_DARK)
	col.add_child(title_lbl)

	var body_lbl := Label.new()
	body_lbl.text = "A new version of Mandarin Conquest is available!\n\n%s\n\nYour progress and account data will be safely kept when updating." % notes
	body_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	body_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body_lbl.add_theme_font_size_override("font_size", 16)
	body_lbl.add_theme_color_override("font_color", CHARCOAL)
	col.add_child(body_lbl)

	var dl_btn := Button.new()
	dl_btn.text = "⬇ Download v%s Update" % remote_name
	dl_btn.focus_mode = Control.FOCUS_NONE
	dl_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_apply_pixel_button_theme(dl_btn, AMBER_GOLD, AMBER_SHADOW, JADE_SHADOW, 18, CHARCOAL, Vector2(0, 54))
	dl_btn.pressed.connect(func() -> void:
		AudioManager.play_ui_click()
		if is_instance_valid(_update_modal_overlay):
			_update_modal_overlay.visible = false
		OS.shell_open(dl_url)
	)
	col.add_child(dl_btn)

	var later_btn := Button.new()
	later_btn.text = "Later"
	later_btn.focus_mode = Control.FOCUS_NONE
	later_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_apply_pixel_button_theme(later_btn, BAMBOO, BAMBOO_SHADOW, JADE_SHADOW, 15, MUTED, Vector2(0, 44))
	later_btn.pressed.connect(func() -> void:
		AudioManager.play_ui_click()
		if is_instance_valid(_update_modal_overlay):
			_update_modal_overlay.visible = false
	)
	col.add_child(later_btn)


func _get_story_warrior_name() -> String:
	var session := _load_session()
	var uname := str(session.get("username", "")).strip_edges()
	if not uname.is_empty() and uname.to_lower() != "guest":
		return uname
	return "Swordswoman" if Global.selected_character.to_lower() == "female" else "Swordsman"


func _get_pending_biome_story() -> Dictionary:
	var warrior := _get_story_warrior_name()
	var milestones: Array[Dictionary] = [
		{
			"min_stage": 4,
			"max_stage": 5,
			"key": "story_biome_2",
			"steps": [
				{"speaker": "master_lao", "pose": "staff", "title": "World 2 · Autumn Harvest", "body": "The golden leaves rustle with dark qi, %s. Pumpkin Jack rules this harvest grove!" % warrior, "cta": "Next ▸"},
				{"speaker": "player", "speaker_name": warrior, "title": "Into the Grove", "body": "Then I will master Numbers and Family to break his autumn curse!", "cta": "Onward! ⚔"},
			],
		},
		{
			"min_stage": 7,
			"max_stage": 8,
			"key": "story_biome_3",
			"steps": [
				{"speaker": "master_lao", "pose": "front", "title": "World 3 · Sunlit Oasis", "body": "Beneath these coastal sands lies the Mummified King's forgotten scroll.", "cta": "Next ▸"},
				{"speaker": "player", "speaker_name": warrior, "title": "Desert Resolve", "body": "Neither scorching sand nor ancient pharaohs will slow my blade!", "cta": "Advance! ⚔"},
			],
		},
		{
			"min_stage": 10,
			"max_stage": 11,
			"key": "story_biome_4",
			"steps": [
				{"speaker": "master_lao", "pose": "staff", "title": "World 4 · Market Town", "body": "The bustling town square has gone silent—a Stone Golem guards the central plaza.", "cta": "Next ▸"},
				{"speaker": "player", "speaker_name": warrior, "title": "Restore the Town", "body": "I'll learn the trades and months of this town and shatter that Golem!", "cta": "Let's Go! ⚔"},
			],
		},
		{
			"min_stage": 13,
			"max_stage": 14,
			"key": "story_biome_5",
			"steps": [
				{"speaker": "master_lao", "pose": "front", "title": "World 5 · Snow Highlands", "body": "Bitter frost sweeps the peak. The Ice Wizard freezes every traveller's voice.", "cta": "Next ▸"},
				{"speaker": "player", "speaker_name": warrior, "title": "Unfrozen Spirit", "body": "My Mandarin qi burns warmer than any blizzard, Master!", "cta": "Climb On! ⚔"},
			],
		},
		{
			"min_stage": 16,
			"max_stage": 18,
			"key": "story_biome_6",
			"steps": [
				{"speaker": "master_lao", "pose": "staff", "title": "World 6 · Dragon Citadel", "body": "At last—the obsidian gates of the Dragon Citadel. The Dark Knight and Red Dragon await.", "cta": "Next ▸"},
				{"speaker": "player", "speaker_name": warrior, "title": "Final Confrontation", "body": "Everything we studied has led to this. Let's reclaim the final scroll!", "cta": "To Victory! ⚔"},
			],
		},
	]
	var cur_stage := Global.highest_unlocked_stage
	for m in milestones:
		var m_key := String(m["key"])
		var min_s := int(m["min_stage"])
		var max_s := int(m["max_stage"])
		# Skip & mark older world intros as seen so they never pop up out of order when already in a later world
		if cur_stage > max_s:
			if not Global.has_seen_tutorial(m_key):
				Global.mark_tutorial_seen(m_key)
			continue
		if cur_stage >= min_s and cur_stage <= max_s and not Global.has_seen_tutorial(m_key):
			return m
	return {}


func _process(delta: float) -> void:
	if not is_instance_valid(_app_shell) or not _app_shell.visible:
		return
	if not is_instance_valid(_play_page) or not _play_page.visible:
		return
	var map_content := %MapContent as Control
	if not is_instance_valid(map_content) or map_content.size.x <= 0.0:
		return
	var scale_factor := map_content.size.x / MAP_ART_WIDTH

	# Zone 1 (Meadow) Clouds + Seam Transition Fading Clouds & Short Fading Clouds
	if not _zone1_clouds.is_empty():
		_clouds_time += delta
		for c in _zone1_clouds:
			var base_x: float = c["base_x"] + c["speed"] * delta
			var w: float = c["width"]
			var h: float = c["height"]
			if bool(c.get("seamless_wrap", false)):
				if base_x >= MAP_ART_WIDTH:
					base_x -= MAP_ART_WIDTH * 2.0
			elif base_x > MAP_ART_WIDTH + 60.0:
				base_x = -w - 60.0
			c["base_x"] = base_x

			var sprite: TextureRect = c["sprite"]
			var bob: float = sin(_clouds_time * c["freq"] + c["phase"]) * c["amp"]
			sprite.position = Vector2(base_x * scale_factor, (c["base_y"] + bob) * scale_factor)
			sprite.size = Vector2(w * scale_factor, h * scale_factor)

	# Zone 2 (Autumn) Leaves blowing left-to-right
	if not _zone2_leaves.is_empty():
		_leaves_time += delta
		for leaf in _zone2_leaves:
			var base_x: float = leaf["base_x"] + leaf["speed_x"] * delta
			var base_y: float = leaf["base_y"] + leaf["speed_y"] * delta
			var w: float = leaf["width"]
			var h: float = leaf["height"]
			if base_x > MAP_ART_WIDTH + 30.0:
				base_x = -w - 30.0
			if base_y > ZONE_2_MAX_Y:
				base_y = ZONE_2_MIN_Y + fmod(base_y - ZONE_2_MIN_Y, ZONE_2_MAX_Y - ZONE_2_MIN_Y)
			leaf["base_x"] = base_x
			leaf["base_y"] = base_y

			var sprite: TextureRect = leaf["sprite"]
			var flutter: float = sin(_leaves_time * leaf["freq"] + leaf["phase"]) * leaf["amp"]
			var rot: float = sin(_leaves_time * (leaf["freq"] * 0.8) + leaf["phase"]) * 0.35
			sprite.position = Vector2((base_x + flutter * 0.4) * scale_factor, (base_y + flutter) * scale_factor)
			sprite.size = Vector2(w * scale_factor, h * scale_factor)
			sprite.pivot_offset = Vector2(w * scale_factor * 0.5, h * scale_factor * 0.5)
			sprite.rotation = rot

	# Zone 3 (Beach / Coastal) Weather: Wind & Sand Blow Sprite Animations
	if not _zone3_weather_sprites.is_empty():
		_zone3_time += delta
		for item in _zone3_weather_sprites:
			var w: float = item["width"]
			var h: float = item["height"]

			# Only wind moves from left to right; sand is fixed on the sand floor
			if item["speed_x"] > 0.0:
				var base_x: float = item["base_x"] + item["speed_x"] * delta
				if base_x > MAP_ART_WIDTH + 30.0:
					base_x = -w - 30.0
				item["base_x"] = base_x

			# Perfect seamless frame-by-frame sprite animation loop
			var frames: Array = item["frames"]
			if not frames.is_empty():
				var frame_count: int = frames.size()
				var cycle_time: float = float(frame_count) / float(item["fps"])
				var t: float = fmod(_zone3_time + float(item["phase"]), cycle_time)
				if t < 0.0:
					t += cycle_time
				var frame_idx: int = clampi(int(t * float(item["fps"])), 0, frame_count - 1)
				item["sprite"].texture = frames[frame_idx]

			var bob: float = sin(_zone3_time * item["freq"] + item["phase"]) * item["amp"] if item["amp"] > 0.0 else 0.0
			var sprite: TextureRect = item["sprite"]
			sprite.position = Vector2(item["base_x"] * scale_factor, (item["base_y"] + bob) * scale_factor)
			sprite.size = Vector2(w * scale_factor, h * scale_factor)

	# Zone 4 (Market Town) Flowers & Petals drifting left-to-right
	if not _zone4_petals.is_empty():
		_zone4_time += delta
		for p in _zone4_petals:
			var base_x: float = p["base_x"] + p["speed_x"] * delta
			var base_y: float = p["base_y"] + p["speed_y"] * delta
			var w: float = p["width"]
			var h: float = p["height"]
			if base_x > MAP_ART_WIDTH + 30.0:
				base_x = -w - 30.0
			if base_y > ZONE_4_MAX_Y:
				base_y = ZONE_4_MIN_Y + fmod(base_y - ZONE_4_MIN_Y, ZONE_4_MAX_Y - ZONE_4_MIN_Y)
			p["base_x"] = base_x
			p["base_y"] = base_y

			var sprite: TextureRect = p["sprite"]
			var flutter: float = sin(_zone4_time * p["freq"] + p["phase"]) * p["amp"]
			var rot: float = sin(_zone4_time * (p["freq"] * 0.85) + p["phase"]) * 0.42
			sprite.position = Vector2((base_x + flutter * 0.45) * scale_factor, (base_y + flutter) * scale_factor)
			sprite.size = Vector2(w * scale_factor, h * scale_factor)
			sprite.pivot_offset = Vector2(w * scale_factor * 0.5, h * scale_factor * 0.5)
			sprite.rotation = rot

	# Zone 5 (Snowy Peak) Wind-Gusts & Snow Flakes moving left-to-right
	if not _zone5_snow_sprites.is_empty():
		_zone5_time += delta
		for item in _zone5_snow_sprites:
			var base_x: float = item["base_x"] + item["speed_x"] * delta
			var base_y: float = item["base_y"] + item["speed_y"] * delta
			var w: float = item["width"]
			var h: float = item["height"]
			if base_x > MAP_ART_WIDTH + 40.0:
				base_x = -w - 40.0
			if base_y > ZONE_5_MAX_Y:
				base_y = ZONE_5_MIN_Y + fmod(base_y - ZONE_5_MIN_Y, ZONE_5_MAX_Y - ZONE_5_MIN_Y)
			item["base_x"] = base_x
			item["base_y"] = base_y

			var frames: Array = item["frames"]
			if not frames.is_empty():
				var frame_count: int = frames.size()
				var cycle_time: float = float(frame_count) / float(item["fps"])
				var t: float = fmod(_zone5_time + float(item["phase"]), cycle_time)
				if t < 0.0:
					t += cycle_time
				var frame_idx: int = clampi(int(t * float(item["fps"])), 0, frame_count - 1)
				item["sprite"].texture = frames[frame_idx]

			var bob: float = sin(_zone5_time * item["freq"] + item["phase"]) * item["amp"]
			var sprite: TextureRect = item["sprite"]
			sprite.position = Vector2(base_x * scale_factor, (base_y + bob) * scale_factor)
			sprite.size = Vector2(w * scale_factor, h * scale_factor)

	# Zone 6 (Endgame Volcano) Heat Gusts & Fiery Sparks moving left-to-right
	if not _zone6_fiery_sprites.is_empty():
		_zone6_time += delta
		for item in _zone6_fiery_sprites:
			var base_x: float = item["base_x"] + item["speed_x"] * delta
			var base_y: float = item["base_y"] + item["speed_y"] * delta
			var w: float = item["width"]
			var h: float = item["height"]
			if base_x > MAP_ART_WIDTH + 40.0:
				base_x = -w - 40.0
			if base_y < ZONE_6_MIN_Y:
				base_y = ZONE_6_MAX_Y - fmod(ZONE_6_MIN_Y - base_y, ZONE_6_MAX_Y - ZONE_6_MIN_Y)
			elif base_y > ZONE_6_MAX_Y:
				base_y = ZONE_6_MIN_Y + fmod(base_y - ZONE_6_MIN_Y, ZONE_6_MAX_Y - ZONE_6_MIN_Y)
			item["base_x"] = base_x
			item["base_y"] = base_y

			var frames: Array = item["frames"]
			if not frames.is_empty():
				var frame_count: int = frames.size()
				var cycle_time: float = float(frame_count) / float(item["fps"])
				var t: float = fmod(_zone6_time + float(item["phase"]), cycle_time)
				if t < 0.0:
					t += cycle_time
				var frame_idx: int = clampi(int(t * float(item["fps"])), 0, frame_count - 1)
				item["sprite"].texture = frames[frame_idx]

			var bob: float = sin(_zone6_time * item["freq"] + item["phase"]) * item["amp"]
			var sprite: TextureRect = item["sprite"]
			sprite.position = Vector2(base_x * scale_factor, (base_y + bob) * scale_factor)
			sprite.size = Vector2(w * scale_factor, h * scale_factor)

	_update_map_life_animations(delta, scale_factor)


func _get_active_touch_scroll() -> ScrollContainer:
	if is_instance_valid(_raid_modal_overlay) and _raid_modal_overlay.visible:
		if is_instance_valid(_raid_modal_scroll):
			return _raid_modal_scroll
	if is_instance_valid(_equip_overlay) and _equip_overlay.visible:
		if is_instance_valid(_equip_scroll):
			return _equip_scroll
	if not _app_shell.visible:
		return null
	if _play_page.visible and not %StageChoicePrompt.visible:
		return %PlayScroll as ScrollContainer
	if is_instance_valid(_codex_page) and _codex_page.visible and is_instance_valid(_codex_scroll):
		return _codex_scroll
	if is_instance_valid(_powerups_page) and _powerups_page.visible and is_instance_valid(_powerups_scroll):
		return _powerups_scroll
	if _menus_page.visible:
		return %MenusPage.get_node_or_null("MenusMargin/MenusCard/MenusInner/MenusScroll") as ScrollContainer
	if _leaderboards_page.visible:
		return %BoardList.get_node_or_null("LeaderboardRowsScroll") as ScrollContainer
	return null


func _input(event: InputEvent) -> void:
	if _title_card.visible:
		if event is InputEventKey and event.pressed and not event.echo:
			if event.keycode == KEY_SPACE or event.keycode == KEY_ENTER:
				_leave_title_card()
				get_viewport().set_input_as_handled()
				return
	var scroll := _get_active_touch_scroll()
	if not is_instance_valid(scroll):
		_map_touch_active = false
		_active_touch_scroll = null
		_touch_drag_accum = 0.0
		return

	if event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		if touch.pressed:
			if scroll.get_global_rect().has_point(touch.position):
				_active_touch_scroll = scroll
				_map_touch_active = (scroll == %PlayScroll)
				_touch_drag_accum = 0.0
			else:
				_active_touch_scroll = null
				_map_touch_active = false
		else:
			if _touch_drag_accum > 10.0 and is_instance_valid(_active_touch_scroll):
				get_viewport().set_input_as_handled()
			_active_touch_scroll = null
			_map_touch_active = false
			_touch_drag_accum = 0.0
	elif event is InputEventScreenDrag and is_instance_valid(_active_touch_scroll):
		var drag := event as InputEventScreenDrag
		_touch_drag_accum += absf(drag.relative.y)
		if _active_touch_scroll == %PlayScroll or _touch_drag_accum > 8.0:
			_active_touch_scroll.scroll_vertical -= roundi(drag.relative.y)
			get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				if scroll.get_global_rect().has_point(mb.position):
					_active_touch_scroll = scroll
					_map_touch_active = (scroll == %PlayScroll)
					_touch_drag_accum = 0.0
				else:
					_active_touch_scroll = null
					_map_touch_active = false
			else:
				_active_touch_scroll = null
				_map_touch_active = false
				_touch_drag_accum = 0.0
	elif event is InputEventMouseMotion and is_instance_valid(_active_touch_scroll):
		var mm := event as InputEventMouseMotion
		if mm.button_mask & MOUSE_BUTTON_MASK_LEFT:
			_touch_drag_accum += absf(mm.relative.y)
			if _active_touch_scroll == %PlayScroll or _touch_drag_accum > 8.0:
				_active_touch_scroll.scroll_vertical -= roundi(mm.relative.y)
				get_viewport().set_input_as_handled()


func _connect_signals() -> void:
	_title_card.gui_input.connect(_on_title_gui_input)
	_welcome_screen.gui_input.connect(_on_welcome_gui_input)
	%AuthPrimaryButton.pressed.connect(_on_auth_primary_pressed)
	%GuestButton.pressed.connect(_on_guest_pressed)
	%AuthSwitchButton.pressed.connect(_on_auth_switch_pressed)
	%NavMenusButton.pressed.connect(show_app_tab.bind(AppTab.CODEX))
	%NavPlayButton.pressed.connect(show_app_tab.bind(AppTab.PLAY))
	%NavProfileButton.pressed.connect(show_app_tab.bind(AppTab.PROFILE))
	%NavPowersButton.pressed.connect(show_app_tab.bind(AppTab.POWERS))
	%LeaderboardsButton.pressed.connect(show_app_tab.bind(AppTab.LEADERBOARDS))
	%SignOutButton.pressed.connect(_on_sign_out_pressed)
	%QuitButton.pressed.connect(_on_quit_pressed)
	%LearnVocabularyButton.pressed.connect(_on_learn_vocabulary_pressed)
	%ModalPlayStageButton.pressed.connect(_on_modal_play_stage_pressed)
	%CloseStageChoiceButton.pressed.connect(_close_stage_choice)
	Global.progress_changed.connect(_on_global_progress_changed)
	DatabaseManager.cloud_sync_completed.connect(_on_cloud_sync_completed)


func _on_global_progress_changed() -> void:
	_map_dirty = true
	_powers_dirty = true
	_profile_dirty = true
	_codex_dirty = true
	_refresh_header()
	_update_nav_notification_badges()
	if _switching_tab or not _app_shell.visible:
		return
	if _play_page.visible:
		_refresh_stage_map()
	elif _codex_page.visible:
		call_deferred("_refresh_codex")
	elif _powerups_page.visible:
		_refresh_powerups_page()
	elif _profile_page.visible:
		_refresh_profile()
	elif _leaderboards_page.visible:
		_refresh_leaderboard_page()


func _on_cloud_sync_completed(success: bool) -> void:
	if not is_inside_tree():
		return
	if _menus_page.visible:
		_refresh_settings_page()
		if is_instance_valid(_sync_status_label) and success:
			_sync_status_label.text = "Offline progress automatically synced to Firestore."
	if _leaderboards_page.visible:
		if success:
			_leaderboard_attempted_fetch = false
		_refresh_leaderboard_page()


func _create_battle_panel() -> void:
	_battle_panel = BATTLE_PANEL_SCENE.instantiate() as BattlePanel
	_battle_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_battle_panel.visible = false
	add_child(_battle_panel)
	_battle_panel.return_requested.connect(_on_battle_return_requested)
	_battle_panel.battle_won.connect(_on_battle_won)
	_battle_panel.auto_play_stop_requested.connect(_stop_auto_demo)


func _create_campfire_panel() -> void:
	_campfire_panel = CAMPFIRE_PANEL_SCENE.instantiate() as CampfirePanel
	_campfire_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_campfire_panel.visible = false
	_campfire_panel.battle_start_requested.connect(_on_campfire_battle_requested)
	_campfire_panel.return_requested.connect(_on_campfire_return_requested)
	add_child(_campfire_panel)


func _create_stage_nodes() -> void:
	var node_layer := %StageNodes as Control
	for child in node_layer.get_children():
		child.queue_free()
	_stage_buttons.clear()
	_stage_score_labels.clear()
	var key_shader := Shader.new()
	key_shader.code = """
shader_type canvas_item;
void fragment() {
	vec4 sample_color = texture(TEXTURE, UV);
	if (sample_color.a < 0.05 || distance(sample_color.rgb, vec3(0.9216, 0.9216, 0.9560)) < 0.028) {
		discard;
	}
	COLOR = sample_color * COLOR;
}
	"""
	var icon_material := ShaderMaterial.new()
	icon_material.shader = key_shader
	var has_sliced := ResourceLoader.exists("res://assets/world_map/sliced/normal_locked.png")
	for stage in range(1, MAP_STAGES_COUNT + 1):
		var button := TextureButton.new()
		var button_size := BOSS_NODE_SIZE if BOSS_STAGES.has(stage) else NORMAL_NODE_SIZE
		button.name = "Stage%dButton" % stage
		button.custom_minimum_size = button_size
		button.size = button_size
		button.ignore_texture_size = true
		button.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
		if not has_sliced:
			button.material = icon_material
		button.focus_mode = Control.FOCUS_NONE
		button.pivot_offset = button_size * 0.5
		button.tooltip_text = "Boss Stage %d" % stage if BOSS_STAGES.has(stage) else "Stage %d" % stage
		button.pressed.connect(_on_stage_node_pressed.bind(stage))
		button.button_down.connect(_animate_stage_button.bind(button, true))
		button.button_up.connect(_animate_stage_button.bind(button, false))
		node_layer.add_child(button)
		_add_stage_number(button, stage, button_size)
		_stage_score_labels.append(_add_stage_score(button, button_size, BOSS_STAGES.has(stage)))
		_stage_buttons.append(button)
	_layout_stage_nodes()


func _add_stage_number(button: TextureButton, stage: int, button_size: Vector2) -> void:
	var is_boss := BOSS_STAGES.has(stage)
	var number_mask_size := Vector2(42, 40) if is_boss else Vector2(34, 34)
	var number_mask := Panel.new()
	number_mask.name = "StageNumberMask"
	number_mask.size = number_mask_size
	number_mask.position = _stage_number_center(stage) * button_size - number_mask_size * 0.5
	var mask_style := StyleBoxFlat.new()
	mask_style.bg_color = _stage_number_fill(stage)
	mask_style.set_corner_radius_all(int(number_mask_size.y * 0.5))
	number_mask.add_theme_stylebox_override("panel", mask_style)
	number_mask.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(number_mask)

	var number_label := Label.new()
	number_label.name = "StageNumber"
	number_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	number_label.text = str(stage)
	number_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	number_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	number_label.add_theme_font_size_override("font_size", 22 if is_boss else 19)
	number_label.add_theme_color_override("font_color", _stage_number_color(stage))
	number_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	number_mask.add_child(number_label)


func _add_stage_score(button: TextureButton, button_size: Vector2, is_boss: bool) -> Label:
	var badge := PanelContainer.new()
	badge.name = "StageScoreBadge"
	badge.custom_minimum_size = Vector2(146 if is_boss else 132, 0)
	badge.position = Vector2((button_size.x - badge.custom_minimum_size.x) * 0.5, button_size.y - 10)
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var badge_style := StyleBoxFlat.new()
	badge_style.bg_color = Color("13241D", 0.94)
	badge_style.border_color = AMBER_GOLD if is_boss else Color("3BA57A")
	badge_style.set_border_width_all(2)
	badge_style.border_width_bottom = 3
	badge_style.set_corner_radius_all(8)
	badge_style.content_margin_left = 8
	badge_style.content_margin_right = 8
	badge_style.content_margin_top = 3
	badge_style.content_margin_bottom = 4
	badge.add_theme_stylebox_override("panel", badge_style)
	button.add_child(badge)

	var col := VBoxContainer.new()
	col.name = "BadgeCol"
	col.add_theme_constant_override("separation", 1)
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	badge.add_child(col)

	var topic_label := Label.new()
	topic_label.name = "StageTopicLabel"
	topic_label.text = ""
	topic_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	topic_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	topic_label.add_theme_font_override("font", FONT_PIXEL_BOLD)
	topic_label.add_theme_font_size_override("font_size", 15 if is_boss else 14)
	topic_label.add_theme_color_override("font_color", WHITE)
	topic_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(topic_label)

	var score_label := Label.new()
	score_label.name = "StageScoreLabel"
	score_label.text = ""
	score_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	score_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	score_label.add_theme_font_override("font", FONT_PIXEL_BOLD)
	score_label.add_theme_font_size_override("font_size", 14 if is_boss else 13)
	score_label.add_theme_color_override("font_color", Color("FFE88A"))
	score_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(score_label)
	return score_label


func _stage_texture(stage: int, locked: bool) -> Texture2D:
	var completed := bool(Global.completed_stages.get(stage, false))
	var is_boss := BOSS_STAGES.has(stage)
	var state := "locked" if locked else ("completed" if completed else "unlocked")
	var path := "res://assets/world_map/sliced/stage_%d_%s.png" % [stage, state]
	if not is_boss and locked:
		path = "res://assets/world_map/sliced/normal_locked.png"
	if ResourceLoader.exists(path):
		return load(path) as Texture2D
	var old_state := "locked" if locked else ("completed" if completed else "current")
	var atlas_texture := AtlasTexture.new()
	atlas_texture.atlas = STAGE_NODE_ATLAS
	atlas_texture.region = MAP_NODE_REGIONS[("boss_" if is_boss else "normal_") + old_state]
	return atlas_texture


func _stage_number_color(stage: int) -> Color:
	if not Global.is_stage_unlocked(stage):
		return Color("45556B")
	return Color("7A4B00") if bool(Global.completed_stages.get(stage, false)) else Color.WHITE


func _stage_number_fill(stage: int) -> Color:
	if not Global.is_stage_unlocked(stage):
		return Color("DEE3EA")
	return Color("FFD064") if bool(Global.completed_stages.get(stage, false)) else Color("9142D2")


func _stage_number_center(stage: int) -> Vector2:
	var is_boss := BOSS_STAGES.has(stage)
	if not Global.is_stage_unlocked(stage):
		return Vector2(0.45, 0.48) if is_boss else Vector2(0.48, 0.48)
	if bool(Global.completed_stages.get(stage, false)):
		return Vector2(0.50, 0.45) if is_boss else Vector2(0.46, 0.51)
	return Vector2(0.51, 0.52) if is_boss else Vector2(0.49, 0.57)


func _animate_stage_button(button: TextureButton, pressed: bool) -> void:
	var previous: Variant = _stage_button_tweens.get(button)
	if previous is Tween and previous.is_running():
		previous.kill()
	var tween := button.create_tween()
	_stage_button_tweens[button] = tween
	var target_scale := Vector2(0.92, 0.92) if pressed else Vector2.ONE
	var target_modulate := Color("C7C7C7") if pressed else Color.WHITE
	tween.set_trans(Tween.TRANS_QUAD)
	tween.set_ease(Tween.EASE_OUT)
	tween.tween_property(button, "scale", target_scale, 0.09 if pressed else 0.14)
	tween.parallel().tween_property(button, "modulate", target_modulate, 0.09 if pressed else 0.14)


func _setup_custom_zone_maps() -> void:
	var map_artwork := %MapArtwork as TextureRect
	var map_content := %MapContent as Control
	if not is_instance_valid(map_artwork) or not is_instance_valid(map_content):
		return
	var master_override_path := "res://assets/world_map/master_map_battlefield.png"
	if ResourceLoader.exists(master_override_path):
		var master_tex := load(master_override_path) as Texture2D
		if master_tex != null:
			map_artwork.texture = master_tex

	# Optional per-zone battlefield-matched map slices (Y ranges in 360x6000 map space)
	var zone_slices: Array[Dictionary] = [
		{"path": "res://assets/world_map/zone_1_meadow.png",  "y": 5000.0, "h": 1000.0},
		{"path": "res://assets/world_map/zone_2_autumn.png",  "y": 4000.0, "h": 1000.0},
		{"path": "res://assets/world_map/zone_3_beach.png",   "y": 3000.0, "h": 1000.0},
		{"path": "res://assets/world_map/zone_4_town.png",    "y": 2000.0, "h": 1000.0},
		{"path": "res://assets/world_map/zone_5_snow.png",    "y": 1000.0, "h": 1000.0},
		{"path": "res://assets/world_map/zone_6_volcano.png", "y": 0.0,    "h": 1000.0},
	]
	_custom_zone_map_rects.clear()
	var stage_nodes := %StageNodes as Control
	for z in zone_slices:
		var z_path: String = z["path"]
		if not ResourceLoader.exists(z_path):
			continue
		var z_tex := load(z_path) as Texture2D
		if z_tex == null:
			continue
		var z_rect := TextureRect.new()
		z_rect.texture = z_tex
		z_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		z_rect.stretch_mode = TextureRect.STRETCH_SCALE
		z_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		z_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		map_content.add_child(z_rect)
		if is_instance_valid(stage_nodes):
			map_content.move_child(z_rect, stage_nodes.get_index())
		_custom_zone_map_rects.append({
			"rect": z_rect,
			"y": float(z["y"]),
			"h": float(z["h"]),
		})


func _layout_stage_nodes() -> void:
	var map_content := %MapContent as Control
	if map_content.size.x <= 0.0:
		return
	_last_map_layout_width = map_content.size.x
	var scale_factor := map_content.size.x / MAP_ART_WIDTH
	map_content.custom_minimum_size.y = MAP_ART_HEIGHT * scale_factor
	for z_item in _custom_zone_map_rects:
		var z_rect: TextureRect = z_item["rect"]
		if is_instance_valid(z_rect):
			z_rect.position = Vector2(0.0, float(z_item["y"]) * scale_factor)
			z_rect.size = Vector2(map_content.size.x, float(z_item["h"]) * scale_factor)
	for index in range(_stage_buttons.size()):
		var button := _stage_buttons[index]
		button.position = MAP_STAGE_POSITIONS[index] * scale_factor - button.size * 0.5
	if _current_displayed_stage >= 1 and _current_displayed_stage <= _stage_buttons.size():
		_update_stage_indicator(_current_displayed_stage)
		_update_map_mini_hero(_current_displayed_stage)
	_layout_map_road_trail(scale_factor)
	for c in _zone1_clouds:
		var sprite: TextureRect = c["sprite"]
		sprite.size = Vector2(c["width"] * scale_factor, c["height"] * scale_factor)
	for leaf in _zone2_leaves:
		var sprite: TextureRect = leaf["sprite"]
		sprite.size = Vector2(leaf["width"] * scale_factor, leaf["height"] * scale_factor)
		sprite.pivot_offset = Vector2(leaf["width"] * scale_factor * 0.5, leaf["height"] * scale_factor * 0.5)
	for item in _zone3_weather_sprites:
		var sprite: TextureRect = item["sprite"]
		sprite.size = Vector2(item["width"] * scale_factor, item["height"] * scale_factor)
	for p in _zone4_petals:
		var sprite: TextureRect = p["sprite"]
		sprite.size = Vector2(p["width"] * scale_factor, p["height"] * scale_factor)
		sprite.pivot_offset = Vector2(p["width"] * scale_factor * 0.5, p["height"] * scale_factor * 0.5)
	for item in _zone5_snow_sprites:
		var sprite: TextureRect = item["sprite"]
		sprite.size = Vector2(item["width"] * scale_factor, item["height"] * scale_factor)
	for item in _zone6_fiery_sprites:
		var sprite: TextureRect = item["sprite"]
		sprite.size = Vector2(item["width"] * scale_factor, item["height"] * scale_factor)


func _setup_zone1_clouds() -> void:
	if is_instance_valid(_zone1_clouds_container):
		return
	var map_content := %MapContent as Control
	if not is_instance_valid(map_content):
		return

	_zone1_clouds_container = Control.new()
	_zone1_clouds_container.name = "Zone1Clouds"
	_zone1_clouds_container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_zone1_clouds_container.z_index = 5
	_zone1_clouds_container.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	map_content.add_child(_zone1_clouds_container)

	# 1. Zone 1 (Meadow) ambient clouds + 2. Seam Fading Cloud Belts + 3. Overlaid Short Fading Clouds moving left-to-right
	var cloud_configs: Array[Dictionary] = [
		# --- Zone 1 Meadow ambient clouds ---
		{"res": "cloud_6", "base_x": 40.0,   "base_y": 5150.0, "speed": 16.0, "scale": 0.30, "alpha": 0.70, "amp": 3.0, "freq": 1.1, "phase": 0.0},
		{"res": "cloud_2", "base_x": -100.0, "base_y": 5260.0, "speed": 20.0, "scale": 0.30, "alpha": 0.74, "amp": 3.5, "freq": 0.9, "phase": 1.8},
		{"res": "cloud_0", "base_x": 200.0,  "base_y": 5380.0, "speed": 26.0, "scale": 0.32, "alpha": 0.78, "amp": 2.0, "freq": 1.4, "phase": 3.1},
		{"res": "cloud_4", "base_x": 10.0,   "base_y": 5510.0, "speed": 18.0, "scale": 0.29, "alpha": 0.72, "amp": 3.0, "freq": 1.0, "phase": 2.4},
		{"res": "cloud_1", "base_x": 260.0,  "base_y": 5640.0, "speed": 23.0, "scale": 0.30, "alpha": 0.76, "amp": 2.5, "freq": 1.5, "phase": 4.2},
		{"res": "cloud_5", "base_x": -70.0,  "base_y": 5750.0, "speed": 17.0, "scale": 0.29, "alpha": 0.70, "amp": 3.5, "freq": 0.8, "phase": 5.0},
		{"res": "cloud_3", "base_x": 120.0,  "base_y": 5870.0, "speed": 21.0, "scale": 0.30, "alpha": 0.74, "amp": 2.8, "freq": 1.2, "phase": 1.5},

		# --- Subtle left-to-right moving Fading Cloud Bands across all 5 biome transitions ---
		# Seam 1 (Y = 5000, Meadow -> Autumn)
		{"res": "fading_cloud_band", "base_x": 0.0,    "base_y": 4930.0, "speed": 9.5,  "scale": 1.0, "alpha": 0.96, "amp": 1.6, "freq": 0.7, "phase": 0.0, "seamless_wrap": true},
		{"res": "fading_cloud_band", "base_x": -360.0, "base_y": 4930.0, "speed": 9.5,  "scale": 1.0, "alpha": 0.96, "amp": 1.6, "freq": 0.7, "phase": 0.0, "seamless_wrap": true},
		# Seam 2 (Y = 4000, Autumn -> Desert)
		{"res": "fading_cloud_band", "base_x": 0.0,    "base_y": 3934.0, "speed": 10.5, "scale": 1.0, "alpha": 0.96, "amp": 1.6, "freq": 0.75, "phase": 1.2, "seamless_wrap": true},
		{"res": "fading_cloud_band", "base_x": -360.0, "base_y": 3934.0, "speed": 10.5, "scale": 1.0, "alpha": 0.96, "amp": 1.6, "freq": 0.75, "phase": 1.2, "seamless_wrap": true},
		# Seam 3 (Y = 3000, Desert -> MarketTown)
		{"res": "fading_cloud_band", "base_x": 0.0,    "base_y": 2926.0, "speed": 9.0,  "scale": 1.0, "alpha": 0.96, "amp": 1.6, "freq": 0.68, "phase": 2.4, "seamless_wrap": true},
		{"res": "fading_cloud_band", "base_x": -360.0, "base_y": 2926.0, "speed": 9.0,  "scale": 1.0, "alpha": 0.96, "amp": 1.6, "freq": 0.68, "phase": 2.4, "seamless_wrap": true},
		# Seam 4 (Y = 2000, MarketTown -> Snowy)
		{"res": "fading_cloud_band", "base_x": 0.0,    "base_y": 1924.0, "speed": 11.0, "scale": 1.0, "alpha": 0.96, "amp": 1.6, "freq": 0.72, "phase": 3.6, "seamless_wrap": true},
		{"res": "fading_cloud_band", "base_x": -360.0, "base_y": 1924.0, "speed": 11.0, "scale": 1.0, "alpha": 0.96, "amp": 1.6, "freq": 0.72, "phase": 3.6, "seamless_wrap": true},
		# Seam 5 (Y = 1000, Snowy -> Endgame)
		{"res": "fading_cloud_band", "base_x": 0.0,    "base_y": 924.0,  "speed": 10.0, "scale": 1.0, "alpha": 0.96, "amp": 1.6, "freq": 0.7,  "phase": 4.8, "seamless_wrap": true},
		{"res": "fading_cloud_band", "base_x": -360.0, "base_y": 924.0,  "speed": 10.0, "scale": 1.0, "alpha": 0.96, "amp": 1.6, "freq": 0.7,  "phase": 4.8, "seamless_wrap": true},

		# --- Short Fading Cloud puffs overlaid on top of the Fading Cloud Bands, moving left-to-right ---
		# Seam 1 (Y = 5000)
		{"res": "short_fading_cloud", "base_x": 15.0,   "base_y": 4952.0, "speed": 22.0, "scale": 0.56, "alpha": 0.94, "amp": 2.8, "freq": 1.2, "phase": 0.5},
		{"res": "short_fading_cloud", "base_x": 165.0,  "base_y": 4966.0, "speed": 17.5, "scale": 0.50, "alpha": 0.90, "amp": 2.4, "freq": 1.0, "phase": 2.2},
		{"res": "short_fading_cloud", "base_x": -95.0,  "base_y": 4944.0, "speed": 26.0, "scale": 0.54, "alpha": 0.92, "amp": 3.0, "freq": 1.4, "phase": 4.1},
		# Seam 2 (Y = 4000)
		{"res": "short_fading_cloud", "base_x": 45.0,   "base_y": 3956.0, "speed": 24.0, "scale": 0.55, "alpha": 0.94, "amp": 2.8, "freq": 1.3, "phase": 1.1},
		{"res": "short_fading_cloud", "base_x": 200.0,  "base_y": 3970.0, "speed": 18.5, "scale": 0.50, "alpha": 0.90, "amp": 2.5, "freq": 1.1, "phase": 3.0},
		{"res": "short_fading_cloud", "base_x": -80.0,  "base_y": 3948.0, "speed": 21.0, "scale": 0.53, "alpha": 0.92, "amp": 2.6, "freq": 1.2, "phase": 4.9},
		# Seam 3 (Y = 3000)
		{"res": "short_fading_cloud", "base_x": 20.0,   "base_y": 2948.0, "speed": 20.0, "scale": 0.56, "alpha": 0.94, "amp": 2.8, "freq": 1.1, "phase": 0.8},
		{"res": "short_fading_cloud", "base_x": 180.0,  "base_y": 2962.0, "speed": 25.5, "scale": 0.52, "alpha": 0.92, "amp": 3.0, "freq": 1.4, "phase": 2.7},
		{"res": "short_fading_cloud", "base_x": -110.0, "base_y": 2940.0, "speed": 17.0, "scale": 0.49, "alpha": 0.90, "amp": 2.4, "freq": 1.0, "phase": 4.4},
		# Seam 4 (Y = 2000)
		{"res": "short_fading_cloud", "base_x": 35.0,   "base_y": 1946.0, "speed": 23.0, "scale": 0.55, "alpha": 0.94, "amp": 2.8, "freq": 1.2, "phase": 1.5},
		{"res": "short_fading_cloud", "base_x": 190.0,  "base_y": 1960.0, "speed": 18.0, "scale": 0.50, "alpha": 0.90, "amp": 2.5, "freq": 1.0, "phase": 3.4},
		{"res": "short_fading_cloud", "base_x": -90.0,  "base_y": 1938.0, "speed": 26.5, "scale": 0.54, "alpha": 0.92, "amp": 3.0, "freq": 1.3, "phase": 5.2},
		# Seam 5 (Y = 1000)
		{"res": "short_fading_cloud", "base_x": 10.0,   "base_y": 946.0,  "speed": 21.5, "scale": 0.56, "alpha": 0.94, "amp": 2.8, "freq": 1.2, "phase": 0.3},
		{"res": "short_fading_cloud", "base_x": 170.0,  "base_y": 960.0,  "speed": 25.0, "scale": 0.52, "alpha": 0.92, "amp": 2.9, "freq": 1.4, "phase": 2.0},
		{"res": "short_fading_cloud", "base_x": -100.0, "base_y": 938.0,  "speed": 18.0, "scale": 0.50, "alpha": 0.90, "amp": 2.4, "freq": 1.0, "phase": 3.9},
	]

	_zone1_clouds.clear()
	for cfg in cloud_configs:
		var tex_path := "res://assets/world_map/weather/%s.png" % cfg["res"]
		var tex: Texture2D = null
		if ResourceLoader.exists(tex_path):
			tex = load(tex_path) as Texture2D
		if not tex and FileAccess.file_exists(tex_path):
			var img := Image.load_from_file(ProjectSettings.globalize_path(tex_path))
			if img and not img.is_empty():
				tex = ImageTexture.create_from_image(img)
		if not tex:
			continue
		var sprite := TextureRect.new()
		sprite.name = "Cloud_%s" % cfg["res"]
		sprite.texture = tex
		sprite.mouse_filter = Control.MOUSE_FILTER_IGNORE
		sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		sprite.modulate = Color(1.0, 1.0, 1.0, float(cfg["alpha"]))
		sprite.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		sprite.stretch_mode = TextureRect.STRETCH_SCALE
		_zone1_clouds_container.add_child(sprite)

		var s: float = float(cfg["scale"])
		var display_w := float(tex.get_width()) * s
		var display_h := float(tex.get_height()) * s

		_zone1_clouds.append({
			"sprite": sprite,
			"base_x": float(cfg["base_x"]),
			"base_y": float(cfg["base_y"]),
			"speed": float(cfg["speed"]),
			"width": display_w,
			"height": display_h,
			"amp": float(cfg["amp"]),
			"freq": float(cfg["freq"]),
			"phase": float(cfg["phase"]),
			"seamless_wrap": bool(cfg.get("seamless_wrap", false)),
		})


func _setup_zone2_leaves() -> void:
	if is_instance_valid(_zone2_leaves_container):
		return
	var map_content := %MapContent as Control
	if not is_instance_valid(map_content):
		return

	_zone2_leaves_container = Control.new()
	_zone2_leaves_container.name = "Zone2Leaves"
	_zone2_leaves_container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_zone2_leaves_container.z_index = 5
	_zone2_leaves_container.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	map_content.add_child(_zone2_leaves_container)

	# 16 diverse autumn leaves drifting left-to-right across Zone 2 (Autumn, Y: 4000..5000)
	var leaf_configs: Array[Dictionary] = [
		{"res": "autumn_leaf_0", "base_x": 30.0,   "base_y": 4050.0, "speed_x": 48.0, "speed_y": 12.0, "scale": 0.054, "alpha": 0.90, "amp": 4.5, "freq": 2.4, "phase": 0.3},
		{"res": "autumn_leaf_1", "base_x": 190.0,  "base_y": 4110.0, "speed_x": 58.0, "speed_y": 16.0, "scale": 0.065, "alpha": 0.92, "amp": 5.0, "freq": 3.0, "phase": 1.7},
		{"res": "autumn_leaf_2", "base_x": 110.0,  "base_y": 4170.0, "speed_x": 42.0, "speed_y": 10.0, "scale": 0.052, "alpha": 0.88, "amp": 4.0, "freq": 2.2, "phase": 3.4},
		{"res": "autumn_leaf_0", "base_x": 280.0,  "base_y": 4230.0, "speed_x": 52.0, "speed_y": 14.0, "scale": 0.050, "alpha": 0.90, "amp": 5.5, "freq": 2.8, "phase": 4.9},
		{"res": "autumn_leaf_1", "base_x": -20.0,  "base_y": 4290.0, "speed_x": 62.0, "speed_y": 18.0, "scale": 0.068, "alpha": 0.95, "amp": 4.0, "freq": 3.2, "phase": 0.8},
		{"res": "autumn_leaf_2", "base_x": 150.0,  "base_y": 4350.0, "speed_x": 46.0, "speed_y": 11.0, "scale": 0.055, "alpha": 0.87, "amp": 6.0, "freq": 2.1, "phase": 2.2},
		{"res": "autumn_leaf_0", "base_x": 70.0,   "base_y": 4410.0, "speed_x": 50.0, "speed_y": 15.0, "scale": 0.053, "alpha": 0.92, "amp": 4.5, "freq": 2.7, "phase": 5.3},
		{"res": "autumn_leaf_1", "base_x": 240.0,  "base_y": 4470.0, "speed_x": 56.0, "speed_y": 13.0, "scale": 0.064, "alpha": 0.90, "amp": 5.0, "freq": 3.1, "phase": 3.9},
		{"res": "autumn_leaf_2", "base_x": 320.0,  "base_y": 4540.0, "speed_x": 44.0, "speed_y": 10.0, "scale": 0.051, "alpha": 0.88, "amp": 4.0, "freq": 2.3, "phase": 1.2},
		{"res": "autumn_leaf_0", "base_x": 10.0,   "base_y": 4600.0, "speed_x": 54.0, "speed_y": 16.0, "scale": 0.056, "alpha": 0.92, "amp": 5.5, "freq": 2.9, "phase": 4.5},
		{"res": "autumn_leaf_1", "base_x": 180.0,  "base_y": 4660.0, "speed_x": 60.0, "speed_y": 17.0, "scale": 0.066, "alpha": 0.94, "amp": 4.5, "freq": 3.3, "phase": 2.8},
		{"res": "autumn_leaf_2", "base_x": 90.0,   "base_y": 4720.0, "speed_x": 40.0, "speed_y": 9.0,  "scale": 0.050, "alpha": 0.86, "amp": 5.0, "freq": 2.0, "phase": 0.5},
		{"res": "autumn_leaf_0", "base_x": 270.0,  "base_y": 4780.0, "speed_x": 50.0, "speed_y": 14.0, "scale": 0.052, "alpha": 0.90, "amp": 4.5, "freq": 2.6, "phase": 3.1},
		{"res": "autumn_leaf_1", "base_x": 40.0,   "base_y": 4840.0, "speed_x": 64.0, "speed_y": 19.0, "scale": 0.067, "alpha": 0.95, "amp": 5.0, "freq": 3.4, "phase": 5.8},
		{"res": "autumn_leaf_2", "base_x": 210.0,  "base_y": 4900.0, "speed_x": 45.0, "speed_y": 11.0, "scale": 0.054, "alpha": 0.89, "amp": 4.0, "freq": 2.2, "phase": 1.9},
		{"res": "autumn_leaf_0", "base_x": -30.0,  "base_y": 4950.0, "speed_x": 48.0, "speed_y": 13.0, "scale": 0.053, "alpha": 0.91, "amp": 5.0, "freq": 2.5, "phase": 4.1},
	]

	_zone2_leaves.clear()
	for cfg in leaf_configs:
		var tex_path := "res://assets/world_map/weather/%s.png" % cfg["res"]
		if not ResourceLoader.exists(tex_path):
			continue
		var tex := load(tex_path) as Texture2D
		if not tex:
			continue
		var sprite := TextureRect.new()
		sprite.name = "Leaf_%s" % cfg["res"]
		sprite.texture = tex
		sprite.mouse_filter = Control.MOUSE_FILTER_IGNORE
		sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		sprite.modulate = Color(1.0, 1.0, 1.0, float(cfg["alpha"]))
		sprite.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		sprite.stretch_mode = TextureRect.STRETCH_SCALE
		_zone2_leaves_container.add_child(sprite)

		var s: float = float(cfg["scale"])
		var display_w := float(tex.get_width()) * s
		var display_h := float(tex.get_height()) * s
		sprite.pivot_offset = Vector2(display_w * 0.5, display_h * 0.5)

		_zone2_leaves.append({
			"sprite": sprite,
			"base_x": float(cfg["base_x"]),
			"base_y": float(cfg["base_y"]),
			"speed_x": float(cfg["speed_x"]),
			"speed_y": float(cfg["speed_y"]),
			"width": display_w,
			"height": display_h,
			"amp": float(cfg["amp"]),
			"freq": float(cfg["freq"]),
			"phase": float(cfg["phase"]),
		})


func _setup_zone3_weather() -> void:
	if is_instance_valid(_zone3_weather_container):
		return
	var map_content := %MapContent as Control
	if not is_instance_valid(map_content):
		return

	_zone3_weather_container = Control.new()
	_zone3_weather_container.name = "Zone3Weather"
	_zone3_weather_container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_zone3_weather_container.z_index = 5
	_zone3_weather_container.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	map_content.add_child(_zone3_weather_container)

	# Load sprite frame arrays
	var sand_frames: Array[Texture2D] = []
	for i in range(6):
		var path := "res://assets/world_map/weather/sand_blow_%d.png" % i
		if ResourceLoader.exists(path):
			var tex := load(path) as Texture2D
			if tex:
				sand_frames.append(tex)

	var wind_frames: Array[Texture2D] = []
	for i in range(6):
		var path := "res://assets/world_map/weather/wind_breeze_%d.png" % i
		if ResourceLoader.exists(path):
			var tex := load(path) as Texture2D
			if tex:
				wind_frames.append(tex)

	# 12 atmospheric weather sprites across Zone 3 (Coastal Shoreline, Y: 3000..4000)
	# Sand Blow is small and compact, with FIXED positions directly on the sand floor (speed_x = 0, speed_y = 0)
	# Blue Wind Breeze is larger and moves continuously from left to right across the coast (speed_x > 0)
	var weather_configs: Array[Dictionary] = [
		# --- Sand Blow (small compact ground dust swirl, fixed on sand floor) ---
		{"type": "sand", "base_x": 145.0,  "base_y": 3880.0, "speed_x": 0.0,  "speed_y": 0.0, "scale": 0.065, "alpha": 0.88, "fps": 6.5, "amp": 0.0, "freq": 0.0, "phase": 0.0},
		{"type": "sand", "base_x": 225.0,  "base_y": 3780.0, "speed_x": 0.0,  "speed_y": 0.0, "scale": 0.070, "alpha": 0.90, "fps": 7.0, "amp": 0.0, "freq": 0.0, "phase": 1.2},
		{"type": "sand", "base_x": 70.0,   "base_y": 3620.0, "speed_x": 0.0,  "speed_y": 0.0, "scale": 0.060, "alpha": 0.86, "fps": 6.0, "amp": 0.0, "freq": 0.0, "phase": 2.5},
		{"type": "sand", "base_x": 205.0,  "base_y": 3510.0, "speed_x": 0.0,  "speed_y": 0.0, "scale": 0.065, "alpha": 0.88, "fps": 6.8, "amp": 0.0, "freq": 0.0, "phase": 0.8},
		{"type": "sand", "base_x": 135.0,  "base_y": 3390.0, "speed_x": 0.0,  "speed_y": 0.0, "scale": 0.068, "alpha": 0.92, "fps": 7.2, "amp": 0.0, "freq": 0.0, "phase": 3.8},
		{"type": "sand", "base_x": 55.0,   "base_y": 3240.0, "speed_x": 0.0,  "speed_y": 0.0, "scale": 0.062, "alpha": 0.88, "fps": 6.6, "amp": 0.0, "freq": 0.0, "phase": 1.9},
		{"type": "sand", "base_x": 215.0,  "base_y": 3120.0, "speed_x": 0.0,  "speed_y": 0.0, "scale": 0.065, "alpha": 0.86, "fps": 6.4, "amp": 0.0, "freq": 0.0, "phase": 4.5},

		# --- Latest Blue Wind Breeze (larger, moving left to right across sea and coast) ---
		{"type": "wind", "base_x": -40.0,  "base_y": 3910.0, "speed_x": 52.0, "speed_y": 0.0, "scale": 0.22, "alpha": 0.90, "fps": 6.5, "amp": 3.0, "freq": 1.8, "phase": 0.5},
		{"type": "wind", "base_x": 120.0,  "base_y": 3740.0, "speed_x": 58.0, "speed_y": 0.0, "scale": 0.24, "alpha": 0.92, "fps": 7.0, "amp": 3.5, "freq": 2.0, "phase": 2.2},
		{"type": "wind", "base_x": -60.0,  "base_y": 3560.0, "speed_x": 50.0, "speed_y": 0.0, "scale": 0.21, "alpha": 0.88, "fps": 6.2, "amp": 2.5, "freq": 1.6, "phase": 1.4},
		{"type": "wind", "base_x": 140.0,  "base_y": 3370.0, "speed_x": 62.0, "speed_y": 0.0, "scale": 0.23, "alpha": 0.94, "fps": 7.2, "amp": 3.2, "freq": 2.2, "phase": 3.6},
		{"type": "wind", "base_x": 30.0,   "base_y": 3180.0, "speed_x": 48.0, "speed_y": 0.0, "scale": 0.22, "alpha": 0.90, "fps": 6.4, "amp": 2.8, "freq": 1.7, "phase": 4.8},
	]

	_zone3_weather_sprites.clear()
	for cfg in weather_configs:
		var frames: Array[Texture2D] = sand_frames if cfg["type"] == "sand" else wind_frames
		if frames.is_empty():
			continue

		var first_tex := frames[0]
		var sprite := TextureRect.new()
		sprite.name = "%s_%d" % [cfg["type"].capitalize(), _zone3_weather_sprites.size()]
		sprite.texture = first_tex
		sprite.mouse_filter = Control.MOUSE_FILTER_IGNORE
		sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		sprite.modulate = Color(1.0, 1.0, 1.0, float(cfg["alpha"]))
		sprite.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		sprite.stretch_mode = TextureRect.STRETCH_SCALE
		_zone3_weather_container.add_child(sprite)

		var s: float = float(cfg["scale"])
		var display_w := float(first_tex.get_width()) * s
		var display_h := float(first_tex.get_height()) * s

		_zone3_weather_sprites.append({
			"sprite": sprite,
			"frames": frames,
			"base_x": float(cfg["base_x"]),
			"base_y": float(cfg["base_y"]),
			"speed_x": float(cfg["speed_x"]),
			"speed_y": float(cfg["speed_y"]),
			"width": display_w,
			"height": display_h,
			"amp": float(cfg["amp"]),
			"freq": float(cfg["freq"]),
			"phase": float(cfg["phase"]),
			"fps": float(cfg["fps"]),
		})


func _load_weather_tex(res_name: String) -> Texture2D:
	var tex_path := "res://assets/world_map/weather/%s.png" % res_name
	var abs_path := ProjectSettings.globalize_path(tex_path)
	if FileAccess.file_exists(abs_path):
		var img := Image.load_from_file(abs_path)
		if img and not img.is_empty():
			return ImageTexture.create_from_image(img)
	if ResourceLoader.exists(tex_path):
		return load(tex_path) as Texture2D
	return null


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


func _setup_zone4_petals() -> void:
	if is_instance_valid(_zone4_petals_container):
		return
	var map_content := %MapContent as Control
	if not is_instance_valid(map_content):
		return

	_zone4_petals_container = Control.new()
	_zone4_petals_container.name = "Zone4Petals"
	_zone4_petals_container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_zone4_petals_container.z_index = 5
	_zone4_petals_container.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	map_content.add_child(_zone4_petals_container)

	# 16 diverse sakura blossoms & petals drifting left-to-right across Zone 4 (Market Town, Y: 2000..3000)
	var petal_configs: Array[Dictionary] = [
		{"res": "flower_petal_0", "base_x": 20.0,   "base_y": 2060.0, "speed_x": 44.0, "speed_y": 11.0, "scale": 0.16, "alpha": 0.94, "amp": 4.5, "freq": 2.3, "phase": 0.4},
		{"res": "flower_petal_3", "base_x": 140.0,  "base_y": 2115.0, "speed_x": 56.0, "speed_y": 14.0, "scale": 0.17, "alpha": 0.92, "amp": 5.0, "freq": 2.8, "phase": 1.6},
		{"res": "flower_petal_6", "base_x": 250.0,  "base_y": 2175.0, "speed_x": 48.0, "speed_y": 12.0, "scale": 0.16, "alpha": 0.90, "amp": 4.2, "freq": 2.5, "phase": 3.1},
		{"res": "flower_petal_1", "base_x": -30.0,  "base_y": 2235.0, "speed_x": 42.0, "speed_y": 10.0, "scale": 0.15, "alpha": 0.94, "amp": 4.8, "freq": 2.1, "phase": 4.7},
		{"res": "flower_petal_4", "base_x": 85.0,   "base_y": 2295.0, "speed_x": 60.0, "speed_y": 16.0, "scale": 0.17, "alpha": 0.93, "amp": 5.2, "freq": 3.0, "phase": 0.9},
		{"res": "flower_petal_7", "base_x": 210.0,  "base_y": 2355.0, "speed_x": 52.0, "speed_y": 13.0, "scale": 0.16, "alpha": 0.92, "amp": 4.6, "freq": 2.6, "phase": 2.3},
		{"res": "flower_petal_2", "base_x": 310.0,  "base_y": 2415.0, "speed_x": 46.0, "speed_y": 11.0, "scale": 0.16, "alpha": 0.94, "amp": 4.4, "freq": 2.2, "phase": 5.2},
		{"res": "flower_petal_5", "base_x": 45.0,   "base_y": 2475.0, "speed_x": 58.0, "speed_y": 15.0, "scale": 0.17, "alpha": 0.92, "amp": 5.0, "freq": 2.9, "phase": 3.8},
		{"res": "flower_petal_3", "base_x": 175.0,  "base_y": 2535.0, "speed_x": 50.0, "speed_y": 13.0, "scale": 0.16, "alpha": 0.91, "amp": 4.5, "freq": 2.4, "phase": 1.1},
		{"res": "flower_petal_0", "base_x": -15.0,  "base_y": 2595.0, "speed_x": 45.0, "speed_y": 11.0, "scale": 0.15, "alpha": 0.94, "amp": 4.8, "freq": 2.3, "phase": 4.3},
		{"res": "flower_petal_6", "base_x": 115.0,  "base_y": 2655.0, "speed_x": 54.0, "speed_y": 14.0, "scale": 0.16, "alpha": 0.92, "amp": 5.0, "freq": 2.7, "phase": 2.7},
		{"res": "flower_petal_4", "base_x": 265.0,  "base_y": 2715.0, "speed_x": 62.0, "speed_y": 16.0, "scale": 0.17, "alpha": 0.93, "amp": 4.6, "freq": 3.1, "phase": 0.6},
		{"res": "flower_petal_1", "base_x": 60.0,   "base_y": 2775.0, "speed_x": 43.0, "speed_y": 10.0, "scale": 0.16, "alpha": 0.94, "amp": 4.4, "freq": 2.2, "phase": 3.3},
		{"res": "flower_petal_5", "base_x": 195.0,  "base_y": 2835.0, "speed_x": 57.0, "speed_y": 15.0, "scale": 0.17, "alpha": 0.92, "amp": 5.2, "freq": 2.8, "phase": 5.6},
		{"res": "flower_petal_7", "base_x": 300.0,  "base_y": 2890.0, "speed_x": 49.0, "speed_y": 12.0, "scale": 0.16, "alpha": 0.91, "amp": 4.5, "freq": 2.5, "phase": 1.8},
		{"res": "flower_petal_2", "base_x": -40.0,  "base_y": 2945.0, "speed_x": 47.0, "speed_y": 11.0, "scale": 0.15, "alpha": 0.93, "amp": 4.7, "freq": 2.4, "phase": 4.0},
	]

	_zone4_petals.clear()
	for cfg in petal_configs:
		var tex := _load_weather_tex(cfg["res"])
		if not tex:
			continue
		var sprite := TextureRect.new()
		sprite.name = "Petal_%s" % cfg["res"]
		sprite.texture = tex
		sprite.mouse_filter = Control.MOUSE_FILTER_IGNORE
		sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		sprite.modulate = Color(1.0, 1.0, 1.0, float(cfg["alpha"]))
		sprite.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		sprite.stretch_mode = TextureRect.STRETCH_SCALE
		_zone4_petals_container.add_child(sprite)

		var s: float = float(cfg["scale"])
		var display_w := float(tex.get_width()) * s
		var display_h := float(tex.get_height()) * s
		sprite.pivot_offset = Vector2(display_w * 0.5, display_h * 0.5)

		_zone4_petals.append({
			"sprite": sprite,
			"base_x": float(cfg["base_x"]),
			"base_y": float(cfg["base_y"]),
			"speed_x": float(cfg["speed_x"]),
			"speed_y": float(cfg["speed_y"]),
			"width": display_w,
			"height": display_h,
			"amp": float(cfg["amp"]),
			"freq": float(cfg["freq"]),
			"phase": float(cfg["phase"]),
		})


func _setup_zone5_snow() -> void:
	if is_instance_valid(_zone5_snow_container):
		return
	var map_content := %MapContent as Control
	if not is_instance_valid(map_content):
		return

	_zone5_snow_container = Control.new()
	_zone5_snow_container.name = "Zone5Snow"
	_zone5_snow_container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_zone5_snow_container.z_index = 5
	_zone5_snow_container.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	map_content.add_child(_zone5_snow_container)

	var gust_frames: Array[Texture2D] = []
	for i in range(6):
		var tex := _load_weather_tex("snow_gust_%d" % i)
		if tex:
			gust_frames.append(tex)

	var flake_textures: Array[Texture2D] = []
	for i in range(8):
		var tex := _load_weather_tex("snow_flake_%d" % i)
		if tex:
			flake_textures.append(tex)

	# Zone 5 (Snowy Peak, Y: 1000..2000): Natural-sized Wind-Gusts + Snowflakes & Snow Puffs from snowOverlay.jpg
	var snow_configs: Array[Dictionary] = [
		# --- Animated Wind-Gusts sweeping left-to-right (natural ~68-78px width) ---
		{"type": "gust", "base_x": -50.0,  "base_y": 1100.0, "speed_x": 54.0, "speed_y": 4.0,  "scale": 0.088, "alpha": 0.90, "fps": 5.5, "amp": 3.0, "freq": 1.8, "phase": 0.4},
		{"type": "gust", "base_x": 130.0,  "base_y": 1270.0, "speed_x": 62.0, "speed_y": 5.0,  "scale": 0.095, "alpha": 0.92, "fps": 6.2, "amp": 3.4, "freq": 2.0, "phase": 1.9},
		{"type": "gust", "base_x": -20.0,  "base_y": 1450.0, "speed_x": 48.0, "speed_y": 3.5,  "scale": 0.085, "alpha": 0.88, "fps": 5.2, "amp": 2.6, "freq": 1.6, "phase": 3.3},
		{"type": "gust", "base_x": 160.0,  "base_y": 1630.0, "speed_x": 58.0, "speed_y": 4.5,  "scale": 0.092, "alpha": 0.92, "fps": 6.0, "amp": 3.2, "freq": 2.1, "phase": 4.7},
		{"type": "gust", "base_x": 40.0,   "base_y": 1810.0, "speed_x": 52.0, "speed_y": 4.0,  "scale": 0.088, "alpha": 0.90, "fps": 5.8, "amp": 2.8, "freq": 1.7, "phase": 2.5},

		# --- 22 Natural-sized Snowflakes & Fluffy Snow Puffs (~12-20px) drifting at varied speeds/waves ---
		{"type": "flake", "idx": 0, "base_x": 15.0,   "base_y": 1045.0, "speed_x": 42.0, "speed_y": 13.0, "scale": 0.085, "alpha": 0.94, "fps": 1.0, "amp": 4.2, "freq": 2.1, "phase": 0.2},
		{"type": "flake", "idx": 4, "base_x": 42.0,   "base_y": 1072.0, "speed_x": 51.0, "speed_y": 16.0, "scale": 0.072, "alpha": 0.90, "fps": 1.0, "amp": 3.5, "freq": 2.6, "phase": 1.4},
		{"type": "flake", "idx": 2, "base_x": 68.0,   "base_y": 1055.0, "speed_x": 37.0, "speed_y": 11.0, "scale": 0.080, "alpha": 0.92, "fps": 1.0, "amp": 4.8, "freq": 1.8, "phase": 2.9},
		{"type": "flake", "idx": 6, "base_x": 165.0,  "base_y": 1135.0, "speed_x": 56.0, "speed_y": 17.0, "scale": 0.082, "alpha": 0.92, "fps": 1.0, "amp": 4.0, "freq": 2.4, "phase": 0.8},
		{"type": "flake", "idx": 5, "base_x": 195.0,  "base_y": 1162.0, "speed_x": 45.0, "speed_y": 14.0, "scale": 0.080, "alpha": 0.88, "fps": 1.0, "amp": 3.6, "freq": 1.9, "phase": 3.5},
		{"type": "flake", "idx": 3, "base_x": 225.0,  "base_y": 1148.0, "speed_x": 61.0, "speed_y": 19.0, "scale": 0.075, "alpha": 0.93, "fps": 1.0, "amp": 4.5, "freq": 2.8, "phase": 5.1},
		{"type": "flake", "idx": 1, "base_x": 85.0,   "base_y": 1235.0, "speed_x": 49.0, "speed_y": 15.0, "scale": 0.085, "alpha": 0.92, "fps": 1.0, "amp": 3.8, "freq": 2.2, "phase": 1.9},
		{"type": "flake", "idx": 7, "base_x": 118.0,  "base_y": 1260.0, "speed_x": 39.0, "speed_y": 12.0, "scale": 0.070, "alpha": 0.90, "fps": 1.0, "amp": 4.9, "freq": 1.7, "phase": 4.2},
		{"type": "flake", "idx": 4, "base_x": 255.0,  "base_y": 1330.0, "speed_x": 54.0, "speed_y": 16.0, "scale": 0.072, "alpha": 0.89, "fps": 1.0, "amp": 3.7, "freq": 2.5, "phase": 0.6},
		{"type": "flake", "idx": 2, "base_x": 288.0,  "base_y": 1358.0, "speed_x": 43.0, "speed_y": 13.0, "scale": 0.080, "alpha": 0.93, "fps": 1.0, "amp": 4.4, "freq": 2.0, "phase": 2.3},
		{"type": "flake", "idx": 5, "base_x": -35.0,  "base_y": 1435.0, "speed_x": 58.0, "speed_y": 18.0, "scale": 0.082, "alpha": 0.88, "fps": 1.0, "amp": 3.9, "freq": 2.7, "phase": 3.8},
		{"type": "flake", "idx": 0, "base_x": -5.0,   "base_y": 1465.0, "speed_x": 46.0, "speed_y": 14.0, "scale": 0.084, "alpha": 0.94, "fps": 1.0, "amp": 3.4, "freq": 2.1, "phase": 1.1},
		{"type": "flake", "idx": 6, "base_x": 135.0,  "base_y": 1545.0, "speed_x": 52.0, "speed_y": 16.0, "scale": 0.082, "alpha": 0.92, "fps": 1.0, "amp": 4.6, "freq": 2.3, "phase": 4.7},
		{"type": "flake", "idx": 3, "base_x": 168.0,  "base_y": 1572.0, "speed_x": 41.0, "speed_y": 12.0, "scale": 0.074, "alpha": 0.90, "fps": 1.0, "amp": 3.6, "freq": 1.8, "phase": 0.4},
		{"type": "flake", "idx": 7, "base_x": 198.0,  "base_y": 1555.0, "speed_x": 60.0, "speed_y": 18.0, "scale": 0.068, "alpha": 0.91, "fps": 1.0, "amp": 4.2, "freq": 2.6, "phase": 2.7},
		{"type": "flake", "idx": 1, "base_x": 45.0,   "base_y": 1665.0, "speed_x": 47.0, "speed_y": 15.0, "scale": 0.086, "alpha": 0.93, "fps": 1.0, "amp": 3.8, "freq": 2.2, "phase": 5.3},
		{"type": "flake", "idx": 4, "base_x": 78.0,   "base_y": 1692.0, "speed_x": 55.0, "speed_y": 17.0, "scale": 0.072, "alpha": 0.89, "fps": 1.0, "amp": 4.8, "freq": 2.5, "phase": 1.6},
		{"type": "flake", "idx": 2, "base_x": 240.0,  "base_y": 1765.0, "speed_x": 44.0, "speed_y": 13.0, "scale": 0.080, "alpha": 0.94, "fps": 1.0, "amp": 3.7, "freq": 1.9, "phase": 3.1},
		{"type": "flake", "idx": 5, "base_x": 275.0,  "base_y": 1790.0, "speed_x": 59.0, "speed_y": 18.0, "scale": 0.080, "alpha": 0.91, "fps": 1.0, "amp": 4.3, "freq": 2.7, "phase": 4.9},
		{"type": "flake", "idx": 6, "base_x": 95.0,   "base_y": 1860.0, "speed_x": 50.0, "speed_y": 15.0, "scale": 0.082, "alpha": 0.90, "fps": 1.0, "amp": 4.1, "freq": 2.3, "phase": 0.9},
		{"type": "flake", "idx": 3, "base_x": 130.0,  "base_y": 1888.0, "speed_x": 38.0, "speed_y": 11.0, "scale": 0.074, "alpha": 0.89, "fps": 1.0, "amp": 3.5, "freq": 1.7, "phase": 2.4},
		{"type": "flake", "idx": 0, "base_x": 162.0,  "base_y": 1872.0, "speed_x": 53.0, "speed_y": 16.0, "scale": 0.084, "alpha": 0.93, "fps": 1.0, "amp": 4.7, "freq": 2.5, "phase": 4.0},
	]

	_zone5_snow_sprites.clear()
	for cfg in snow_configs:
		var frames: Array[Texture2D] = []
		if cfg["type"] == "gust":
			frames = gust_frames
		elif not flake_textures.is_empty():
			var idx := clampi(int(cfg.get("idx", 0)), 0, flake_textures.size() - 1)
			frames = [flake_textures[idx]]
		if frames.is_empty():
			continue

		var first_tex := frames[0]
		var sprite := TextureRect.new()
		sprite.name = "Snow_%s_%d" % [cfg["type"], _zone5_snow_sprites.size()]
		sprite.texture = first_tex
		sprite.mouse_filter = Control.MOUSE_FILTER_IGNORE
		sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		sprite.modulate = Color(1.0, 1.0, 1.0, float(cfg["alpha"]))
		sprite.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		sprite.stretch_mode = TextureRect.STRETCH_SCALE
		_zone5_snow_container.add_child(sprite)

		var s: float = float(cfg["scale"])
		var display_w := float(first_tex.get_width()) * s
		var display_h := float(first_tex.get_height()) * s

		_zone5_snow_sprites.append({
			"sprite": sprite,
			"frames": frames,
			"base_x": float(cfg["base_x"]),
			"base_y": float(cfg["base_y"]),
			"speed_x": float(cfg["speed_x"]),
			"speed_y": float(cfg["speed_y"]),
			"width": display_w,
			"height": display_h,
			"amp": float(cfg["amp"]),
			"freq": float(cfg["freq"]),
			"phase": float(cfg["phase"]),
			"fps": float(cfg["fps"]),
		})


func _setup_zone6_fiery() -> void:
	if is_instance_valid(_zone6_fiery_container):
		return
	var map_content := %MapContent as Control
	if not is_instance_valid(map_content):
		return

	_zone6_fiery_container = Control.new()
	_zone6_fiery_container.name = "Zone6Fiery"
	_zone6_fiery_container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_zone6_fiery_container.z_index = 5
	_zone6_fiery_container.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	map_content.add_child(_zone6_fiery_container)

	var gust_frames: Array[Texture2D] = []
	for i in range(6):
		var tex := _load_weather_tex("fiery_gust_%d" % i)
		if tex:
			gust_frames.append(tex)

	var spark_textures: Array[Texture2D] = []
	for i in range(8):
		var tex := _load_weather_tex("fiery_spark_%d" % i)
		if tex:
			spark_textures.append(tex)

	# Zone 6 (Endgame Volcano, Y: 0..1000): Natural-sized Heat Gusts + Sparks & Flame Puffs from fireOverlay.jpg
	var fiery_configs: Array[Dictionary] = [
		# --- Animated Heat Gusts & Flame Whirls sweeping left-to-right (natural ~68-78px width) ---
		{"type": "gust", "base_x": -40.0,  "base_y": 140.0, "speed_x": 56.0, "speed_y": -4.0, "scale": 0.088, "alpha": 0.92, "fps": 6.0, "amp": 3.2, "freq": 1.9, "phase": 0.5},
		{"type": "gust", "base_x": 140.0,  "base_y": 310.0, "speed_x": 64.0, "speed_y": -5.0, "scale": 0.095, "alpha": 0.94, "fps": 6.5, "amp": 3.5, "freq": 2.2, "phase": 2.1},
		{"type": "gust", "base_x": -10.0,  "base_y": 490.0, "speed_x": 50.0, "speed_y": -3.5, "scale": 0.085, "alpha": 0.90, "fps": 5.6, "amp": 2.8, "freq": 1.7, "phase": 3.6},
		{"type": "gust", "base_x": 170.0,  "base_y": 670.0, "speed_x": 60.0, "speed_y": -4.5, "scale": 0.092, "alpha": 0.93, "fps": 6.2, "amp": 3.4, "freq": 2.0, "phase": 5.0},
		{"type": "gust", "base_x": 50.0,   "base_y": 840.0, "speed_x": 54.0, "speed_y": -4.0, "scale": 0.088, "alpha": 0.91, "fps": 5.8, "amp": 3.0, "freq": 1.8, "phase": 1.3},

		# --- 22 Natural-sized Glowing Sparks, Embers & Flame Puffs (~11-18px) drifting at varied speeds/waves ---
		{"type": "spark", "idx": 0, "base_x": 20.0,   "base_y": 95.0,  "speed_x": 45.0, "speed_y": -14.0, "scale": 0.085, "alpha": 0.96, "fps": 1.0, "amp": 4.4, "freq": 2.3, "phase": 0.3},
		{"type": "spark", "idx": 4, "base_x": 48.0,   "base_y": 122.0, "speed_x": 54.0, "speed_y": -17.0, "scale": 0.078, "alpha": 0.92, "fps": 1.0, "amp": 3.6, "freq": 2.8, "phase": 1.5},
		{"type": "spark", "idx": 2, "base_x": 75.0,   "base_y": 105.0, "speed_x": 39.0, "speed_y": -12.0, "scale": 0.080, "alpha": 0.94, "fps": 1.0, "amp": 4.9, "freq": 1.9, "phase": 3.1},
		{"type": "spark", "idx": 6, "base_x": 175.0,  "base_y": 205.0, "speed_x": 58.0, "speed_y": -18.0, "scale": 0.082, "alpha": 0.95, "fps": 1.0, "amp": 4.2, "freq": 2.5, "phase": 0.9},
		{"type": "spark", "idx": 5, "base_x": 205.0,  "base_y": 232.0, "speed_x": 47.0, "speed_y": -15.0, "scale": 0.072, "alpha": 0.90, "fps": 1.0, "amp": 3.8, "freq": 2.0, "phase": 3.7},
		{"type": "spark", "idx": 3, "base_x": 235.0,  "base_y": 218.0, "speed_x": 63.0, "speed_y": -20.0, "scale": 0.075, "alpha": 0.96, "fps": 1.0, "amp": 4.7, "freq": 2.9, "phase": 5.2},
		{"type": "spark", "idx": 7, "base_x": 90.0,   "base_y": 325.0, "speed_x": 51.0, "speed_y": -16.0, "scale": 0.082, "alpha": 0.94, "fps": 1.0, "amp": 4.0, "freq": 2.3, "phase": 2.0},
		{"type": "spark", "idx": 1, "base_x": 122.0,  "base_y": 350.0, "speed_x": 41.0, "speed_y": -13.0, "scale": 0.086, "alpha": 0.92, "fps": 1.0, "amp": 5.1, "freq": 1.8, "phase": 4.4},
		{"type": "spark", "idx": 4, "base_x": 260.0,  "base_y": 425.0, "speed_x": 56.0, "speed_y": -17.0, "scale": 0.078, "alpha": 0.91, "fps": 1.0, "amp": 3.9, "freq": 2.6, "phase": 0.7},
		{"type": "spark", "idx": 2, "base_x": 292.0,  "base_y": 452.0, "speed_x": 44.0, "speed_y": -14.0, "scale": 0.080, "alpha": 0.95, "fps": 1.0, "amp": 4.5, "freq": 2.1, "phase": 2.5},
		{"type": "spark", "idx": 5, "base_x": -30.0,  "base_y": 535.0, "speed_x": 60.0, "speed_y": -19.0, "scale": 0.072, "alpha": 0.90, "fps": 1.0, "amp": 4.1, "freq": 2.8, "phase": 4.0},
		{"type": "spark", "idx": 0, "base_x": 0.0,    "base_y": 565.0, "speed_x": 48.0, "speed_y": -15.0, "scale": 0.085, "alpha": 0.96, "fps": 1.0, "amp": 3.6, "freq": 2.2, "phase": 1.3},
		{"type": "spark", "idx": 6, "base_x": 140.0,  "base_y": 645.0, "speed_x": 53.0, "speed_y": -16.0, "scale": 0.082, "alpha": 0.95, "fps": 1.0, "amp": 4.7, "freq": 2.4, "phase": 4.8},
		{"type": "spark", "idx": 3, "base_x": 172.0,  "base_y": 672.0, "speed_x": 42.0, "speed_y": -13.0, "scale": 0.075, "alpha": 0.92, "fps": 1.0, "amp": 3.7, "freq": 1.9, "phase": 0.5},
		{"type": "spark", "idx": 7, "base_x": 205.0,  "base_y": 655.0, "speed_x": 62.0, "speed_y": -19.0, "scale": 0.082, "alpha": 0.93, "fps": 1.0, "amp": 4.3, "freq": 2.7, "phase": 2.9},
		{"type": "spark", "idx": 1, "base_x": 50.0,   "base_y": 755.0, "speed_x": 49.0, "speed_y": -15.0, "scale": 0.086, "alpha": 0.95, "fps": 1.0, "amp": 4.0, "freq": 2.3, "phase": 5.4},
		{"type": "spark", "idx": 4, "base_x": 82.0,   "base_y": 782.0, "speed_x": 57.0, "speed_y": -18.0, "scale": 0.078, "alpha": 0.91, "fps": 1.0, "amp": 5.0, "freq": 2.6, "phase": 1.8},
		{"type": "spark", "idx": 2, "base_x": 245.0,  "base_y": 850.0, "speed_x": 46.0, "speed_y": -14.0, "scale": 0.080, "alpha": 0.96, "fps": 1.0, "amp": 3.8, "freq": 2.0, "phase": 3.3},
		{"type": "spark", "idx": 5, "base_x": 280.0,  "base_y": 878.0, "speed_x": 61.0, "speed_y": -19.0, "scale": 0.072, "alpha": 0.93, "fps": 1.0, "amp": 4.4, "freq": 2.8, "phase": 5.0},
		{"type": "spark", "idx": 6, "base_x": 100.0,  "base_y": 925.0, "speed_x": 52.0, "speed_y": -16.0, "scale": 0.082, "alpha": 0.92, "fps": 1.0, "amp": 4.2, "freq": 2.4, "phase": 1.1},
		{"type": "spark", "idx": 3, "base_x": 135.0,  "base_y": 952.0, "speed_x": 40.0, "speed_y": -12.0, "scale": 0.075, "alpha": 0.91, "fps": 1.0, "amp": 3.6, "freq": 1.8, "phase": 2.6},
		{"type": "spark", "idx": 0, "base_x": 168.0,  "base_y": 938.0, "speed_x": 55.0, "speed_y": -17.0, "scale": 0.085, "alpha": 0.95, "fps": 1.0, "amp": 4.8, "freq": 2.6, "phase": 4.2},
	]

	_zone6_fiery_sprites.clear()
	for cfg in fiery_configs:
		var frames: Array[Texture2D] = []
		if cfg["type"] == "gust":
			frames = gust_frames
		elif not spark_textures.is_empty():
			var idx := clampi(int(cfg.get("idx", 0)), 0, spark_textures.size() - 1)
			frames = [spark_textures[idx]]
		if frames.is_empty():
			continue

		var first_tex := frames[0]
		var sprite := TextureRect.new()
		sprite.name = "Fiery_%s_%d" % [cfg["type"], _zone6_fiery_sprites.size()]
		sprite.texture = first_tex
		sprite.mouse_filter = Control.MOUSE_FILTER_IGNORE
		sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		sprite.modulate = Color(1.0, 1.0, 1.0, float(cfg["alpha"]))
		sprite.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		sprite.stretch_mode = TextureRect.STRETCH_SCALE
		_zone6_fiery_container.add_child(sprite)

		var s: float = float(cfg["scale"])
		var display_w := float(first_tex.get_width()) * s
		var display_h := float(first_tex.get_height()) * s

		_zone6_fiery_sprites.append({
			"sprite": sprite,
			"frames": frames,
			"base_x": float(cfg["base_x"]),
			"base_y": float(cfg["base_y"]),
			"speed_x": float(cfg["speed_x"]),
			"speed_y": float(cfg["speed_y"]),
			"width": display_w,
			"height": display_h,
			"amp": float(cfg["amp"]),
			"freq": float(cfg["freq"]),
			"phase": float(cfg["phase"]),
			"fps": float(cfg["fps"]),
		})


func _refresh_stage_map() -> void:
	_map_dirty = false
	var has_sliced := ResourceLoader.exists("res://assets/world_map/sliced/normal_locked.png")
	var active_stage := clampi(Global.highest_unlocked_stage, 1, MAP_STAGES_COUNT)
	var found_active := false

	for index in range(_stage_buttons.size()):
		var stage := index + 1
		var button := _stage_buttons[index]
		var unlocked := Global.is_stage_unlocked(stage)
		var completed := bool(Global.completed_stages.get(stage, false))
		if unlocked and not completed and not found_active:
			active_stage = stage
			found_active = true
		button.disabled = false
		button.texture_normal = _stage_texture(stage, not unlocked)
		button.texture_hover = _stage_texture(stage, not unlocked)
		button.texture_pressed = _stage_texture(stage, not unlocked)
		button.texture_disabled = _stage_texture(stage, true)
		button.tooltip_text = _stage_description(stage, unlocked)
		var number_mask := button.get_node_or_null("StageNumberMask") as Panel
		if number_mask:
			number_mask.visible = not has_sliced
			if not has_sliced:
				var mask_style := number_mask.get_theme_stylebox("panel") as StyleBoxFlat
				mask_style.bg_color = _stage_number_fill(stage)
				var number_mask_size := number_mask.size
				number_mask.position = _stage_number_center(stage) * button.size - number_mask_size * 0.5
				var number_label := button.get_node("StageNumberMask/StageNumber") as Label
				number_label.add_theme_color_override("font_color", _stage_number_color(stage))
		var badge := button.get_node_or_null("StageScoreBadge") as PanelContainer
		if badge:
			var topic_lbl := badge.get_node_or_null("BadgeCol/StageTopicLabel") as Label
			var score_lbl := badge.get_node_or_null("BadgeCol/StageScoreLabel") as Label
			var topic_name: String = Curriculum.get_stage_display_topic(stage)
			var badge_style := StyleBoxFlat.new()
			badge_style.set_corner_radius_all(7)
			badge_style.content_margin_left = 6
			badge_style.content_margin_right = 6
			badge_style.content_margin_top = 2
			badge_style.content_margin_bottom = 3

			if not unlocked:
				badge_style.bg_color = Color("1A2420", 0.88)
				badge_style.border_color = Color("4A5A52")
				badge_style.set_border_width_all(1)
				if topic_lbl:
					topic_lbl.text = "🔒 %s" % topic_name
					topic_lbl.add_theme_color_override("font_color", Color("B2C0B8"))
				if score_lbl:
					score_lbl.text = ""
					score_lbl.visible = false
			elif completed:
				badge_style.bg_color = Color("13241D", 0.95)
				badge_style.border_color = AMBER_GOLD
				badge_style.set_border_width_all(2)
				badge_style.border_width_bottom = 3
				var best_score := int(Global.scores_by_stage.get(str(stage), 0))
				if topic_lbl:
					topic_lbl.text = topic_name
					topic_lbl.add_theme_color_override("font_color", WHITE)
				if score_lbl:
					score_lbl.text = "★ %s pts" % _format_score(best_score) if best_score > 0 else "✓ Cleared"
					score_lbl.add_theme_color_override("font_color", Color("FFE88A"))
					score_lbl.visible = true
			elif stage == active_stage:
				badge_style.bg_color = Color("13241D", 0.96)
				badge_style.border_color = Color("4DE6A8")
				badge_style.set_border_width_all(2)
				badge_style.border_width_bottom = 3
				if topic_lbl:
					topic_lbl.text = topic_name
					topic_lbl.add_theme_color_override("font_color", WHITE)
				if score_lbl:
					score_lbl.text = "▶ READY"
					score_lbl.add_theme_color_override("font_color", Color("6EE7B7"))
					score_lbl.add_theme_color_override("font_color", JADE)
					score_lbl.visible = true
			else:
				badge_style.bg_color = Color("FAF8F0", 0.94)
				badge_style.border_color = JADE_BORDER
				badge_style.set_border_width_all(1)
				badge_style.border_width_bottom = 2
				if topic_lbl:
					topic_lbl.text = topic_name
					topic_lbl.add_theme_color_override("font_color", CHARCOAL)
				if score_lbl:
					score_lbl.text = ""
					score_lbl.visible = false

			badge.add_theme_stylebox_override("panel", badge_style)
			badge.visible = true
	
	_update_stage_indicator(active_stage)
	_update_map_mini_hero(active_stage)
	_refresh_map_road_trail_states()
	_update_side_raid_button_state()


func _update_stage_indicator(stage: int) -> void:
	var node_layer := %StageNodes as Control
	if not is_instance_valid(node_layer) or stage < 1 or stage > _stage_buttons.size():
		return
	if is_instance_valid(_stage_indicator):
		_stage_indicator.queue_free()
		_stage_indicator = null
	if _stage_indicator_tween and _stage_indicator_tween.is_running():
		_stage_indicator_tween.kill()

	var target_btn := _stage_buttons[stage - 1]
	var is_boss := BOSS_STAGES.has(stage)
	var arrow_path := "res://assets/world_map/sliced/%s" % ("pointer_boss.png" if is_boss else "pointer_normal.png")
	if not ResourceLoader.exists(arrow_path):
		return

	_stage_indicator = Control.new()
	_stage_indicator.name = "ActiveStageIndicator"
	_stage_indicator.mouse_filter = Control.MOUSE_FILTER_IGNORE
	node_layer.add_child(_stage_indicator)

	# 1. Clean pulsing golden-jade target aura around the active node (no overlapping legacy placeholder avatar)
	var ring_glow := TextureRect.new()
	ring_glow.name = "SelectionRing"
	ring_glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ring_glow.texture = _get_or_create_map_glow_texture()
	ring_glow.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ring_glow.stretch_mode = TextureRect.STRETCH_SCALE
	var ring_size := Vector2(168.0, 168.0) if is_boss else Vector2(128.0, 128.0)
	ring_glow.size = ring_size
	ring_glow.position = target_btn.position + (target_btn.size - ring_size) * 0.5
	ring_glow.modulate = Color("FFD45C", 0.55) if is_boss else Color("4DE6A8", 0.50)
	var ring_mat := CanvasItemMaterial.new()
	ring_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	ring_glow.material = ring_mat
	_stage_indicator.add_child(ring_glow)

	var ring_pulse := ring_glow.create_tween().set_loops().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	ring_pulse.tween_property(ring_glow, "modulate:a", 0.85, 0.75)
	ring_pulse.tween_property(ring_glow, "modulate:a", 0.35, 0.75)

	# 2. Hovering arrow pointer on top
	var arrow := TextureRect.new()
	arrow.name = "PointerArrow"
	arrow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	arrow.texture = load(arrow_path) as Texture2D
	arrow.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	arrow.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	var arrow_size := Vector2(28, 36)
	arrow.size = arrow_size
	arrow.position = Vector2(target_btn.position.x + (target_btn.size.x - arrow_size.x) * 0.5, target_btn.position.y - 40)
	_stage_indicator.add_child(arrow)

	# 3. Smooth floating bobbing animation
	_stage_indicator_tween = create_tween().set_loops().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	var base_y := arrow.position.y
	_stage_indicator_tween.tween_property(arrow, "position:y", base_y - 6.0, 0.6)
	_stage_indicator_tween.tween_property(arrow, "position:y", base_y + 1.0, 0.6)


func _on_stage_node_pressed(stage: int) -> void:
	if not Global.is_stage_unlocked(stage):
		_play_locked_shake(stage)
		return
	_current_displayed_stage = stage
	_on_play_stage_pressed()


func _play_locked_shake(stage: int) -> void:
	if stage < 1 or stage > _stage_buttons.size():
		return
	var button := _stage_buttons[stage - 1]
	var previous: Variant = _stage_button_tweens.get(button)
	if previous is Tween and previous.is_running():
		previous.kill()
	var tween := button.create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_stage_button_tweens[button] = tween
	var orig_x := button.position.x
	var d := 6.0
	var dur := 0.04
	tween.tween_property(button, "position:x", orig_x - d, dur)
	tween.tween_property(button, "position:x", orig_x + d, dur)
	tween.tween_property(button, "position:x", orig_x - d * 0.5, dur)
	tween.tween_property(button, "position:x", orig_x + d * 0.5, dur)
	tween.tween_property(button, "position:x", orig_x, dur)
	tween.parallel().tween_property(button, "modulate", Color("FF7A7A"), dur * 2.0)
	tween.chain().tween_property(button, "modulate", Color.WHITE, dur * 3.0)


func _format_score(value: int) -> String:
	var digits := str(maxi(value, 0))
	var groups: Array[String] = []
	while digits.length() > 3:
		groups.push_front(digits.substr(digits.length() - 3, 3))
		digits = digits.substr(0, digits.length() - 3)
	groups.push_front(digits)
	return ",".join(groups)


## Formats a clear time as m:ss.s (for example 2:41.5). Returns "—" when no time was recorded.
func _format_clear_time(seconds: float) -> String:
	if seconds <= 0.0:
		return "—"
	var whole_minutes := floori(seconds / 60.0)
	var rest := seconds - float(whole_minutes * 60)
	return "%d:%04.1f" % [whole_minutes, rest]


func _scroll_to_current_stage() -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	var play_scroll := %PlayScroll as ScrollContainer
	if not is_instance_valid(play_scroll):
		return
	if _saved_map_scroll_v >= 0:
		play_scroll.scroll_vertical = _saved_map_scroll_v
		_saved_map_scroll_v = -1
		_return_stage_focus = -1
		_update_world_nav_highlight()
		return
	var target_stage := _return_stage_focus if _return_stage_focus >= 1 else Global.highest_unlocked_stage
	_return_stage_focus = -1
	var first_uncompleted := clampi(target_stage, 1, MAP_STAGES_COUNT)
	var scale_factor := (%MapContent as Control).size.x / MAP_ART_WIDTH
	var stage_y := MAP_STAGE_POSITIONS[first_uncompleted - 1].y * scale_factor
	play_scroll.scroll_vertical = maxi(0, int(stage_y - play_scroll.size.y * 0.5))
	_update_world_nav_highlight()


func _build_world_nav_rail() -> void:
	if not is_instance_valid(_floating_hud) or is_instance_valid(_world_nav_rail):
		return
	_world_nav_rail = PanelContainer.new()
	_world_nav_rail.name = "WorldNavRail"
	_world_nav_rail.anchor_left = 1.0
	_world_nav_rail.anchor_right = 1.0
	_world_nav_rail.anchor_top = 0.5
	_world_nav_rail.anchor_bottom = 0.5
	_world_nav_rail.offset_left = -74.0
	_world_nav_rail.offset_right = -10.0
	_world_nav_rail.offset_top = -220.0
	_world_nav_rail.offset_bottom = 175.0
	_world_nav_rail.mouse_filter = Control.MOUSE_FILTER_STOP

	var rail_style := StyleBoxFlat.new()
	rail_style.bg_color = Color("13241D", 0.88)
	rail_style.border_color = AMBER_GOLD
	rail_style.set_border_width_all(2)
	rail_style.border_width_bottom = 4
	rail_style.set_corner_radius_all(14)
	rail_style.content_margin_left = 6
	rail_style.content_margin_right = 6
	rail_style.content_margin_top = 8
	rail_style.content_margin_bottom = 8
	rail_style.shadow_color = Color(0, 0, 0, 0.35)
	rail_style.shadow_size = 6
	_world_nav_rail.add_theme_stylebox_override("panel", rail_style)
	_floating_hud.add_child(_world_nav_rail)

	var outer_vbox := VBoxContainer.new()
	outer_vbox.add_theme_constant_override("separation", 6)
	outer_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	outer_vbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_world_nav_rail.add_child(outer_vbox)

	var rail_title := Label.new()
	rail_title.text = "WORLD"
	rail_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rail_title.add_theme_font_size_override("font_size", 12)
	rail_title.add_theme_color_override("font_color", Color("FFD966"))
	outer_vbox.add_child(rail_title)

	var scroll := ScrollContainer.new()
	scroll.name = "WorldNavScroll"
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	scroll.clip_contents = true
	outer_vbox.add_child(scroll)

	var btn_col := VBoxContainer.new()
	btn_col.name = "WorldButtonsCol"
	btn_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_col.add_theme_constant_override("separation", 6)
	scroll.add_child(btn_col)

	var worlds: Array[Dictionary] = [
		{"world": 6, "label": "W6", "sub": "Castle", "color": Color("C23B3B")},
		{"world": 5, "label": "W5", "sub": "Snow", "color": Color("4B88B8")},
		{"world": 4, "label": "W4", "sub": "Town", "color": Color("9C64A6")},
		{"world": 3, "label": "W3", "sub": "Beach", "color": Color("D4922A")},
		{"world": 2, "label": "W2", "sub": "Autumn", "color": Color("D95A2B")},
		{"world": 1, "label": "W1", "sub": "Meadow", "color": Color("26855F")},
	]
	_world_nav_buttons.clear()
	for w in worlds:
		var w_num := int(w["world"])
		var btn := Button.new()
		btn.name = "World%dJumpBtn" % w_num
		btn.custom_minimum_size = Vector2(48, 48)
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.focus_mode = Control.FOCUS_NONE
		btn.text = "%s\n%s" % [String(w["label"]), String(w["sub"])]
		btn.set_meta("world_num", w_num)
		btn.set_meta("world_color", w["color"])
		btn.add_theme_font_size_override("font_size", 14)
		btn.pressed.connect(_scroll_to_world.bind(w_num))
		btn_col.add_child(btn)
		_world_nav_buttons.append(btn)

	var play_scroll := %PlayScroll as ScrollContainer
	if is_instance_valid(play_scroll) and is_instance_valid(play_scroll.get_v_scroll_bar()):
		var vbar := play_scroll.get_v_scroll_bar()
		if not vbar.value_changed.is_connected(_on_map_scroll_changed):
			vbar.value_changed.connect(_on_map_scroll_changed)
	_update_world_nav_highlight()


func _scroll_to_world(world_num: int) -> void:
	var play_scroll := %PlayScroll as ScrollContainer
	var map_content := %MapContent as Control
	if not is_instance_valid(play_scroll) or not is_instance_valid(map_content) or map_content.size.x <= 0.0:
		return
	AudioManager.play_ui_click()
	var world_center_y := {
		1: 5520.0,
		2: 4500.0,
		3: 3500.0,
		4: 2500.0,
		5: 1500.0,
		6: 500.0,
	}
	var scale_factor := map_content.size.x / MAP_ART_WIDTH
	var target_map_y := float(world_center_y.get(world_num, 5520.0)) * scale_factor
	var max_scroll := maxi(0, int(map_content.size.y - play_scroll.size.y))
	var target_scroll := clampi(int(target_map_y - play_scroll.size.y * 0.5), 0, max_scroll)
	if _world_nav_tween and _world_nav_tween.is_running():
		_world_nav_tween.kill()
	_world_nav_tween = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_world_nav_tween.tween_property(play_scroll, "scroll_vertical", target_scroll, 0.36)
	_world_nav_tween.tween_callback(_update_world_nav_highlight)


func _on_map_scroll_changed(_val: float) -> void:
	_update_world_nav_highlight()


func _update_world_nav_highlight() -> void:
	if _world_nav_buttons.is_empty():
		return
	var play_scroll := %PlayScroll as ScrollContainer
	var map_content := %MapContent as Control
	var active_world := 1
	if is_instance_valid(play_scroll) and is_instance_valid(map_content) and map_content.size.x > 0.0:
		var scale_factor := map_content.size.x / MAP_ART_WIDTH
		var center_y := (float(play_scroll.scroll_vertical) + play_scroll.size.y * 0.5) / maxf(0.01, scale_factor)
		if center_y < 1000.0:
			active_world = 6
		elif center_y < 2000.0:
			active_world = 5
		elif center_y < 3000.0:
			active_world = 4
		elif center_y < 4000.0:
			active_world = 3
		elif center_y < 5000.0:
			active_world = 2
		else:
			active_world = 1

	for btn in _world_nav_buttons:
		if not is_instance_valid(btn):
			continue
		var w_num := int(btn.get_meta("world_num", 1))
		var w_col: Color = btn.get_meta("world_color", JADE)
		var is_active := (w_num == active_world)
		var st := StyleBoxFlat.new()
		st.bg_color = w_col if is_active else Color("22332B")
		st.border_color = AMBER_GOLD if is_active else Color("3B5046")
		st.set_border_width_all(2 if is_active else 1)
		st.border_width_bottom = 3 if is_active else 2
		st.set_corner_radius_all(8)
		st.content_margin_left = 2
		st.content_margin_right = 2
		st.content_margin_top = 4
		st.content_margin_bottom = 4
		btn.add_theme_stylebox_override("normal", st)
		btn.add_theme_stylebox_override("hover", st)
		btn.add_theme_stylebox_override("pressed", st)
		btn.add_theme_color_override("font_color", WHITE if is_active else Color("B8C9C0"))
		btn.add_theme_color_override("font_hover_color", WHITE)
		btn.add_theme_color_override("font_pressed_color", WHITE)


func _setup_side_raid_button() -> void:
	if not is_instance_valid(_floating_hud) or is_instance_valid(_raid_boss_side_card):
		return

	_raid_boss_side_card = PanelContainer.new()
	_raid_boss_side_card.name = "RaidBossSideCard"
	_raid_boss_side_card.anchor_left = 0.0
	_raid_boss_side_card.anchor_top = 0.0
	var top_safe := _get_top_safe_margin()
	_raid_boss_side_card.offset_left = 18.0
	_raid_boss_side_card.offset_top = top_safe + 114.0
	_raid_boss_side_card.custom_minimum_size = Vector2(118, 118)
	_raid_boss_side_card.pivot_offset = Vector2(59, 59)
	_raid_boss_side_card.clip_contents = false

	# Transparent circular halo backdrop so the ornate circular medallion PNG shines cleanly
	var card_style := StyleBoxFlat.new()
	card_style.bg_color = Color(0.0, 0.0, 0.0, 0.0)
	card_style.set_corner_radius_all(59)
	card_style.shadow_color = Color("E5A823", 0.35)
	card_style.shadow_size = 10
	card_style.shadow_offset = Vector2(0, 2)
	card_style.content_margin_left = 0
	card_style.content_margin_right = 0
	card_style.content_margin_top = 0
	card_style.content_margin_bottom = 0
	_raid_boss_side_card.add_theme_stylebox_override("panel", card_style)
	_floating_hud.add_child(_raid_boss_side_card)

	var icon_host := Control.new()
	icon_host.name = "RaidIconHost"
	icon_host.custom_minimum_size = Vector2(118, 118)
	icon_host.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	icon_host.size_flags_vertical = Control.SIZE_EXPAND_FILL
	icon_host.clip_contents = false
	_raid_boss_side_card.add_child(icon_host)

	var raid_img := TextureRect.new()
	raid_img.name = "RaidIconTexture"
	raid_img.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	raid_img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	raid_img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	raid_img.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	raid_img.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if ResourceLoader.exists("res://assets/ui/icon_raid.png"):
		raid_img.texture = load("res://assets/ui/icon_raid.png") as Texture2D
	icon_host.add_child(raid_img)

	# Compact circular-friendly status pill tucked neatly at the bottom rim of the medallion
	var badge_pill := PanelContainer.new()
	badge_pill.name = "RaidStatusBadge"
	badge_pill.anchor_left = 0.5
	badge_pill.anchor_right = 0.5
	badge_pill.anchor_top = 1.0
	badge_pill.anchor_bottom = 1.0
	badge_pill.offset_left = -40.0
	badge_pill.offset_right = 40.0
	badge_pill.offset_top = -14.0
	badge_pill.offset_bottom = 8.0
	badge_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var badge_sb := StyleBoxFlat.new()
	badge_sb.bg_color = Color("101C16", 0.94)
	badge_sb.border_color = AMBER_GOLD
	badge_sb.set_border_width_all(2)
	badge_sb.set_corner_radius_all(10)
	badge_sb.content_margin_left = 6
	badge_sb.content_margin_right = 6
	badge_sb.content_margin_top = 1
	badge_sb.content_margin_bottom = 1
	badge_pill.add_theme_stylebox_override("panel", badge_sb)
	icon_host.add_child(badge_pill)

	_raid_boss_side_badge = Label.new()
	_raid_boss_side_badge.name = "RaidStatusLabel"
	_raid_boss_side_badge.text = "OPEN"
	_raid_boss_side_badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_raid_boss_side_badge.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_raid_boss_side_badge.add_theme_font_override("font", FONT_PIXEL_BOLD)
	_raid_boss_side_badge.add_theme_font_size_override("font_size", 11)
	_raid_boss_side_badge.add_theme_color_override("font_color", Color("FFD966"))
	_raid_boss_side_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge_pill.add_child(_raid_boss_side_badge)

	_raid_boss_side_btn = Button.new()
	_raid_boss_side_btn.name = "RaidSideBtn"
	_raid_boss_side_btn.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_raid_boss_side_btn.flat = true
	_raid_boss_side_btn.focus_mode = Control.FOCUS_NONE
	_raid_boss_side_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var empty_sb := StyleBoxEmpty.new()
	var hover_sb := StyleBoxFlat.new()
	hover_sb.bg_color = Color(1.0, 0.92, 0.65, 0.16)
	hover_sb.set_corner_radius_all(59)
	var press_sb := StyleBoxFlat.new()
	press_sb.bg_color = Color(0.0, 0.0, 0.0, 0.22)
	press_sb.set_corner_radius_all(59)
	_raid_boss_side_btn.add_theme_stylebox_override("normal", empty_sb)
	_raid_boss_side_btn.add_theme_stylebox_override("hover", hover_sb)
	_raid_boss_side_btn.add_theme_stylebox_override("pressed", press_sb)
	_raid_boss_side_btn.add_theme_stylebox_override("focus", empty_sb)
	_raid_boss_side_btn.pressed.connect(_on_raid_boss_side_pressed)
	icon_host.add_child(_raid_boss_side_btn)
	_update_side_raid_button_state()


func _update_side_raid_button_state() -> void:
	if not is_instance_valid(_raid_boss_side_badge):
		return
	var raid_unlocked := Global.is_stage_unlocked(21)
	var raid_cleared := bool(Global.completed_stages.get(21, false))
	if raid_cleared:
		_raid_boss_side_badge.text = "★ CLEAR"
		_raid_boss_side_badge.add_theme_color_override("font_color", Color("7CE8A8"))
	elif raid_unlocked:
		_raid_boss_side_badge.text = "▶ READY"
		_raid_boss_side_badge.add_theme_color_override("font_color", Color("FFD966"))
	else:
		_raid_boss_side_badge.text = "🔒 LOCK"
		_raid_boss_side_badge.add_theme_color_override("font_color", Color("C2C9C4"))


func _on_raid_boss_side_pressed() -> void:
	AudioManager.play_ui_click()
	_pulse_side_raid_button(false)
	if _auto_demo_active:
		_launch_raid_boss(21)
		return
	_open_raid_boss_modal()


func _launch_raid_boss(stage_num: int) -> void:
	if not Global.is_stage_unlocked(stage_num):
		return
	_close_raid_boss_modal()
	_current_displayed_stage = stage_num
	_on_play_stage_pressed()


func _close_raid_boss_modal() -> void:
	if is_instance_valid(_raid_modal_overlay):
		_raid_modal_overlay.visible = false


func _open_raid_boss_modal() -> void:
	if not is_instance_valid(_raid_modal_overlay):
		_raid_modal_overlay = Control.new()
		_raid_modal_overlay.name = "RaidBossModalOverlay"
		_raid_modal_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_raid_modal_overlay.z_index = 48
		%AppShell.add_child(_raid_modal_overlay)

		var dimmer := ColorRect.new()
		dimmer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		dimmer.color = Color(0.05, 0.09, 0.07, 0.80)
		dimmer.mouse_filter = Control.MOUSE_FILTER_STOP
		dimmer.gui_input.connect(func(ev: InputEvent):
			if (ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT) or (ev is InputEventScreenTouch and ev.pressed):
				_close_raid_boss_modal()
		)
		_raid_modal_overlay.add_child(dimmer)

		var modal_margin := MarginContainer.new()
		modal_margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		modal_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var top_safe := int(_get_top_safe_margin())
		modal_margin.add_theme_constant_override("margin_left", 22)
		modal_margin.add_theme_constant_override("margin_right", 22)
		modal_margin.add_theme_constant_override("margin_top", top_safe + 36)
		modal_margin.add_theme_constant_override("margin_bottom", 174)
		_raid_modal_overlay.add_child(modal_margin)

		var modal_card := PanelContainer.new()
		modal_card.name = "RaidModalCard"
		modal_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		modal_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
		modal_card.mouse_filter = Control.MOUSE_FILTER_STOP
		modal_card.clip_contents = true
		modal_card.add_theme_stylebox_override("panel", _pixel_card_style(PARCHMENT_CARD, AMBER_GOLD, JADE_SHADOW))
		modal_margin.add_child(modal_card)

		var inner := MarginContainer.new()
		inner.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		inner.size_flags_vertical = Control.SIZE_EXPAND_FILL
		inner.add_theme_constant_override("margin_left", 16)
		inner.add_theme_constant_override("margin_right", 16)
		inner.add_theme_constant_override("margin_top", 14)
		inner.add_theme_constant_override("margin_bottom", 14)
		modal_card.add_child(inner)

		var root_col := VBoxContainer.new()
		root_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		root_col.size_flags_vertical = Control.SIZE_EXPAND_FILL
		root_col.add_theme_constant_override("separation", 10)
		inner.add_child(root_col)

		# Header row with Title + Close button
		var hdr_row := HBoxContainer.new()
		hdr_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hdr_row.alignment = BoxContainer.ALIGNMENT_CENTER
		hdr_row.add_theme_constant_override("separation", 8)
		root_col.add_child(hdr_row)

		var title_col := VBoxContainer.new()
		title_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		title_col.add_theme_constant_override("separation", 2)
		hdr_row.add_child(title_col)

		var hdr_title := Label.new()
		hdr_title.text = "⚔ RAID SANCTUM"
		hdr_title.add_theme_font_override("font", FONT_PIXEL_BOLD)
		hdr_title.add_theme_font_size_override("font_size", 26)
		hdr_title.add_theme_color_override("font_color", JADE_DARK)
		title_col.add_child(hdr_title)

		var hdr_sub := Label.new()
		hdr_sub.text = "Challenge unlocked Raid Bosses & track your mastery"
		hdr_sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		hdr_sub.add_theme_font_size_override("font_size", 15)
		hdr_sub.add_theme_color_override("font_color", MUTED)
		title_col.add_child(hdr_sub)

		var close_btn := Button.new()
		close_btn.text = "✕"
		close_btn.focus_mode = Control.FOCUS_NONE
		_apply_pixel_button_theme(close_btn, CRIMSON, CRIMSON_SHADOW, JADE_SHADOW, 18, WHITE, Vector2(46, 46))
		close_btn.pressed.connect(_close_raid_boss_modal)
		hdr_row.add_child(close_btn)

		var sep := ColorRect.new()
		sep.custom_minimum_size = Vector2(0, 2)
		sep.color = Color("D5C9A8")
		root_col.add_child(sep)

		_raid_modal_scroll = ScrollContainer.new()
		_raid_modal_scroll.name = "RaidModalScroll"
		_raid_modal_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_raid_modal_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
		_raid_modal_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		_raid_modal_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
		_raid_modal_scroll.clip_contents = true
		root_col.add_child(_raid_modal_scroll)

		_raid_modal_list = VBoxContainer.new()
		_raid_modal_list.name = "RaidModalList"
		_raid_modal_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_raid_modal_list.mouse_filter = Control.MOUSE_FILTER_PASS
		_raid_modal_list.add_theme_constant_override("separation", 14)
		_raid_modal_scroll.add_child(_raid_modal_list)

	_refresh_raid_modal_cards()
	_raid_modal_overlay.visible = true


func _refresh_raid_modal_cards() -> void:
	if not is_instance_valid(_raid_modal_list):
		return
	for ch in _raid_modal_list.get_children():
		_raid_modal_list.remove_child(ch)
		ch.queue_free()

	var raid_bosses: Array[Dictionary] = [
		{
			"id": "celestial_sovereign",
			"stage": 21,
			"name": "CELESTIAL SOVEREIGN",
			"subtitle": "150 HP · Endgame Raid · All 6 Realms Vocabulary",
			"portrait": "res://assets/characters/sovereign_dragon/portrait.png",
			"unlock_req": "Clear Stage 20 (Red Dragon) to unlock",
		}
	]

	for boss in raid_bosses:
		var boss_id := String(boss["id"])
		var stage_num := int(boss["stage"])
		var unlocked := Global.is_stage_unlocked(stage_num)
		var stats := Global.get_raid_boss_stats(boss_id)
		var highest_pts := int(stats.get("highest_pts", 0))
		var times_beaten := int(stats.get("times_beaten", 0))
		var powerups_used := int(stats.get("powerups_used", 0))
		var correct_ans := int(stats.get("correct_answers", 0))
		var total_ans := int(stats.get("total_answers", 0))
		var acc_pct := int(round((float(correct_ans) / float(total_ans)) * 100.0)) if total_ans > 0 else 0

		var outer_card := PanelContainer.new()
		outer_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		outer_card.mouse_filter = Control.MOUSE_FILTER_PASS
		outer_card.add_theme_stylebox_override("panel", PIXEL_STYLE.panel(WHITE if unlocked else Color("ECE8DC"), AMBER_GOLD if unlocked else Color("9E9276"), 4, 14, 14))
		_raid_modal_list.add_child(outer_card)

		var card_col := VBoxContainer.new()
		card_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card_col.mouse_filter = Control.MOUSE_FILTER_PASS
		card_col.add_theme_constant_override("separation", 12)
		outer_card.add_child(card_col)

		# 1. Boss Namecard Banner
		var namecard := PanelContainer.new()
		namecard.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		namecard.mouse_filter = Control.MOUSE_FILTER_PASS
		namecard.add_theme_stylebox_override("panel", PIXEL_STYLE.panel(Color("14231C") if unlocked else Color("28332E"), AMBER_GOLD if unlocked else Color("7A857F"), 3, 14, 12))
		card_col.add_child(namecard)

		var nc_row := HBoxContainer.new()
		nc_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		nc_row.alignment = BoxContainer.ALIGNMENT_CENTER
		nc_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		nc_row.add_theme_constant_override("separation", 14)
		namecard.add_child(nc_row)

		var port_frame := PanelContainer.new()
		port_frame.custom_minimum_size = Vector2(82, 82)
		port_frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		port_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
		port_frame.clip_contents = true
		var p_sb := StyleBoxFlat.new()
		p_sb.bg_color = Color("0B1511")
		p_sb.border_color = AMBER_GOLD if unlocked else Color("7A857F")
		p_sb.set_border_width_all(3)
		p_sb.set_corner_radius_all(41)
		port_frame.add_theme_stylebox_override("panel", p_sb)
		nc_row.add_child(port_frame)

		var port_img := TextureRect.new()
		port_img.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		port_img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		port_img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		port_img.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		port_img.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var p_path := String(boss["portrait"])
		if ResourceLoader.exists(p_path):
			port_img.texture = load(p_path) as Texture2D
		if not unlocked:
			port_img.modulate = Color(0.55, 0.58, 0.56, 0.9)
		port_frame.add_child(port_img)

		var nc_info := VBoxContainer.new()
		nc_info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		nc_info.mouse_filter = Control.MOUSE_FILTER_IGNORE
		nc_info.add_theme_constant_override("separation", 4)
		nc_row.add_child(nc_info)

		var b_name := Label.new()
		b_name.text = String(boss["name"])
		b_name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b_name.add_theme_font_override("font", FONT_PIXEL_BOLD)
		b_name.add_theme_font_size_override("font_size", 22)
		b_name.add_theme_color_override("font_color", Color("FFD966") if unlocked else Color("C8D0CC"))
		b_name.mouse_filter = Control.MOUSE_FILTER_IGNORE
		nc_info.add_child(b_name)

		var b_sub := Label.new()
		b_sub.text = String(boss["subtitle"])
		b_sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b_sub.add_theme_font_size_override("font_size", 14)
		b_sub.add_theme_color_override("font_color", Color("C2D6CC"))
		b_sub.mouse_filter = Control.MOUSE_FILTER_IGNORE
		nc_info.add_child(b_sub)

		var status_lbl := Label.new()
		if not unlocked:
			status_lbl.text = "🔒 LOCKED · %s" % String(boss["unlock_req"])
			status_lbl.add_theme_color_override("font_color", Color("FFB4A2"))
		elif times_beaten > 0:
			status_lbl.text = "★ AVAILABLE · CONQUERED %dx" % times_beaten
			status_lbl.add_theme_color_override("font_color", Color("7CE8A8"))
		else:
			status_lbl.text = "⚡ UNLOCKED · READY TO CHALLENGE"
			status_lbl.add_theme_color_override("font_color", Color("FFD966"))
		status_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		status_lbl.add_theme_font_size_override("font_size", 14)
		status_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		nc_info.add_child(status_lbl)

		# 2. Boss Statistics Grid below the Namecard
		var stats_grid := GridContainer.new()
		stats_grid.columns = 2
		stats_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		stats_grid.mouse_filter = Control.MOUSE_FILTER_PASS
		stats_grid.add_theme_constant_override("h_separation", 10)
		stats_grid.add_theme_constant_override("v_separation", 10)
		card_col.add_child(stats_grid)

		var stat_items: Array[Dictionary] = [
			{"label": "Highest PTS", "val": "%s pts" % _format_score(highest_pts) if highest_pts > 0 else "—", "color": JADE_DARK},
			{"label": "Times Beaten", "val": str(times_beaten), "color": Color("B57600")},
			{"label": "Power-Ups Used", "val": str(powerups_used), "color": Color("5C3D99")},
			{"label": "Correct & Accuracy", "val": "%d (%d%%)" % [correct_ans, acc_pct] if total_ans > 0 else "0 (—)", "color": JADE},
		]
		for st_item in stat_items:
			var tile := PanelContainer.new()
			tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			tile.mouse_filter = Control.MOUSE_FILTER_PASS
			tile.add_theme_stylebox_override("panel", _panel_style(PARCHMENT_CARD, Color("D7D1BF"), 10))
			stats_grid.add_child(tile)

			var t_col := VBoxContainer.new()
			t_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			t_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
			t_col.add_theme_constant_override("separation", 2)
			tile.add_child(t_col)

			var lbl_top := Label.new()
			lbl_top.text = String(st_item["label"])
			lbl_top.add_theme_font_size_override("font_size", 14)
			lbl_top.add_theme_color_override("font_color", MUTED)
			lbl_top.mouse_filter = Control.MOUSE_FILTER_IGNORE
			t_col.add_child(lbl_top)

			var lbl_val := Label.new()
			lbl_val.text = String(st_item["val"])
			lbl_val.add_theme_font_override("font", FONT_PIXEL_BOLD)
			lbl_val.add_theme_font_size_override("font_size", 20)
			lbl_val.add_theme_color_override("font_color", st_item["color"] as Color)
			lbl_val.mouse_filter = Control.MOUSE_FILTER_IGNORE
			t_col.add_child(lbl_val)

		# 3. Play / Challenge Boss Button
		var fight_btn := Button.new()
		fight_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		fight_btn.focus_mode = Control.FOCUS_NONE
		if unlocked:
			fight_btn.text = "⚔ FIGHT %s" % String(boss["name"])
			_apply_pixel_button_theme(fight_btn, AMBER_GOLD, AMBER_SHADOW, JADE_SHADOW, 18, CHARCOAL, Vector2(0, 56))
			fight_btn.pressed.connect(_launch_raid_boss.bind(stage_num))
		else:
			fight_btn.text = "🔒 CLEAR STAGE 20 TO UNLOCK"
			fight_btn.disabled = true
			_apply_pixel_button_theme(fight_btn, BAMBOO, BAMBOO_SHADOW, JADE_SHADOW, 16, MUTED, Vector2(0, 52))
		card_col.add_child(fight_btn)


func _pulse_side_raid_button(is_locked_shake: bool = false) -> void:
	if not is_instance_valid(_raid_boss_side_card):
		return
	var tw: Tween = _raid_boss_side_card.create_tween()
	_raid_boss_side_tween = tw
	if is_locked_shake:
		AudioManager.play_ui_click()
		var orig_x := _raid_boss_side_card.offset_left
		var d := 5.0
		var dur := 0.04
		tw.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		tw.tween_property(_raid_boss_side_card, "offset_left", orig_x - d, dur)
		tw.tween_property(_raid_boss_side_card, "offset_left", orig_x + d, dur)
		tw.tween_property(_raid_boss_side_card, "offset_left", orig_x - d * 0.5, dur)
		tw.tween_property(_raid_boss_side_card, "offset_left", orig_x + d * 0.5, dur)
		tw.tween_property(_raid_boss_side_card, "offset_left", orig_x, dur)
		tw.parallel().tween_property(_raid_boss_side_card, "modulate", Color("FF7A7A"), dur * 2.0)
		tw.tween_property(_raid_boss_side_card, "modulate", Color.WHITE, dur * 3.0)
	else:
		tw.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(_raid_boss_side_card, "scale", Vector2(1.08, 1.08), 0.12)
		tw.tween_property(_raid_boss_side_card, "scale", Vector2.ONE, 0.14)


func _stage_description(stage: int, unlocked: bool) -> String:
	if not unlocked:
		return "Stage %d · Locked. Clear Stage %d to unlock." % [stage, stage - 1]
	if not Curriculum.has_stage_content(stage):
		return "Stage %d · Vocabulary data unavailable." % stage
	if bool(Global.completed_stages.get(stage, false)):
		return "Stage %d · Completed. Tap to replay." % stage
	return "Stage %d · Tap to learn vocabulary or enter the battle." % stage


func _on_play_stage_pressed() -> void:
	if not Global.is_stage_unlocked(_current_displayed_stage):
		return
	_pending_stage_choice = _current_displayed_stage
	_pending_stage_vocabulary = Curriculum.get_vocabulary_for_stage(_pending_stage_choice)
	var category_names := PackedStringArray()
	for category in Curriculum.get_categories_for_stage(_pending_stage_choice):
		category_names.append(category)
	print("Stage %d selected; loaded %d vocabulary entries from categories: %s" % [
		_pending_stage_choice,
		_pending_stage_vocabulary.size(),
	", ".join(category_names)
	])
	var is_boss := Curriculum.is_boss_stage(_pending_stage_choice)
	if is_boss:
		%StageChoiceTitle.text = "Stage %d — BOSS BATTLE" % _pending_stage_choice
	else:
		%StageChoiceTitle.text = "Stage %d — Choose how to begin" % _pending_stage_choice
	var available := _pending_stage_vocabulary.size() >= 4
	%LearnVocabularyButton.disabled = not available
	%LearnVocabularyButton.text = "Optional: Review Words" if is_boss else ("Learn Vocabulary" if available else "Vocabulary Unavailable")
	%ModalPlayStageButton.disabled = not available
	%ModalPlayStageButton.text = "Challenge Boss Now" if is_boss else ("Play Stage" if available else "Vocabulary Unavailable")
	%ModalPlayStageButton.icon = _load_ui_icon("icon_boss_crown") if is_boss else _load_ui_icon("stat_stages")
	%ModalPlayStageButton.expand_icon = true
	var data_error := Curriculum.get_load_error()
	if data_error.is_empty() and not available:
		data_error = "This stage's assigned categories do not contain enough complete vocabulary."
	if is_boss:
		%StageNoticeLabel.text = "Guardian Boss Battle: Tests vocabulary from all preceding realm stages! You can challenge the boss directly or review words first."
		%StageNoticeLabel.visible = true
	else:
		%StageNoticeLabel.text = "Important Notice: It is highly recommended to learn the vocabulary words first before playing!" if available else data_error
		%StageNoticeLabel.visible = not Global.has_played_stage(_pending_stage_choice) or not available
	# Sequence cleanly: show Master Lao's Boss intro BEFORE opening the Stage Choice modal (never both at once!)
	if is_boss and not Global.has_seen_tutorial("boss_intro"):
		%StageChoicePrompt.visible = false
		_pending_stage_choice_after_tutorial = true
		_tutorial_guide.call("show_tutorial", "boss_intro", [
			{
				"pose": "staff",
				"title": "Realm Guardian Boss!",
				"body": "A powerful guardian blocks the path! Boss battles test the vocabulary you mastered in the preceding stages. You may enter the fray immediately or review at the Campfire first.",
				"cta": "Prepare for Battle!",
			}
		])
	else:
		_pending_stage_choice_after_tutorial = false
		%StageChoicePrompt.visible = true


func _on_learn_vocabulary_pressed() -> void:
	_close_stage_choice()
	_open_campfire(_pending_stage_choice, _pending_stage_vocabulary)


func _on_modal_play_stage_pressed() -> void:
	_close_stage_choice()
	_open_equip_modal(_pending_stage_choice, _pending_stage_vocabulary)


func _close_stage_choice() -> void:
	%StageChoicePrompt.visible = false


func _open_campfire(stage_level: int, stage_vocabulary: Array[Dictionary]) -> void:
	if has_node("%PlayScroll"):
		_saved_map_scroll_v = (%PlayScroll as ScrollContainer).scroll_vertical
	_return_stage_focus = stage_level
	_app_shell.visible = false
	_campfire_panel.visible = true
	AudioManager.play_campfire_bgm()
	_campfire_panel.start_learning(stage_level, stage_vocabulary)


func _start_battle(stage_level: int, stage_vocabulary: Array[Dictionary] = []) -> void:
	if stage_vocabulary.is_empty():
		stage_vocabulary = Curriculum.get_vocabulary_for_stage(stage_level)
	if not Global.is_stage_unlocked(stage_level) or stage_vocabulary.size() < 4:
		return
	if has_node("%PlayScroll") and _saved_map_scroll_v < 0:
		_saved_map_scroll_v = (%PlayScroll as ScrollContainer).scroll_vertical
	_return_stage_focus = stage_level
	Global.mark_stage_played(stage_level)
	_app_shell.visible = false
	_battle_panel.visible = true
	AudioManager.play_battle_bgm(Curriculum.is_boss_stage(stage_level))
	_battle_panel.start_stage(stage_level, stage_vocabulary)


func _on_campfire_battle_requested(stage_level: int) -> void:
	_release_campfire_controls()
	_campfire_panel.visible = false
	AudioManager.play_menu_bgm()
	_open_equip_modal(stage_level, _pending_stage_vocabulary)


func _on_campfire_return_requested() -> void:
	_codex_dirty = true
	_release_campfire_controls()
	_campfire_panel.visible = false
	_app_shell.visible = true
	AudioManager.play_menu_bgm()
	show_app_tab(AppTab.PLAY, true)


func _release_campfire_controls() -> void:
	for action_name in ["ui_up", "ui_down", "ui_left", "ui_right"]:
		Input.action_release(action_name)


func _on_battle_return_requested() -> void:
	_codex_dirty = true
	_map_dirty = true
	_battle_panel.visible = false
	_app_shell.visible = true
	AudioManager.restore_bgm()
	AudioManager.stop_loop_sfx(0.15)
	AudioManager.play_menu_bgm()
	show_app_tab(AppTab.PLAY, true)
	if _auto_demo_active:
		_auto_demo_stage += 1
		call_deferred("_run_auto_demo_step", _auto_demo_generation)


func _on_battle_won(stage_level: int) -> void:
	Global.complete_stage(stage_level)


func _setup_vertical_nav_button(button: Button, title_text: String, icon_res_name: String) -> void:
	button.text = ""
	button.icon = null
	var existing := button.get_node_or_null("NavContentCol")
	if is_instance_valid(existing):
		existing.queue_free()
	var existing_dot := button.get_node_or_null("NavBadgeDot")
	if is_instance_valid(existing_dot):
		existing_dot.queue_free()

	var col := VBoxContainer.new()
	col.name = "NavContentCol"
	col.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_theme_constant_override("separation", 6)
	button.add_child(col)

	var icon_rect := TextureRect.new()
	icon_rect.name = "NavIcon"
	icon_rect.custom_minimum_size = Vector2(56, 56)
	icon_rect.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var icon_tex := _load_ui_icon(icon_res_name)
	if icon_tex != null:
		icon_rect.texture = icon_tex
	col.add_child(icon_rect)

	var label := Label.new()
	label.name = "NavLabel"
	label.text = title_text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_override("font", FONT_PIXEL_BOLD)
	label.add_theme_font_size_override("font_size", 22)
	label.add_theme_color_override("font_color", Color("B8C9C0"))
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(label)

	var badge_dot := Panel.new()
	badge_dot.name = "NavBadgeDot"
	badge_dot.anchor_left = 0.5
	badge_dot.anchor_right = 0.5
	badge_dot.anchor_top = 0.0
	badge_dot.anchor_bottom = 0.0
	badge_dot.offset_left = 18.0
	badge_dot.offset_right = 34.0
	badge_dot.offset_top = 12.0
	badge_dot.offset_bottom = 28.0
	badge_dot.custom_minimum_size = Vector2(16, 16)
	badge_dot.size = Vector2(16, 16)
	badge_dot.pivot_offset = Vector2(8, 8)
	badge_dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge_dot.visible = false
	var dot_style := StyleBoxFlat.new()
	dot_style.bg_color = Color("FFD966")
	dot_style.border_color = Color("14211B")
	dot_style.set_border_width_all(2)
	dot_style.set_corner_radius_all(7)
	dot_style.shadow_color = Color("E5A823", 0.65)
	dot_style.shadow_size = 4
	badge_dot.add_theme_stylebox_override("panel", dot_style)
	button.add_child(badge_dot)

	button.pivot_offset = button.size * 0.5
	if not button.resized.is_connected(_on_nav_button_resized.bind(button)):
		button.resized.connect(_on_nav_button_resized.bind(button))

	button.set_meta("nav_label", label)
	button.set_meta("nav_icon", icon_rect)
	button.set_meta("nav_badge_dot", badge_dot)
	_update_nav_notification_badges()


func _on_nav_button_resized(button: Button) -> void:
	if is_instance_valid(button):
		button.pivot_offset = button.size * 0.5


func _setup_title_logo() -> void:
	var title_layout := %TitleCard.get_node_or_null("Margin/Layout") as VBoxContainer
	if is_instance_valid(title_layout) and ResourceLoader.exists("res://assets/ui/title_logo.png"):
		%TitleMandarin.visible = false
		%TitleConquest.visible = false
		if not is_instance_valid(_title_flash_rect):
			_title_flash_rect = ColorRect.new()
			_title_flash_rect.name = "TitleImpactFlash"
			_title_flash_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			_title_flash_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_title_flash_rect.color = Color(1.0, 0.96, 0.84, 0.0)
			%TitleCard.add_child(_title_flash_rect)

		if not is_instance_valid(_title_logo):
			var full_tex := load("res://assets/ui/title_logo.png") as Texture2D
			var tex_w := float(full_tex.get_width()) if full_tex != null else 2566.0
			var tex_h := float(full_tex.get_height()) if full_tex != null else 1366.0
			var split_ratio := 0.575
			var split_px := roundf(tex_h * split_ratio)

			var display_w := 580.0
			var display_h := roundf(display_w * (tex_h / maxf(1.0, tex_w)))
			var top_h := roundf(display_h * split_ratio)
			var bot_h := display_h - top_h

			var top_atlas := AtlasTexture.new()
			top_atlas.atlas = full_tex
			top_atlas.region = Rect2(0.0, 0.0, tex_w, split_px)

			var bot_atlas := AtlasTexture.new()
			bot_atlas.atlas = full_tex
			bot_atlas.region = Rect2(0.0, split_px, tex_w, tex_h - split_px)

			var logo_vbox := VBoxContainer.new()
			logo_vbox.name = "TitleLogo"
			logo_vbox.custom_minimum_size = Vector2(display_w, display_h + 74.0)
			logo_vbox.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			logo_vbox.alignment = BoxContainer.ALIGNMENT_CENTER
			logo_vbox.add_theme_constant_override("separation", 10)
			logo_vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE

			var art_stage := Control.new()
			art_stage.name = "LogoArtStage"
			art_stage.custom_minimum_size = Vector2(display_w, display_h)
			art_stage.size = Vector2(display_w, display_h)
			art_stage.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			art_stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
			logo_vbox.add_child(art_stage)

			_title_mandarin_rect = TextureRect.new()
			_title_mandarin_rect.name = "TitleMandarinHalf"
			_title_mandarin_rect.texture = top_atlas
			_title_mandarin_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			_title_mandarin_rect.stretch_mode = TextureRect.STRETCH_SCALE
			_title_mandarin_rect.position = Vector2.ZERO
			_title_mandarin_rect.size = Vector2(display_w, top_h)
			_title_mandarin_rect.pivot_offset = Vector2(display_w * 0.5, top_h * 0.78)
			_title_mandarin_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_title_mandarin_rect.z_index = 2
			art_stage.add_child(_title_mandarin_rect)

			_title_conquest_rect = TextureRect.new()
			_title_conquest_rect.name = "TitleConquestHalf"
			_title_conquest_rect.texture = bot_atlas
			_title_conquest_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			_title_conquest_rect.stretch_mode = TextureRect.STRETCH_SCALE
			_title_conquest_rect.position = Vector2(0.0, top_h)
			_title_conquest_rect.size = Vector2(display_w, bot_h)
			_title_conquest_rect.pivot_offset = Vector2(display_w * 0.5, bot_h * 0.35)
			_title_conquest_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_title_conquest_rect.z_index = 1
			art_stage.add_child(_title_conquest_rect)

			# Wuxia Crimson & Gold Scroll/Plaque Banner: "普通话征服"
			_title_mandarin_banner = PanelContainer.new()
			_title_mandarin_banner.name = "TitleMandarinBanner"
			_title_mandarin_banner.custom_minimum_size = Vector2(310, 52)
			_title_mandarin_banner.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			_title_mandarin_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE

			var banner_style := StyleBoxFlat.new()
			banner_style.bg_color = Color("7D1919")
			banner_style.border_color = Color("F0B938")
			banner_style.border_width_left = 5
			banner_style.border_width_right = 5
			banner_style.border_width_top = 2
			banner_style.border_width_bottom = 4
			banner_style.set_corner_radius_all(6)
			banner_style.content_margin_left = 22
			banner_style.content_margin_right = 22
			banner_style.content_margin_top = 6
			banner_style.content_margin_bottom = 8
			banner_style.shadow_color = Color(0.06, 0.09, 0.07, 0.35)
			banner_style.shadow_size = 5
			banner_style.shadow_offset = Vector2(0, 3)
			_title_mandarin_banner.add_theme_stylebox_override("panel", banner_style)

			var banner_lbl := Label.new()
			banner_lbl.name = "MandarinSubtitleLabel"
			banner_lbl.text = "❖  普通话征服  ❖"
			banner_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			banner_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			banner_lbl.add_theme_font_override("font", FONT_HANZI)
			banner_lbl.add_theme_font_size_override("font_size", 26)
			banner_lbl.add_theme_color_override("font_color", Color("FFF3D1"))
			banner_lbl.add_theme_color_override("font_outline_color", Color("2A0707"))
			banner_lbl.add_theme_constant_override("outline_size", 4)
			banner_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_title_mandarin_banner.add_child(banner_lbl)
			_title_mandarin_banner.pivot_offset = Vector2(155.0, 26.0)
			logo_vbox.add_child(_title_mandarin_banner)

			_title_logo = logo_vbox
			title_layout.add_child(_title_logo)
			title_layout.move_child(_title_logo, 1)

	var auth_layout := %AuthScreen.get_node_or_null("Margin/Layout") as VBoxContainer
	if is_instance_valid(auth_layout) and ResourceLoader.exists("res://assets/ui/title_logo.png"):
		%AuthTitleMandarin.visible = false
		%AuthTitleConquest.visible = false
		%AuthSubtitle.visible = false
		var title_gap := %AuthScreen.get_node_or_null("Margin/Layout/TitleGap") as Control
		if is_instance_valid(title_gap):
			title_gap.custom_minimum_size = Vector2(0, 6)
		if not is_instance_valid(_auth_title_logo):
			_auth_title_logo = TextureRect.new()
			_auth_title_logo.name = "AuthTitleLogo"
			_auth_title_logo.texture = load("res://assets/ui/title_logo.png") as Texture2D
			_auth_title_logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			_auth_title_logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			_auth_title_logo.custom_minimum_size = Vector2(0, 160)
			_auth_title_logo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			_auth_title_logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
			auth_layout.add_child(_auth_title_logo)
			auth_layout.move_child(_auth_title_logo, 0)


func _trigger_title_impact_shake(intensity: float, duration: float, flash_alpha: float) -> void:
	if not is_instance_valid(_title_card) or not _title_card.visible:
		return
	if is_instance_valid(_title_flash_rect):
		_title_flash_rect.color = Color(1.0, 0.95, 0.80, flash_alpha)
		var f_tween := create_tween()
		f_tween.tween_property(_title_flash_rect, "color:a", 0.0, duration * 1.15).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

	var target := _title_logo
	if not is_instance_valid(target):
		return
	if _title_shake_tween and _title_shake_tween.is_running():
		_title_shake_tween.kill()
	var base_pos := target.position
	_title_shake_tween = create_tween()
	var steps := 5
	var step_dt := maxf(0.02, duration / float(steps))
	for i in range(steps):
		var decay := 1.0 - (float(i) / float(steps))
		var dir_x := (1.0 if (i % 2 == 0) else -1.0) * intensity * 0.55 * decay
		var dir_y := (1.0 if (i % 2 == 0) else -0.7) * intensity * decay
		_title_shake_tween.tween_property(target, "position", base_pos + Vector2(dir_x, dir_y), step_dt * 0.5)
	_title_shake_tween.tween_property(target, "position", base_pos, step_dt * 0.5)


func _start_title_animations() -> void:
	if not is_instance_valid(_title_logo):
		_setup_title_logo()
	if not is_instance_valid(_title_logo):
		return
	if _title_logo_tween and _title_logo_tween.is_running():
		_title_logo_tween.kill()
	if _title_shake_tween and _title_shake_tween.is_running():
		_title_shake_tween.kill()
	if _start_label_tween and _start_label_tween.is_running():
		_start_label_tween.kill()

	_title_logo.scale = Vector2.ONE
	_title_logo.modulate = Color.WHITE
	_title_logo.rotation_degrees = 0.0
	_title_logo.pivot_offset = _title_logo.custom_minimum_size * 0.5

	if is_instance_valid(_title_mandarin_rect) and is_instance_valid(_title_conquest_rect) and is_instance_valid(_title_mandarin_banner):
		var top_h := _title_mandarin_rect.size.y
		_title_mandarin_rect.pivot_offset = Vector2(_title_mandarin_rect.size.x * 0.5, top_h * 0.78)
		_title_conquest_rect.pivot_offset = Vector2(_title_conquest_rect.size.x * 0.5, _title_conquest_rect.size.y * 0.35)
		_title_mandarin_banner.pivot_offset = _title_mandarin_banner.custom_minimum_size * 0.5

		# Pre-slam states
		_title_mandarin_rect.position = Vector2(0.0, -110.0)
		_title_mandarin_rect.scale = Vector2(2.45, 2.45)
		_title_mandarin_rect.rotation_degrees = -4.5
		_title_mandarin_rect.modulate = Color(1.5, 1.38, 1.15, 0.0)

		_title_conquest_rect.position = Vector2(0.0, top_h + 125.0)
		_title_conquest_rect.scale = Vector2(2.65, 2.65)
		_title_conquest_rect.rotation_degrees = 3.8
		_title_conquest_rect.modulate = Color(1.5, 1.4, 1.15, 0.0)

		_title_mandarin_banner.scale = Vector2(1.9, 1.9)
		_title_mandarin_banner.modulate = Color(1.35, 1.25, 1.05, 0.0)

		_title_logo_tween = create_tween()

		# Step A: "MANDARIN" slams down abruptly first
		_title_logo_tween.tween_interval(0.06)
		_title_logo_tween.tween_property(_title_mandarin_rect, "modulate:a", 1.0, 0.04)
		_title_logo_tween.parallel().tween_property(_title_mandarin_rect, "position", Vector2.ZERO, 0.13).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)
		_title_logo_tween.parallel().tween_property(_title_mandarin_rect, "scale", Vector2(0.94, 0.94), 0.13).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)
		_title_logo_tween.parallel().tween_property(_title_mandarin_rect, "rotation_degrees", 0.0, 0.13).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)
		_title_logo_tween.tween_callback(func():
			AudioManager.play_sfx("title_smash", 0.0, 1.0)
			_trigger_title_impact_shake(13.0, 0.16, 0.28)
		)
		_title_logo_tween.tween_property(_title_mandarin_rect, "scale", Vector2.ONE, 0.08).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		_title_logo_tween.parallel().tween_property(_title_mandarin_rect, "modulate", Color.WHITE, 0.08)

		# Step B: "CONQUEST" smashes down hard below "MANDARIN"
		_title_logo_tween.tween_interval(0.14)
		_title_logo_tween.tween_property(_title_conquest_rect, "modulate:a", 1.0, 0.04)
		_title_logo_tween.parallel().tween_property(_title_conquest_rect, "position", Vector2(0.0, top_h), 0.14).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)
		_title_logo_tween.parallel().tween_property(_title_conquest_rect, "scale", Vector2(0.92, 0.92), 0.14).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)
		_title_logo_tween.parallel().tween_property(_title_conquest_rect, "rotation_degrees", 0.0, 0.14).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)
		_title_logo_tween.tween_callback(func():
			AudioManager.play_sfx("title_smash", 0.0, 0.88)
			_trigger_title_impact_shake(18.0, 0.22, 0.36)
		)
		_title_logo_tween.tween_property(_title_conquest_rect, "scale", Vector2.ONE, 0.09).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		_title_logo_tween.parallel().tween_property(_title_conquest_rect, "modulate", Color.WHITE, 0.09)

		# Step C: Mandarin Subtitle Banner ("普通话征服") stamps in below
		_title_logo_tween.tween_interval(0.11)
		_title_logo_tween.tween_property(_title_mandarin_banner, "modulate:a", 1.0, 0.03)
		_title_logo_tween.parallel().tween_property(_title_mandarin_banner, "scale", Vector2(0.94, 0.94), 0.11).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)
		_title_logo_tween.tween_callback(func():
			AudioManager.play_sfx("title_banner", 0.0, 1.0)
			_trigger_title_impact_shake(8.0, 0.12, 0.18)
		)
		_title_logo_tween.tween_property(_title_mandarin_banner, "scale", Vector2.ONE, 0.08).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		_title_logo_tween.parallel().tween_property(_title_mandarin_banner, "modulate", Color.WHITE, 0.08)
		_title_logo_tween.tween_callback(_start_title_idle_animation)

	# Breathing pulse on "Click anywhere TO START"
	var start_label := %ClickToStart as Label
	if is_instance_valid(start_label):
		start_label.modulate.a = 0.0
		start_label.pivot_offset = start_label.size * 0.5
		var entry_tween := create_tween()
		entry_tween.tween_property(start_label, "modulate:a", 1.0, 0.45).set_delay(0.85)
		entry_tween.tween_callback(func():
			_start_label_tween = create_tween().set_loops().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
			_start_label_tween.tween_property(start_label, "modulate:a", 0.35, 0.85)
			_start_label_tween.tween_property(start_label, "modulate:a", 1.0, 0.85)
		)


func _start_title_idle_animation() -> void:
	if not is_instance_valid(_title_logo) or _title_leaving:
		return
	if _title_logo_tween and _title_logo_tween.is_running():
		_title_logo_tween.kill()
	
	_title_logo.pivot_offset = _title_logo.size * 0.5
	if _title_logo.size.x <= 0.0:
		_title_logo.pivot_offset = _title_logo.custom_minimum_size * 0.5
	var base_y := _title_logo.position.y
	_title_logo_tween = create_tween().set_loops().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	# Smooth floating breathing loop
	_title_logo_tween.tween_property(_title_logo, "position:y", base_y - 7.0, 1.6)
	_title_logo_tween.parallel().tween_property(_title_logo, "scale", Vector2(1.025, 1.025), 1.6)
	_title_logo_tween.tween_property(_title_logo, "position:y", base_y + 3.0, 1.6)
	_title_logo_tween.parallel().tween_property(_title_logo, "scale", Vector2.ONE, 1.6)


func _on_title_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mouse := event as InputEventMouseButton
		if mouse.pressed and mouse.button_index == MOUSE_BUTTON_LEFT:
			_leave_title_card()
	elif event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		if touch.pressed:
			_leave_title_card()


func _on_welcome_gui_input(event: InputEvent) -> void:
	if not _welcome_screen.visible or _cloud_transition_active:
		return
	if (event is InputEventMouseButton and event.pressed) or (event is InputEventScreenTouch and event.pressed):
		AudioManager.play_ui_click()
		_welcome_running = false
		_from_auth_flow = false
		if not Global.character_selected:
			_selected_character_choice = Global.selected_character if not Global.selected_character.is_empty() else "male"
			show_flow(FlowScreen.CHARACTER_SELECT)
		else:
			_play_cloud_part_transition(func() -> void: show_flow(FlowScreen.APP))


func _leave_title_card() -> void:
	if _title_leaving:
		return
	_title_leaving = true
	AudioManager.play_ui_click()
	if _title_logo_tween and _title_logo_tween.is_running():
		_title_logo_tween.kill()
	if _start_label_tween and _start_label_tween.is_running():
		_start_label_tween.kill()

	# Impact press burst & snappy transition straight into the game
	var exit_tween := create_tween().set_parallel(true)
	if is_instance_valid(_title_logo):
		exit_tween.tween_property(_title_logo, "scale", Vector2(1.06, 1.06), 0.08).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		exit_tween.tween_property(_title_logo, "modulate", Color(1.25, 1.25, 1.25, 0.0), 0.14).set_delay(0.04)
	var start_label := %ClickToStart as Label
	if is_instance_valid(start_label):
		exit_tween.tween_property(start_label, "modulate:a", 0.0, 0.10)

	exit_tween.chain().tween_callback(func():
		if _has_saved_session():
			_start_welcome()
		else:
			show_flow(FlowScreen.AUTH)
	)


func _on_auth_switch_pressed() -> void:
	_set_auth_mode(not _auth_is_sign_up)


func _set_auth_mode(is_sign_up: bool) -> void:
	_auth_is_sign_up = is_sign_up
	%UsernameRow.visible = is_sign_up
	%UsernameNotice.visible = is_sign_up
	if is_instance_valid(%EmailLabel):
		%EmailLabel.text = "Gmail Account (tap suggestion or enter name):" if is_sign_up else "Gmail / Account Email:"
	if is_instance_valid(%EmailField):
		%EmailField.placeholder_text = "yourname@gmail.com (or just yourname)"
		%EmailField.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_EMAIL_ADDRESS
	if is_instance_valid(%PasswordLabel):
		%PasswordLabel.visible = true
		%PasswordLabel.text = "Password (min 6 characters):" if is_sign_up else "Password:"
	if is_instance_valid(%PasswordField):
		%PasswordField.visible = true
		%PasswordField.secret = true
		%PasswordField.placeholder_text = "Create a private password" if is_sign_up else "Enter your password"
	_ensure_auth_quick_gmail_ui()
	if is_instance_valid(_forgot_password_btn):
		_forgot_password_btn.visible = not is_sign_up
	%AuthPrimaryButton.text = "Sign Up with Gmail" if is_sign_up else "Sign In"
	%AuthSwitchHint.text = "Already have an account?" if is_sign_up else "New here?"
	%AuthSwitchButton.text = "Sign In" if is_sign_up else "Sign Up"
	_set_auth_status("")


func _ensure_auth_quick_gmail_ui() -> void:
	if not is_instance_valid(%EmailField):
		return
	var form_box := %EmailField.get_parent()
	if not is_instance_valid(form_box):
		return

	if not is_instance_valid(_auth_quick_chips_row):
		_auth_quick_chips_row = HFlowContainer.new()
		_auth_quick_chips_row.name = "AuthQuickGmailChips"
		_auth_quick_chips_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_auth_quick_chips_row.add_theme_constant_override("h_separation", 8)
		_auth_quick_chips_row.add_theme_constant_override("v_separation", 6)
		form_box.add_child(_auth_quick_chips_row)
		form_box.move_child(_auth_quick_chips_row, %EmailField.get_index() + 1)

		if not %EmailField.text_changed.is_connected(_on_auth_email_text_changed):
			%EmailField.text_changed.connect(_on_auth_email_text_changed)

	_rebuild_auth_quick_gmail_chips()

	if not is_instance_valid(_forgot_password_btn) and is_instance_valid(%PasswordField):
		_forgot_password_btn = Button.new()
		_forgot_password_btn.name = "ForgotPasswordButton"
		_forgot_password_btn.text = "Forgot Password? Send Reset Link"
		_forgot_password_btn.focus_mode = Control.FOCUS_NONE
		_forgot_password_btn.size_flags_horizontal = Control.SIZE_SHRINK_END
		_forgot_password_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		_apply_link_button(_forgot_password_btn)
		_forgot_password_btn.add_theme_font_size_override("font_size", 15)
		_forgot_password_btn.pressed.connect(_on_forgot_password_pressed)
		form_box.add_child(_forgot_password_btn)
		form_box.move_child(_forgot_password_btn, %PasswordField.get_index() + 1)


func _on_forgot_password_pressed() -> void:
	AudioManager.play_ui_click()
	var email := _normalize_gmail_input(%EmailField.text)
	if email.is_empty() or not email.contains("@"):
		%AuthStatusLabel.add_theme_color_override("font_color", CRIMSON)
		_set_auth_status("Enter your Gmail address above first, then tap Forgot Password.")
		return
	%EmailField.text = email
	if is_instance_valid(_forgot_password_btn):
		_forgot_password_btn.disabled = true
	%AuthStatusLabel.add_theme_color_override("font_color", CHARCOAL)
	_set_auth_status("Sending password reset link to %s..." % email)
	var res := await DatabaseManager.send_password_reset_email(email)
	if is_instance_valid(_forgot_password_btn):
		_forgot_password_btn.disabled = false
	if bool(res.get("ok", false)):
		%AuthStatusLabel.add_theme_color_override("font_color", JADE_DARK)
		_set_auth_status("Reset link sent to %s! Open Gmail (check Spam too) to set your new password." % email)
	else:
		%AuthStatusLabel.add_theme_color_override("font_color", CRIMSON)
		_set_auth_status(str(res.get("message", "Could not send password reset email. Try again.")))


func _get_saved_known_gmails() -> Array[String]:
	var list: Array[String] = []
	var cfg := ConfigFile.new()
	if cfg.load(SESSION_PATH) == OK:
		var last_em := str(cfg.get_value("session", "email", "")).strip_edges().to_lower()
		if not last_em.is_empty() and last_em.contains("@"):
			list.append(last_em)
		var history: Variant = cfg.get_value("session", "known_emails", [])
		if history is Array:
			for item in (history as Array):
				var em := str(item).strip_edges().to_lower()
				if not em.is_empty() and em.contains("@") and not list.has(em):
					list.append(em)
	return list


func _save_known_gmail(email: String) -> void:
	var clean := email.strip_edges().to_lower()
	if clean.is_empty() or not clean.contains("@"):
		return
	var list := _get_saved_known_gmails()
	if not list.has(clean):
		list.insert(0, clean)
	while list.size() > 4:
		list.pop_back()
	var cfg := ConfigFile.new()
	cfg.load(SESSION_PATH)
	cfg.set_value("session", "known_emails", list)
	cfg.save(SESSION_PATH)


func _rebuild_auth_quick_gmail_chips() -> void:
	if not is_instance_valid(_auth_quick_chips_row):
		return
	for ch in _auth_quick_chips_row.get_children():
		_auth_quick_chips_row.remove_child(ch)
		ch.queue_free()

	# 1. Saved / known Gmail accounts on this phone for 1-tap selection
	var known := _get_saved_known_gmails()
	for em in known:
		var chip := Button.new()
		chip.text = "📧 " + em
		chip.focus_mode = Control.FOCUS_NONE
		_apply_pixel_button_theme(chip, Color("E5F2EA"), JADE, JADE_SHADOW, 13, JADE_DARK, Vector2(0, 34))
		var chosen_em := em
		chip.pressed.connect(func() -> void:
			AudioManager.play_ui_click()
			%EmailField.text = chosen_em
			if _auth_is_sign_up and %UsernameField.text.strip_edges().is_empty():
				%UsernameField.text = chosen_em.get_slice("@", 0)
		)
		_auth_quick_chips_row.add_child(chip)

	# 2. Quick "@gmail.com" 1-tap suffix chip
	var gmail_chip := Button.new()
	gmail_chip.text = "+ @gmail.com"
	gmail_chip.focus_mode = Control.FOCUS_NONE
	_apply_pixel_button_theme(gmail_chip, BAMBOO, BAMBOO_SHADOW, JADE_SHADOW, 13, CHARCOAL, Vector2(0, 34))
	gmail_chip.pressed.connect(func() -> void:
		AudioManager.play_ui_click()
		var cur: String = str(%EmailField.text).strip_edges()
		if cur.is_empty():
			%EmailField.grab_focus()
			return
		var prefix: String = cur.get_slice("@", 0).strip_edges()
		%EmailField.text = prefix + "@gmail.com"
		if _auth_is_sign_up and str(%UsernameField.text).strip_edges().is_empty():
			%UsernameField.text = prefix
	)
	_auth_quick_chips_row.add_child(gmail_chip)


func _on_auth_email_text_changed(new_text: String) -> void:
	if _auth_is_sign_up and is_instance_valid(%UsernameField):
		var clean := new_text.strip_edges()
		if clean.ends_with("@gmail.com") and %UsernameField.text.strip_edges().is_empty():
			%UsernameField.text = clean.get_slice("@", 0)


func _normalize_gmail_input(raw_email: String) -> String:
	var clean := raw_email.strip_edges().to_lower()
	if clean.is_empty():
		return ""
	# If user only typed their handle (e.g. "danishhzim"), auto-complete "@gmail.com"
	if not clean.contains("@"):
		clean += "@gmail.com"
	return clean


func _is_valid_gmail_address(email: String) -> bool:
	var clean := email.strip_edges().to_lower()
	if clean.contains(" ") or not clean.contains("@"):
		return false
	var parts := clean.split("@")
	if parts.size() != 2:
		return false
	var local_part := parts[0]
	var domain_part := parts[1]
	if local_part.length() < 3:
		return false
	return domain_part == "gmail.com" or domain_part == "googlemail.com"


func _on_auth_primary_pressed() -> void:
	var email_field := %EmailField as LineEdit
	var username_field := %UsernameField as LineEdit
	var password_field := %PasswordField as LineEdit
	var email: String = _normalize_gmail_input(email_field.text)
	email_field.text = email
	var username: String = username_field.text.strip_edges()
	var password: String = password_field.text

	if email.is_empty():
		%AuthStatusLabel.add_theme_color_override("font_color", CRIMSON)
		_set_auth_status("Enter your Gmail address to continue.")
		return
	if password.is_empty():
		%AuthStatusLabel.add_theme_color_override("font_color", CRIMSON)
		_set_auth_status("Please enter your password.")
		return
	if _auth_is_sign_up:
		if not _is_valid_gmail_address(email):
			%AuthStatusLabel.add_theme_color_override("font_color", CRIMSON)
			_set_auth_status("Please use a valid @gmail.com address.")
			return
		if username.is_empty():
			%AuthStatusLabel.add_theme_color_override("font_color", CRIMSON)
			_set_auth_status("Choose a username to continue.")
			return
		if password.length() < 6:
			%AuthStatusLabel.add_theme_color_override("font_color", CRIMSON)
			_set_auth_status("Password must be at least 6 characters for security.")
			return
	var display_name: String = username
	if not _auth_is_sign_up or display_name.is_empty():
		display_name = email.get_slice("@", 0)
	if display_name.is_empty():
		display_name = "Player"
	%AuthPrimaryButton.disabled = true
	%AuthStatusLabel.add_theme_color_override("font_color", CHARCOAL)
	_set_auth_status("Creating your account..." if _auth_is_sign_up else "Signing in...")
	var auth_result: Dictionary
	if _auth_is_sign_up:
		auth_result = await DatabaseManager.sign_up(email, password, display_name)
	else:
		auth_result = await DatabaseManager.sign_in(email, password)
	%AuthPrimaryButton.disabled = false
	if auth_result.is_empty():
		var message := DatabaseManager.last_auth_error
		if message.is_empty():
			message = "Incorrect email or password. Use Forgot Password if you need to reset it."
		%AuthStatusLabel.add_theme_color_override("font_color", CRIMSON)
		_set_auth_status(message)
		return
	if not _auth_is_sign_up:
		_set_auth_status("Loading your account progress...")
	await DatabaseManager.wait_for_account_profile()
	var session_username := str(DatabaseManager.player_username)
	if session_username.is_empty():
		session_username = display_name
	_save_known_gmail(email)
	_rebuild_auth_quick_gmail_chips()
	_save_session(session_username, false, str(DatabaseManager.player_email))
	_set_auth_status("")
	_from_auth_flow = true
	_start_welcome()


func _on_guest_pressed() -> void:
	# Guest progress stays in Global's local user:// save; it never uses Firebase.
	DatabaseManager.enter_local_guest_mode()
	_save_session("Guest", true)
	_set_auth_status("")
	_from_auth_flow = true
	_start_welcome()


func _start_welcome() -> void:
	if _welcome_running:
		return
	_welcome_running = false
	_from_auth_flow = false
	var session := _load_session()
	if not bool(session.get("is_guest", true)):
		var account_name := str(DatabaseManager.player_username)
		if not account_name.is_empty():
			_save_session(account_name, false, str(DatabaseManager.player_email))
	# Skip the long artificial Welcome pause — enter Character Select or part clouds straight into the Map.
	if not Global.character_selected:
		_selected_character_choice = Global.selected_character if not Global.selected_character.is_empty() else "male"
		show_flow(FlowScreen.CHARACTER_SELECT)
	else:
		_play_cloud_part_transition(func() -> void: show_flow(FlowScreen.APP))


func _create_character_select_screen() -> void:
	_character_select_screen = Control.new()
	_character_select_screen.name = "CharacterSelectScreen"
	_character_select_screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_character_select_screen.visible = false
	add_child(_character_select_screen)
	move_child(_character_select_screen, _app_shell.get_index())

	var bg := ColorRect.new()
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.color = Color("0F1713")
	_character_select_screen.add_child(bg)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_character_select_screen.add_child(center)

	var main_vbox := VBoxContainer.new()
	main_vbox.custom_minimum_size = Vector2(580, 0)
	main_vbox.add_theme_constant_override("separation", 22)
	main_vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	center.add_child(main_vbox)

	var title := Label.new()
	title.text = "CHOOSE YOUR WARRIOR"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 30)
	title.add_theme_color_override("font_color", AMBER_GOLD)
	main_vbox.add_child(title)

	var subtitle := Label.new()
	subtitle.text = "Select your hero to enter the realm of Mandarin Conquest"
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.add_theme_font_size_override("font_size", 18)
	subtitle.add_theme_color_override("font_color", Color("A5B4AA"))
	main_vbox.add_child(subtitle)

	var cards_hbox := HBoxContainer.new()
	cards_hbox.add_theme_constant_override("separation", 24)
	cards_hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	main_vbox.add_child(cards_hbox)

	_char_select_male_card = _build_character_card("male", "Swordsman", "Balanced · Ice Arc Slash", "res://assets/characters/male/portrait.png")
	cards_hbox.add_child(_char_select_male_card)

	_char_select_female_card = _build_character_card("female", "Swordswoman", "Swift · Fierce Blade Arc", "res://assets/characters/female/portrait.png")
	cards_hbox.add_child(_char_select_female_card)

	_confirm_character_btn = Button.new()
	_confirm_character_btn.name = "ConfirmCharacterButton"
	_confirm_character_btn.text = "Confirm & Enter Realm"
	_confirm_character_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_confirm_character_btn.pressed.connect(_on_character_confirm_pressed)
	_apply_pixel_button_theme(_confirm_character_btn, JADE, JADE_BORDER, JADE_SHADOW, 20, WHITE, Vector2(340, 56))
	main_vbox.add_child(_confirm_character_btn)


func _build_character_card(gender: String, hero_name: String, role_desc: String, icon_path: String) -> PanelContainer:
	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(260, 390)
	card.mouse_filter = Control.MOUSE_FILTER_STOP

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 16)
	margin.add_theme_constant_override("margin_right", 16)
	margin.add_theme_constant_override("margin_top", 18)
	margin.add_theme_constant_override("margin_bottom", 18)
	card.add_child(margin)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	margin.add_child(vbox)

	var preview_panel := PanelContainer.new()
	preview_panel.custom_minimum_size = Vector2(160, 200)
	preview_panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var preview_style := StyleBoxFlat.new()
	preview_style.bg_color = Color("141E19")
	preview_style.border_color = Color("2E3E34")
	preview_style.set_border_width_all(2)
	preview_style.set_corner_radius_all(8)
	preview_panel.add_theme_stylebox_override("panel", preview_style)

	var preview_center := CenterContainer.new()
	preview_center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	preview_panel.add_child(preview_center)

	var preview_tex := TextureRect.new()
	preview_tex.custom_minimum_size = Vector2(150, 190)
	preview_tex.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	preview_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	preview_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	if ResourceLoader.exists(icon_path):
		preview_tex.texture = load(icon_path)
	preview_center.add_child(preview_tex)
	vbox.add_child(preview_panel)

	var name_lbl := Label.new()
	name_lbl.text = hero_name
	name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_lbl.add_theme_font_size_override("font_size", 22)
	name_lbl.add_theme_color_override("font_color", CHARCOAL)
	vbox.add_child(name_lbl)

	var role_lbl := Label.new()
	role_lbl.text = role_desc
	role_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	role_lbl.add_theme_font_size_override("font_size", 15)
	role_lbl.add_theme_color_override("font_color", MUTED)
	vbox.add_child(role_lbl)

	var badge := Label.new()
	badge.name = "Badge"
	badge.text = "SELECT"
	badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	badge.add_theme_font_size_override("font_size", 15)
	badge.custom_minimum_size = Vector2(0, 32)
	badge.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	vbox.add_child(badge)

	if gender == "male":
		_char_select_male_badge = badge
	else:
		_char_select_female_badge = badge

	card.gui_input.connect(func(event: InputEvent):
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			_select_character_choice(gender)
		elif event is InputEventScreenTouch and event.pressed:
			_select_character_choice(gender)
	)

	return card


func _select_character_choice(gender: String) -> void:
	AudioManager.play_ui_click()
	_selected_character_choice = gender
	_refresh_character_select_ui()


func _refresh_character_select_ui() -> void:
	if not is_instance_valid(_char_select_male_card) or not is_instance_valid(_char_select_female_card):
		return

	var is_male := _selected_character_choice == "male"

	var active_style := StyleBoxFlat.new()
	active_style.bg_color = PARCHMENT_CARD
	active_style.border_color = AMBER_GOLD
	active_style.border_width_left = 4
	active_style.border_width_top = 4
	active_style.border_width_right = 4
	active_style.border_width_bottom = 7
	active_style.set_corner_radius_all(10)

	var inactive_style := StyleBoxFlat.new()
	inactive_style.bg_color = Color("EDE8DB")
	inactive_style.border_color = Color("7A8A80")
	inactive_style.border_width_left = 2
	inactive_style.border_width_top = 2
	inactive_style.border_width_right = 2
	inactive_style.border_width_bottom = 4
	inactive_style.set_corner_radius_all(10)

	_char_select_male_card.add_theme_stylebox_override("panel", active_style if is_male else inactive_style)
	_char_select_female_card.add_theme_stylebox_override("panel", active_style if not is_male else inactive_style)

	var active_badge_style := StyleBoxFlat.new()
	active_badge_style.bg_color = JADE
	active_badge_style.set_corner_radius_all(6)
	active_badge_style.content_margin_left = 12
	active_badge_style.content_margin_right = 12

	var inactive_badge_style := StyleBoxFlat.new()
	inactive_badge_style.bg_color = Color("7A8A80")
	inactive_badge_style.set_corner_radius_all(6)
	inactive_badge_style.content_margin_left = 12
	inactive_badge_style.content_margin_right = 12

	if is_instance_valid(_char_select_male_badge):
		_char_select_male_badge.text = "✓ SELECTED" if is_male else "TAP TO CHOOSE"
		_char_select_male_badge.add_theme_stylebox_override("normal", active_badge_style if is_male else inactive_badge_style)
		_char_select_male_badge.add_theme_color_override("font_color", WHITE)

	if is_instance_valid(_char_select_female_badge):
		_char_select_female_badge.text = "✓ SELECTED" if not is_male else "TAP TO CHOOSE"
		_char_select_female_badge.add_theme_stylebox_override("normal", active_badge_style if not is_male else inactive_badge_style)
		_char_select_female_badge.add_theme_color_override("font_color", WHITE)

	if is_instance_valid(_confirm_character_btn):
		_confirm_character_btn.text = "Confirm %s & Enter Realm" % ("Male Warrior" if is_male else "Female Warrior")


func _on_character_confirm_pressed() -> void:
	Global.set_selected_character(_selected_character_choice)
	_update_map_mini_hero(_current_displayed_stage)
	if DatabaseManager.has_authenticated_profile():
		DatabaseManager.save_player_data()
	if _char_select_opened_from_settings:
		_char_select_opened_from_settings = false
		show_flow(FlowScreen.APP)
		show_app_tab(AppTab.PROFILE)
	else:
		_play_cloud_part_transition(func() -> void:
			show_flow(FlowScreen.APP)
			show_app_tab(AppTab.PLAY)
		)


func _setup_cloud_transition_overlay() -> void:
	if is_instance_valid(_cloud_transition_layer):
		return
	_cloud_transition_layer = Control.new()
	_cloud_transition_layer.name = "CloudTransitionOverlay"
	_cloud_transition_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_cloud_transition_layer.clip_contents = true
	_cloud_transition_layer.visible = false
	_cloud_transition_layer.z_index = 95
	_cloud_transition_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_cloud_transition_layer)

	_cloud_backdrop_rect = ColorRect.new()
	_cloud_backdrop_rect.name = "CloudMistBackdrop"
	_cloud_backdrop_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_cloud_backdrop_rect.color = Color("F5E8D3", 1.0)
	_cloud_backdrop_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cloud_transition_layer.add_child(_cloud_backdrop_rect)

	var left_tex := load("res://assets/ui/cloud_transition_left.png") as Texture2D
	_cloud_left_rect = TextureRect.new()
	_cloud_left_rect.name = "LeftCloudBank"
	_cloud_left_rect.texture = left_tex
	_cloud_left_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_cloud_left_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_cloud_left_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_cloud_left_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cloud_transition_layer.add_child(_cloud_left_rect)

	var right_tex := load("res://assets/ui/cloud_transition_right.png") as Texture2D
	_cloud_right_rect = TextureRect.new()
	_cloud_right_rect.name = "RightCloudBank"
	_cloud_right_rect.texture = right_tex
	_cloud_right_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_cloud_right_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_cloud_right_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_cloud_right_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cloud_transition_layer.add_child(_cloud_right_rect)


func _play_cloud_part_transition(on_covered: Callable = Callable()) -> void:
	if not is_instance_valid(_cloud_transition_layer):
		_setup_cloud_transition_overlay()
	if not is_instance_valid(_cloud_transition_layer):
		if on_covered.is_valid():
			on_covered.call()
		return

	if _cloud_transition_tween != null and _cloud_transition_tween.is_valid():
		_cloud_transition_tween.kill()

	_cloud_transition_active = true
	var vp_size := get_viewport_rect().size
	if vp_size.x <= 10.0 or vp_size.y <= 10.0:
		vp_size = Vector2(720.0, 1280.0)

	var cloud_h := vp_size.y + 80.0
	var base_y := -40.0
	var left_aspect := 1.003
	var right_aspect := 1.039
	if _cloud_left_rect.texture != null and _cloud_left_rect.texture.get_height() > 0:
		left_aspect = float(_cloud_left_rect.texture.get_width()) / float(_cloud_left_rect.texture.get_height())
	if _cloud_right_rect.texture != null and _cloud_right_rect.texture.get_height() > 0:
		right_aspect = float(_cloud_right_rect.texture.get_width()) / float(_cloud_right_rect.texture.get_height())

	var left_w := cloud_h * left_aspect
	var right_w := cloud_h * right_aspect
	_cloud_left_rect.size = Vector2(left_w, cloud_h)
	_cloud_right_rect.size = Vector2(right_w, cloud_h)

	# Asymmetrical closed overlap positions so clouds organically fill the entire screen
	var left_closed_x := -left_w * 0.40
	var right_closed_x := vp_size.x - right_w * 0.60
	var left_open_x := -left_w - 48.0
	var right_open_x := vp_size.x + 48.0

	_cloud_left_rect.position = Vector2(left_closed_x - 220.0, base_y + 10.0)
	_cloud_right_rect.position = Vector2(right_closed_x + 220.0, base_y - 10.0)
	_cloud_left_rect.modulate = Color(1.0, 1.0, 1.0, 0.0)
	_cloud_right_rect.modulate = Color(1.0, 1.0, 1.0, 0.0)
	_cloud_backdrop_rect.modulate = Color(1.0, 1.0, 1.0, 0.0)
	_cloud_transition_layer.visible = true

	var tw := create_tween()
	_cloud_transition_tween = tw

	# Phase 1: Billow clouds inward briskly to blanket the screen (0.18s)
	tw.set_parallel(true)
	tw.tween_property(_cloud_backdrop_rect, "modulate:a", 0.94, 0.15).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.tween_property(_cloud_left_rect, "position", Vector2(left_closed_x, base_y), 0.18).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(_cloud_left_rect, "modulate:a", 1.0, 0.14).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.tween_property(_cloud_right_rect, "position", Vector2(right_closed_x, base_y), 0.19).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(_cloud_right_rect, "modulate:a", 1.0, 0.14).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

	# Phase 2 & 3: Immediately swap to the World Map underneath, play whoosh SFX, and part clouds asymmetrically
	tw.chain().tween_callback(func() -> void:
		if on_covered.is_valid():
			on_covered.call()
		AudioManager.play_sfx("cloud_whoosh", -1.5, 1.0)
	)
	tw.tween_property(_cloud_backdrop_rect, "modulate:a", 0.0, 0.28).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.tween_property(_cloud_left_rect, "position", Vector2(left_open_x, base_y - 26.0), 0.86).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(_cloud_left_rect, "modulate:a", 0.0, 0.30).set_delay(0.56).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tw.tween_property(_cloud_right_rect, "position", Vector2(right_open_x, base_y + 22.0), 0.98).set_delay(0.04).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(_cloud_right_rect, "modulate:a", 0.0, 0.30).set_delay(0.72).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)

	# Phase 4: Hide overlay once clouds finish clearing, then trigger any pending Map intro dialogue cleanly
	tw.chain().tween_callback(func() -> void:
		if is_instance_valid(_cloud_transition_layer):
			_cloud_transition_layer.visible = false
		_cloud_transition_active = false
		if _app_shell.visible and _play_page.visible:
			call_deferred("_check_tutorial_triggers", AppTab.PLAY)
	)


func _on_sign_out_pressed() -> void:
	DatabaseManager.sign_out()
	_clear_session()
	%EmailField.text = ""
	%UsernameField.text = ""
	%PasswordField.text = ""
	_set_auth_mode(true)
	show_flow(FlowScreen.TITLE)


func _on_quit_pressed() -> void:
	get_tree().quit()


func _set_auth_status(message: String) -> void:
	%AuthStatusLabel.text = message


func _advance_profile_idle_frame() -> void:
	if not is_instance_valid(_profile_page) or not _profile_page.visible:
		return
	if _profile_idle_frames.is_empty() or not is_instance_valid(_profile_idle_sprite_rect):
		return
	_profile_idle_idx = (_profile_idle_idx + 1) % _profile_idle_frames.size()
	_profile_idle_sprite_rect.texture = _profile_idle_frames[_profile_idle_idx]


func _load_profile_idle_frames(gender: String) -> void:
	var g := gender.to_lower()
	if g != "male" and g != "female":
		g = "male"
	if _profile_idle_loaded_gender == g and not _profile_idle_frames.is_empty():
		return
	_profile_idle_loaded_gender = g
	_profile_idle_frames.clear()
	_profile_idle_idx = 0
	for i in range(4):
		var frame_path := "res://assets/characters/%s/idle/idle_%d.png" % [g, i]
		if ResourceLoader.exists(frame_path):
			var tex := load(frame_path) as Texture2D
			if tex != null:
				_profile_idle_frames.append(tex)
	if not _profile_idle_frames.is_empty() and is_instance_valid(_profile_idle_sprite_rect):
		_profile_idle_sprite_rect.texture = _profile_idle_frames[0]


func _refresh_profile() -> void:
	_profile_dirty = false
	var session := _load_session()
	var is_guest := bool(session.get("is_guest", true))
	var username := str(session.get("username", "Guest"))
	var email := str(session.get("email", ""))
	if not is_guest:
		if not DatabaseManager.player_username.is_empty():
			username = DatabaseManager.player_username
		if not DatabaseManager.player_email.is_empty():
			email = DatabaseManager.player_email
	%ProfileNameLabel.text = username
	var gender := Global.selected_character.to_lower() if not Global.selected_character.is_empty() else "male"
	if gender != "male" and gender != "female":
		gender = "male"
	var warrior_desc := "Male Swordsman" if gender == "male" else "Female Swordswoman"
	%ProfileRoleLabel.text = ("Guest Scholar · %s" if is_guest else "Guild Member · %s") % warrior_desc
	_profile_email_label.text = "Local Guest Profile" if is_guest else "Account: %s" % email

	var pfp_gender := Global.selected_pfp.to_lower() if not Global.selected_pfp.is_empty() else gender
	if pfp_gender != "male" and pfp_gender != "female":
		pfp_gender = "male"

	if is_instance_valid(_profile_avatar_rect):
		_profile_avatar_rect.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		var pfp_tex := _load_avatar_texture(pfp_gender)
		if pfp_tex != null:
			_profile_avatar_rect.texture = pfp_tex

	var mastered_count := Global.learned_vocabulary_ids.size()
	var total_vocab := maxi(140, Curriculum.get_all_vocabulary().size())
	var scholar_rank := "Wandering Initiate"
	var next_rank_hint := "Master %d more words to reach Bronze Scholar" % maxi(0, 21 - mastered_count)
	if mastered_count >= 101:
		scholar_rank = "Mandarin Conqueror"
		next_rank_hint = "Maximum rank achieved"
	elif mastered_count >= 61:
		scholar_rank = "Jade Duelist"
		next_rank_hint = "Master %d more words to reach Mandarin Conqueror" % maxi(0, 101 - mastered_count)
	elif mastered_count >= 21:
		scholar_rank = "Bronze Scholar"
		next_rank_hint = "Master %d more words to reach Jade Duelist" % maxi(0, 61 - mastered_count)
	var mastery_pct := int(round((float(mastered_count) / float(maxi(1, total_vocab))) * 100.0))
	if is_instance_valid(_profile_rank_crest_lbl):
		_profile_rank_crest_lbl.text = "Rank: %s" % scholar_rank
	if is_instance_valid(_profile_rank_badge):
		_profile_rank_badge.text = "Mastery  %d%%" % mastery_pct
	if is_instance_valid(_profile_rank_progress):
		_profile_rank_progress.max_value = float(total_vocab)
		_profile_rank_progress.value = float(mastered_count)
	if is_instance_valid(_profile_rank_subtext):
		_profile_rank_subtext.text = next_rank_hint

	var cleared := Global.highest_cleared_stage
	if is_instance_valid(_profile_stat_words_val):
		_profile_stat_words_val.text = "%d / %d" % [mastered_count, total_vocab]
	if is_instance_valid(_profile_stat_stages_val):
		_profile_stat_stages_val.text = "%d / %d" % [cleared, MAX_STAGES]
	if is_instance_valid(_profile_stat_score_val):
		_profile_stat_score_val.text = "%s pts" % _format_score(_local_best_score())
	if is_instance_valid(_profile_stat_streak_val):
		_profile_stat_streak_val.text = "%dx" % Global.best_combo_streak if Global.best_combo_streak > 0 else "0"
	if is_instance_valid(_profile_stat_accuracy_val):
		var acc := Global.get_combat_accuracy_percent()
		_profile_stat_accuracy_val.text = "%d%%" % acc if Global.total_answered_questions > 0 else "—"
	if is_instance_valid(_profile_stat_raid_clears_val):
		_profile_stat_raid_clears_val.text = str(Global.raid_boss_clears)
	if is_instance_valid(_profile_stat_raid_val):
		var raid_clears := Global.raid_boss_clears
		var raid_best := Global.raid_boss_best_score
		if raid_clears > 0:
			var raid_time_text := _format_clear_time(Global.raid_boss_best_time)
			_profile_stat_raid_val.text = "Best: %s pts  |  Time: %s" % [_format_score(raid_best), raid_time_text]
		elif Global.is_stage_unlocked(21):
			_profile_stat_raid_val.text = "Ready · 150 HP Sovereign"
		else:
			_profile_stat_raid_val.text = "Locked · Clear Stage 20"
	if is_instance_valid(_profile_guest_banner):
		_profile_guest_banner.visible = is_guest
	for badge in _profile_realm_badges:
		if not is_instance_valid(badge):
			continue
		var boss_st := int(badge.get_meta("boss_stage", 3))
		var realm_cleared := bool(Global.completed_stages.get(boss_st, false)) or Global.highest_cleared_stage >= boss_st
		var state_lbl := badge.get_node_or_null("VBoxContainer/SealState") as Label
		if state_lbl == null and badge.get_child_count() > 0:
			state_lbl = badge.get_child(0).get_node_or_null("SealState") as Label
		var title_lbl := badge.get_child(0).get_node_or_null("SealTitle") as Label if badge.get_child_count() > 0 else null
		if realm_cleared:
			badge.add_theme_stylebox_override("panel", PIXEL_STYLE.panel(Color("163024"), AMBER_GOLD, 2, 8, 6))
			if state_lbl:
				state_lbl.text = "★ Cleared"
				state_lbl.add_theme_color_override("font_color", Color("FFD966"))
			if title_lbl:
				title_lbl.add_theme_color_override("font_color", WHITE)
		else:
			badge.add_theme_stylebox_override("panel", PIXEL_STYLE.panel(Color("ECE8DC"), Color("B8B09C"), 2, 8, 6))
			if state_lbl:
				state_lbl.text = "🔒 St.%d" % boss_st
				state_lbl.add_theme_color_override("font_color", MUTED)
			if title_lbl:
				title_lbl.add_theme_color_override("font_color", CHARCOAL)


func _make_nav_tab_style(active: bool, state: String = "normal") -> StyleBoxFlat:
	var st := StyleBoxFlat.new()
	st.set_corner_radius_all(12 if active else 10)
	st.content_margin_left = 8
	st.content_margin_right = 8
	st.content_margin_top = 6
	st.content_margin_bottom = 8
	if active:
		var base := JADE
		if state == "hover":
			base = JADE.lightened(0.06)
		elif state == "pressed":
			base = JADE.darkened(0.06)
		st.bg_color = base
		st.border_color = AMBER_GOLD
		st.border_width_top = 2
		st.border_width_left = 2
		st.border_width_right = 2
		st.border_width_bottom = 5
		st.shadow_color = Color("E5A823", 0.25)
		st.shadow_size = 5
		st.shadow_offset = Vector2(0, 2)
	else:
		var base := Color("1C2D24")
		if state == "hover":
			base = Color("24382E")
		elif state == "pressed":
			base = Color("16241C")
		st.bg_color = base
		st.border_color = Color("2A3F34")
		st.border_width_top = 1
		st.border_width_left = 1
		st.border_width_right = 1
		st.border_width_bottom = 3
	return st


func _get_cached_nav_tab_style(active: bool, state: String) -> StyleBoxFlat:
	var key := "%s_%s" % ["1" if active else "0", state]
	if not _nav_style_cache.has(key):
		_nav_style_cache[key] = _make_nav_tab_style(active, state)
	return _nav_style_cache[key] as StyleBoxFlat


func _refresh_nav_visuals(tab: AppTab) -> void:
	var tab_changed := (_last_active_nav_tab != int(tab))
	_last_active_nav_tab = int(tab)
	var tabs := [
		{"btn": %NavMenusButton, "active": tab == AppTab.CODEX},
		{"btn": %NavPlayButton, "active": tab == AppTab.PLAY},
		{"btn": %NavPowersButton, "active": tab == AppTab.POWERS},
		{"btn": %NavProfileButton, "active": tab in [AppTab.PROFILE, AppTab.SETTINGS]},
	]
	for item in tabs:
		var btn := item["btn"] as Button
		if not is_instance_valid(btn):
			continue
		var active: bool = item["active"]
		var lbl: Label = btn.get_meta("nav_label") as Label if btn.has_meta("nav_label") else null
		var ico: TextureRect = btn.get_meta("nav_icon") as TextureRect if btn.has_meta("nav_icon") else null

		if lbl != null:
			lbl.add_theme_font_size_override("font_size", 22 if active else 20)
			lbl.add_theme_color_override("font_color", WHITE if active else Color("9BB0A5"))
		if ico != null:
			ico.modulate = WHITE if active else Color(0.70, 0.78, 0.74, 0.85)

		btn.add_theme_stylebox_override("normal", _get_cached_nav_tab_style(active, "normal"))
		btn.add_theme_stylebox_override("hover", _get_cached_nav_tab_style(active, "hover"))
		btn.add_theme_stylebox_override("pressed", _get_cached_nav_tab_style(active, "pressed"))
		btn.add_theme_stylebox_override("focus", _get_cached_nav_tab_style(active, "hover"))

		btn.pivot_offset = btn.size * 0.5
		var target_scale := Vector2(1.06, 1.06) if active else Vector2.ONE
		if tab_changed and is_inside_tree():
			var prev_tw: Variant = _nav_scale_tweens.get(btn)
			if prev_tw is Tween and prev_tw.is_running():
				prev_tw.kill()
			var tw: Tween = btn.create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			_nav_scale_tweens[btn] = tw
			tw.tween_property(btn, "scale", target_scale, 0.18)
		else:
			btn.scale = target_scale

	_update_nav_notification_badges()


func _update_nav_notification_badges() -> void:
	var badge_configs := [
		{"btn": %NavPowersButton if has_node("%NavPowersButton") else null, "show": Global.has_unseen_powerups()},
		{"btn": %NavMenusButton if has_node("%NavMenusButton") else null, "show": Global.has_unseen_weak_words},
	]
	for cfg in badge_configs:
		var btn: Button = cfg["btn"] as Button
		if not is_instance_valid(btn) or not btn.has_meta("nav_badge_dot"):
			continue
		var dot := btn.get_meta("nav_badge_dot") as Control
		if not is_instance_valid(dot):
			continue
		var should_show: bool = bool(cfg["show"])
		dot.visible = should_show
		var prev_tw: Variant = _nav_dot_tweens.get(dot)
		if prev_tw is Tween and prev_tw.is_running():
			prev_tw.kill()
		if should_show and is_inside_tree():
			dot.scale = Vector2.ONE
			var tw: Tween = dot.create_tween().set_loops().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
			_nav_dot_tweens[dot] = tw
			tw.tween_property(dot, "scale", Vector2(1.25, 1.25), 0.55)
			tw.tween_property(dot, "scale", Vector2.ONE, 0.55)
		else:
			dot.scale = Vector2.ONE


func _has_saved_session() -> bool:
	var cfg := ConfigFile.new()
	if cfg.load(SESSION_PATH) != OK:
		return false
	var has_local_session := bool(cfg.get_value("session", "signed_in", false))
	var is_guest := bool(cfg.get_value("session", "is_guest", false))
	var has_firebase_session := bool(cfg.get_value("session", "firebase_authenticated", false))
	return has_local_session and (is_guest or (has_firebase_session and FileAccess.file_exists("user://user.auth")))


func _load_session() -> Dictionary:
	var cfg := ConfigFile.new()
	if cfg.load(SESSION_PATH) != OK:
		return {"username": "Guest", "is_guest": true}
	return {
		"username": str(cfg.get_value("session", "username", "Guest")),
		"email": str(cfg.get_value("session", "email", "")),
		"is_guest": bool(cfg.get_value("session", "is_guest", true)),
		"firebase_authenticated": bool(cfg.get_value("session", "firebase_authenticated", false)),
	}


func _save_session(username: String, is_guest: bool, email: String = "") -> void:
	var prev_cfg := ConfigFile.new()
	var prev_dirty := false
	var known := _get_saved_known_gmails()
	if not is_guest and not email.strip_edges().is_empty():
		var clean_em := email.strip_edges().to_lower()
		if not known.has(clean_em):
			known.insert(0, clean_em)
	if prev_cfg.load(SESSION_PATH) == OK and not is_guest:
		prev_dirty = bool(prev_cfg.get_value("session", "pending_cloud_sync", false))
	var cfg := ConfigFile.new()
	cfg.set_value("session", "signed_in", true)
	cfg.set_value("session", "username", username)
	cfg.set_value("session", "email", "" if is_guest else email)
	cfg.set_value("session", "uid", "" if is_guest else str(DatabaseManager.player_uid))
	cfg.set_value("session", "is_guest", is_guest)
	cfg.set_value("session", "firebase_authenticated", not is_guest)
	cfg.set_value("session", "pending_cloud_sync", false if is_guest else (prev_dirty or DatabaseManager.has_pending_offline_sync()))
	cfg.set_value("session", "known_emails", known)
	cfg.save(SESSION_PATH)
	_refresh_header()


func _clear_session() -> void:
	var known := _get_saved_known_gmails()
	var cfg := ConfigFile.new()
	cfg.set_value("session", "signed_in", false)
	cfg.set_value("session", "known_emails", known)
	cfg.save(SESSION_PATH)
	_rebuild_auth_quick_gmail_chips()


func _apply_theme() -> void:
	%Background.color = RICE_PAPER
	%HeaderBar.color = BAMBOO
	%NavBar.color = Color("14211B")
	%AuthPanel.color = PARCHMENT_CARD
	%MenusCard.color = PARCHMENT_CARD
	%PlayCard.color = NAV_DARK
	%ProfileCard.color = PARCHMENT_CARD
	%LeaderboardsCard.color = PARCHMENT_CARD

	for display_lbl in [
		%TitleMandarin, %TitleConquest, %ClickToStart,
		%AuthTitleMandarin, %AuthTitleConquest, %AuthSubtitle,
		%HeaderMandarin, %HeaderConquest, %StageChoiceTitle,
		%WelcomeTitle, %WelcomeSubtitle, %MenusHeading,
	]:
		if is_instance_valid(display_lbl):
			display_lbl.add_theme_font_override("font", FONT_PIXEL_BOLD)
	if is_instance_valid(_header_name):
		_header_name.add_theme_font_override("font", FONT_PIXEL_BOLD)

	%TitleMandarin.add_theme_color_override("font_color", CRIMSON)
	%TitleMandarin.add_theme_font_size_override("font_size", 64)
	%TitleConquest.add_theme_color_override("font_color", JADE)
	%TitleConquest.add_theme_font_size_override("font_size", 58)
	%ClickToStart.add_theme_color_override("font_color", CHARCOAL)
	%ClickToStart.add_theme_font_size_override("font_size", 24)

	%AuthTitleMandarin.add_theme_color_override("font_color", CRIMSON)
	%AuthTitleMandarin.add_theme_font_size_override("font_size", 48)
	%AuthTitleConquest.add_theme_color_override("font_color", JADE)
	%AuthTitleConquest.add_theme_font_size_override("font_size", 44)
	%AuthSubtitle.add_theme_color_override("font_color", MUTED)
	%AuthSubtitle.add_theme_font_size_override("font_size", 19)
	%AuthStatusLabel.add_theme_color_override("font_color", CRIMSON)
	%AuthSwitchHint.add_theme_color_override("font_color", CHARCOAL)

	%HeaderMandarin.add_theme_color_override("font_color", CRIMSON)
	%HeaderMandarin.add_theme_font_size_override("font_size", 24)
	%HeaderConquest.add_theme_color_override("font_color", JADE)
	%HeaderConquest.add_theme_font_size_override("font_size", 22)
	%UsernameNotice.add_theme_color_override("font_color", CRIMSON)
	%UsernameNotice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	%LeaderboardsCaption.add_theme_color_override("font_color", CHARCOAL)
	%StageChoiceTitle.add_theme_color_override("font_color", CHARCOAL)
	%StageNoticeLabel.add_theme_color_override("font_color", CHARCOAL)

	%WelcomeTitle.add_theme_font_size_override("font_size", 36)
	%WelcomeTitle.add_theme_color_override("font_color", CHARCOAL)
	%WelcomeSubtitle.add_theme_color_override("font_color", MUTED)

	for label in [%EmailLabel, %UsernameLabel, %PasswordLabel]:
		if is_instance_valid(label):
			label.add_theme_color_override("font_color", CHARCOAL)
			label.add_theme_font_size_override("font_size", 19)

	_style_line_edit(%EmailField)
	_style_line_edit(%UsernameField)
	_style_line_edit(%PasswordField)

	_apply_pixel_button_theme(%AuthPrimaryButton, JADE, JADE_BORDER, JADE_SHADOW, 22, WHITE, Vector2(220, 56))
	_apply_pixel_button_theme(%GuestButton, BAMBOO, BAMBOO_SHADOW, JADE_SHADOW, 18, CHARCOAL, Vector2(0, 52))
	_apply_link_button(%AuthSwitchButton)

	# Bottom Navigation arcade tiles with custom vertical layout
	for nav_btn in [%NavMenusButton, %NavProfileButton, %NavPlayButton, %NavPowersButton]:
		nav_btn.custom_minimum_size = Vector2(0, 118)
	_setup_vertical_nav_button(%NavMenusButton, "Codex", "nav_codex")
	_setup_vertical_nav_button(%NavPlayButton, "Map", "nav_map")
	_setup_vertical_nav_button(%NavPowersButton, "Powers", "nav_powers")
	_setup_vertical_nav_button(%NavProfileButton, "Profile", "nav_profile")

	_apply_pixel_button_theme(%LeaderboardsButton, AMBER_GOLD, AMBER_SHADOW, JADE_SHADOW, 26, CHARCOAL, Vector2(66, 60))
	_apply_pixel_button_theme(%SignOutButton, CRIMSON, CRIMSON_SHADOW, JADE_SHADOW, 15, WHITE, Vector2(0, 44))
	_apply_pixel_button_theme(%QuitButton, BAMBOO, BAMBOO_SHADOW, JADE_SHADOW, 18, CHARCOAL, Vector2(0, 52))

	%StageChoiceCard.add_theme_stylebox_override("panel", _pixel_card_style(PARCHMENT_CARD, JADE_BORDER, JADE_SHADOW))
	_apply_pixel_button_theme(%LearnVocabularyButton, JADE, JADE_BORDER, JADE_SHADOW, 18, WHITE, Vector2(0, 56))
	_apply_pixel_button_theme(%ModalPlayStageButton, AMBER_GOLD, AMBER_SHADOW, JADE_SHADOW, 18, CHARCOAL, Vector2(0, 56))
	_apply_pixel_button_theme(%CloseStageChoiceButton, BAMBOO, BAMBOO_SHADOW, JADE_SHADOW, 16, CHARCOAL, Vector2(0, 48))
	_set_fixed_button_width(%LearnVocabularyButton, 320)
	_set_fixed_button_width(%ModalPlayStageButton, 320)
	_set_fixed_button_width(%CloseStageChoiceButton, 320)

	_style_slider(%MusicVolumeSlider)
	_style_slider(%SfxVolumeSlider)


func _apply_link_button(button: Button) -> void:
	var empty := StyleBoxEmpty.new()
	button.add_theme_stylebox_override("normal", empty)
	button.add_theme_stylebox_override("hover", empty)
	button.add_theme_stylebox_override("pressed", empty)
	button.add_theme_stylebox_override("focus", empty)
	button.add_theme_color_override("font_color", JADE)
	button.add_theme_color_override("font_pressed_color", JADE_DARK)
	button.add_theme_font_size_override("font_size", 21)


func _set_fixed_button_width(button: Button, width: float) -> void:
	button.custom_minimum_size = Vector2(width, button.custom_minimum_size.y)
	button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER


func _pixel_button_style(base: Color, border: Color, shadow: Color, state: String = "normal") -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.set_corner_radius_all(3)
	style.content_margin_left = 16
	style.content_margin_right = 16
	match state:
		"hover":
			style.bg_color = base.lightened(0.08)
			style.border_color = border.lightened(0.15)
			style.border_width_top = 2
			style.border_width_left = 3
			style.border_width_right = 3
			style.border_width_bottom = 5
			style.content_margin_top = 8
			style.content_margin_bottom = 12
		"pressed":
			style.bg_color = base.darkened(0.06)
			style.border_color = shadow
			style.border_width_top = 4
			style.border_width_left = 3
			style.border_width_right = 3
			style.border_width_bottom = 2
			style.content_margin_top = 12
			style.content_margin_bottom = 8
		"disabled":
			style.bg_color = base.lerp(Color("58645E"), 0.55)
			style.border_color = Color("38453F")
			style.border_width_top = 2
			style.border_width_left = 3
			style.border_width_right = 3
			style.border_width_bottom = 3
			style.content_margin_top = 10
			style.content_margin_bottom = 10
		_: # normal
			style.bg_color = base
			style.border_color = border
			style.border_width_top = 2
			style.border_width_left = 3
			style.border_width_right = 3
			style.border_width_bottom = 5
			style.content_margin_top = 8
			style.content_margin_bottom = 12
	return style


func _apply_pixel_button_theme(
	button: Button,
	base: Color,
	border: Color,
	shadow: Color,
	font_size: int,
	font_color: Color,
	min_size: Vector2
) -> void:
	button.add_theme_stylebox_override("normal", _pixel_button_style(base, border, shadow, "normal"))
	button.add_theme_stylebox_override("hover", _pixel_button_style(base, border, shadow, "hover"))
	button.add_theme_stylebox_override("pressed", _pixel_button_style(base, border, shadow, "pressed"))
	button.add_theme_stylebox_override("focus", _pixel_button_style(base, border, shadow, "hover"))
	button.add_theme_stylebox_override("disabled", _pixel_button_style(base, border, shadow, "disabled"))
	button.add_theme_color_override("font_color", font_color)
	button.add_theme_color_override("font_hover_color", font_color)
	button.add_theme_color_override("font_pressed_color", font_color)
	button.add_theme_color_override("font_disabled_color", font_color.lerp(Color("888888"), 0.6))
	button.add_theme_font_size_override("font_size", font_size)
	button.custom_minimum_size = min_size


func _pixel_card_style(background: Color, border: Color = JADE_BORDER, shadow: Color = JADE_SHADOW) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = background
	style.border_color = border
	style.set_corner_radius_all(4)
	style.border_width_top = 3
	style.border_width_left = 3
	style.border_width_right = 3
	style.border_width_bottom = 6
	style.content_margin_left = 16
	style.content_margin_right = 16
	style.content_margin_top = 14
	style.content_margin_bottom = 16
	return style


func _make_button_style(color: Color, border: Color, _radius: int = 4) -> StyleBoxFlat:
	return _pixel_button_style(color, border, border.darkened(0.3), "normal")


func _panel_style(background: Color, border: Color, _radius: int = 4) -> StyleBoxFlat:
	return _pixel_card_style(background, border, JADE_SHADOW)


func _apply_button_theme(
	button: Button,
	normal: StyleBoxFlat,
	hover: StyleBoxFlat,
	pressed: StyleBoxFlat,
	font_size: int,
	font_color: Color,
	min_size: Vector2
) -> void:
	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("pressed", pressed)
	button.add_theme_stylebox_override("focus", hover)
	button.add_theme_color_override("font_color", font_color)
	button.add_theme_color_override("font_hover_color", font_color)
	button.add_theme_color_override("font_pressed_color", font_color)
	button.add_theme_font_size_override("font_size", font_size)
	button.custom_minimum_size = min_size


func _style_line_edit(field: LineEdit) -> void:
	var box := StyleBoxFlat.new()
	box.bg_color = WHITE
	box.border_color = JADE_BORDER
	box.set_corner_radius_all(3)
	box.border_width_top = 3
	box.border_width_left = 3
	box.border_width_right = 3
	box.border_width_bottom = 2
	box.content_margin_left = 14
	box.content_margin_right = 14
	box.content_margin_top = 8
	box.content_margin_bottom = 8
	field.add_theme_stylebox_override("normal", box)
	field.add_theme_stylebox_override("focus", box)
	field.add_theme_color_override("font_color", CHARCOAL)
	field.add_theme_color_override("font_placeholder_color", Color("52635A"))
	field.add_theme_color_override("font_selected_color", WHITE)
	field.add_theme_color_override("selection_color", JADE)
	field.add_theme_color_override("caret_color", CHARCOAL)
	field.add_theme_font_size_override("font_size", 19)
	field.custom_minimum_size = Vector2(0, 48)


func _style_slider(slider: HSlider) -> void:
	var track := StyleBoxFlat.new()
	track.bg_color = Color("23312A")
	track.border_color = Color("141E1A")
	track.border_width_top = 2
	track.border_width_bottom = 1
	track.set_corner_radius_all(3)
	track.expand_margin_top = 2
	track.expand_margin_bottom = 2
	var fill := StyleBoxFlat.new()
	fill.bg_color = AMBER_GOLD
	fill.set_corner_radius_all(3)
	slider.add_theme_stylebox_override("slider", track)
	slider.add_theme_stylebox_override("grabber_area", fill)
	slider.add_theme_stylebox_override("grabber_area_highlight", fill)
	slider.min_value = 0
	slider.max_value = 100
	slider.value = 70
	slider.custom_minimum_size = Vector2(0, 36)


func _get_scholar_rank_name() -> String:
	var mastered_count := Global.learned_vocabulary_ids.size()
	if mastered_count >= 101:
		return "Mandarin Conqueror"
	elif mastered_count >= 61:
		return "Jade Duelist"
	elif mastered_count >= 21:
		return "Bronze Scholar"
	return "Wandering Initiate"


func _close_rank_roadmap_overlay() -> void:
	if is_instance_valid(_rank_roadmap_overlay):
		_rank_roadmap_overlay.queue_free()
		_rank_roadmap_overlay = null


func _open_rank_roadmap_overlay() -> void:
	_close_rank_roadmap_overlay()

	_rank_roadmap_overlay = Control.new()
	_rank_roadmap_overlay.name = "RankRoadmapOverlay"
	_rank_roadmap_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_rank_roadmap_overlay.z_index = 60

	# Dimmer backdrop - click outside dismisses
	var dimmer := ColorRect.new()
	dimmer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dimmer.color = Color("101A15", 0.72)
	dimmer.mouse_filter = Control.MOUSE_FILTER_STOP
	dimmer.gui_input.connect(func(ev: InputEvent):
		if (ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT) or (ev is InputEventScreenTouch and ev.pressed):
			_close_rank_roadmap_overlay()
	)
	_rank_roadmap_overlay.add_child(dimmer)

	# Center container
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_rank_roadmap_overlay.add_child(center)

	# Main Card Modal
	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(530, 0)
	var card_style := StyleBoxFlat.new()
	card_style.bg_color = PARCHMENT_CARD
	card_style.border_color = JADE_BORDER
	card_style.set_border_width_all(3)
	card_style.border_width_bottom = 6
	card_style.set_corner_radius_all(14)
	card.add_theme_stylebox_override("panel", card_style)
	center.add_child(card)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 20)
	margin.add_theme_constant_override("margin_right", 20)
	margin.add_theme_constant_override("margin_top", 18)
	margin.add_theme_constant_override("margin_bottom", 18)
	card.add_child(margin)

	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 12)
	margin.add_child(content)

	# Header with title & close "✕"
	var header_row := HBoxContainer.new()
	header_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_child(header_row)

	var title_col := VBoxContainer.new()
	title_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_col.add_theme_constant_override("separation", 2)
	header_row.add_child(title_col)

	var heading := Label.new()
	heading.text = "Martial Scholar Ranks"
	heading.add_theme_font_size_override("font_size", 24)
	heading.add_theme_color_override("font_color", CHARCOAL)
	title_col.add_child(heading)

	var mastered_count := Global.learned_vocabulary_ids.size()
	var total_vocab := maxi(140, Curriculum.get_all_vocabulary().size())
	var current_rank_title := _get_scholar_rank_name()

	var subtitle := Label.new()
	subtitle.text = "Mastery: %d / %d Words · Current: %s" % [mastered_count, total_vocab, current_rank_title]
	subtitle.add_theme_font_size_override("font_size", 16)
	subtitle.add_theme_color_override("font_color", JADE_DARK)
	title_col.add_child(subtitle)

	var close_x := Button.new()
	close_x.text = "✕"
	close_x.custom_minimum_size = Vector2(36, 36)
	_apply_pixel_button_theme(close_x, BAMBOO, BAMBOO_SHADOW, JADE_SHADOW, 15, CHARCOAL, Vector2(36, 36))
	close_x.pressed.connect(_close_rank_roadmap_overlay)
	header_row.add_child(close_x)

	# Divider line
	var div := ColorRect.new()
	div.custom_minimum_size = Vector2(0, 2)
	div.color = JADE_BORDER
	content.add_child(div)

	var rank_tiers: Array[Dictionary] = [
		{
			"tier": 1,
			"title": "Wandering Initiate",
			"icon": "🥋",
			"icon_res": "stat_words",
			"min_words": 0,
			"req_text": "0 – 20 Words Mastered",
			"desc": "Beginning the martial journey with ink brush & foundational stances.",
		},
		{
			"tier": 2,
			"title": "Bronze Scholar",
			"icon": "🥉",
			"icon_res": "stat_accuracy",
			"min_words": 21,
			"req_text": "21 – 60 Words Mastered",
			"desc": "Solid foundation in common characters & reliable combat strikes.",
		},
		{
			"tier": 3,
			"title": "Jade Duelist",
			"icon": "🟢",
			"icon_res": "stat_stages",
			"min_words": 61,
			"req_text": "61 – 100 Words Mastered",
			"desc": "Sharp intuition, quick answers, and fluid combat discipline.",
		},
		{
			"tier": 4,
			"title": "Mandarin Conqueror",
			"icon": "🐉",
			"icon_res": "icon_boss_crown",
			"min_words": 101,
			"req_text": "101+ Words Mastered",
			"desc": "Supreme martial mastery across all tones, vocabulary & boss encounters.",
		},
	]

	var active_tier_idx := 0
	if mastered_count >= 101:
		active_tier_idx = 3
	elif mastered_count >= 61:
		active_tier_idx = 2
	elif mastered_count >= 21:
		active_tier_idx = 1
	else:
		active_tier_idx = 0

	for i in range(rank_tiers.size()):
		var tier_data: Dictionary = rank_tiers[i]
		var is_active: bool = (i == active_tier_idx)
		var is_achieved: bool = (mastered_count >= int(tier_data["min_words"]))
		var min_req: int = int(tier_data["min_words"])

		var tier_card := PanelContainer.new()
		tier_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var t_style := StyleBoxFlat.new()
		t_style.set_corner_radius_all(10)
		t_style.content_margin_left = 12
		t_style.content_margin_right = 12
		t_style.content_margin_top = 8
		t_style.content_margin_bottom = 8

		if is_active:
			t_style.bg_color = Color("EAF4EE")
			t_style.border_color = JADE
			t_style.set_border_width_all(2)
			t_style.border_width_bottom = 4
		elif is_achieved:
			t_style.bg_color = Color("F4EFE6")
			t_style.border_color = JADE_BORDER
			t_style.set_border_width_all(1)
			t_style.border_width_bottom = 2
		else:
			t_style.bg_color = Color("EAE6DD")
			t_style.border_color = Color("C5BEB1")
			t_style.set_border_width_all(1)

		tier_card.add_theme_stylebox_override("panel", t_style)

		var t_row := HBoxContainer.new()
		t_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		t_row.add_theme_constant_override("separation", 12)
		tier_card.add_child(t_row)

		# Icon
		var tier_icon_tex := _load_ui_icon(String(tier_data.get("icon_res", "")))
		if tier_icon_tex != null:
			var icon_rect := TextureRect.new()
			icon_rect.texture = tier_icon_tex
			icon_rect.custom_minimum_size = Vector2(40, 40)
			icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			icon_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			icon_rect.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			t_row.add_child(icon_rect)
		else:
			var icon_lbl := Label.new()
			icon_lbl.text = String(tier_data["icon"])
			icon_lbl.custom_minimum_size = Vector2(36, 36)
			icon_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			icon_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			icon_lbl.add_theme_font_size_override("font_size", 24)
			t_row.add_child(icon_lbl)

		# Details Col
		var d_col := VBoxContainer.new()
		d_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		d_col.add_theme_constant_override("separation", 2)
		t_row.add_child(d_col)

		var t_title_row := HBoxContainer.new()
		t_title_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		d_col.add_child(t_title_row)

		var t_name := Label.new()
		t_name.text = String(tier_data["title"])
		t_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		t_name.add_theme_font_size_override("font_size", 19)
		t_name.add_theme_color_override("font_color", CHARCOAL)
		t_title_row.add_child(t_name)

		var status_badge := Label.new()
		status_badge.add_theme_font_size_override("font_size", 14)
		if is_active:
			status_badge.text = "★ CURRENT"
			status_badge.add_theme_color_override("font_color", JADE)
		elif is_achieved:
			status_badge.text = "✓ ACHIEVED"
			status_badge.add_theme_color_override("font_color", JADE_DARK)
		else:
			var need_more := min_req - mastered_count
			status_badge.text = "🔒 NEED %d MORE" % need_more
			status_badge.add_theme_color_override("font_color", MUTED)
		t_title_row.add_child(status_badge)

		var req_lbl := Label.new()
		req_lbl.text = String(tier_data["req_text"])
		req_lbl.add_theme_font_size_override("font_size", 16)
		req_lbl.add_theme_color_override("font_color", JADE_DARK if is_active else MUTED)
		d_col.add_child(req_lbl)

		var desc_lbl := Label.new()
		desc_lbl.text = String(tier_data["desc"])
		desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		desc_lbl.add_theme_font_size_override("font_size", 15)
		desc_lbl.add_theme_color_override("font_color", MUTED)
		d_col.add_child(desc_lbl)

		content.add_child(tier_card)

	# Bottom close button
	var bottom_close := Button.new()
	bottom_close.text = "Close"
	_apply_pixel_button_theme(bottom_close, JADE, JADE_BORDER, JADE_SHADOW, 16, WHITE, Vector2(0, 46))
	bottom_close.pressed.connect(_close_rank_roadmap_overlay)
	content.add_child(bottom_close)

	%AppShell.add_child(_rank_roadmap_overlay)


func _load_avatar_texture(gender: String) -> Texture2D:
	var g := gender.to_lower()
	if g != "male" and g != "female":
		g = "male"
	var cache_key := "avatar_%s" % g
	if _ui_icon_cache.has(cache_key):
		return _ui_icon_cache[cache_key] as Texture2D
	var candidates := [
		"res://assets/ui/avatars/avatar_%s.png" % g,
		"res://assets/characters/%s/%s_pfp.png" % [g, g],
		"res://assets/characters/%s/%s_profile_placeholder.png" % [g, g],
		"res://assets/characters/%s/portrait.png" % g,
	]
	var tex: Texture2D = null
	for res_path in candidates:
		var global_p := ProjectSettings.globalize_path(res_path)
		if FileAccess.file_exists(global_p) or FileAccess.file_exists(res_path):
			var img := Image.load_from_file(global_p)
			if img != null and not img.is_empty():
				tex = ImageTexture.create_from_image(img)
				break
		if ResourceLoader.exists(res_path):
			tex = load(res_path) as Texture2D
			if tex != null:
				break
	if tex != null:
		_ui_icon_cache[cache_key] = tex
	return tex


func _close_avatar_selection_modal() -> void:
	if is_instance_valid(_avatar_selection_overlay):
		_avatar_selection_overlay.queue_free()
		_avatar_selection_overlay = null


func _open_avatar_selection_modal() -> void:
	_close_avatar_selection_modal()

	_avatar_selection_overlay = Control.new()
	_avatar_selection_overlay.name = "AvatarSelectionOverlay"
	_avatar_selection_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_avatar_selection_overlay.z_index = 65

	var dimmer := ColorRect.new()
	dimmer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dimmer.color = Color("101A15", 0.76)
	dimmer.mouse_filter = Control.MOUSE_FILTER_STOP
	dimmer.gui_input.connect(func(ev: InputEvent):
		if (ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT) or (ev is InputEventScreenTouch and ev.pressed):
			_close_avatar_selection_modal()
	)
	_avatar_selection_overlay.add_child(dimmer)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_avatar_selection_overlay.add_child(center)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(490, 0)
	var card_style := StyleBoxFlat.new()
	card_style.bg_color = PARCHMENT_CARD
	card_style.border_color = JADE_BORDER
	card_style.set_border_width_all(3)
	card_style.border_width_bottom = 6
	card_style.set_corner_radius_all(14)
	card.add_theme_stylebox_override("panel", card_style)
	center.add_child(card)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 24)
	margin.add_theme_constant_override("margin_right", 24)
	margin.add_theme_constant_override("margin_top", 20)
	margin.add_theme_constant_override("margin_bottom", 24)
	card.add_child(margin)

	var root_vbox := VBoxContainer.new()
	root_vbox.add_theme_constant_override("separation", 16)
	margin.add_child(root_vbox)

	var title_row := HBoxContainer.new()
	title_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root_vbox.add_child(title_row)

	var title_lbl := Label.new()
	title_lbl.text = "Choose Profile Picture"
	title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_lbl.add_theme_font_size_override("font_size", 24)
	title_lbl.add_theme_color_override("font_color", CHARCOAL)
	title_row.add_child(title_lbl)

	var close_btn := Button.new()
	close_btn.text = "✕"
	close_btn.custom_minimum_size = Vector2(36, 36)
	_apply_pixel_button_theme(close_btn, BAMBOO, BAMBOO_SHADOW, JADE_SHADOW, 16, CHARCOAL, Vector2(36, 36))
	close_btn.pressed.connect(_close_avatar_selection_modal)
	title_row.add_child(close_btn)

	var sub_lbl := Label.new()
	sub_lbl.text = "Select your hero avatar to display on your scholar profile & rankings:"
	sub_lbl.add_theme_font_size_override("font_size", 16)
	sub_lbl.add_theme_color_override("font_color", MUTED)
	sub_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	root_vbox.add_child(sub_lbl)

	var cards_row := HBoxContainer.new()
	cards_row.alignment = BoxContainer.ALIGNMENT_CENTER
	cards_row.add_theme_constant_override("separation", 20)
	cards_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root_vbox.add_child(cards_row)

	var current_pfp := Global.selected_pfp.to_lower() if not Global.selected_pfp.is_empty() else Global.selected_character.to_lower()
	if current_pfp != "male" and current_pfp != "female":
		current_pfp = "male"

	for pfp_id: String in ["male", "female"]:
		var is_selected: bool = (pfp_id == current_pfp)
		var pfp_title: String = "Male Swordsman" if pfp_id == "male" else "Female Swordswoman"
		var pfp_subtitle: String = "Focused & Resolute" if pfp_id == "male" else "Swift & Graceful"

		var opt_card := PanelContainer.new()
		opt_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		opt_card.custom_minimum_size = Vector2(210, 230)

		var opt_style := StyleBoxFlat.new()
		opt_style.bg_color = Color("FFFFFF") if is_selected else Color("F5EEDB")
		opt_style.border_color = AMBER_GOLD if is_selected else BAMBOO_SHADOW
		opt_style.set_border_width_all(3 if is_selected else 2)
		opt_style.border_width_bottom = 5 if is_selected else 3
		opt_style.set_corner_radius_all(12)
		opt_card.add_theme_stylebox_override("panel", opt_style)
		cards_row.add_child(opt_card)

		var opt_margin := MarginContainer.new()
		opt_margin.add_theme_constant_override("margin_left", 12)
		opt_margin.add_theme_constant_override("margin_right", 12)
		opt_margin.add_theme_constant_override("margin_top", 14)
		opt_margin.add_theme_constant_override("margin_bottom", 14)
		opt_card.add_child(opt_margin)

		var opt_vbox := VBoxContainer.new()
		opt_vbox.alignment = BoxContainer.ALIGNMENT_CENTER
		opt_vbox.add_theme_constant_override("separation", 10)
		opt_margin.add_child(opt_vbox)

		var circle_frame := PanelContainer.new()
		circle_frame.custom_minimum_size = Vector2(96, 96)
		circle_frame.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		var circle_style := StyleBoxFlat.new()
		circle_style.bg_color = Color("1A2B23")
		circle_style.border_color = AMBER_GOLD if is_selected else BAMBOO_SHADOW
		circle_style.set_border_width_all(3)
		circle_style.set_corner_radius_all(48)
		circle_frame.add_theme_stylebox_override("panel", circle_style)
		circle_frame.clip_contents = true

		var pfp_rect := TextureRect.new()
		pfp_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		pfp_rect.offset_left = 2
		pfp_rect.offset_top = 2
		pfp_rect.offset_right = -2
		pfp_rect.offset_bottom = -2
		pfp_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pfp_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		pfp_rect.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		pfp_rect.texture = _load_avatar_texture(pfp_id)
		circle_frame.add_child(pfp_rect)
		opt_vbox.add_child(circle_frame)

		var name_lbl := Label.new()
		name_lbl.text = pfp_title
		name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		name_lbl.add_theme_font_size_override("font_size", 17)
		name_lbl.add_theme_color_override("font_color", CHARCOAL)
		opt_vbox.add_child(name_lbl)

		var desc_lbl := Label.new()
		desc_lbl.text = pfp_subtitle
		desc_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		desc_lbl.add_theme_font_size_override("font_size", 14)
		desc_lbl.add_theme_color_override("font_color", MUTED)
		opt_vbox.add_child(desc_lbl)

		var select_btn := Button.new()
		select_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		select_btn.custom_minimum_size = Vector2(0, 36)
		if is_selected:
			select_btn.text = "✓ Active"
			_apply_pixel_button_theme(select_btn, JADE, JADE_BORDER, JADE_SHADOW, 13, WHITE, Vector2(0, 36))
		else:
			select_btn.text = "Select Avatar"
			_apply_pixel_button_theme(select_btn, AMBER_GOLD, AMBER_SHADOW, JADE_SHADOW, 13, WHITE, Vector2(0, 36))

		var chosen_id: String = pfp_id
		select_btn.pressed.connect(func():
			_on_avatar_chosen(chosen_id)
		)
		opt_vbox.add_child(select_btn)

	var bottom_close := Button.new()
	bottom_close.text = "Close"
	bottom_close.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_apply_pixel_button_theme(bottom_close, BAMBOO, BAMBOO_SHADOW, JADE_SHADOW, 15, CHARCOAL, Vector2(0, 42))
	bottom_close.pressed.connect(_close_avatar_selection_modal)
	root_vbox.add_child(bottom_close)

	%AppShell.add_child(_avatar_selection_overlay)


func _on_avatar_chosen(chosen_id: String) -> void:
	Global.set_selected_pfp(chosen_id)
	if DatabaseManager._is_authenticated:
		DatabaseManager.save_player_data()
	_refresh_profile()
	_close_avatar_selection_modal()


func _get_or_create_map_glow_texture() -> Texture2D:
	if _map_glow_texture != null:
		return _map_glow_texture
	var size_px := 64
	var img := Image.create(size_px, size_px, false, Image.FORMAT_RGBA8)
	var center := Vector2(float(size_px - 1) * 0.5, float(size_px - 1) * 0.5)
	var max_r := float(size_px) * 0.5
	for y in range(size_px):
		for x in range(size_px):
			var d := Vector2(float(x), float(y)).distance_to(center) / max_r
			var a := clampf(1.0 - d, 0.0, 1.0)
			a = a * a * (3.0 - 2.0 * a)
			img.set_pixel(x, y, Color(1.0, 1.0, 1.0, a))
	_map_glow_texture = ImageTexture.create_from_image(img)
	return _map_glow_texture


func _get_or_create_map_bird_textures() -> Array[Texture2D]:
	if not _map_bird_textures.is_empty():
		return _map_bird_textures
	var patterns: Array[PackedStringArray] = [
		PackedStringArray([
			"............",
			"..XX....XX..",
			".XXXX..XXXX.",
			"....XXXX....",
			".....XX.....",
			"............",
			"............",
			"............",
		]),
		PackedStringArray([
			"............",
			"............",
			"....XXXX....",
			"..XXXXXXXX..",
			".XX..XX..XX.",
			"............",
			"............",
			"............",
		]),
	]
	for pat in patterns:
		var img := Image.create(12, 8, false, Image.FORMAT_RGBA8)
		img.fill(Color(0, 0, 0, 0))
		for py in range(pat.size()):
			var row: String = pat[py]
			for px in range(row.length()):
				if row[px] == "X":
					img.set_pixel(px, py, Color(1.0, 1.0, 1.0, 1.0))
		_map_bird_textures.append(ImageTexture.create_from_image(img))
	return _map_bird_textures


func _setup_map_road_trail() -> void:
	if is_instance_valid(_map_road_container):
		return
	var map_content := %MapContent as Control
	var stage_nodes := %StageNodes as Control
	if not is_instance_valid(map_content):
		return

	_map_road_container = Control.new()
	_map_road_container.name = "MapGlowingRoadTrail"
	_map_road_container.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_map_road_container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	map_content.add_child(_map_road_container)
	if is_instance_valid(stage_nodes):
		map_content.move_child(_map_road_container, stage_nodes.get_index())

	var glow_tex := _get_or_create_map_glow_texture()
	var add_mat := CanvasItemMaterial.new()
	add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD

	_map_road_dots.clear()
	for seg_idx in range(MAP_STAGE_POSITIONS.size() - 1):
		var p0: Vector2 = MAP_STAGE_POSITIONS[seg_idx]
		var p1: Vector2 = MAP_STAGE_POSITIONS[seg_idx + 1]
		var dist := p0.distance_to(p1)
		var steps := maxi(5, int(dist / 34.0))
		for s in range(1, steps):
			var t := float(s) / float(steps)
			# Subtle organic road curve perpendicular to segment
			var perp := Vector2(-(p1.y - p0.y), p1.x - p0.x).normalized()
			var curve_dir := 1.0 if (seg_idx % 2 == 0) else -1.0
			var curve_offset := perp * sin(t * PI) * 14.0 * curve_dir
			var pos := p0.lerp(p1, t) + curve_offset

			var dot := TextureRect.new()
			dot.texture = glow_tex
			dot.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			dot.stretch_mode = TextureRect.STRETCH_SCALE
			dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
			dot.material = add_mat
			_map_road_container.add_child(dot)
			_map_road_dots.append({
				"node": dot,
				"pos": pos,
				"segment": seg_idx,
				"phase": float(seg_idx) * 0.9 + t * 3.1,
				"unlocked": false,
			})

	# Traveling golden guide sparks gliding upward along unlocked segments
	_map_road_sparks.clear()
	for i in range(7):
		var spark := TextureRect.new()
		spark.texture = glow_tex
		spark.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		spark.stretch_mode = TextureRect.STRETCH_SCALE
		spark.mouse_filter = Control.MOUSE_FILTER_IGNORE
		spark.material = add_mat
		spark.modulate = Color("FFE680", 0.92)
		_map_road_container.add_child(spark)
		_map_road_sparks.append({
			"node": spark,
			"progress": float(i) / 7.0,
			"speed": 0.14 + float(i % 3) * 0.03,
			"size": 11.0 + float(i % 2) * 3.0,
		})

	_refresh_map_road_trail_states()


func _refresh_map_road_trail_states() -> void:
	var highest_unlocked := mini(MAP_STAGES_COUNT, maxi(1, Global.highest_unlocked_stage))
	for d in _map_road_dots:
		var seg_idx: int = int(d["segment"])
		var is_unlocked := (seg_idx + 1) < highest_unlocked
		d["unlocked"] = is_unlocked
		var dot: TextureRect = d["node"]
		if is_instance_valid(dot):
			dot.modulate = Color("FFD45C", 0.78) if is_unlocked else Color("C8C2B0", 0.22)


func _layout_map_road_trail(scale_factor: float) -> void:
	if _map_road_dots.is_empty():
		return
	for d in _map_road_dots:
		var dot: TextureRect = d["node"]
		if not is_instance_valid(dot):
			continue
		var sz := (12.0 if bool(d["unlocked"]) else 7.0) * scale_factor
		var p: Vector2 = d["pos"] * scale_factor
		dot.size = Vector2(sz, sz)
		dot.position = p - Vector2(sz * 0.5, sz * 0.5)


func _setup_map_ambient_glows() -> void:
	if is_instance_valid(_map_ambient_glows_container):
		return
	var map_content := %MapContent as Control
	var stage_nodes := %StageNodes as Control
	if not is_instance_valid(map_content):
		return

	_map_ambient_glows_container = Control.new()
	_map_ambient_glows_container.name = "MapAmbientGlows"
	_map_ambient_glows_container.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_map_ambient_glows_container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	map_content.add_child(_map_ambient_glows_container)
	if is_instance_valid(stage_nodes):
		map_content.move_child(_map_ambient_glows_container, stage_nodes.get_index())

	var glow_tex := _get_or_create_map_glow_texture()
	var add_mat := CanvasItemMaterial.new()
	add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_map_ambient_glows.clear()

	# Zone 4 (Market Town): Warm amber lantern halos along the town streets & plazas
	var lantern_points: Array[Vector2] = [
		Vector2(62.0, 2930.0), Vector2(292.0, 2860.0),
		Vector2(142.0, 2740.0), Vector2(266.0, 2650.0),
		Vector2(54.0, 2520.0), Vector2(214.0, 2450.0),
		Vector2(304.0, 2340.0), Vector2(118.0, 2260.0),
		Vector2(252.0, 2170.0), Vector2(88.0, 2085.0),
	]
	for idx in range(lantern_points.size()):
		var halo := TextureRect.new()
		halo.texture = glow_tex
		halo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		halo.stretch_mode = TextureRect.STRETCH_SCALE
		halo.mouse_filter = Control.MOUSE_FILTER_IGNORE
		halo.material = add_mat
		_map_ambient_glows_container.add_child(halo)
		_map_ambient_glows.append({
			"node": halo,
			"kind": "lantern",
			"base_x": lantern_points[idx].x,
			"base_y": lantern_points[idx].y,
			"radius": 28.0 + float(idx % 3) * 8.0,
			"color": Color("FFBA4A"),
			"base_alpha": 0.42,
			"pulse_alpha": 0.16,
			"freq": 2.4 + float(idx % 4) * 0.55,
			"phase": float(idx) * 1.15,
		})

	# Zone 4 (Market Town): Gentle floating twilight fireflies
	for f_idx in range(10):
		var fly := TextureRect.new()
		fly.texture = glow_tex
		fly.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		fly.stretch_mode = TextureRect.STRETCH_SCALE
		fly.mouse_filter = Control.MOUSE_FILTER_IGNORE
		fly.material = add_mat
		_map_ambient_glows_container.add_child(fly)
		_map_ambient_glows.append({
			"node": fly,
			"kind": "firefly",
			"base_x": 38.0 + fmod(float(f_idx) * 71.0, 284.0),
			"base_y": ZONE_4_MIN_Y + 75.0 + float(f_idx) * 84.0,
			"radius": 6.5 + float(f_idx % 2) * 2.5,
			"color": Color("FFE88A"),
			"base_alpha": 0.58,
			"pulse_alpha": 0.35,
			"freq": 2.1 + float(f_idx % 3) * 0.65,
			"phase": float(f_idx) * 1.7,
			"drift_x": 12.0 + float(f_idx % 3) * 6.0,
			"drift_y": 9.0 + float(f_idx % 2) * 5.0,
		})

	# Zone 6 (Volcano & Demon Castle): Flickering torch braziers & magma/lava glow pools
	var lava_points: Array[Dictionary] = [
		{"pos": Vector2(68.0, 910.0), "r": 42.0, "col": Color("FF5A1F")},
		{"pos": Vector2(288.0, 840.0), "r": 46.0, "col": Color("FF6B24")},
		{"pos": Vector2(102.0, 725.0), "r": 36.0, "col": Color("FF4D1A")},
		{"pos": Vector2(298.0, 625.0), "r": 40.0, "col": Color("FF7E2B")},
		{"pos": Vector2(168.0, 520.0), "r": 34.0, "col": Color("FF5C1F")},
		{"pos": Vector2(64.0, 410.0), "r": 44.0, "col": Color("FF4818")},
		{"pos": Vector2(284.0, 325.0), "r": 38.0, "col": Color("FF7824")},
		{"pos": Vector2(128.0, 240.0), "r": 32.0, "col": Color("FF8C2B")},
		{"pos": Vector2(246.0, 180.0), "r": 36.0, "col": Color("FF6A20")},
		{"pos": Vector2(54.0, 125.0), "r": 30.0, "col": Color("FF9A36")},
		{"pos": Vector2(150.0, 95.0), "r": 32.0, "col": Color("FF9A36")},
		{"pos": Vector2(210.0, 72.0), "r": 42.0, "col": Color("FF4E1A")},
	]
	for idx in range(lava_points.size()):
		var item: Dictionary = lava_points[idx]
		var glow := TextureRect.new()
		glow.texture = glow_tex
		glow.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		glow.stretch_mode = TextureRect.STRETCH_SCALE
		glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
		glow.material = add_mat
		_map_ambient_glows_container.add_child(glow)
		_map_ambient_glows.append({
			"node": glow,
			"kind": "lava",
			"base_x": (item["pos"] as Vector2).x,
			"base_y": (item["pos"] as Vector2).y,
			"radius": float(item["r"]),
			"color": item["col"],
			"base_alpha": 0.44,
			"pulse_alpha": 0.22,
			"freq": 3.8 + float(idx % 5) * 0.95,
			"phase": float(idx) * 0.85,
		})


func _setup_map_birds() -> void:
	if is_instance_valid(_map_birds_container):
		return
	var map_content := %MapContent as Control
	if not is_instance_valid(map_content):
		return

	_map_birds_container = Control.new()
	_map_birds_container.name = "MapGlidingBirds"
	_map_birds_container.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_map_birds_container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	map_content.add_child(_map_birds_container)

	var frames := _get_or_create_map_bird_textures()
	_map_birds.clear()

	# Flocks gliding across Meadow (Zone 1), Autumn Valley (Zone 2), and Coastal Beach (Zone 3)
	var bird_specs: Array[Dictionary] = [
		{"x": 40.0,  "y": 5660.0, "sx": 22.0, "col": Color("24362E", 0.85), "w": 13.0, "fps": 5.8},
		{"x": 62.0,  "y": 5642.0, "sx": 21.0, "col": Color("24362E", 0.78), "w": 11.0, "fps": 6.2},
		{"x": 220.0, "y": 5290.0, "sx": -19.0, "col": Color("2A3D34", 0.82), "w": 12.0, "fps": 5.5},
		{"x": 244.0, "y": 5274.0, "sx": -18.5, "col": Color("2A3D34", 0.74), "w": 10.0, "fps": 6.0},
		{"x": 85.0,  "y": 4680.0, "sx": 24.0, "col": Color("4B2A1A", 0.84), "w": 13.0, "fps": 5.6},
		{"x": 110.0, "y": 4664.0, "sx": 23.0, "col": Color("4B2A1A", 0.76), "w": 11.0, "fps": 6.1},
		{"x": 270.0, "y": 4280.0, "sx": -21.0, "col": Color("54301E", 0.80), "w": 12.0, "fps": 5.4},
		{"x": 60.0,  "y": 3740.0, "sx": 26.0, "col": Color("FFF9EB", 0.92), "w": 14.0, "fps": 6.4},
		{"x": 88.0,  "y": 3722.0, "sx": 25.0, "col": Color("FFF9EB", 0.85), "w": 12.0, "fps": 6.8},
		{"x": 250.0, "y": 3340.0, "sx": -24.0, "col": Color("FFF9EB", 0.90), "w": 13.0, "fps": 6.2},
	]
	for idx in range(bird_specs.size()):
		var spec: Dictionary = bird_specs[idx]
		var bird := TextureRect.new()
		bird.texture = frames[0]
		bird.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		bird.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		bird.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		bird.modulate = spec["col"]
		bird.flip_h = float(spec["sx"]) < 0.0
		bird.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_map_birds_container.add_child(bird)
		_map_birds.append({
			"node": bird,
			"x": float(spec["x"]),
			"y": float(spec["y"]),
			"speed_x": float(spec["sx"]),
			"width": float(spec["w"]),
			"height": float(spec["w"]) * 0.68,
			"fps": float(spec["fps"]),
			"phase": float(idx) * 0.95,
			"amp": 6.0 + float(idx % 3) * 3.0,
		})


func _setup_map_mini_hero() -> void:
	if is_instance_valid(_map_mini_hero_container):
		return
	var stage_nodes := %StageNodes as Control
	if not is_instance_valid(stage_nodes):
		return

	_map_mini_hero_container = Control.new()
	_map_mini_hero_container.name = "MapMiniHeroAvatar"
	_map_mini_hero_container.size = Vector2(88.0, 92.0)
	_map_mini_hero_container.z_index = 6
	_map_mini_hero_container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage_nodes.add_child(_map_mini_hero_container)

	_map_mini_hero_aura = TextureRect.new()
	_map_mini_hero_aura.name = "HeroGroundAura"
	_map_mini_hero_aura.texture = _get_or_create_map_glow_texture()
	_map_mini_hero_aura.size = Vector2(74.0, 32.0)
	_map_mini_hero_aura.position = Vector2(7.0, 62.0)
	_map_mini_hero_aura.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_map_mini_hero_aura.stretch_mode = TextureRect.STRETCH_SCALE
	_map_mini_hero_aura.modulate = Color("FFD966", 0.58)
	_map_mini_hero_aura.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var aura_mat := CanvasItemMaterial.new()
	aura_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_map_mini_hero_aura.material = aura_mat
	_map_mini_hero_container.add_child(_map_mini_hero_aura)

	_map_mini_hero_shadow = Panel.new()
	_map_mini_hero_shadow.name = "HeroShadow"
	_map_mini_hero_shadow.size = Vector2(44.0, 14.0)
	_map_mini_hero_shadow.position = Vector2(22.0, 71.0)
	_map_mini_hero_shadow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sh_style := StyleBoxFlat.new()
	sh_style.bg_color = Color(0.06, 0.11, 0.08, 0.52)
	sh_style.set_corner_radius_all(8)
	_map_mini_hero_shadow.add_theme_stylebox_override("panel", sh_style)
	_map_mini_hero_container.add_child(_map_mini_hero_shadow)

	_map_mini_hero_sprite = TextureRect.new()
	_map_mini_hero_sprite.name = "HeroSprite"
	_map_mini_hero_sprite.size = Vector2(92.0, 92.0)
	_map_mini_hero_sprite.position = Vector2(-2.0, -4.0)
	_map_mini_hero_sprite.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_map_mini_hero_sprite.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_map_mini_hero_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_map_mini_hero_sprite.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_map_mini_hero_container.add_child(_map_mini_hero_sprite)

	# Rising golden Qi sparkles around the Mini Hero
	_map_mini_hero_sparks.clear()
	var sparkle_frames := _get_or_create_map_sparkle_textures()
	for s_idx in range(3):
		var sp := TextureRect.new()
		sp.texture = sparkle_frames[0]
		sp.size = Vector2(10.0, 10.0)
		sp.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		sp.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		sp.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		sp.modulate = Color("FFE680", 0.9)
		sp.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_map_mini_hero_container.add_child(sp)
		_map_mini_hero_sparks.append({
			"node": sp,
			"x": 18.0 + float(s_idx) * 24.0,
			"phase": float(s_idx) * 2.1,
		})

	# Floating "★ YOU" warrior tag above the Mini Hero
	_map_mini_hero_tag = PanelContainer.new()
	_map_mini_hero_tag.name = "HeroFloatingTag"
	_map_mini_hero_tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tag_style := StyleBoxFlat.new()
	tag_style.bg_color = Color("13241D", 0.92)
	tag_style.border_color = AMBER_GOLD
	tag_style.set_border_width_all(2)
	tag_style.set_corner_radius_all(8)
	tag_style.content_margin_left = 7
	tag_style.content_margin_right = 7
	tag_style.content_margin_top = 1
	tag_style.content_margin_bottom = 2
	_map_mini_hero_tag.add_theme_stylebox_override("panel", tag_style)
	var tag_lbl := Label.new()
	tag_lbl.text = "★ YOU"
	tag_lbl.add_theme_font_override("font", FONT_PIXEL_BOLD)
	tag_lbl.add_theme_font_size_override("font_size", 13)
	tag_lbl.add_theme_color_override("font_color", Color("FFE88A"))
	tag_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tag_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_map_mini_hero_tag.add_child(tag_lbl)
	_map_mini_hero_tag.position = Vector2(14.0, -24.0)
	_map_mini_hero_container.add_child(_map_mini_hero_tag)

	_reload_mini_hero_frames(Global.selected_character)


func _reload_mini_hero_frames(character_choice: String) -> void:
	var gender := character_choice.to_lower()
	if gender != "male" and gender != "female":
		gender = "male"
	if gender == _map_mini_hero_gender and not _map_mini_hero_frames.is_empty():
		return
	_map_mini_hero_gender = gender
	_map_mini_hero_frames.clear()
	for idx in range(4):
		var path := "res://assets/characters/%s/idle/idle_%d.png" % [gender, idx]
		if ResourceLoader.exists(path):
			var tex := load(path) as Texture2D
			if tex != null:
				_map_mini_hero_frames.append(tex)
	if is_instance_valid(_map_mini_hero_sprite) and not _map_mini_hero_frames.is_empty():
		_map_mini_hero_sprite.texture = _map_mini_hero_frames[0]


func _update_map_mini_hero(stage: int) -> void:
	if not is_instance_valid(_map_mini_hero_container):
		_setup_map_mini_hero()
	if not is_instance_valid(_map_mini_hero_container):
		return
	_reload_mini_hero_frames(Global.selected_character)

	var clamped_stage := clampi(stage, 1, _stage_buttons.size())
	if clamped_stage < 1 or clamped_stage > _stage_buttons.size():
		_map_mini_hero_container.visible = false
		return

	var target_btn := _stage_buttons[clamped_stage - 1]
	var art_pos: Vector2 = MAP_STAGE_POSITIONS[clamped_stage - 1]
	# Stand on the inward side of the stage node so the hero never clips the map edge
	var stand_on_left := art_pos.x >= (MAP_ART_WIDTH * 0.5)
	var offset_x := -76.0 if stand_on_left else (target_btn.size.x - 10.0)
	var offset_y := target_btn.size.y * 0.5 - 66.0
	_map_mini_hero_base_pos = target_btn.position + Vector2(offset_x, offset_y)
	_map_mini_hero_container.position = _map_mini_hero_base_pos
	_map_mini_hero_container.visible = true
	if is_instance_valid(_map_mini_hero_sprite):
		# Face inward toward the stage node
		_map_mini_hero_sprite.flip_h = not stand_on_left


func _update_map_life_animations(delta: float, scale_factor: float) -> void:
	_map_life_time += delta

	# 1. Mini Hero Avatar idle animation, gentle bob & synced character check
	if is_instance_valid(_map_mini_hero_container) and _map_mini_hero_container.visible:
		var expected_gender := Global.selected_character.to_lower()
		if expected_gender != "male" and expected_gender != "female":
			expected_gender = "male"
		if expected_gender != _map_mini_hero_gender:
			_reload_mini_hero_frames(expected_gender)
		if is_instance_valid(_map_mini_hero_sprite) and not _map_mini_hero_frames.is_empty():
			var frame_idx := int(_map_life_time * 5.5) % _map_mini_hero_frames.size()
			_map_mini_hero_sprite.texture = _map_mini_hero_frames[frame_idx]
			_map_mini_hero_sprite.position.y = -4.0 + sin(_map_life_time * 3.0) * 3.5
		if is_instance_valid(_map_mini_hero_tag):
			_map_mini_hero_tag.position.y = -24.0 + sin(_map_life_time * 3.0 + 0.6) * 2.5
		if is_instance_valid(_map_mini_hero_aura):
			_map_mini_hero_aura.modulate.a = 0.48 + 0.24 * sin(_map_life_time * 3.4)
		var hero_sp_frames := _get_or_create_map_sparkle_textures()
		for sp_item in _map_mini_hero_sparks:
			var sp_node: TextureRect = sp_item["node"]
			if not is_instance_valid(sp_node):
				continue
			var cycle := fmod(_map_life_time * 0.75 + float(sp_item["phase"]), 1.0)
			sp_node.position = Vector2(float(sp_item["x"]) + sin(cycle * TAU) * 5.0, 68.0 - cycle * 66.0)
			sp_node.modulate.a = sin(cycle * PI) * 0.92
			if not hero_sp_frames.is_empty():
				sp_node.texture = hero_sp_frames[int(_map_life_time * 6.0 + float(sp_item["phase"])) % hero_sp_frames.size()]

	# 1b. Animated Pixel FX Sprites (Castle Torch Flames, Volcano Smoke Plumes, Butterflies, Ocean Sparkles)
	var flame_frames := _get_or_create_map_flame_textures()
	var butterfly_frames := _get_or_create_map_butterfly_textures()
	var sparkle_frames := _get_or_create_map_sparkle_textures()
	for fx in _map_fx_sprites:
		var fx_node: TextureRect = fx["node"]
		if not is_instance_valid(fx_node):
			continue
		var fx_kind: String = str(fx["kind"])
		var ph: float = float(fx["phase"])
		var fw: float = float(fx["width"]) * scale_factor
		var fh: float = float(fx["height"]) * scale_factor
		if fx_kind == "torch_flame":
			if not flame_frames.is_empty():
				fx_node.texture = flame_frames[int(_map_life_time * 9.0 + ph) % flame_frames.size()]
			var pulse := 1.0 + sin(_map_life_time * 7.5 + ph) * 0.12
			fx_node.size = Vector2(fw * pulse, fh * pulse)
			fx_node.position = Vector2(float(fx["x"]) * scale_factor - fx_node.size.x * 0.5, float(fx["y"]) * scale_factor - fx_node.size.y)
		elif fx_kind == "volcano_smoke":
			var cycle := fmod(_map_life_time * float(fx["speed"]) + ph, 1.0)
			var sx := (float(fx["x"]) + cycle * 26.0 + sin(cycle * TAU + ph) * 6.0) * scale_factor
			var sy := (float(fx["y"]) - cycle * 95.0) * scale_factor
			var sc := 0.55 + cycle * 1.15
			fx_node.size = Vector2(fw * sc, fh * sc)
			fx_node.position = Vector2(sx - fx_node.size.x * 0.5, sy - fx_node.size.y * 0.5)
			fx_node.modulate.a = sin(cycle * PI) * 0.48
		elif fx_kind == "butterfly":
			if not butterfly_frames.is_empty():
				fx_node.texture = butterfly_frames[int(_map_life_time * 8.5 + ph) % butterfly_frames.size()]
			var bx := (float(fx["x"]) + sin(_map_life_time * 0.9 + ph) * 28.0) * scale_factor
			var by := (float(fx["y"]) + cos(_map_life_time * 1.45 + ph * 1.3) * 16.0) * scale_factor
			fx_node.size = Vector2(fw, fh)
			fx_node.position = Vector2(bx, by)
		elif fx_kind == "water_sparkle":
			if not sparkle_frames.is_empty():
				fx_node.texture = sparkle_frames[int(_map_life_time * 4.2 + ph) % sparkle_frames.size()]
			var tw := maxf(0.0, sin(_map_life_time * 3.1 + ph))
			fx_node.size = Vector2(fw, fh)
			fx_node.position = Vector2(float(fx["x"]) * scale_factor, float(fx["y"]) * scale_factor)
			fx_node.modulate.a = tw * 0.85

	# 2. Glowing Road Trail pulse wave & traveling golden sparks
	var highest_unlocked := mini(MAP_STAGES_COUNT, maxi(1, Global.highest_unlocked_stage))
	for d in _map_road_dots:
		if not bool(d["unlocked"]):
			continue
		var dot: TextureRect = d["node"]
		if is_instance_valid(dot):
			var wave := 0.55 + 0.40 * sin(_map_life_time * 2.8 - float(d["phase"]))
			dot.modulate.a = wave

	var unlocked_segs := maxi(0, highest_unlocked - 1)
	for sp in _map_road_sparks:
		var spark: TextureRect = sp["node"]
		if not is_instance_valid(spark):
			continue
		if unlocked_segs <= 0:
			spark.visible = false
			continue
		spark.visible = true
		var prog: float = fmod(float(sp["progress"]) + delta * float(sp["speed"]), 1.0)
		sp["progress"] = prog
		var total_f := prog * float(unlocked_segs)
		var seg_idx := mini(unlocked_segs - 1, int(total_f))
		var seg_t := total_f - float(seg_idx)
		var p0: Vector2 = MAP_STAGE_POSITIONS[seg_idx]
		var p1: Vector2 = MAP_STAGE_POSITIONS[seg_idx + 1]
		var perp := Vector2(-(p1.y - p0.y), p1.x - p0.x).normalized()
		var curve_dir := 1.0 if (seg_idx % 2 == 0) else -1.0
		var pos := (p0.lerp(p1, seg_t) + perp * sin(seg_t * PI) * 14.0 * curve_dir) * scale_factor
		var sz := float(sp["size"]) * scale_factor
		spark.size = Vector2(sz, sz)
		spark.position = pos - Vector2(sz * 0.5, sz * 0.5)
		spark.modulate.a = 0.55 + 0.42 * sin(_map_life_time * 6.0 + prog * 12.0)

	# 3. Market Town lantern halos, fireflies & Volcano/Castle flickering torches + lava glow
	for g in _map_ambient_glows:
		var node: TextureRect = g["node"]
		if not is_instance_valid(node):
			continue
		var kind: String = str(g["kind"])
		var freq: float = float(g["freq"])
		var phase: float = float(g["phase"])
		var flicker := sin(_map_life_time * freq + phase) * 0.65 + sin(_map_life_time * (freq * 1.73) + phase * 1.4) * 0.35
		var rad := float(g["radius"]) * (1.0 + flicker * (0.14 if kind == "lava" else 0.08)) * scale_factor
		var bx: float = float(g["base_x"])
		var by: float = float(g["base_y"])
		if kind == "firefly":
			bx += sin(_map_life_time * 0.85 + phase) * float(g["drift_x"])
			by += cos(_map_life_time * 1.15 + phase * 1.3) * float(g["drift_y"])
		node.size = Vector2(rad * 2.0, rad * 2.0)
		node.position = Vector2(bx * scale_factor - rad, by * scale_factor - rad)
		var col: Color = g["color"]
		col.a = clampf(float(g["base_alpha"]) + flicker * float(g["pulse_alpha"]), 0.08, 0.95)
		node.modulate = col

	# 4. Gliding & flapping birds across Meadow, Autumn, and Beach
	var bird_frames := _get_or_create_map_bird_textures()
	if not bird_frames.is_empty():
		for b in _map_birds:
			var bird: TextureRect = b["node"]
			if not is_instance_valid(bird):
				continue
			var bx: float = float(b["x"]) + float(b["speed_x"]) * delta
			var bw: float = float(b["width"])
			if float(b["speed_x"]) > 0.0 and bx > MAP_ART_WIDTH + 24.0:
				bx = -bw - 24.0
			elif float(b["speed_x"]) < 0.0 and bx < -bw - 24.0:
				bx = MAP_ART_WIDTH + 24.0
			b["x"] = bx
			var by: float = float(b["y"]) + sin(_map_life_time * 1.7 + float(b["phase"])) * float(b["amp"])
			var f_idx := int(_map_life_time * float(b["fps"]) + float(b["phase"])) % bird_frames.size()
			bird.texture = bird_frames[f_idx]
			bird.size = Vector2(bw * scale_factor, float(b["height"]) * scale_factor)
			bird.position = Vector2(bx * scale_factor, by * scale_factor)


func _get_or_create_map_flame_textures() -> Array[Texture2D]:
	if not _map_flame_textures.is_empty():
		return _map_flame_textures
	var frames_art: Array[PackedStringArray] = [
		PackedStringArray([
			"....R...",
			"...ROR..",
			"...OYO..",
			"..ROYYR.",
			"..OYWYO.",
			"..OYYYO.",
			"...OOO..",
			"........",
		]),
		PackedStringArray([
			"...R....",
			"..ROR...",
			"...OYR..",
			"..RYYOR.",
			"..OYWYO.",
			"..OYYYO.",
			"...OOO..",
			"........",
		]),
		PackedStringArray([
			".....R..",
			"....ROR.",
			"...ROYO.",
			"..ROYYR.",
			"..OYYWO.",
			"..OYYYO.",
			"...OOO..",
			"........",
		]),
		PackedStringArray([
			"....R...",
			"...R.OR.",
			"..ROYO..",
			"..OYYOR.",
			"..OYWYO.",
			"..OYYYO.",
			"...OOO..",
			"........",
		]),
	]
	var palette := {
		"R": Color("D9381E", 0.95),
		"O": Color("FF7B1C", 0.98),
		"Y": Color("FFD94A", 1.0),
		"W": Color("FFF8D6", 1.0),
	}
	for art in frames_art:
		var img := Image.create(8, 8, false, Image.FORMAT_RGBA8)
		img.fill(Color(0, 0, 0, 0))
		for py in range(art.size()):
			var row: String = art[py]
			for px in range(row.length()):
				var ch: String = row[px]
				if palette.has(ch):
					img.set_pixel(px, py, palette[ch])
		_map_flame_textures.append(ImageTexture.create_from_image(img))
	return _map_flame_textures


func _get_or_create_map_butterfly_textures() -> Array[Texture2D]:
	if not _map_butterfly_textures.is_empty():
		return _map_butterfly_textures
	var patterns: Array[PackedStringArray] = [
		PackedStringArray([
			".XX..XX.",
			"XXXX.XXX",
			".XXXXXX.",
			"..X..X..",
			"........",
		]),
		PackedStringArray([
			"........",
			"..XXXX..",
			"..XXXX..",
			"..X..X..",
			"........",
		]),
	]
	for pat in patterns:
		var img := Image.create(8, 5, false, Image.FORMAT_RGBA8)
		img.fill(Color(0, 0, 0, 0))
		for py in range(pat.size()):
			var row: String = pat[py]
			for px in range(row.length()):
				if row[px] == "X":
					img.set_pixel(px, py, Color(1.0, 1.0, 1.0, 1.0))
		_map_butterfly_textures.append(ImageTexture.create_from_image(img))
	return _map_butterfly_textures


func _get_or_create_map_sparkle_textures() -> Array[Texture2D]:
	if not _map_sparkle_textures.is_empty():
		return _map_sparkle_textures
	var patterns: Array[PackedStringArray] = [
		PackedStringArray([
			"...X...",
			"...X...",
			"..XXX..",
			"XXXXXXX",
			"..XXX..",
			"...X...",
			"...X...",
		]),
		PackedStringArray([
			".......",
			"...X...",
			"..XXX..",
			".XXXXX.",
			"..XXX..",
			"...X...",
			".......",
		]),
	]
	for pat in patterns:
		var img := Image.create(7, 7, false, Image.FORMAT_RGBA8)
		img.fill(Color(0, 0, 0, 0))
		for py in range(pat.size()):
			var row: String = pat[py]
			for px in range(row.length()):
				if row[px] == "X":
					img.set_pixel(px, py, Color(1.0, 1.0, 1.0, 1.0))
		_map_sparkle_textures.append(ImageTexture.create_from_image(img))
	return _map_sparkle_textures


func _setup_map_fx_sprites() -> void:
	if is_instance_valid(_map_fx_sprites_container):
		return
	var map_content := %MapContent as Control
	var stage_nodes := %StageNodes as Control
	if not is_instance_valid(map_content):
		return

	_map_fx_sprites_container = Control.new()
	_map_fx_sprites_container.name = "MapAnimatedFXSprites"
	_map_fx_sprites_container.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_map_fx_sprites_container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	map_content.add_child(_map_fx_sprites_container)
	if is_instance_valid(stage_nodes):
		map_content.move_child(_map_fx_sprites_container, stage_nodes.get_index())

	_map_fx_sprites.clear()
	var flame_frames := _get_or_create_map_flame_textures()
	var butterfly_frames := _get_or_create_map_butterfly_textures()
	var sparkle_frames := _get_or_create_map_sparkle_textures()
	var glow_tex := _get_or_create_map_glow_texture()

	# Zone 6: Real animated pixel torch flames on Demon Castle braziers & volcanic vents
	var torch_coords: Array[Vector2] = [
		Vector2(230.0, 134.0), # Demon Castle left gate brazier
		Vector2(330.0, 134.0), # Demon Castle right gate brazier
		Vector2(278.0, 68.0),  # Demon Castle upper battlement flame
		Vector2(182.0, 326.0), # Castle approach torch
		Vector2(284.0, 540.0), # Volcanic ridge brazier
		Vector2(76.0, 886.0),  # Volcano entrance brazier
	]
	for idx in range(torch_coords.size()):
		var fl := TextureRect.new()
		fl.texture = flame_frames[0]
		fl.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		fl.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		fl.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		fl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_map_fx_sprites_container.add_child(fl)
		_map_fx_sprites.append({
			"node": fl,
			"kind": "torch_flame",
			"x": torch_coords[idx].x,
			"y": torch_coords[idx].y,
			"width": 16.0,
			"height": 20.0,
			"phase": float(idx) * 1.1,
		})

	# Zone 6: Rising volcano crater ash smoke puffs
	for s_idx in range(6):
		var sm := TextureRect.new()
		sm.texture = glow_tex
		sm.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		sm.stretch_mode = TextureRect.STRETCH_SCALE
		sm.modulate = Color("2A1C24", 0.45)
		sm.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_map_fx_sprites_container.add_child(sm)
		_map_fx_sprites.append({
			"node": sm,
			"kind": "volcano_smoke",
			"x": 164.0 + float(s_idx % 2) * 8.0,
			"y": 54.0,
			"width": 36.0,
			"height": 28.0,
			"speed": 0.16 + float(s_idx % 3) * 0.03,
			"phase": float(s_idx) / 6.0,
		})

	# Zone 1 (Meadow): Fluttering sky-blue & golden butterflies
	var bf_specs: Array[Dictionary] = [
		{"x": 86.0, "y": 5760.0, "col": Color("FFE066")},
		{"x": 274.0, "y": 5640.0, "col": Color("7AD7FF")},
		{"x": 118.0, "y": 5420.0, "col": Color("FFB3E6")},
		{"x": 248.0, "y": 5240.0, "col": Color("FFE066")},
		{"x": 74.0, "y": 5110.0, "col": Color("7AD7FF")},
	]
	for idx in range(bf_specs.size()):
		var spec: Dictionary = bf_specs[idx]
		var bf := TextureRect.new()
		bf.texture = butterfly_frames[0]
		bf.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		bf.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		bf.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		bf.modulate = spec["col"]
		bf.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_map_fx_sprites_container.add_child(bf)
		_map_fx_sprites.append({
			"node": bf,
			"kind": "butterfly",
			"x": float(spec["x"]),
			"y": float(spec["y"]),
			"width": 11.0,
			"height": 8.0,
			"phase": float(idx) * 1.4,
		})

	# Zone 3 (Coastal Beach): Twinkling sunlit ocean water sparkles
	var wave_points: Array[Vector2] = [
		Vector2(34.0, 3840.0), Vector2(316.0, 3760.0),
		Vector2(42.0, 3620.0), Vector2(304.0, 3490.0),
		Vector2(28.0, 3360.0), Vector2(320.0, 3260.0),
		Vector2(56.0, 3170.0), Vector2(292.0, 3110.0),
	]
	for idx in range(wave_points.size()):
		var ws := TextureRect.new()
		ws.texture = sparkle_frames[0]
		ws.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ws.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ws.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		ws.modulate = Color("FFFDF2", 0.85)
		ws.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_map_fx_sprites_container.add_child(ws)
		_map_fx_sprites.append({
			"node": ws,
			"kind": "water_sparkle",
			"x": wave_points[idx].x,
			"y": wave_points[idx].y,
			"width": 9.0,
			"height": 9.0,
			"phase": float(idx) * 0.9,
		})


func _toggle_auto_demo() -> void:
	AudioManager.play_ui_click()
	if _auto_demo_active:
		_stop_auto_demo()
		return
	_auto_demo_active = true
	_auto_demo_generation += 1
	_auto_demo_stage = 1
	if is_instance_valid(_battle_panel):
		_battle_panel.set_auto_play_enabled(true)
	if is_instance_valid(_auto_demo_btn):
		_auto_demo_btn.text = "■ STOP DEMO"
		_apply_pixel_button_theme(_auto_demo_btn, CRIMSON, CRIMSON_SHADOW, JADE_SHADOW, 13, WHITE, Vector2(138, 38))
	_run_auto_demo_step(_auto_demo_generation)


func _stop_auto_demo() -> void:
	_auto_demo_active = false
	_auto_demo_generation += 1
	if _auto_demo_scroll_tween != null and _auto_demo_scroll_tween.is_valid():
		_auto_demo_scroll_tween.kill()
	if is_instance_valid(_battle_panel):
		_battle_panel.set_auto_play_enabled(false)
	if is_instance_valid(_auto_demo_btn):
		_auto_demo_btn.text = "▶ AUTO DEMO"
		_apply_pixel_button_theme(_auto_demo_btn, Color("18261F"), AMBER_GOLD, Color("0C1510"), 13, Color("FFE88A"), Vector2(138, 38))


func _auto_equip_best_powers() -> bool:
	var unlocked: Array[String] = []
	for pid in Global.unlocked_powerups:
		var sid := str(pid).strip_edges()
		if not sid.is_empty() and not unlocked.has(sid):
			unlocked.append(sid)
	if unlocked.is_empty():
		return false
	# Prioritize fun, visually expressive powers (active + passive mix)
	var priority := ["erasure", "time_stop", "frenzy", "double_score", "the_truth", "super_saiyan", "second_wind", "one_above_all"]
	var desired: Array[String] = []
	for p in priority:
		if unlocked.has(p) and desired.size() < 3:
			desired.append(p)
	for p in unlocked:
		if not desired.has(p) and desired.size() < 3:
			desired.append(p)
	var changed := desired != Global.equipped_powerups
	if changed:
		Global.set_equipped_powerups(desired)
	return changed


func _smooth_scroll_map_to_stage(stage: int, duration: float = 0.72) -> void:
	if not has_node("%PlayScroll") or not has_node("%MapContent"):
		return
	var play_scroll := %PlayScroll as ScrollContainer
	var map_content := %MapContent as Control
	var clamped := clampi(stage, 1, MAP_STAGE_POSITIONS.size())
	var scale_factor := map_content.size.x / MAP_ART_WIDTH
	if scale_factor <= 0.0:
		scale_factor = 2.0
	var target_y := MAP_STAGE_POSITIONS[clamped - 1].y * scale_factor - play_scroll.size.y * 0.48
	var max_scroll := maxf(0.0, map_content.custom_minimum_size.y - play_scroll.size.y)
	var clamped_y := int(clampf(target_y, 0.0, max_scroll))
	if _auto_demo_scroll_tween != null and _auto_demo_scroll_tween.is_valid():
		_auto_demo_scroll_tween.kill()
	_auto_demo_scroll_tween = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	_auto_demo_scroll_tween.tween_property(play_scroll, "scroll_vertical", clamped_y, duration)


func _run_auto_demo_step(gen: int) -> void:
	if not _auto_demo_active or gen != _auto_demo_generation:
		return
	if _auto_demo_stage > MAX_STAGES:
		_stop_auto_demo()
		return

	# Dismiss any lingering tutorial popups on the map
	if is_instance_valid(_tutorial_guide) and _tutorial_guide.visible:
		_tutorial_guide.visible = false

	# Auto-equip newly unlocked Battle Powers and briefly show the Powers Altar after boss clears
	var newly_equipped := _auto_equip_best_powers()
	if newly_equipped and _auto_demo_stage > 1:
		show_app_tab(AppTab.POWERS)
		await get_tree().create_timer(1.15).timeout
		if not _auto_demo_active or gen != _auto_demo_generation:
			return
		show_app_tab(AppTab.PLAY)
		await get_tree().create_timer(0.35).timeout
		if not _auto_demo_active or gen != _auto_demo_generation:
			return

	# Ensure stage is unlocked so the demo marches cleanly 1 -> 20 -> 21
	if not Global.is_stage_unlocked(_auto_demo_stage):
		Global.highest_unlocked_stage = maxi(Global.highest_unlocked_stage, _auto_demo_stage)
		_refresh_stage_map()

	# Smoothly glide the World Map camera to the target stage so the player watches the Map movement
	var visual_stage := mini(_auto_demo_stage, MAP_STAGES_COUNT)
	_current_displayed_stage = _auto_demo_stage
	_update_map_mini_hero(visual_stage)
	_smooth_scroll_map_to_stage(visual_stage, 0.72)
	await get_tree().create_timer(1.15).timeout
	if not _auto_demo_active or gen != _auto_demo_generation:
		return

	if _auto_demo_stage == 21:
		# Highlight & pulse the left-side Celestial Sovereign Raid card before entering!
		_pulse_side_raid_button(false)
		await get_tree().create_timer(0.65).timeout
		if not _auto_demo_active or gen != _auto_demo_generation:
			return
		_on_raid_boss_side_pressed()
	else:
		_on_play_stage_pressed()

	# Dismiss boss intro tutorial if it popped up on the Stage Choice modal
	if is_instance_valid(_tutorial_guide) and _tutorial_guide.visible:
		await get_tree().create_timer(0.95).timeout
		if not _auto_demo_active or gen != _auto_demo_generation:
			return
		_tutorial_guide.visible = false

	# Pause briefly so the Stage Choice modal is clearly visible, then enter Battle!
	await get_tree().create_timer(0.55).timeout
	if not _auto_demo_active or gen != _auto_demo_generation:
		return
	_close_stage_choice()
	if is_instance_valid(_battle_panel):
		_battle_panel.set_auto_play_enabled(true)
	_start_battle(_pending_stage_choice, _pending_stage_vocabulary)
