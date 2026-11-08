extends Control
## Mandarin Conquest app shell and navigation for the full 20-stage campaign.

enum FlowScreen { TITLE, AUTH, WELCOME, CHARACTER_SELECT, APP }
enum AppTab { PLAY, CODEX, POWERS, PROFILE, SETTINGS, LEADERBOARDS }

const SESSION_PATH := "user://session.cfg"
const MAX_STAGES := 20
const BOSS_STAGES: Array[int] = [3, 6, 9, 12, 15, 18, 20]
const MAP_ART_WIDTH := 360.0
const MAP_ART_HEIGHT := 6000.0
const MAP_STAGE_POSITIONS: Array[Vector2] = [
	# Zone 1 (Meadow, Stages 1..3)
	Vector2(180, 5846), # Stage 1 (Meadow road entrance circle)
	Vector2(265, 5546), # Stage 2 (Meadow road right circle)
	Vector2(180, 5246), # Stage 3 (Boss - Meadow gateway circle)
	# Zone 2 (Autumn, Stages 4..6)
	Vector2(95, 4946),  # Stage 4 (Autumn road left circle)
	Vector2(180, 4646), # Stage 5 (Autumn road center circle)
	Vector2(265, 4346), # Stage 6 (Boss - Autumn harvest circle)
	# Zone 3 (Beach, Stages 7..9)
	Vector2(180, 4046), # Stage 7 (Beach road entrance circle)
	Vector2(95, 3746),  # Stage 8 (Beach road left bend circle)
	Vector2(180, 3446), # Stage 9 (Boss - Coastal shore circle)
	# Zone 4 (Town, Stages 10..12)
	Vector2(265, 3146), # Stage 10 (Town entrance cobblestone circle)
	Vector2(180, 2846), # Stage 11 (Town street center circle)
	Vector2(95, 2548),  # Stage 12 (Boss - Town upper circle)
	# Zone 5 (Snow, Stages 13..15)
	Vector2(180, 2246), # Stage 13 (Snowy road entrance circle)
	Vector2(265, 1946), # Stage 14 (Mid snow path right circle)
	Vector2(180, 1635), # Stage 15 (Boss - Mountain summit circle)
	# Zone 6 (Volcano / Castle, Stages 16..20)
	Vector2(95, 1346),  # Stage 16 (Volcano lower left circle)
	Vector2(180, 1046), # Stage 17 (Volcanic center road circle)
	Vector2(265, 736),  # Stage 18 (Boss - Volcanic ridge circle)
	Vector2(180, 446),  # Stage 19 (Castle approach center circle)
	Vector2(95, 148),   # Stage 20 (Final Boss - Demon Castle circle)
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
const POWERUP_CATALOG := preload("res://combat/powerup_catalog.gd")
const STAGE_NODE_ATLAS: Texture2D = preload("res://assets/map_nodes/level_node.png")
const WELCOME_SECONDS := 1.35
const NORMAL_NODE_SIZE := Vector2(96, 96)
const BOSS_NODE_SIZE := Vector2(136, 136)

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

const ZONE_1_MIN_Y := 5070.0
const ZONE_1_MAX_Y := 5950.0
const ZONE_2_MIN_Y := 4170.0
const ZONE_2_MAX_Y := 5070.0
const ZONE_3_MIN_Y := 3270.0
const ZONE_3_MAX_Y := 4170.0

var _auth_is_sign_up := true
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
var _map_touch_active := false
var _title_logo: TextureRect = null
var _auth_title_logo: TextureRect = null
var _title_logo_tween: Tween = null
var _start_label_tween: Tween = null
var _title_leaving := false
var _codex_page: Control
var _codex_list: VBoxContainer
var _codex_search: LineEdit
var _codex_category: OptionButton
var _codex_audio: AudioStreamPlayer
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
var _profile_settings_button: Button
var _profile_progress_label: Label
var _profile_email_label: Label
var _sync_status_label: Label
var _settings_sync_button: Button
var _codex_entries: Array[Dictionary] = []
var _board_mode := 0
var _leaderboard_entries: Array[Dictionary] = []
var _leaderboard_request_pending := false

var _character_select_screen: Control
var _selected_character_choice: String = "male"
var _char_select_male_card: PanelContainer
var _char_select_female_card: PanelContainer
var _char_select_male_badge: Label
var _char_select_female_badge: Label
var _confirm_character_btn: Button
var _from_auth_flow := false


func _build_updated_app_ui() -> void:
	# Convert the old three-action dock into the four-tab app navigation.
	%HeaderMandarin.add_theme_font_size_override("font_size", 22)
	%HeaderConquest.add_theme_font_size_override("font_size", 20)
	%TitleBlock.custom_minimum_size.x = 164
	%TitleBlock.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	var play_button := %NavPlayButton as Button
	play_button.get_parent().remove_child(play_button)
	%NavBar.get_node("NavRow").add_child(play_button)
	play_button.owner = self
	play_button.unique_name_in_owner = true
	%NavBar.get_node("NavRow").move_child(play_button, 1)
	play_button.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	play_button.custom_minimum_size = Vector2.ZERO
	play_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	%NavBar.get_node("NavRow/PlaySlot").queue_free()
	%NavMenusButton.text = "📖\nCodex"
	%NavProfileButton.text = "👤\nProfile"
	play_button.text = "🗺\nPlay"
	var powers_button := Button.new()
	powers_button.name = "NavPowersButton"
	powers_button.text = "⚡\nPowers"
	powers_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	%NavBar.get_node("NavRow").add_child(powers_button)
	powers_button.owner = self
	powers_button.unique_name_in_owner = true
	%NavBar.get_node("NavRow").move_child(powers_button, 2)
	%NavMenusButton.custom_minimum_size = Vector2.ZERO
	%NavProfileButton.custom_minimum_size = Vector2.ZERO
	%NavMenusButton.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	%NavProfileButton.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	%LeaderboardsBlock.visible = false
	var header_player := HBoxContainer.new()
	header_player.name = "PlayerAndScore"
	header_player.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header_player.alignment = BoxContainer.ALIGNMENT_END
	header_player.size_flags_vertical = Control.SIZE_EXPAND_FILL
	header_player.add_theme_constant_override("separation", 6)
	%HeaderBar.get_node("HeaderMargin/HeaderRow").add_child(header_player)
	var avatar := Label.new()
	avatar.text = "👤"
	avatar.add_theme_font_size_override("font_size", 22)
	header_player.add_child(avatar)
	var identity := VBoxContainer.new()
	identity.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	identity.add_theme_constant_override("separation", 0)
	identity.alignment = BoxContainer.ALIGNMENT_CENTER
	_header_name = Label.new()
	_header_name.text = "Guest"
	_header_name.add_theme_font_size_override("font_size", 14)
	_header_name.add_theme_color_override("font_color", CHARCOAL)
	_header_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	identity.add_child(_header_name)
	_header_score = Label.new()
	_header_score.text = "0 pts"
	_header_score.add_theme_font_size_override("font_size", 13)
	_header_score.add_theme_color_override("font_color", CHARCOAL)
	_header_score.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	identity.add_child(_header_score)
	header_player.add_child(identity)
	var trophy := %LeaderboardsButton as Button
	trophy.get_parent().remove_child(trophy)
	trophy.custom_minimum_size = Vector2(46, 46)
	trophy.text = "🏆"
	header_player.add_child(trophy)
	trophy.owner = self
	trophy.unique_name_in_owner = true

	var codex_parts := _create_scroll_page("CodexPage", "Vocabulary Codex")
	_codex_page = codex_parts[0] as Control
	_codex_list = codex_parts[1] as VBoxContainer
	%ContentHost.add_child(_codex_page)
	var controls := HBoxContainer.new()
	_codex_list.add_child(controls)
	_codex_search = LineEdit.new()
	_codex_search.placeholder_text = "Search Mandarin, pinyin, or meaning"
	_codex_search.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_style_line_edit(_codex_search)
	_codex_search.text_changed.connect(_refresh_codex)
	controls.add_child(_codex_search)
	_codex_category = OptionButton.new()
	_codex_category.item_selected.connect(_on_codex_category_selected)
	controls.add_child(_codex_category)
	_codex_audio = AudioStreamPlayer.new()
	_codex_audio.name = "CodexAudioPlayer"
	if AudioServer.get_bus_index("Voice") >= 0:
		_codex_audio.bus = "Voice"
	add_child(_codex_audio)

	var power_parts := _create_scroll_page("PowerupsPage", "Power-Ups & Armory")
	_powerups_page = power_parts[0] as Control
	_powerups_list = power_parts[1] as VBoxContainer
	var loadout_heading := Label.new()
	loadout_heading.text = "Equipped Loadout · Choose up to 3 powers"
	loadout_heading.add_theme_color_override("font_color", CHARCOAL)
	_powerups_list.add_child(loadout_heading)
	_power_loadout_slots = HBoxContainer.new()
	_power_loadout_slots.name = "EquippedLoadoutSlots"
	_power_loadout_slots.add_theme_constant_override("separation", 8)
	for slot_index in range(3):
		var slot := PanelContainer.new()
		slot.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		slot.custom_minimum_size = Vector2(0, 68)
		slot.add_theme_stylebox_override("panel", _panel_style(Color("E5F2EA"), Color("A8CABC"), 12))
		var slot_label := Label.new()
		slot_label.name = "LoadoutLabel"
		slot_label.text = "Empty slot %d" % (slot_index + 1)
		slot_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		slot_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		slot_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		slot_label.add_theme_color_override("font_color", CHARCOAL)
		slot_label.add_theme_font_size_override("font_size", 15)
		slot.add_child(slot_label)
		_power_loadout_slots.add_child(slot)
	_powerups_list.add_child(_power_loadout_slots)
	%ContentHost.add_child(_powerups_page)
	_create_settings_controls()
	_create_profile_controls()
	_build_leaderboard_page()
	_create_equip_overlay()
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
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	margin.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 12)
	scroll.add_child(list)
	var title := Label.new()
	title.text = heading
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
	var credits := Label.new()
	credits.text = "Mandarin Conquest · Academic Project\nStudent, supervisor, faculty and university credits"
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
	_settings_sync_button.pressed.connect(_sync_account_data)
	_apply_pixel_button_theme(_settings_sync_button, JADE, JADE_BORDER, JADE_SHADOW, 16, WHITE, Vector2(0, 48))
	_add_settings_row("", _settings_sync_button)
	for control in [_mute_music_toggle, _mute_sfx_toggle, _mute_voice_toggle, _autoplay_toggle]:
		_style_check_button(control as CheckButton)
	%MenusHeading.add_theme_color_override("font_color", CHARCOAL)
	for row in [%MusicVolumeSlider, %SfxVolumeSlider, _voice_slider]:
		(row as HSlider).value_changed.connect(_save_app_settings)
		_style_slider(row as HSlider)
	_autoplay_toggle.toggled.connect(_save_app_settings)
	_mute_music_toggle.toggled.connect(_save_app_settings)
	_mute_sfx_toggle.toggled.connect(_save_app_settings)
	_mute_voice_toggle.toggled.connect(_save_app_settings)
	%QuitButton.add_theme_color_override("font_color", CHARCOAL)
	_load_app_settings()
	_refresh_settings_page()


