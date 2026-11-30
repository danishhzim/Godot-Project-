extends Node
## Global AudioManager autoload for background music (BGM) crossfading,
## global UI button click SFX, combat/power-up SFX, and real-time volume/mute control.

enum BGMTrack {
	NONE,
	MENU,
	CAMPFIRE,
	BATTLE_NORMAL,
	BATTLE_BOSS,
	BATTLE_SOVEREIGN,
}

const BGM_PATHS := {
	BGMTrack.MENU: "res://assets/audio/bgm/bgm_menu.wav",
	BGMTrack.CAMPFIRE: "res://assets/audio/bgm/bgm_campfire.wav",
	BGMTrack.BATTLE_NORMAL: "res://assets/audio/bgm/bgm_battle_normal.wav",
	BGMTrack.BATTLE_BOSS: "res://assets/audio/bgm/bgm_battle_boss.wav",
	BGMTrack.BATTLE_SOVEREIGN: "res://assets/audio/bgm/bgm_battle_sovereign.wav",
}

const SFX_PATHS := {
	"ui_click": "res://assets/audio/sfx/ui_click.wav",
	"erasure": "res://assets/audio/sfx/sfx_erasure.wav",
	"second_wind": "res://assets/audio/sfx/sfx_second_wind_on.wav",
	"double_score": "res://assets/audio/sfx/sfx_double_score_pop.wav",
	"time_stop_drop": "res://assets/audio/sfx/sfx_time_stop_drop.wav",
	"time_stop_drone": "res://assets/audio/sfx/sfx_time_stop_drone.wav",
	"revert": "res://assets/audio/sfx/sfx_revert.wav",
	"frenzy": "res://assets/audio/sfx/sfx_frenzy.wav",
	"truth_thunder": "res://assets/audio/sfx/sfx_truth_thunder.wav",
	"shield_break": "res://assets/audio/sfx/sfx_shield_break.wav",
	"time_erasure": "res://assets/audio/sfx/sfx_time_erasure.wav",
	"saiyan_aura": "res://assets/audio/sfx/sfx_saiyan_aura.wav",
	"saiyan_hit": "res://assets/audio/sfx/sfx_saiyan_hit.wav",
	"countdown_tick": "res://assets/audio/sfx/sfx_countdown_tick.wav",
	"countdown_go": "res://assets/audio/sfx/sfx_countdown_go.wav",
	"victory": "res://assets/audio/sfx/sfx_victory.wav",
	"defeat": "res://assets/audio/sfx/sfx_defeat.wav",
	"title_smash": "res://assets/audio/sfx/sfx_title_smash.wav",
	"title_banner": "res://assets/audio/sfx/sfx_title_banner.wav",
	"sword_slash": "res://assets/audio/sfx/sfx_sword_slash.wav",
	"claw_slash": "res://assets/audio/sfx/sfx_claw_slash.wav",
	"spear_pierce": "res://assets/audio/sfx/sfx_spear_pierce.wav",
	"curse_slash": "res://assets/audio/sfx/sfx_curse_slash.wav",
	"fire_slash": "res://assets/audio/sfx/sfx_fire_slash.wav",
	"cloud_whoosh": "res://assets/audio/sfx/sfx_cloud_whoosh.wav",
}

const DEFAULT_BGM_DB := -9.0
const SILENT_DB := -80.0
const CROSSFADE_SECONDS := 0.6
const UI_CLICK_DB := -5.0
const SFX_POOL_SIZE := 8
const CLICK_HOOK_META := &"_audio_click_hooked"

var _bgm_player_a: AudioStreamPlayer
var _bgm_player_b: AudioStreamPlayer
var _active_bgm_player: AudioStreamPlayer
var _current_track: int = BGMTrack.NONE
var _bgm_crossfade_tween: Tween
var _bgm_duck_offset_db: float = 0.0

var _ui_click_player: AudioStreamPlayer
var _ui_click_stream: AudioStream
var _last_click_msec: int = 0