func _create_profile_controls() -> void:
	%ProfileHeading.text = "User Profile & Settings"
	%ProfileHeading.add_theme_color_override("font_color", CHARCOAL)
	%ProfileNameLabel.add_theme_color_override("font_color", CHARCOAL)
	%ProfileRoleLabel.add_theme_color_override("font_color", CHARCOAL)
	%ProfileHint.text = "Account email"
	_profile_email_label = %ProfileHint
	_profile_email_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_profile_email_label.add_theme_color_override("font_color", CHARCOAL)
	_profile_progress_label = Label.new()
	_profile_progress_label.name = "ProfileProgressLabel"
	_profile_progress_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_profile_progress_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_profile_progress_label.add_theme_font_size_override("font_size", 18)
	_profile_progress_label.add_theme_color_override("font_color", CHARCOAL)
	%ProfileList.add_child(_profile_progress_label)
	_profile_settings_button = Button.new()
	_profile_settings_button.name = "OpenSettingsButton"
	_profile_settings_button.text = "⚙  Settings"
	_profile_settings_button.pressed.connect(show_app_tab.bind(AppTab.SETTINGS))
	_apply_pixel_button_theme(_profile_settings_button, BAMBOO, BAMBOO_SHADOW, JADE_SHADOW, 18, CHARCOAL, Vector2(0, 54))
	%ProfileList.add_child(_profile_settings_button)
	var change_char_btn := Button.new()
	change_char_btn.name = "ChangeCharacterButton"
	change_char_btn.text = "⚔  Choose Warrior (Male / Female)"
	change_char_btn.pressed.connect(func():
		_selected_character_choice = Global.selected_character if not Global.selected_character.is_empty() else "male"
		show_flow(FlowScreen.CHARACTER_SELECT)
	)
	_apply_pixel_button_theme(change_char_btn, BAMBOO, BAMBOO_SHADOW, JADE_SHADOW, 18, CHARCOAL, Vector2(0, 54))
	%ProfileList.add_child(change_char_btn)
	%ProfileList.move_child(%SignOutButton, %ProfileList.get_child_count() - 1)
	_apply_pixel_button_theme(%SignOutButton, CRIMSON, CRIMSON_SHADOW, JADE_SHADOW, 18, WHITE, Vector2(0, 52))
	var avatar_icon := Label.new()
	avatar_icon.text = "👤"
	avatar_icon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	avatar_icon.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	avatar_icon.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	avatar_icon.add_theme_font_size_override("font_size", 46)
	avatar_icon.add_theme_color_override("font_color", WHITE)
	avatar_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	%Avatar.add_child(avatar_icon)
	_refresh_profile()


func _add_settings_row(caption: String, control: Control) -> void:
	if not caption.is_empty():
		var label := Label.new()
		label.text = caption
		label.add_theme_color_override("font_color", CHARCOAL)
		%MenusList.add_child(label)
	%MenusList.add_child(control)
	if control is Label:
		(control as Label).add_theme_color_override("font_color", CHARCOAL)
	elif control is CheckButton:
		_style_check_button(control as CheckButton)


func _style_check_button(button: CheckButton) -> void:
	for color_name in ["font_color", "font_hover_color", "font_pressed_color", "font_disabled_color"]:
		button.add_theme_color_override(color_name, CHARCOAL)
	button.add_theme_font_size_override("font_size", 16)


func _build_leaderboard_page() -> void:
	for child in %BoardList.get_children():
		child.queue_free()
	var title := Label.new()
	title.text = "Leaderboards"
	title.add_theme_font_size_override("font_size", 28)
	title.add_theme_color_override("font_color", CHARCOAL)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	%BoardList.add_child(title)
	var tabs := HBoxContainer.new()
	tabs.name = "LeaderboardTabs"
	tabs.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tabs.add_theme_constant_override("separation", 8)
	var scores := Button.new()
	scores.name = "ScoresTabBtn"
	scores.text = "Campaign High Scores"
	scores.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scores.pressed.connect(_set_board_mode.bind(0))
	tabs.add_child(scores)
	var progression := Button.new()
	progression.name = "ProgressionTabBtn"
	progression.text = "Progression"
	progression.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	progression.pressed.connect(_set_board_mode.bind(1))
	tabs.add_child(progression)
	%BoardList.add_child(tabs)
	var message := Label.new()
	message.name = "LeaderboardStatus"
	message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	message.add_theme_color_override("font_color", MUTED)
	message.add_theme_font_size_override("font_size", 13)
	%BoardList.add_child(message)
	var rows_scroll := ScrollContainer.new()
	rows_scroll.name = "LeaderboardRowsScroll"
	rows_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rows_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rows_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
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
	standing_label.add_theme_font_size_override("font_size", 14)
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
	title.add_theme_font_size_override("font_size", 22)
	title.add_theme_color_override("font_color", CHARCOAL)
	title_box.add_child(title)
	var hint := Label.new()
	hint.name = "EquipSubtitle"
	hint.text = "Choose up to 3 powers for battle"
	hint.add_theme_font_size_override("font_size", 13)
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
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	var list := VBoxContainer.new()
	list.name = "EquipPowerList"
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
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
		none.add_theme_font_size_override("font_size", 14)
		none.add_theme_color_override("font_color", MUTED)
		none_panel.add_child(none)
		list.add_child(none_panel)
	else:
		for id in unlocked:
			var def: Dictionary = POWERUP_CATALOG.get_definition(id)
			var item_card := PanelContainer.new()
			item_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			item_card.add_theme_stylebox_override("panel", _panel_style(WHITE, Color("D5DED7"), 4))

			var item_row := HBoxContainer.new()
			item_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			item_row.add_theme_constant_override("separation", 10)
			item_card.add_child(item_row)

			var icon_wrap := Control.new()
			icon_wrap.custom_minimum_size = Vector2(48, 48)
			icon_wrap.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			var icon := TextureRect.new()
			icon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			var icon_path := "res://ui/assets/powerups/%s.png" % id
			if not ResourceLoader.exists(icon_path):
				icon_path = "res://ui/assets/powerups/%s_placeholder.svg" % id
			if ResourceLoader.exists(icon_path):
				icon.texture = load(icon_path) as Texture2D
			icon_wrap.add_child(icon)
			item_row.add_child(icon_wrap)

			var text_box := VBoxContainer.new()
			text_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			text_box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			text_box.add_theme_constant_override("separation", 2)

			var name_label := Label.new()
			name_label.text = str(def.get("name", id))
			name_label.add_theme_font_size_override("font_size", 15)
			name_label.add_theme_color_override("font_color", CHARCOAL)
			text_box.add_child(name_label)

			var desc_label := Label.new()
			desc_label.text = str(def.get("description", ""))
			desc_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			desc_label.add_theme_font_size_override("font_size", 12)
			desc_label.add_theme_color_override("font_color", MUTED)
			text_box.add_child(desc_label)
			item_row.add_child(text_box)

			var toggle_btn := Button.new()
			toggle_btn.custom_minimum_size = Vector2(86, 38)
			toggle_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			var is_eq := Global.equipped_powerups.has(id)
			toggle_btn.text = "Equipped" if is_eq else "Equip"
			if is_eq:
				_apply_pixel_button_theme(toggle_btn, JADE, JADE_BORDER, JADE_SHADOW, 12, WHITE, Vector2(86, 38))
			else:
				_apply_pixel_button_theme(toggle_btn, BAMBOO, JADE_BORDER, BAMBOO_SHADOW, 12, CHARCOAL, Vector2(86, 38))
			toggle_btn.pressed.connect(func():
				_on_equip_toggle(not Global.equipped_powerups.has(id), id)
			)
			item_row.add_child(toggle_btn)
			_equip_buttons[id] = toggle_btn
			list.add_child(item_card)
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
			_apply_pixel_button_theme(btn, JADE, JADE_BORDER, JADE_SHADOW, 12, WHITE, Vector2(86, 38))
		else:
			_apply_pixel_button_theme(btn, BAMBOO, JADE_BORDER, BAMBOO_SHADOW, 12, CHARCOAL, Vector2(86, 38))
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


func _refresh_codex(_query: Variant = null) -> void:
	if not is_instance_valid(_codex_list) or not _codex_page.visible:
		return
	if _codex_category.item_count == 0:
		_codex_category.add_item("All categories")
		for category in Curriculum.get_all_categories():
			_codex_category.add_item(category.capitalize())
	_codex_entries = Curriculum.get_all_vocabulary()
	for index in range(_codex_list.get_child_count() - 1, 1, -1):
		var old_child := _codex_list.get_child(index)
		_codex_list.remove_child(old_child)
		old_child.queue_free()
	var filter_text := _codex_search.text.strip_edges().to_lower()
	var selected_category := ""
	if _codex_category.selected > 0:
		selected_category = _codex_category.get_item_text(_codex_category.selected).to_lower()
	for entry in _codex_entries:
		var category := str(entry.get("Category", ""))
		if not selected_category.is_empty() and category != selected_category:
			continue
		var haystack := "%s %s %s" % [entry.get("Mandarin", ""), entry.get("Pinyin", ""), entry.get("English", "")]
		if not filter_text.is_empty() and not haystack.to_lower().contains(filter_text):
			continue
		_codex_list.add_child(_make_codex_entry(entry))
	if _codex_list.get_child_count() == 2:
		var empty := Label.new()
		empty.text = "No matching vocabulary found."
		empty.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_codex_list.add_child(empty)


func _on_codex_category_selected(_index: int) -> void:
	_refresh_codex()


func _make_codex_entry(entry: Dictionary) -> Control:
	var row := PanelContainer.new()
	row.add_theme_stylebox_override("panel", _panel_style(WHITE, Color("D5DED7"), 12))
	var body := HBoxContainer.new()
	body.add_theme_constant_override("separation", 12)
	row.add_child(body)
	var word := VBoxContainer.new()
	word.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_child(word)
	var hanzi := Label.new()
	hanzi.text = str(entry.get("Mandarin", ""))
	hanzi.add_theme_font_size_override("font_size", 30)
	var unique_id := str(entry.get("UniqueID", ""))
	var learned := Global.has_learned_vocabulary(unique_id)
	hanzi.add_theme_color_override("font_color", JADE if learned else Color("738078"))
	word.add_child(hanzi)
	var pinyin := Label.new()
	pinyin.text = str(entry.get("Pinyin", ""))
	pinyin.add_theme_color_override("font_color", CHARCOAL)
	pinyin.visible = true
	word.add_child(pinyin)
	var english := Label.new()
	english.text = str(entry.get("English", ""))
	english.add_theme_color_override("font_color", CHARCOAL)
	word.add_child(english)
	var category_label := Label.new()
	category_label.text = str(entry.get("Category", "")).capitalize()
	category_label.add_theme_color_override("font_color", MUTED)
	word.add_child(category_label)
	var status := Label.new()
	status.text = "Learned" if learned else "Not learned"
	status.add_theme_color_override("font_color", JADE if learned else MUTED)
	word.add_child(status)
	var speaker := Button.new()
	speaker.text = "🔊"
	speaker.custom_minimum_size = Vector2(52, 48)
	speaker.tooltip_text = "Play Mandarin pronunciation"
	speaker.pressed.connect(_play_vocabulary_audio.bind(unique_id))
	body.add_child(speaker)
	return row


func _play_vocabulary_audio(unique_id: String) -> void:
	var audio_path := "res://VocabAudio/Godot_Audio/%s.mp3" % unique_id
	if not ResourceLoader.exists(audio_path):
		push_warning("Pronunciation audio is missing for %s." % unique_id)
		return
	_codex_audio.stream = load(audio_path) as AudioStream
	_codex_audio.play()


func _refresh_powerups_page() -> void:
	if not is_instance_valid(_powerups_list) or not _powerups_page.visible:
		return
	for index in range(_powerups_list.get_child_count() - 1, 2, -1):
		var old_child := _powerups_list.get_child(index)
		_powerups_list.remove_child(old_child)
		old_child.queue_free()
	_powerup_equip_buttons.clear()
	for slot_index in range(3):
		var slot := _power_loadout_slots.get_child(slot_index) as PanelContainer
		var slot_label := slot.get_node("LoadoutLabel") as Label
		if slot_index < Global.equipped_powerups.size():
			var equipped_id := Global.equipped_powerups[slot_index]
			var def: Dictionary = POWERUP_CATALOG.get_definition(equipped_id)
			slot_label.text = "%d · %s" % [slot_index + 1, def.get("name", equipped_id)]
			slot_label.add_theme_color_override("font_color", JADE_DARK)
			slot.add_theme_stylebox_override("panel", _panel_style(Color("D8EDE3"), JADE, 6))
		else:
			slot_label.text = "Empty slot %d" % (slot_index + 1)
			slot_label.add_theme_color_override("font_color", MUTED)
			slot.add_theme_stylebox_override("panel", _panel_style(Color("F2EFE6"), Color("D0C9B8"), 6))

	var is_loadout_full := Global.equipped_powerups.size() >= 3
	for power_id in POWERUP_CATALOG.POWER_ORDER:
		var definition: Dictionary = POWERUP_CATALOG.get_definition(power_id)
		var unlock_stage := int(definition.get("stage", 1))
		var unlocked := Global.unlocked_powerups.has(power_id)
		var revealed := Global.highest_unlocked_stage >= unlock_stage
		var is_equipped := Global.equipped_powerups.has(power_id)

		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.add_theme_stylebox_override("panel", _pixel_card_style(WHITE, JADE_BORDER, JADE_SHADOW))

		var row := HBoxContainer.new()
		row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_theme_constant_override("separation", 12)
		card.add_child(row)

		# Fixed-size icon logo (56x56)
		var icon_wrap := Control.new()
		icon_wrap.custom_minimum_size = Vector2(56, 56)
		icon_wrap.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var icon := TextureRect.new()
		icon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		var icon_path := "res://ui/assets/powerups/%s.png" % power_id
		if not ResourceLoader.exists(icon_path):
			icon_path = "res://ui/assets/powerups/%s_placeholder.svg" % power_id
		if ResourceLoader.exists(icon_path):
			icon.texture = load(icon_path) as Texture2D
		if not unlocked:
			icon.modulate = Color(0.4, 0.4, 0.4, 0.5)
		icon_wrap.add_child(icon)
		row.add_child(icon_wrap)

		# Details (Title, Description, Hint, Uses)
		var details := VBoxContainer.new()
		details.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		details.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		details.add_theme_constant_override("separation", 3)
		row.add_child(details)

		var title := Label.new()
		title.add_theme_font_size_override("font_size", 17)
		title.add_theme_color_override("font_color", CHARCOAL)
		if unlocked:
			title.text = str(definition.get("name", "Power"))
		elif revealed:
			title.text = "Unknown Power · Stage %d" % unlock_stage
		else:
			title.text = "Locked Power · Stage %d" % unlock_stage
		details.add_child(title)

		if unlocked or revealed:
			var description := Label.new()
			description.text = str(definition.get("description", ""))
			description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			description.add_theme_font_size_override("font_size", 13)
			description.add_theme_color_override("font_color", MUTED)
			details.add_child(description)

			var hint := Label.new()
			hint.text = "Unlock: %s" % str(definition.get("unlock_hint", "Complete the stage requirements."))
			hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			hint.add_theme_font_size_override("font_size", 12)
			hint.add_theme_color_override("font_color", JADE_DARK)
			details.add_child(hint)

		if unlocked:
			var uses := Label.new()
			uses.text = "Uses per stage: 2" if power_id == "the_truth" else ("Passive ability" if power_id in ["one_above_all", "super_saiyan"] else "Uses per stage: 1")
			uses.add_theme_font_size_override("font_size", 12)
			uses.add_theme_color_override("font_color", TEAL)
			details.add_child(uses)

		# Equip / Unequip button
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(94, 42)
		btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		if unlocked:
			btn.text = "Equipped" if is_equipped else "Equip"
			if is_equipped:
				_apply_pixel_button_theme(btn, JADE, JADE_BORDER, JADE_SHADOW, 13, WHITE, Vector2(94, 42))
			else:
				_apply_pixel_button_theme(btn, BAMBOO, JADE_BORDER, BAMBOO_SHADOW, 13, CHARCOAL, Vector2(94, 42))

			var ss_equipped := Global.equipped_powerups.has("super_saiyan")
			var disabled := false
			if ss_equipped and power_id in ["one_above_all", "frenzy"]:
				disabled = true
			elif power_id == "super_saiyan" and (Global.equipped_powerups.has("one_above_all") or Global.equipped_powerups.has("frenzy")):
				disabled = true
			elif is_loadout_full and not is_equipped:
				disabled = true
			btn.disabled = disabled
			btn.pressed.connect(func():
				_toggle_powerup_equipped(not Global.equipped_powerups.has(power_id), power_id)
			)
		else:
			btn.text = "Locked"
			btn.disabled = true
			_apply_pixel_button_theme(btn, Color("DDD7CA"), Color("A69E8D"), Color("8A8272"), 13, Color("8A8272"), Vector2(94, 42))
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
	var label := %MenusList.get_node_or_null("AccountStateLabel") as Label
	var sync_button := _settings_sync_button
	var session := _load_session()
	if label:
		label.text = "Signed-in account · Progress syncs to your account when online." if not bool(session.get("is_guest", true)) else "Guest · Progress stays on this device and is not uploaded."
	if sync_button:
		sync_button.disabled = bool(session.get("is_guest", true))