var _sfx_pool: Array[AudioStreamPlayer] = []
var _sfx_pool_base_db: Array[float] = []
var _sfx_pool_idx: int = 0
var _loop_sfx_player: AudioStreamPlayer
var _loop_sfx_base_db: float = -4.0
var _loop_fade_tween: Tween

var _stream_cache: Dictionary = {}

# Live user audio preferences (0..100 sliders & mute states)
var music_volume_pct: float = 70.0
var sfx_volume_pct: float = 70.0
var voice_volume_pct: float = 70.0
var music_muted: bool = false
var sfx_muted: bool = false
var voice_muted: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_ensure_audio_buses_exist()
	_setup_audio_players()
	apply_preferences_from_disk()
	get_tree().node_added.connect(_on_tree_node_added)
	_hook_buttons_recursive(get_tree().root)


func _exit_tree() -> void:
	if _bgm_crossfade_tween and _bgm_crossfade_tween.is_running():
		_bgm_crossfade_tween.kill()
	if _loop_fade_tween and _loop_fade_tween.is_running():
		_loop_fade_tween.kill()
	for p in [_bgm_player_a, _bgm_player_b, _ui_click_player, _loop_sfx_player]:
		if is_instance_valid(p):
			p.stop()
			p.stream = null
	for p in _sfx_pool:
		if is_instance_valid(p):
			p.stop()
			p.stream = null
	_ui_click_stream = null
	_stream_cache.clear()


func _ensure_audio_buses_exist() -> void:
	for bus_name in ["Music", "SFX", "Voice"]:
		if AudioServer.get_bus_index(bus_name) < 0:
			var new_idx := AudioServer.bus_count
			AudioServer.add_bus(new_idx)
			AudioServer.set_bus_name(new_idx, bus_name)
			AudioServer.set_bus_send(new_idx, "Master")


func _setup_audio_players() -> void:
	var music_bus := "Music" if AudioServer.get_bus_index("Music") >= 0 else "Master"
	var sfx_bus := "SFX" if AudioServer.get_bus_index("SFX") >= 0 else "Master"

	_bgm_player_a = AudioStreamPlayer.new()
	_bgm_player_a.name = "BGMPlayerA"
	_bgm_player_a.bus = music_bus
	_bgm_player_a.volume_db = SILENT_DB
	add_child(_bgm_player_a)

	_bgm_player_b = AudioStreamPlayer.new()
	_bgm_player_b.name = "BGMPlayerB"
	_bgm_player_b.bus = music_bus
	_bgm_player_b.volume_db = SILENT_DB
	add_child(_bgm_player_b)

	_active_bgm_player = _bgm_player_a

	_ui_click_player = AudioStreamPlayer.new()
	_ui_click_player.name = "UIClickPlayer"
	_ui_click_player.bus = sfx_bus
	_ui_click_player.volume_db = UI_CLICK_DB
	_ui_click_player.max_polyphony = 4
	_ui_click_stream = _get_cached_stream(SFX_PATHS["ui_click"], false)
	_ui_click_player.stream = _ui_click_stream
	add_child(_ui_click_player)

	for i in range(SFX_POOL_SIZE):
		var p := AudioStreamPlayer.new()
		p.name = "SFXPoolPlayer_%d" % i
		p.bus = sfx_bus
		add_child(p)
		_sfx_pool.append(p)
		_sfx_pool_base_db.append(-2.0)

	_loop_sfx_player = AudioStreamPlayer.new()
	_loop_sfx_player.name = "LoopSFXPlayer"
	_loop_sfx_player.bus = sfx_bus
	add_child(_loop_sfx_player)


func apply_preferences_from_disk() -> void:
	var config := ConfigFile.new()
	config.load("user://preferences.cfg")
	var m_val := float(config.get_value("audio", "music", 70.0))
	var s_val := float(config.get_value("audio", "sfx", 70.0))
	var v_val := float(config.get_value("audio", "voice", 70.0))
	var m_mute := bool(config.get_value("audio", "mute_music", false))
	var s_mute := bool(config.get_value("audio", "mute_sfx", false))
	var v_mute := bool(config.get_value("audio", "mute_voice", false))
	set_audio_preferences(m_val, s_val, v_val, m_mute, s_mute, v_mute)