func _sync_account_data() -> void:
	if bool(_load_session().get("is_guest", true)):
		_sync_status_label.text = "Guest progress stays on this device and cannot be synced to an account."
		return
	_settings_sync_button.disabled = true
	_settings_sync_button.text = "Syncing…"
	_sync_status_label.text = "Saving your campaign progress to your account…"
	var saved := await DatabaseManager.save_player_data()
	_settings_sync_button.disabled = false
	_settings_sync_button.text = "Sync Account Data"
	_sync_status_label.text = "Progress saved to your account. Leaderboard publication updates separately." if saved else "Sync could not finish. Check your connection and Firebase permissions, then try again."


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
	%MusicVolumeSlider.value = float(config.get_value("audio", "music", 70.0))
	%SfxVolumeSlider.value = float(config.get_value("audio", "sfx", 70.0))
	_voice_slider.value = float(config.get_value("audio", "voice", 70.0))
	_autoplay_toggle.button_pressed = bool(config.get_value("study", "auto_play", false))
	_mute_music_toggle.button_pressed = bool(config.get_value("audio", "mute_music", false))
	_mute_sfx_toggle.button_pressed = bool(config.get_value("audio", "mute_sfx", false))
	_mute_voice_toggle.button_pressed = bool(config.get_value("audio", "mute_voice", false))
	_apply_audio_volumes()


func _apply_audio_volumes() -> void:
	for bus_name in ["Music", "SFX", "Voice"]:
		var bus_index := AudioServer.get_bus_index(bus_name)
		if bus_index < 0:
			continue
		var value := float(%MusicVolumeSlider.value)
		if bus_name == "SFX":
			value = %SfxVolumeSlider.value
		elif bus_name == "Voice":
			value = _voice_slider.value
		var muted := _mute_music_toggle.button_pressed if bus_name == "Music" else (_mute_sfx_toggle.button_pressed if bus_name == "SFX" else _mute_voice_toggle.button_pressed)
		AudioServer.set_bus_volume_db(bus_index, linear_to_db(0.001 if muted else maxf(0.001, value / 100.0)))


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
	var prog_btn := %BoardList.get_node_or_null("LeaderboardTabs/ProgressionTabBtn") as Button
	if scores_btn and prog_btn:
		if _board_mode == 0:
			_apply_pixel_button_theme(scores_btn, JADE, JADE_BORDER, JADE_SHADOW, 13, WHITE, Vector2(0, 38))
			_apply_pixel_button_theme(prog_btn, BAMBOO, JADE_BORDER, BAMBOO_SHADOW, 13, CHARCOAL, Vector2(0, 38))
		else:
			_apply_pixel_button_theme(scores_btn, BAMBOO, JADE_BORDER, BAMBOO_SHADOW, 13, CHARCOAL, Vector2(0, 38))
			_apply_pixel_button_theme(prog_btn, JADE, JADE_BORDER, JADE_SHADOW, 13, WHITE, Vector2(0, 38))

	for child in rows.get_children():
		rows.remove_child(child)
		child.queue_free()

	if bool(session.get("is_guest", true)):
		status.text = "Online rankings show signed-in players. Guest scores stay private and never appear on the public board."
		standing.text = "Guest standing · Private to this device · Best local score %s pts" % _format_score(_local_best_score())
	else:
		status.text = "Loading online rankings…" if _leaderboard_request_pending else "Online rankings (Live)"
		standing.text = "YOUR STANDING · %s · %s pts" % [str(session.get("username", "Player")), _format_score(_local_best_score())]

	var ranked: Array[Dictionary] = []
	for entry in _leaderboard_entries:
		var uname := str(entry.get("username", "")).strip_edges().to_lower()
		var uemail := str(entry.get("email", "")).strip_edges().to_lower()
		if uname == "above all" or uemail == "super@gmail.com":
			continue
		ranked.append(entry.duplicate(true))

	if _board_mode == 0:
		ranked.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
			return int(a.get("total_score", 0)) > int(b.get("total_score", 0))
		)
	else:
		ranked.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
			var stage_a := int(a.get("highest_cleared_stage", 0))
			var stage_b := int(b.get("highest_cleared_stage", 0))
			if stage_a != stage_b:
				return stage_a > stage_b
			var time_a := float(a.get("fastest_boss_clear_seconds", 0.0))
			var time_b := float(b.get("fastest_boss_clear_seconds", 0.0))
			if time_a > 0.0 and time_b > 0.0:
				return time_a < time_b
			return time_a > 0.0
		)

	var current_uid := str(DatabaseManager.player_uid) if not bool(session.get("is_guest", true)) else ""
	var current_rank := -1
	var row_rank := 0
	for entry in ranked:
		row_rank += 1
		var row := PanelContainer.new()
		row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_theme_stylebox_override("panel", _panel_style(WHITE, Color("D5DED7"), 4))

		var row_box := HBoxContainer.new()
		row_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row_box.add_theme_constant_override("separation", 10)

		# Rank
		var rank_label := Label.new()
		rank_label.custom_minimum_size = Vector2(44, 0)
		rank_label.text = "#%d" % row_rank
		rank_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		rank_label.add_theme_font_size_override("font_size", 16)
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
		name_label.add_theme_font_size_override("font_size", 15)
		name_label.add_theme_color_override("font_color", CHARCOAL)
		row_box.add_child(name_label)

		# Stat / Score
		var score_label := Label.new()
		score_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		score_label.add_theme_font_size_override("font_size", 15)
		if _board_mode == 0:
			score_label.text = "%s pts" % _format_score(int(entry.get("total_score", 0)))
			score_label.add_theme_color_override("font_color", JADE)
		else:
			var time := float(entry.get("fastest_boss_clear_seconds", 0.0))
			var time_text := "%.1fs" % time if time > 0.0 else "—"
			score_label.text = "Stage %d · Boss %s" % [int(entry.get("highest_cleared_stage", 0)), time_text]
			score_label.add_theme_color_override("font_color", TEAL)
		row_box.add_child(score_label)

		row.add_child(row_box)
		rows.add_child(row)

		if not current_uid.is_empty() and str(entry.get("uid", "")) == current_uid:
			current_rank = row_rank

	if ranked.is_empty():
		var empty := Label.new()
		empty.text = DatabaseManager.last_leaderboard_error if not DatabaseManager.last_leaderboard_error.is_empty() else "No signed-in player scores have been published yet."
		empty.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		empty.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		empty.add_theme_color_override("font_color", MUTED)
		rows.add_child(empty)

	if current_rank > 0:
		standing.text = "YOUR RANK: #%d  |  %s  |  %s pts" % [current_rank, str(session.get("username", "Player")), _format_score(_local_best_score())]
	elif not current_uid.is_empty():
		standing.text += " · Not ranked yet"

	if not _leaderboard_request_pending and _leaderboard_entries.is_empty():
		_leaderboard_request_pending = true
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
	_create_stage_nodes()
	_setup_zone1_clouds()
	_setup_zone2_leaves()
	_setup_zone3_weather()
	%MapContent.resized.connect(_layout_stage_nodes)
	call_deferred("_layout_stage_nodes")
	_refresh_stage_map()
	show_flow(FlowScreen.TITLE)


func show_flow(screen: FlowScreen) -> void:
	_title_card.visible = screen == FlowScreen.TITLE
	_auth_screen.visible = screen == FlowScreen.AUTH
	_welcome_screen.visible = screen == FlowScreen.WELCOME
	if is_instance_valid(_character_select_screen):
		_character_select_screen.visible = screen == FlowScreen.CHARACTER_SELECT
	_app_shell.visible = screen == FlowScreen.APP
	if screen == FlowScreen.TITLE:
		_title_leaving = false
		_start_title_animations()
	elif screen == FlowScreen.CHARACTER_SELECT:
		_refresh_character_select_ui()
	elif screen == FlowScreen.APP:
		_refresh_header()
		show_app_tab(AppTab.PLAY)


func show_app_tab(tab: AppTab) -> void:
	%HeaderBar.visible = true
	%HeaderBar.z_index = 20
	%NavBar.z_index = 20
	%ContentHost.offset_top = 168.0
	%ContentHost.offset_bottom = -96.0
	_menus_page.visible = tab == AppTab.SETTINGS
	_play_page.visible = tab == AppTab.PLAY
	_profile_page.visible = tab == AppTab.PROFILE
	_codex_page.visible = tab == AppTab.CODEX
	_powerups_page.visible = tab == AppTab.POWERS
	_leaderboards_page.visible = tab == AppTab.LEADERBOARDS
	_refresh_nav_visuals(tab)
	if tab == AppTab.PLAY:
		_layout_stage_nodes()
		_refresh_stage_map()
		call_deferred("_scroll_to_current_stage")
	if tab == AppTab.CODEX:
		_refresh_codex()
	if tab == AppTab.POWERS:
		_refresh_powerups_page()
	if tab == AppTab.SETTINGS:
		_refresh_settings_page()
	if tab == AppTab.PROFILE:
		_refresh_profile()
	if tab == AppTab.LEADERBOARDS:
		_refresh_leaderboard_page()


func _process(delta: float) -> void:
	if not is_instance_valid(_app_shell) or not _app_shell.visible:
		return
	if not is_instance_valid(_play_page) or not _play_page.visible:
		return
	var map_content := %MapContent as Control
	if not is_instance_valid(map_content) or map_content.size.x <= 0.0:
		return
	var scale_factor := map_content.size.x / MAP_ART_WIDTH

	# Zone 1 (Meadow) Clouds
	if not _zone1_clouds.is_empty():
		_clouds_time += delta
		for c in _zone1_clouds:
			var base_x: float = c["base_x"] + c["speed"] * delta
			var w: float = c["width"]
			var h: float = c["height"]
			if base_x > MAP_ART_WIDTH + 60.0:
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


func _input(event: InputEvent) -> void:
	if _title_card.visible:
		if event is InputEventKey and event.pressed and not event.echo:
			if event.keycode == KEY_SPACE or event.keycode == KEY_ENTER:
				_leave_title_card()
				get_viewport().set_input_as_handled()
				return
	if not _app_shell.visible or not _play_page.visible or %StageChoicePrompt.visible:
		_map_touch_active = false
		return
	var scroll := %PlayScroll as ScrollContainer
	if event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		if touch.pressed:
			_map_touch_active = scroll.get_global_rect().has_point(touch.position)
		else:
			_map_touch_active = false
	elif event is InputEventScreenDrag and _map_touch_active:
		var drag := event as InputEventScreenDrag
		scroll.scroll_vertical -= roundi(drag.relative.y)
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				_map_touch_active = scroll.get_global_rect().has_point(mb.position)
			else:
				_map_touch_active = false
	elif event is InputEventMouseMotion and _map_touch_active:
		var mm := event as InputEventMouseMotion
		if mm.button_mask & MOUSE_BUTTON_MASK_LEFT:
			scroll.scroll_vertical -= roundi(mm.relative.y)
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
	Global.progress_changed.connect(_refresh_stage_map)
	Global.progress_changed.connect(_refresh_header)
	Global.progress_changed.connect(_refresh_profile)
	Global.progress_changed.connect(_refresh_codex)
	Global.progress_changed.connect(_refresh_powerups_page)
	Global.progress_changed.connect(_refresh_leaderboard_page)


func _create_battle_panel() -> void:
	_battle_panel = BATTLE_PANEL_SCENE.instantiate() as BattlePanel
	_battle_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_battle_panel.visible = false
	add_child(_battle_panel)
	_battle_panel.return_requested.connect(_on_battle_return_requested)
	_battle_panel.battle_won.connect(_on_battle_won)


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
	for stage in range(1, MAX_STAGES + 1):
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
	badge.custom_minimum_size = Vector2(94 if is_boss else 84, 20)
	badge.size = badge.custom_minimum_size
	badge.position = Vector2((button_size.x - badge.size.x) * 0.5, button_size.y - badge.size.y - 1)
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var badge_style := StyleBoxFlat.new()
	badge_style.bg_color = Color("FFF8E8", 0.94)
	badge_style.border_color = Color("9C8C68", 0.8)
	badge_style.set_border_width_all(1)
	badge_style.set_corner_radius_all(7)
	badge.add_theme_stylebox_override("panel", badge_style)
	button.add_child(badge)

	var score_label := Label.new()
	score_label.name = "StageScoreLabel"
	score_label.text = ""
	score_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	score_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	score_label.add_theme_font_size_override("font_size", 10 if is_boss else 9)
	score_label.add_theme_color_override("font_color", Color("26362F"))
	score_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge.add_child(score_label)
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