func set_audio_preferences(m_val: float, s_val: float, v_val: float, m_mute: bool, s_mute: bool, v_mute: bool) -> void:
	music_volume_pct = clampf(m_val, 0.0, 100.0)
	sfx_volume_pct = clampf(s_val, 0.0, 100.0)
	voice_volume_pct = clampf(v_val, 0.0, 100.0)
	music_muted = m_mute or music_volume_pct <= 0.0
	sfx_muted = s_mute or sfx_volume_pct <= 0.0
	voice_muted = v_mute or voice_volume_pct <= 0.0

	_apply_bus_setting("Music", music_volume_pct, music_muted)
	_apply_bus_setting("SFX", sfx_volume_pct, sfx_muted)
	_apply_bus_setting("Voice", voice_volume_pct, voice_muted)

	# Also apply volume & mute directly to active BGM and SFX players so tuning/muting is 100% immediate
	if _bgm_crossfade_tween and _bgm_crossfade_tween.is_running():
		_bgm_crossfade_tween.kill()
	for p in [_bgm_player_a, _bgm_player_b]:
		if is_instance_valid(p):
			if p == _active_bgm_player and _current_track != BGMTrack.NONE:
				p.stream_paused = music_muted
				p.volume_db = _get_effective_bgm_db()
			else:
				p.volume_db = SILENT_DB

	if is_instance_valid(_ui_click_player):
		_ui_click_player.volume_db = _get_effective_sfx_db(UI_CLICK_DB)

	for i in range(_sfx_pool.size()):
		var p := _sfx_pool[i]
		if is_instance_valid(p):
			if sfx_muted and p.playing:
				p.stop()
			p.volume_db = _get_effective_sfx_db(_sfx_pool_base_db[i])

	if is_instance_valid(_loop_sfx_player):
		_loop_sfx_player.stream_paused = sfx_muted
		_loop_sfx_player.volume_db = _get_effective_sfx_db(_loop_sfx_base_db)


func _apply_bus_setting(bus_name: String, slider_value: float, muted: bool) -> void:
	var bus_index := AudioServer.get_bus_index(bus_name)
	if bus_index < 0:
		return
	var is_mute := muted or slider_value <= 0.0
	AudioServer.set_bus_mute(bus_index, is_mute)
	if is_mute:
		AudioServer.set_bus_volume_db(bus_index, SILENT_DB)
	else:
		# Smooth perceptual curve where 70% = 0 dB reference and 100% = +3 dB boost
		var norm := clampf(slider_value / 70.0, 0.0001, 1.45)
		AudioServer.set_bus_volume_db(bus_index, linear_to_db(norm))


func _get_effective_bgm_db() -> float:
	if music_muted or music_volume_pct <= 0.0:
		return SILENT_DB
	var user_offset_db := linear_to_db(clampf(music_volume_pct / 70.0, 0.0001, 1.45))
	return DEFAULT_BGM_DB + _bgm_duck_offset_db + user_offset_db


func _get_effective_sfx_db(base_db: float) -> float:
	if sfx_muted or sfx_volume_pct <= 0.0:
		return SILENT_DB
	var user_offset_db := linear_to_db(clampf(sfx_volume_pct / 70.0, 0.0001, 1.45))
	return base_db + user_offset_db