func _layout_stage_nodes() -> void:
	var map_content := %MapContent as Control
	if map_content.size.x <= 0.0:
		return
	var scale_factor := map_content.size.x / MAP_ART_WIDTH
	map_content.custom_minimum_size.y = MAP_ART_HEIGHT * scale_factor
	for index in range(_stage_buttons.size()):
		var button := _stage_buttons[index]
		button.position = MAP_STAGE_POSITIONS[index] * scale_factor - button.size * 0.5
	if _current_displayed_stage >= 1 and _current_displayed_stage <= _stage_buttons.size():
		_update_stage_indicator(_current_displayed_stage)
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

	# 7 diverse clouds extracted from 'cloud 1.jpg', normalized to natural map scale
	var cloud_configs: Array[Dictionary] = [
		{"res": "cloud_6", "base_x": 40.0,   "base_y": 5130.0, "speed": 16.0, "scale": 0.30, "alpha": 0.70, "amp": 3.0, "freq": 1.1, "phase": 0.0},
		{"res": "cloud_2", "base_x": -100.0, "base_y": 5240.0, "speed": 20.0, "scale": 0.30, "alpha": 0.74, "amp": 3.5, "freq": 0.9, "phase": 1.8},
		{"res": "cloud_0", "base_x": 200.0,  "base_y": 5380.0, "speed": 26.0, "scale": 0.32, "alpha": 0.78, "amp": 2.0, "freq": 1.4, "phase": 3.1},
		{"res": "cloud_4", "base_x": 10.0,   "base_y": 5510.0, "speed": 18.0, "scale": 0.29, "alpha": 0.72, "amp": 3.0, "freq": 1.0, "phase": 2.4},
		{"res": "cloud_1", "base_x": 260.0,  "base_y": 5640.0, "speed": 23.0, "scale": 0.30, "alpha": 0.76, "amp": 2.5, "freq": 1.5, "phase": 4.2},
		{"res": "cloud_5", "base_x": -70.0,  "base_y": 5750.0, "speed": 17.0, "scale": 0.29, "alpha": 0.70, "amp": 3.5, "freq": 0.8, "phase": 5.0},
		{"res": "cloud_3", "base_x": 120.0,  "base_y": 5870.0, "speed": 21.0, "scale": 0.30, "alpha": 0.74, "amp": 2.8, "freq": 1.2, "phase": 1.5},
	]

	_zone1_clouds.clear()
	for cfg in cloud_configs:
		var tex_path := "res://assets/world_map/weather/%s.png" % cfg["res"]
		if not ResourceLoader.exists(tex_path):
			continue
		var tex := load(tex_path) as Texture2D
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

	# 16 diverse autumn leaves drifting left-to-right across Zone 2 (Autumn, Y: 4170..5070)
	var leaf_configs: Array[Dictionary] = [
		{"res": "autumn_leaf_0", "base_x": 30.0,   "base_y": 4200.0, "speed_x": 48.0, "speed_y": 12.0, "scale": 0.054, "alpha": 0.90, "amp": 4.5, "freq": 2.4, "phase": 0.3},
		{"res": "autumn_leaf_1", "base_x": 190.0,  "base_y": 4260.0, "speed_x": 58.0, "speed_y": 16.0, "scale": 0.065, "alpha": 0.92, "amp": 5.0, "freq": 3.0, "phase": 1.7},
		{"res": "autumn_leaf_2", "base_x": 110.0,  "base_y": 4310.0, "speed_x": 42.0, "speed_y": 10.0, "scale": 0.052, "alpha": 0.88, "amp": 4.0, "freq": 2.2, "phase": 3.4},
		{"res": "autumn_leaf_0", "base_x": 280.0,  "base_y": 4370.0, "speed_x": 52.0, "speed_y": 14.0, "scale": 0.050, "alpha": 0.90, "amp": 5.5, "freq": 2.8, "phase": 4.9},
		{"res": "autumn_leaf_1", "base_x": -20.0,  "base_y": 4430.0, "speed_x": 62.0, "speed_y": 18.0, "scale": 0.068, "alpha": 0.95, "amp": 4.0, "freq": 3.2, "phase": 0.8},
		{"res": "autumn_leaf_2", "base_x": 150.0,  "base_y": 4490.0, "speed_x": 46.0, "speed_y": 11.0, "scale": 0.055, "alpha": 0.87, "amp": 6.0, "freq": 2.1, "phase": 2.2},
		{"res": "autumn_leaf_0", "base_x": 70.0,   "base_y": 4550.0, "speed_x": 50.0, "speed_y": 15.0, "scale": 0.053, "alpha": 0.92, "amp": 4.5, "freq": 2.7, "phase": 5.3},
		{"res": "autumn_leaf_1", "base_x": 240.0,  "base_y": 4610.0, "speed_x": 56.0, "speed_y": 13.0, "scale": 0.064, "alpha": 0.90, "amp": 5.0, "freq": 3.1, "phase": 3.9},
		{"res": "autumn_leaf_2", "base_x": 320.0,  "base_y": 4670.0, "speed_x": 44.0, "speed_y": 10.0, "scale": 0.051, "alpha": 0.88, "amp": 4.0, "freq": 2.3, "phase": 1.2},
		{"res": "autumn_leaf_0", "base_x": 10.0,   "base_y": 4730.0, "speed_x": 54.0, "speed_y": 16.0, "scale": 0.056, "alpha": 0.92, "amp": 5.5, "freq": 2.9, "phase": 4.5},
		{"res": "autumn_leaf_1", "base_x": 180.0,  "base_y": 4790.0, "speed_x": 60.0, "speed_y": 17.0, "scale": 0.066, "alpha": 0.94, "amp": 4.5, "freq": 3.3, "phase": 2.8},
		{"res": "autumn_leaf_2", "base_x": 90.0,   "base_y": 4850.0, "speed_x": 40.0, "speed_y": 9.0,  "scale": 0.050, "alpha": 0.86, "amp": 5.0, "freq": 2.0, "phase": 0.5},
		{"res": "autumn_leaf_0", "base_x": 270.0,  "base_y": 4910.0, "speed_x": 50.0, "speed_y": 14.0, "scale": 0.052, "alpha": 0.90, "amp": 4.5, "freq": 2.6, "phase": 3.1},
		{"res": "autumn_leaf_1", "base_x": 40.0,   "base_y": 4970.0, "speed_x": 64.0, "speed_y": 19.0, "scale": 0.067, "alpha": 0.95, "amp": 5.0, "freq": 3.4, "phase": 5.8},
		{"res": "autumn_leaf_2", "base_x": 210.0,  "base_y": 5020.0, "speed_x": 45.0, "speed_y": 11.0, "scale": 0.054, "alpha": 0.89, "amp": 4.0, "freq": 2.2, "phase": 1.9},
		{"res": "autumn_leaf_0", "base_x": -30.0,  "base_y": 5050.0, "speed_x": 48.0, "speed_y": 13.0, "scale": 0.053, "alpha": 0.91, "amp": 5.0, "freq": 2.5, "phase": 4.1},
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

	# 12 atmospheric weather sprites across Zone 3 (Coastal Shoreline, Y: 3270..4170)
	# Sand Blow is small and compact, with FIXED positions directly on the sand floor (speed_x = 0, speed_y = 0)
	# Blue Wind Breeze is larger and moves continuously from left to right across the coast (speed_x > 0)
	var weather_configs: Array[Dictionary] = [
		# --- Sand Blow (small compact ground dust swirl, fixed on sand floor) ---
		{"type": "sand", "base_x": 145.0,  "base_y": 4019.0, "speed_x": 0.0,  "speed_y": 0.0, "scale": 0.065, "alpha": 0.88, "fps": 6.5, "amp": 0.0, "freq": 0.0, "phase": 0.0},
		{"type": "sand", "base_x": 225.0,  "base_y": 3929.0, "speed_x": 0.0,  "speed_y": 0.0, "scale": 0.070, "alpha": 0.90, "fps": 7.0, "amp": 0.0, "freq": 0.0, "phase": 1.2},
		{"type": "sand", "base_x": 70.0,   "base_y": 3749.0, "speed_x": 0.0,  "speed_y": 0.0, "scale": 0.060, "alpha": 0.86, "fps": 6.0, "amp": 0.0, "freq": 0.0, "phase": 2.5},
		{"type": "sand", "base_x": 205.0,  "base_y": 3669.0, "speed_x": 0.0,  "speed_y": 0.0, "scale": 0.065, "alpha": 0.88, "fps": 6.8, "amp": 0.0, "freq": 0.0, "phase": 0.8},
		{"type": "sand", "base_x": 135.0,  "base_y": 3559.0, "speed_x": 0.0,  "speed_y": 0.0, "scale": 0.068, "alpha": 0.92, "fps": 7.2, "amp": 0.0, "freq": 0.0, "phase": 3.8},
		{"type": "sand", "base_x": 55.0,   "base_y": 3389.0, "speed_x": 0.0,  "speed_y": 0.0, "scale": 0.062, "alpha": 0.88, "fps": 6.6, "amp": 0.0, "freq": 0.0, "phase": 1.9},
		{"type": "sand", "base_x": 215.0,  "base_y": 3349.0, "speed_x": 0.0,  "speed_y": 0.0, "scale": 0.065, "alpha": 0.86, "fps": 6.4, "amp": 0.0, "freq": 0.0, "phase": 4.5},

		# --- Latest Blue Wind Breeze (larger, moving left to right across sea and coast) ---
		{"type": "wind", "base_x": -40.0,  "base_y": 4120.0, "speed_x": 52.0, "speed_y": 0.0, "scale": 0.22, "alpha": 0.90, "fps": 6.5, "amp": 3.0, "freq": 1.8, "phase": 0.5},
		{"type": "wind", "base_x": 120.0,  "base_y": 3920.0, "speed_x": 58.0, "speed_y": 0.0, "scale": 0.24, "alpha": 0.92, "fps": 7.0, "amp": 3.5, "freq": 2.0, "phase": 2.2},
		{"type": "wind", "base_x": -60.0,  "base_y": 3720.0, "speed_x": 50.0, "speed_y": 0.0, "scale": 0.21, "alpha": 0.88, "fps": 6.2, "amp": 2.5, "freq": 1.6, "phase": 1.4},
		{"type": "wind", "base_x": 140.0,  "base_y": 3530.0, "speed_x": 62.0, "speed_y": 0.0, "scale": 0.23, "alpha": 0.94, "fps": 7.2, "amp": 3.2, "freq": 2.2, "phase": 3.6},
		{"type": "wind", "base_x": 30.0,   "base_y": 3340.0, "speed_x": 48.0, "speed_y": 0.0, "scale": 0.22, "alpha": 0.90, "fps": 6.4, "amp": 2.8, "freq": 1.7, "phase": 4.8},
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


func _refresh_stage_map() -> void:
	var has_sliced := ResourceLoader.exists("res://assets/world_map/sliced/normal_locked.png")
	var active_stage := clampi(Global.highest_unlocked_stage, 1, MAX_STAGES)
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
		var score_label := _stage_score_labels[index]
		var best_score := int(Global.scores_by_stage.get(str(stage), 0))
		score_label.text = "Score: %s" % _format_score(best_score) if best_score > 0 else ""
		var score_badge := score_label.get_parent() as PanelContainer
		score_badge.visible = best_score > 0
	
	_update_stage_indicator(active_stage)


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

	# 1. Pulsing selection ring and avatar around the active node
	var ring_prefix := "selection_boss_" if is_boss else "selection_normal_"
	var ring_path := "res://assets/world_map/sliced/%s0.png" % ring_prefix
	if ResourceLoader.exists(ring_path):
		var ring := TextureRect.new()
		ring.name = "SelectionRing"
		ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ring.texture = load(ring_path) as Texture2D
		ring.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ring.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		var ring_size := Vector2(170, 160) if is_boss else Vector2(125, 110)
		ring.size = ring_size
		# Center ring on the button, accounting for the avatar on the right side
		ring.position = target_btn.position + (target_btn.size - ring_size) * 0.5 + Vector2(12 if is_boss else 8, 0)
		_stage_indicator.add_child(ring)

		var frames: Array[Texture2D] = []
		for f in range(4):
			var p := "res://assets/world_map/sliced/%s%d.png" % [ring_prefix, f]
			if ResourceLoader.exists(p):
				frames.append(load(p) as Texture2D)
		if frames.size() > 1:
			var pulse_timer := Timer.new()
			pulse_timer.wait_time = 0.2
			pulse_timer.autostart = true
			var frame_idx := [0]
			pulse_timer.timeout.connect(func():
				frame_idx[0] = (frame_idx[0] + 1) % frames.size()
				if is_instance_valid(ring):
					ring.texture = frames[frame_idx[0]]
			)
			_stage_indicator.add_child(pulse_timer)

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


func _scroll_to_current_stage() -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	var first_uncompleted := clampi(Global.highest_unlocked_stage, 1, MAX_STAGES)
	var scale_factor := (%MapContent as Control).size.x / MAP_ART_WIDTH
	var stage_y := MAP_STAGE_POSITIONS[first_uncompleted - 1].y * scale_factor
	%PlayScroll.scroll_vertical = maxi(0, int(stage_y - (%PlayScroll as Control).size.y * 0.5))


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
	%StageChoiceTitle.text = "Stage %d — Choose how to begin" % _pending_stage_choice
	var available := _pending_stage_vocabulary.size() >= 4
	%LearnVocabularyButton.disabled = not available
	%LearnVocabularyButton.text = "Learn Vocabulary" if available else "Vocabulary Unavailable"
	%ModalPlayStageButton.disabled = not available
	%ModalPlayStageButton.text = "Play Stage" if available else "Vocabulary Unavailable"
	var data_error := Curriculum.get_load_error()
	if data_error.is_empty() and not available:
		data_error = "This stage's assigned categories do not contain enough complete vocabulary."
	%StageNoticeLabel.text = "Important Notice: It is highly recommended to learn the vocabulary words first before playing!" if available else data_error
	%StageNoticeLabel.visible = not Global.has_played_stage(_pending_stage_choice) or not available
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
	_app_shell.visible = false
	_campfire_panel.visible = true
	_campfire_panel.start_learning(stage_level, stage_vocabulary)


func _start_battle(stage_level: int, stage_vocabulary: Array[Dictionary] = []) -> void:
	if stage_vocabulary.is_empty():
		stage_vocabulary = Curriculum.get_vocabulary_for_stage(stage_level)
	if not Global.is_stage_unlocked(stage_level) or stage_vocabulary.size() < 4:
		return
	Global.mark_stage_played(stage_level)
	_app_shell.visible = false
	_battle_panel.visible = true
	_battle_panel.start_stage(stage_level, stage_vocabulary)


func _on_campfire_battle_requested(stage_level: int) -> void:
	_release_campfire_controls()
	_campfire_panel.visible = false
	_open_equip_modal(stage_level, _pending_stage_vocabulary)


func _on_campfire_return_requested() -> void:
	_release_campfire_controls()
	_campfire_panel.visible = false
	_app_shell.visible = true
	show_app_tab(AppTab.PLAY)


func _release_campfire_controls() -> void:
	for action_name in ["ui_up", "ui_down", "ui_left", "ui_right"]:
		Input.action_release(action_name)


func _on_battle_return_requested() -> void:
	_battle_panel.visible = false
	_app_shell.visible = true
	_refresh_stage_map()
	show_app_tab(AppTab.PLAY)


func _on_battle_won(stage_level: int) -> void:
	Global.complete_stage(stage_level)


func _setup_title_logo() -> void:
	var title_layout := %TitleCard.get_node_or_null("Margin/Layout") as VBoxContainer
	if is_instance_valid(title_layout) and ResourceLoader.exists("res://assets/ui/title_logo.png"):
		%TitleMandarin.visible = false
		%TitleConquest.visible = false
		if not is_instance_valid(_title_logo):
			_title_logo = TextureRect.new()
			_title_logo.name = "TitleLogo"
			_title_logo.texture = load("res://assets/ui/title_logo.png") as Texture2D
			_title_logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			_title_logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			_title_logo.custom_minimum_size = Vector2(0, 240)
			_title_logo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			_title_logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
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


func _start_title_animations() -> void:
	if not is_instance_valid(_title_logo):
		_setup_title_logo()
	if not is_instance_valid(_title_logo):
		return
	if _title_logo_tween and _title_logo_tween.is_running():
		_title_logo_tween.kill()
	if _start_label_tween and _start_label_tween.is_running():
		_start_label_tween.kill()

	_title_logo.pivot_offset = _title_logo.size * 0.5
	if _title_logo.size.x <= 0:
		_title_logo.pivot_offset = Vector2(320, 120)

	# 1. Entrance Stamp effect: drops in with scale bounce and rotation settlement
	_title_logo.scale = Vector2(0.45, 0.45)
	_title_logo.modulate = Color(1.35, 1.35, 1.35, 0.0)
	_title_logo.rotation_degrees = -3.5

	_title_logo_tween = create_tween().set_parallel(true)
	_title_logo_tween.tween_property(_title_logo, "scale", Vector2.ONE, 0.55).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_title_logo_tween.tween_property(_title_logo, "rotation_degrees", 0.0, 0.55).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_title_logo_tween.tween_property(_title_logo, "modulate", Color.WHITE, 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_title_logo_tween.chain().tween_callback(_start_title_idle_animation)

	# 2. Breathing pulse on "Click anywhere TO START"
	var start_label := %ClickToStart as Label
	if is_instance_valid(start_label):
		start_label.modulate.a = 0.0
		start_label.pivot_offset = start_label.size * 0.5
		var entry_tween := create_tween()
		entry_tween.tween_property(start_label, "modulate:a", 1.0, 0.6).set_delay(0.4)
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
	if not _welcome_screen.visible:
		return
	if (event is InputEventMouseButton and event.pressed) or (event is InputEventScreenTouch and event.pressed):
		_welcome_running = false
		if _from_auth_flow or not Global.character_selected:
			_from_auth_flow = false
			_selected_character_choice = Global.selected_character if not Global.selected_character.is_empty() else "male"
			show_flow(FlowScreen.CHARACTER_SELECT)
		else:
			show_flow(FlowScreen.APP)


func _leave_title_card() -> void:
	if _title_leaving:
		return
	_title_leaving = true
	if _title_logo_tween and _title_logo_tween.is_running():
		_title_logo_tween.kill()
	if _start_label_tween and _start_label_tween.is_running():
		_start_label_tween.kill()

	# Impact press burst & smooth fade transition
	var exit_tween := create_tween().set_parallel(true)
	if is_instance_valid(_title_logo):
		exit_tween.tween_property(_title_logo, "scale", Vector2(1.08, 1.08), 0.1).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		exit_tween.tween_property(_title_logo, "modulate", Color(1.3, 1.3, 1.3, 0.0), 0.25).set_delay(0.08)
	var start_label := %ClickToStart as Label
	if is_instance_valid(start_label):
		exit_tween.tween_property(start_label, "modulate:a", 0.0, 0.15)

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
	%AuthPrimaryButton.text = "Sign Up" if is_sign_up else "Sign In"
	%AuthSwitchHint.text = "Already have an account?" if is_sign_up else "New here?"
	%AuthSwitchButton.text = "Sign In" if is_sign_up else "Sign Up"


func _on_auth_primary_pressed() -> void:
	var email_field := %EmailField as LineEdit
	var username_field := %UsernameField as LineEdit
	var password_field := %PasswordField as LineEdit
	var email: String = email_field.text.strip_edges()
	var username: String = username_field.text.strip_edges()
	var password: String = password_field.text
	if email.is_empty() or password.is_empty():
		_set_auth_status("Enter email and password to continue.")
		return
	if _auth_is_sign_up and username.is_empty():
		_set_auth_status("Choose a username to sign up.")
		return
	var display_name: String = username
	if not _auth_is_sign_up:
		display_name = email.get_slice("@", 0)
	if display_name.is_empty():
		display_name = "Player"
	%AuthPrimaryButton.disabled = true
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
			message = "Firebase sign-in failed. Check your details and try again."
		_set_auth_status(message)
		return
	if not _auth_is_sign_up:
		_set_auth_status("Loading your account progress...")
	await DatabaseManager.wait_for_account_profile()
	var session_username := str(DatabaseManager.player_username)
	if session_username.is_empty():
		session_username = display_name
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
	_welcome_running = true
	var session := _load_session()
	var player_name := str(session.get("username", "Guest"))
	if bool(session.get("is_guest", true)):
		%WelcomeTitle.text = "Welcome, Guest"
		%WelcomeSubtitle.text = "Skipping account setup for now."
	else:
		%WelcomeTitle.text = "Welcome, %s" % player_name
		%WelcomeSubtitle.text = "Loading your home screen..."
	show_flow(FlowScreen.WELCOME)
	if not bool(session.get("is_guest", true)):
		await DatabaseManager.wait_for_account_profile(3.5)
		var account_name := str(DatabaseManager.player_username)
		if not account_name.is_empty():
			_save_session(account_name, false, str(DatabaseManager.player_email))
			%WelcomeTitle.text = "Welcome, %s" % account_name
	await get_tree().create_timer(WELCOME_SECONDS).timeout
	_welcome_running = false
	if _from_auth_flow or not Global.character_selected:
		_from_auth_flow = false
		_selected_character_choice = Global.selected_character if not Global.selected_character.is_empty() else "male"
		show_flow(FlowScreen.CHARACTER_SELECT)
	else:
		show_flow(FlowScreen.APP)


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
	subtitle.add_theme_font_size_override("font_size", 15)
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
	name_lbl.add_theme_font_size_override("font_size", 20)
	name_lbl.add_theme_color_override("font_color", CHARCOAL)
	vbox.add_child(name_lbl)

	var role_lbl := Label.new()
	role_lbl.text = role_desc
	role_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	role_lbl.add_theme_font_size_override("font_size", 12)
	role_lbl.add_theme_color_override("font_color", MUTED)
	vbox.add_child(role_lbl)

	var badge := Label.new()
	badge.name = "Badge"
	badge.text = "SELECT"
	badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	badge.add_theme_font_size_override("font_size", 13)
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
	if DatabaseManager.has_authenticated_profile():
		DatabaseManager.save_player_data()
	show_flow(FlowScreen.APP)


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


func _refresh_profile() -> void:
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
	var warrior_desc := "Male Swordsman" if Global.selected_character == "male" else "Female Swordswoman"
	%ProfileRoleLabel.text = ("Guest · %s" if is_guest else "Signed-in account · %s") % warrior_desc
	_profile_email_label.text = "Guest Account (No email)" if is_guest else "Email: %s" % email
	var cleared := Global.highest_cleared_stage
	var next_stage := Global.highest_unlocked_stage
	var cleared_text := "No stages cleared yet" if cleared <= 0 else "Highest cleared stage: %d / %d" % [cleared, MAX_STAGES]
	_profile_progress_label.text = "%s\nNext stage available: %d\nBest stage scores total: %s pts" % [cleared_text, next_stage, _format_score(_local_best_score())]


func _refresh_nav_visuals(tab: AppTab) -> void:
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
		if active:
			btn.add_theme_stylebox_override("normal", _pixel_button_style(JADE, AMBER_GOLD, JADE_SHADOW, "normal"))
			btn.add_theme_stylebox_override("hover", _pixel_button_style(JADE, AMBER_GOLD, JADE_SHADOW, "hover"))
			btn.add_theme_stylebox_override("pressed", _pixel_button_style(JADE, AMBER_GOLD, JADE_SHADOW, "pressed"))
			btn.add_theme_color_override("font_color", WHITE)
		else:
			btn.add_theme_stylebox_override("normal", _pixel_button_style(Color("2A3830"), Color("18231E"), Color("101714"), "normal"))
			btn.add_theme_stylebox_override("hover", _pixel_button_style(Color("34453C"), Color("24332B"), Color("101714"), "hover"))
			btn.add_theme_stylebox_override("pressed", _pixel_button_style(Color("222E28"), Color("101714"), Color("101714"), "pressed"))
			btn.add_theme_color_override("font_color", Color("A4B5AC"))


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
	var cfg := ConfigFile.new()
	cfg.set_value("session", "signed_in", true)
	cfg.set_value("session", "username", username)
	cfg.set_value("session", "email", "" if is_guest else email)
	cfg.set_value("session", "is_guest", is_guest)
	cfg.set_value("session", "firebase_authenticated", not is_guest)
	cfg.save(SESSION_PATH)
	_refresh_header()


func _clear_session() -> void:
	var dir := DirAccess.open("user://")
	if dir and dir.file_exists("session.cfg"):
		dir.remove("session.cfg")


func _apply_theme() -> void:
	%Background.color = RICE_PAPER
	%HeaderBar.color = BAMBOO
	%NavBar.color = NAV_DARK
	%AuthPanel.color = PARCHMENT_CARD
	%MenusCard.color = PARCHMENT_CARD
	%PlayCard.color = NAV_DARK
	%ProfileCard.color = PARCHMENT_CARD
	%LeaderboardsCard.color = PARCHMENT_CARD

	%TitleMandarin.add_theme_color_override("font_color", CRIMSON)
	%TitleMandarin.add_theme_font_size_override("font_size", 64)
	%TitleConquest.add_theme_color_override("font_color", JADE)
	%TitleConquest.add_theme_font_size_override("font_size", 58)
	%ClickToStart.add_theme_color_override("font_color", CHARCOAL)
	%ClickToStart.add_theme_font_size_override("font_size", 22)

	%AuthTitleMandarin.add_theme_color_override("font_color", CRIMSON)
	%AuthTitleMandarin.add_theme_font_size_override("font_size", 48)
	%AuthTitleConquest.add_theme_color_override("font_color", JADE)
	%AuthTitleConquest.add_theme_font_size_override("font_size", 44)
	%AuthSubtitle.add_theme_color_override("font_color", MUTED)
	%AuthSubtitle.add_theme_font_size_override("font_size", 16)
	%AuthStatusLabel.add_theme_color_override("font_color", CRIMSON)
	%AuthSwitchHint.add_theme_color_override("font_color", CHARCOAL)

	%HeaderMandarin.add_theme_color_override("font_color", CRIMSON)
	%HeaderMandarin.add_theme_font_size_override("font_size", 22)
	%HeaderConquest.add_theme_color_override("font_color", JADE)
	%HeaderConquest.add_theme_font_size_override("font_size", 20)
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
			label.add_theme_font_size_override("font_size", 16)

	_style_line_edit(%EmailField)
	_style_line_edit(%UsernameField)
	_style_line_edit(%PasswordField)

	_apply_pixel_button_theme(%AuthPrimaryButton, JADE, JADE_BORDER, JADE_SHADOW, 22, WHITE, Vector2(220, 56))
	_apply_pixel_button_theme(%GuestButton, BAMBOO, BAMBOO_SHADOW, JADE_SHADOW, 18, CHARCOAL, Vector2(0, 52))
	_apply_link_button(%AuthSwitchButton)

	# Bottom Navigation arcade tiles
	for nav_btn in [%NavMenusButton, %NavProfileButton, %NavPlayButton, %NavPowersButton]:
		nav_btn.custom_minimum_size = Vector2(0, 76)

	_apply_pixel_button_theme(%LeaderboardsButton, AMBER_GOLD, AMBER_SHADOW, JADE_SHADOW, 20, CHARCOAL, Vector2(50, 48))
	_apply_pixel_button_theme(%SignOutButton, CRIMSON, CRIMSON_SHADOW, JADE_SHADOW, 18, WHITE, Vector2(0, 52))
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
	button.add_theme_font_size_override("font_size", 18)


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
	field.add_theme_font_size_override("font_size", 16)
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