func _get_cached_stream(res_path: String, enable_loop: bool = false) -> AudioStream:
	if res_path.is_empty() or not ResourceLoader.exists(res_path):
		return null
	var cache_key := "%s|%s" % [res_path, "loop" if enable_loop else "once"]
	if _stream_cache.has(cache_key):
		return _stream_cache[cache_key] as AudioStream
	var loaded := load(res_path) as AudioStream
	if loaded == null:
		return null
	var stream := loaded.duplicate() as AudioStream
	if stream is AudioStreamWAV:
		var wav := stream as AudioStreamWAV
		if enable_loop:
			wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
			wav.loop_begin = 0
			var bytes_per_sample := 2 if wav.format == AudioStreamWAV.FORMAT_16_BITS else 1
			var channels := 2 if wav.stereo else 1
			var divisor := maxi(1, bytes_per_sample * channels)
			wav.loop_end = wav.data.size() / divisor
		else:
			wav.loop_mode = AudioStreamWAV.LOOP_DISABLED
	_stream_cache[cache_key] = stream
	return stream


# ------------------------------------------------------------------------------
# Background Music (BGM) Control
# ------------------------------------------------------------------------------

func play_bgm(track: int, force_restart: bool = false) -> void:
	if track == _current_track and not force_restart:
		if is_instance_valid(_active_bgm_player) and (_active_bgm_player.playing or _active_bgm_player.stream_paused):
			return
	_current_track = track
	if track == BGMTrack.NONE or not BGM_PATHS.has(track):
		stop_bgm()
		return

	var path: String = BGM_PATHS[track]
	var stream := _get_cached_stream(path, true)
	if stream == null:
		return

	var incoming := _bgm_player_b if _active_bgm_player == _bgm_player_a else _bgm_player_a
	var outgoing := _active_bgm_player
	_active_bgm_player = incoming

	if _bgm_crossfade_tween and _bgm_crossfade_tween.is_running():
		_bgm_crossfade_tween.kill()

	incoming.stream = stream
	incoming.volume_db = SILENT_DB
	incoming.play()
	incoming.stream_paused = music_muted

	var target_db := _get_effective_bgm_db()
	_bgm_crossfade_tween = create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_bgm_crossfade_tween.tween_property(incoming, "volume_db", target_db, CROSSFADE_SECONDS)
	if is_instance_valid(outgoing) and outgoing.playing:
		_bgm_crossfade_tween.tween_property(outgoing, "volume_db", SILENT_DB, CROSSFADE_SECONDS)
		_bgm_crossfade_tween.chain().tween_callback(func():
			if is_instance_valid(outgoing) and outgoing != _active_bgm_player:
				outgoing.stop()
		)


func play_menu_bgm() -> void:
	play_bgm(BGMTrack.MENU)


func play_campfire_bgm() -> void:
	play_bgm(BGMTrack.CAMPFIRE)


func play_battle_bgm(is_boss: bool, is_sovereign: bool = false) -> void:
	if is_sovereign and ResourceLoader.exists(BGM_PATHS[BGMTrack.BATTLE_SOVEREIGN]):
		play_bgm(BGMTrack.BATTLE_SOVEREIGN)
	else:
		play_bgm(BGMTrack.BATTLE_BOSS if is_boss else BGMTrack.BATTLE_NORMAL)


func stop_bgm(fade_sec: float = 0.4) -> void:
	_current_track = BGMTrack.NONE
	if _bgm_crossfade_tween and _bgm_crossfade_tween.is_running():
		_bgm_crossfade_tween.kill()
	_bgm_crossfade_tween = create_tween().set_parallel(true)
	for player in [_bgm_player_a, _bgm_player_b]:
		if is_instance_valid(player) and player.playing:
			_bgm_crossfade_tween.tween_property(player, "volume_db", SILENT_DB, fade_sec)
	_bgm_crossfade_tween.chain().tween_callback(func():
		if is_instance_valid(_bgm_player_a):
			_bgm_player_a.stop()
		if is_instance_valid(_bgm_player_b):
			_bgm_player_b.stop()
	)


func duck_bgm(duck_offset_db: float = -18.0, duration: float = 0.2) -> void:
	_bgm_duck_offset_db = duck_offset_db
	if is_instance_valid(_active_bgm_player) and _active_bgm_player.playing and not music_muted:
		var tw := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		tw.tween_property(_active_bgm_player, "volume_db", _get_effective_bgm_db(), duration)


func restore_bgm(duration: float = 0.35) -> void:
	_bgm_duck_offset_db = 0.0
	if is_instance_valid(_active_bgm_player) and _active_bgm_player.playing and not music_muted:
		var tw := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		tw.tween_property(_active_bgm_player, "volume_db", _get_effective_bgm_db(), duration)


# ------------------------------------------------------------------------------
# Global UI Button Click SFX Hook
# ------------------------------------------------------------------------------

func _on_tree_node_added(node: Node) -> void:
	if node is BaseButton:
		_hook_button(node as BaseButton)


func _hook_buttons_recursive(root_node: Node) -> void:
	if root_node == null:
		return
	if root_node is BaseButton:
		_hook_button(root_node as BaseButton)
	for child in root_node.get_children():
		_hook_buttons_recursive(child)


func _hook_button(button: BaseButton) -> void:
	if not is_instance_valid(button):
		return
	if button.has_meta(CLICK_HOOK_META):
		return
	button.set_meta(CLICK_HOOK_META, true)
	button.pressed.connect(_on_any_ui_button_pressed)


func _on_any_ui_button_pressed() -> void:
	play_ui_click()


func play_ui_click() -> void:
	if sfx_muted or sfx_volume_pct <= 0.0:
		return
	if not is_instance_valid(_ui_click_player):
		return
	var now := Time.get_ticks_msec()
	if now - _last_click_msec < 25:
		return
	_last_click_msec = now
	if _ui_click_player.stream == null:
		_ui_click_player.stream = _get_cached_stream(SFX_PATHS["ui_click"], false)
	if _ui_click_player.stream != null:
		_ui_click_player.volume_db = _get_effective_sfx_db(UI_CLICK_DB)
		_ui_click_player.play()


# ------------------------------------------------------------------------------
# Power-Up & Gameplay SFX Playback
# ------------------------------------------------------------------------------

func play_sfx(key_or_path: String, volume_db: float = -2.0, pitch_scale: float = 1.0) -> void:
	if sfx_muted or sfx_volume_pct <= 0.0:
		return
	var path: String = SFX_PATHS.get(key_or_path, key_or_path)
	var stream := _get_cached_stream(path, false)
	if stream == null or _sfx_pool.is_empty():
		return
	var idx := _sfx_pool_idx
	var player := _sfx_pool[idx]
	_sfx_pool_idx = (_sfx_pool_idx + 1) % _sfx_pool.size()
	_sfx_pool_base_db[idx] = volume_db
	player.stop()
	player.stream = stream
	player.volume_db = _get_effective_sfx_db(volume_db)
	player.pitch_scale = pitch_scale
	player.play()


func start_loop_sfx(key_or_path: String, volume_db: float = -4.0) -> void:
	var path: String = SFX_PATHS.get(key_or_path, key_or_path)
	var stream := _get_cached_stream(path, true)
	if stream == null or not is_instance_valid(_loop_sfx_player):
		return
	if _loop_fade_tween and _loop_fade_tween.is_running():
		_loop_fade_tween.kill()
	_loop_sfx_base_db = volume_db
	_loop_sfx_player.stop()
	_loop_sfx_player.stream = stream
	_loop_sfx_player.volume_db = _get_effective_sfx_db(volume_db)
	_loop_sfx_player.play()
	_loop_sfx_player.stream_paused = sfx_muted


func stop_loop_sfx(fade_sec: float = 0.25) -> void:
	if not is_instance_valid(_loop_sfx_player) or not (_loop_sfx_player.playing or _loop_sfx_player.stream_paused):
		return
	if _loop_fade_tween and _loop_fade_tween.is_running():
		_loop_fade_tween.kill()
	if fade_sec <= 0.01 or sfx_muted:
		_loop_sfx_player.stop()
		return
	_loop_fade_tween = create_tween()
	_loop_fade_tween.tween_property(_loop_sfx_player, "volume_db", SILENT_DB, fade_sec)
	_loop_fade_tween.tween_callback(func():
		if is_instance_valid(_loop_sfx_player):
			_loop_sfx_player.stop()
	)
