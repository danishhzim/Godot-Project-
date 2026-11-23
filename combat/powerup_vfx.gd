class_name PowerupVFX
extends Node
## Dedicated VFX & Shader controller for all 10 Battle Power-Ups in BattlePanel.
## Handles horizontal sprite-sheet animations (res://assets/vfx/powerups/*.png)
## and custom screen/localized shaders (res://assets/shaders/*.gdshader).

const SHEET_SPECS := {
	"erasure": {"path": "res://assets/vfx/powerups/erasure_hand_sheet.png", "frames": 6, "w": 128, "h": 128, "fps": 14.0, "color": Color("B388FF")},
	"second_wind": {"path": "res://assets/vfx/powerups/second_wind_aura_sheet.png", "frames": 6, "w": 128, "h": 128, "fps": 10.0, "color": Color("FFE082")},
	"double_score": {"path": "res://assets/vfx/powerups/double_score_fx_sheet.png", "frames": 6, "w": 128, "h": 128, "fps": 12.0, "color": Color("FFD54F")},
	"frenzy": {"path": "res://assets/vfx/powerups/frenzy_fire_sheet.png", "frames": 8, "w": 128, "h": 128, "fps": 14.0, "color": Color("FF7043")},
	"the_truth": {"path": "res://assets/vfx/powerups/truth_thunder_sheet.png", "frames": 6, "w": 128, "h": 256, "fps": 15.0, "color": Color("FFF176")},
	"holy_shield_intact": {"path": "res://assets/vfx/powerups/holy_shield_intact_sheet.png", "frames": 4, "w": 128, "h": 128, "fps": 8.0, "color": Color("FFD740")},
	"holy_shield_break": {"path": "res://assets/vfx/powerups/holy_shield_break_sheet.png", "frames": 4, "w": 128, "h": 128, "fps": 12.0, "color": Color("FFE57F")},
	"saiyan_aura": {"path": "res://assets/vfx/powerups/saiyan_aura_sheet.png", "frames": 6, "w": 128, "h": 128, "fps": 12.0, "color": Color("FFD600")},
	"saiyan_hit": {"path": "res://assets/vfx/powerups/saiyan_hit_sheet.png", "frames": 6, "w": 128, "h": 128, "fps": 16.0, "color": Color("FFEA00")},
	"revert": {"path": "res://assets/vfx/powerups/revert_rewind_sheet.png", "frames": 6, "w": 128, "h": 128, "fps": 12.0, "color": Color("80DEEA")},
	"slash_player": {"path": "res://assets/vfx/slashes/player_slash_sheet.png", "frames": 5, "w": 128, "h": 128, "fps": 18.0, "color": Color("FFFFFF")},
	"slash_grunt_claw": {"path": "res://assets/vfx/slashes/grunt_claw_slash_sheet.png", "frames": 5, "w": 128, "h": 128, "fps": 18.0, "color": Color("2EE66B")},
	"slash_knight_pierce": {"path": "res://assets/vfx/slashes/knight_pierce_sheet.png", "frames": 5, "w": 128, "h": 128, "fps": 18.0, "color": Color("E53935")},
	"slash_pumpkin": {"path": "res://assets/vfx/slashes/pumpkin_slash_sheet.png", "frames": 5, "w": 128, "h": 128, "fps": 18.0, "color": Color("FF8F00")},
	"slash_mummy": {"path": "res://assets/vfx/slashes/mummy_slash_sheet.png", "frames": 5, "w": 128, "h": 128, "fps": 18.0, "color": Color("FFD54F")},
	"slash_dark_knight": {"path": "res://assets/vfx/slashes/dark_knight_fire_slash_sheet.png", "frames": 5, "w": 128, "h": 128, "fps": 18.0, "color": Color("FF5722")},
}

const TIME_STOP_SHADER_PATH := "res://assets/shaders/time_stop.gdshader"
const TIME_ERASURE_SHADER_PATH := "res://assets/shaders/time_erasure.gdshader"
const REVERT_REWIND_SHADER_PATH := "res://assets/shaders/revert_rewind.gdshader"

var _battle_panel: Control
var _arena: Control
var _player_node: Node2D
var _enemy_node: Node2D
var _power_tray: Control

var _frames_cache: Dictionary = {}
var _texture_cache: Dictionary = {}

# Persistent character-attached aura/barrier nodes
var _second_wind_sprite: AnimatedSprite2D
var _frenzy_aura_sprite: AnimatedSprite2D
var _oaa_golden_aura_sprite: AnimatedSprite2D
var _holy_shield_sprite: AnimatedSprite2D
var _saiyan_aura_sprite: AnimatedSprite2D
var _shield_pulse_tween: Tween

# Shader overlay nodes
var _time_stop_buffer: BackBufferCopy
var _time_stop_rect: ColorRect
var _time_stop_mat: ShaderMaterial
var _time_stop_tween: Tween
var _arena_zoom_tween: Tween

var _time_erasure_layer: Control
var _time_erasure_rect: ColorRect
var _time_erasure_mat: ShaderMaterial
var _time_erasure_tween: Tween

var _revert_overlay_rect: ColorRect
var _revert_mat: ShaderMaterial
var _revert_tween: Tween


func setup(battle_panel: Control, arena: Control, player_node: Node2D, enemy_node: Node2D, power_tray: Control) -> void:
	_battle_panel = battle_panel
	_arena = arena
	_player_node = player_node
	_enemy_node = enemy_node
	_power_tray = power_tray
	if is_instance_valid(_arena):
		_arena.clip_contents = true
		if not _arena.resized.is_connected(_sync_time_stop_rect_size):
			_arena.resized.connect(_sync_time_stop_rect_size)
	_build_shader_overlays()
	_build_character_attachment_nodes()


func _exit_tree() -> void:
	if _time_stop_tween and _time_stop_tween.is_running():
		_time_stop_tween.kill()
	if _arena_zoom_tween and _arena_zoom_tween.is_running():
		_arena_zoom_tween.kill()
	if _time_erasure_tween and _time_erasure_tween.is_running():
		_time_erasure_tween.kill()
	if _revert_tween and _revert_tween.is_running():
		_revert_tween.kill()
	if _shield_pulse_tween and _shield_pulse_tween.is_running():
		_shield_pulse_tween.kill()
	_frames_cache.clear()
	_texture_cache.clear()


func _sync_time_stop_rect_size() -> void:
	if is_instance_valid(_arena) and is_instance_valid(_time_stop_rect):
		_time_stop_rect.position = Vector2.ZERO
		_time_stop_rect.size = Vector2(maxf(720.0, _arena.size.x), maxf(360.0, _arena.size.y))


func _load_sheet_texture(res_path: String) -> Texture2D:
	if _texture_cache.has(res_path):
		return _texture_cache[res_path] as Texture2D
	var tex: Texture2D = null
	if ResourceLoader.exists(res_path):
		tex = load(res_path) as Texture2D
	if tex == null:
		var global_path := ProjectSettings.globalize_path(res_path)
		if FileAccess.file_exists(res_path) or FileAccess.file_exists(global_path):
			var img := Image.load_from_file(global_path)
			if img != null and not img.is_empty():
				tex = ImageTexture.create_from_image(img)
	if tex != null:
		_texture_cache[res_path] = tex
	return tex


func get_sprite_frames(key: String, loop: bool = false) -> SpriteFrames:
	var cache_key := "%s|%s" % [key, "loop" if loop else "once"]
	if _frames_cache.has(cache_key):
		return _frames_cache[cache_key] as SpriteFrames

	var spec: Dictionary = SHEET_SPECS.get(key, {})
	var path: String = str(spec.get("path", ""))
	var frame_count: int = int(spec.get("frames", 6))
	var fw: int = int(spec.get("w", 128))
	var fh: int = int(spec.get("h", 128))
	var fps: float = float(spec.get("fps", 12.0))
	var fallback_col: Color = spec.get("color", Color.GOLD)

	var sf := SpriteFrames.new()
	sf.set_animation_loop("default", loop)
	sf.set_animation_speed("default", fps)

	var sheet_tex := _load_sheet_texture(path)
	if sheet_tex != null:
		var actual_fw := maxi(1, sheet_tex.get_width() / maxi(1, frame_count))
		var actual_fh := sheet_tex.get_height()
		for i in range(frame_count):
			var atlas := AtlasTexture.new()
			atlas.atlas = sheet_tex
			atlas.region = Rect2(i * actual_fw, 0, actual_fw, actual_fh)
			atlas.filter_clip = true
			sf.add_frame("default", atlas)
	else:
		for i in range(frame_count):
			sf.add_frame("default", _create_fallback_frame(fw, fh, i, frame_count, fallback_col))

	_frames_cache[cache_key] = sf
	return sf


func _create_divine_barrier_frames(loop: bool = true) -> SpriteFrames:
	var cache_key := "divine_barrier|%s" % ("loop" if loop else "break")
	if _frames_cache.has(cache_key):
		return _frames_cache[cache_key] as SpriteFrames

	var sf := SpriteFrames.new()
	sf.set_animation_loop("default", loop)
	sf.set_animation_speed("default", 10.0 if loop else 14.0)
	var total := 6
	var w := 128
	var h := 128
	var cx := 64.0
	var cy := 64.0
	for i in range(total):
		var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
		img.fill(Color(0, 0, 0, 0))
		var phase := float(i) / float(total)
		if loop:
			# Translucent golden protective energy dome / halo ring framing the character without covering them
			var rx := 42.0 + 1.5 * sin(phase * TAU)
			var ry := 52.0 + 1.5 * cos(phase * TAU)
			for y in range(6, h - 6, 2):
				for x in range(6, w - 6, 2):
					var dx := (float(x) - cx) / rx
					var dy := (float(y) - cy) / ry
					var d := sqrt(dx * dx + dy * dy)
					if d >= 0.88 and d <= 1.02:
						var angle := atan2(dy, dx)
						var shimmer := 0.55 + 0.35 * sin(angle * 4.0 + phase * TAU)
						img.fill_rect(Rect2i(x, y, 2, 2), Color(1.0, 0.88, 0.36, shimmer * 0.65))
					elif d >= 0.80 and d < 0.88:
						img.fill_rect(Rect2i(x, y, 2, 2), Color(1.0, 0.95, 0.65, 0.14))
		else:
			# Shattering golden energy barrier ring shards expanding outward
			var expand := 1.0 + phase * 0.45
			var alpha := clampf(1.0 - phase * 0.85, 0.05, 1.0)
			for shard_idx in range(12):
				var ang := float(shard_idx) * (TAU / 12.0) + phase * 0.6
				var sx := int(cx + cos(ang) * 44.0 * expand)
				var sy := int(cy + sin(ang) * 52.0 * expand)
				img.fill_rect(Rect2i(clampi(sx - 3, 0, w - 6), clampi(sy - 3, 0, h - 6), 6, 6), Color(1.0, 0.92, 0.42, alpha))
				img.fill_rect(Rect2i(clampi(sx - 1, 0, w - 3), clampi(sy - 1, 0, h - 3), 3, 3), Color(1.0, 1.0, 0.88, alpha))
		sf.add_frame("default", ImageTexture.create_from_image(img))

	_frames_cache[cache_key] = sf
	return sf


func _create_fallback_frame(w: int, h: int, idx: int, total: int, col: Color) -> Texture2D:
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var progress := float(idx + 1) / float(maxi(1, total))
	var cx := w / 2
	var cy := h / 2
	var radius := int(min(w, h) * (0.18 + 0.25 * sin(progress * PI)))
	for y in range(cy - radius, cy + radius, 4):
		for x in range(cx - radius, cx + radius, 4):
			var d := Vector2(x - cx, y - cy).length()
			if absf(d - float(radius)) <= 6.0:
				img.fill_rect(Rect2i(clampi(x, 0, w - 4), clampi(y, 0, h - 4), 4, 4), Color(col.r, col.g, col.b, 0.85))
	return ImageTexture.create_from_image(img)


func _build_shader_overlays() -> void:
	if is_instance_valid(_arena) and not is_instance_valid(_time_stop_rect):
		# BackBufferCopy + ColorRect strictly sized to CombatArena (with _arena.clip_contents = true):
		# Scenery (z=0) and Enemy (z=1) stay below z=4 (frozen & monochrome),
		# while Player (z=6 during Time Stop) stays crisp & full-color on top,
		# and TopStatusZone + QuizZone outside _arena are NEVER covered or cut off!
		_time_stop_buffer = BackBufferCopy.new()
		_time_stop_buffer.name = "TimeStopBackBuffer"
		_time_stop_buffer.copy_mode = BackBufferCopy.COPY_MODE_VIEWPORT
		_time_stop_buffer.z_index = 4
		_arena.add_child(_time_stop_buffer)

		_time_stop_rect = ColorRect.new()
		_time_stop_rect.name = "TimeStopShaderRect"
		_time_stop_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_time_stop_rect.visible = false
		_sync_time_stop_rect_size()
		if ResourceLoader.exists(TIME_STOP_SHADER_PATH):
			_time_stop_mat = ShaderMaterial.new()
			_time_stop_mat.shader = load(TIME_STOP_SHADER_PATH) as Shader
			_time_stop_rect.material = _time_stop_mat
		_time_stop_buffer.add_child(_time_stop_rect)

	if is_instance_valid(_battle_panel) and not is_instance_valid(_time_erasure_layer):
		_time_erasure_layer = Control.new()
		_time_erasure_layer.name = "TimeErasureVFXLayer"
		_time_erasure_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_time_erasure_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_time_erasure_layer.z_index = 35
		_time_erasure_layer.visible = false
		_battle_panel.add_child(_time_erasure_layer)

		var te_buf := BackBufferCopy.new()
		te_buf.copy_mode = BackBufferCopy.COPY_MODE_VIEWPORT
		_time_erasure_layer.add_child(te_buf)

		_time_erasure_rect = ColorRect.new()
		_time_erasure_rect.name = "TimeErasureShaderRect"
		_time_erasure_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_time_erasure_rect.position = Vector2.ZERO
		_time_erasure_rect.size = Vector2(1080, 1920)
		if ResourceLoader.exists(TIME_ERASURE_SHADER_PATH):
			_time_erasure_mat = ShaderMaterial.new()
			_time_erasure_mat.shader = load(TIME_ERASURE_SHADER_PATH) as Shader
			_time_erasure_rect.material = _time_erasure_mat
		te_buf.add_child(_time_erasure_rect)


func _build_character_attachment_nodes() -> void:
	if not is_instance_valid(_player_node):
		return

	# Ensure PlayerCombatant base z_index is 2 and PlayerAnim is z_index = 1
	# so aura children at z_index = 0 ALWAYS render in front of ArenaScenery (z=0)
	# and directly behind the player character sprite!
	_player_node.z_index = 2
	var player_anim := _player_node.get_node_or_null("PlayerAnim") as CanvasItem
	if is_instance_valid(player_anim):
		player_anim.z_index = 1
	var player_name_lbl := _player_node.get_node_or_null("PlayerNameLabel") as CanvasItem
	if is_instance_valid(player_name_lbl):
		player_name_lbl.z_index = 2

	# 1. Second Wind Golden Aura (z_index = 0: behind PlayerAnim z=1, in front of ArenaScenery)
	if not is_instance_valid(_second_wind_sprite):
		_second_wind_sprite = AnimatedSprite2D.new()
		_second_wind_sprite.name = "SecondWindAuraVFX"
		_second_wind_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_second_wind_sprite.sprite_frames = get_sprite_frames("second_wind", true)
		_second_wind_sprite.z_index = 0
		_second_wind_sprite.position = Vector2(-5, -8)
		_second_wind_sprite.scale = Vector2(1.30, 1.30)
		_second_wind_sprite.modulate = Color(1.08, 1.02, 0.82, 0.95)
		_second_wind_sprite.visible = false
		_player_node.add_child(_second_wind_sprite)

	# 2. Frenzy Fire Aura (z_index = 0: behind PlayerAnim z=1, in front of ArenaScenery)
	if not is_instance_valid(_frenzy_aura_sprite):
		_frenzy_aura_sprite = AnimatedSprite2D.new()
		_frenzy_aura_sprite.name = "FrenzyFireAuraVFX"
		_frenzy_aura_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_frenzy_aura_sprite.sprite_frames = get_sprite_frames("frenzy", true)
		_frenzy_aura_sprite.z_index = 0
		_frenzy_aura_sprite.position = Vector2(-5, -10)
		_frenzy_aura_sprite.scale = Vector2(1.32, 1.32)
		_frenzy_aura_sprite.modulate = Color(1.0, 1.0, 1.0, 0.94)
		_frenzy_aura_sprite.visible = false
		_player_node.add_child(_frenzy_aura_sprite)

	# 3. Super Saiyan Golden Ki Aura (z_index = 0: behind PlayerAnim z=1, always visible in battle!)
	if not is_instance_valid(_saiyan_aura_sprite):
		_saiyan_aura_sprite = AnimatedSprite2D.new()
		_saiyan_aura_sprite.name = "SaiyanAuraVFX"
		_saiyan_aura_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_saiyan_aura_sprite.sprite_frames = get_sprite_frames("saiyan_aura", true)
		_saiyan_aura_sprite.z_index = 0
		_saiyan_aura_sprite.position = Vector2(-5, -10)
		_saiyan_aura_sprite.scale = Vector2(1.42, 1.42)
		_saiyan_aura_sprite.modulate = Color(1.0, 1.0, 1.0, 0.96)
		_saiyan_aura_sprite.visible = false
		_player_node.add_child(_saiyan_aura_sprite)

	# 4. One Above All Divine Golden Aura (z_index = 0) + Sleek Translucent Energy Barrier Halo (z_index = 2)
	if not is_instance_valid(_oaa_golden_aura_sprite):
		_oaa_golden_aura_sprite = AnimatedSprite2D.new()
		_oaa_golden_aura_sprite.name = "OAAGoldenAuraVFX"
		_oaa_golden_aura_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_oaa_golden_aura_sprite.sprite_frames = get_sprite_frames("second_wind", true)
		_oaa_golden_aura_sprite.z_index = 0
		_oaa_golden_aura_sprite.position = Vector2(-5, -8)
		_oaa_golden_aura_sprite.scale = Vector2(1.22, 1.22)
		_oaa_golden_aura_sprite.modulate = Color(1.0, 0.92, 0.48, 0.65)
		_oaa_golden_aura_sprite.visible = false
		_player_node.add_child(_oaa_golden_aura_sprite)

	if not is_instance_valid(_holy_shield_sprite):
		_holy_shield_sprite = AnimatedSprite2D.new()
		_holy_shield_sprite.name = "HolyShieldVFX"
		_holy_shield_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_holy_shield_sprite.sprite_frames = _create_divine_barrier_frames(true)
		_holy_shield_sprite.z_index = 2
		_holy_shield_sprite.position = Vector2(-5, -8)
		_holy_shield_sprite.scale = Vector2(1.12, 1.12)
		_holy_shield_sprite.modulate = Color(1.0, 0.96, 0.72, 0.88)
		_holy_shield_sprite.visible = false
		_player_node.add_child(_holy_shield_sprite)


func _process(_delta: float) -> void:
	if not is_instance_valid(_player_node):
		return
	var player_anim := _player_node.get_node_or_null("PlayerAnim") as AnimatedSprite2D
	var anim_base := Vector2.ZERO
	var body_offset := Vector2(-5.0, -8.0)
	if is_instance_valid(player_anim):
		anim_base = player_anim.position + player_anim.offset
		var cur_anim := String(player_anim.animation)
		if cur_anim == "attack":
			body_offset = Vector2(-1.0, -7.0)
		elif cur_anim == "hit":
			body_offset = Vector2(-7.0, -8.0)
	var target_anchor := anim_base + body_offset
	if is_instance_valid(_saiyan_aura_sprite) and _saiyan_aura_sprite.visible:
		_saiyan_aura_sprite.position = target_anchor + Vector2(0.0, -2.0)
	if is_instance_valid(_second_wind_sprite) and _second_wind_sprite.visible:
		_second_wind_sprite.position = target_anchor
	if is_instance_valid(_frenzy_aura_sprite) and _frenzy_aura_sprite.visible:
		_frenzy_aura_sprite.position = target_anchor + Vector2(0.0, -2.0)
	if is_instance_valid(_oaa_golden_aura_sprite) and _oaa_golden_aura_sprite.visible:
		_oaa_golden_aura_sprite.position = target_anchor
	if is_instance_valid(_holy_shield_sprite) and _holy_shield_sprite.visible:
		_holy_shield_sprite.position = target_anchor


func reset_all() -> void:
	stop_time_stop_vfx(true)
	if _time_erasure_tween and _time_erasure_tween.is_running():
		_time_erasure_tween.kill()
	if _revert_tween and _revert_tween.is_running():
		_revert_tween.kill()
	set_second_wind_aura(false)
	set_frenzy_aura(false)
	set_oaa_golden_aura(false)
	set_holy_shield(false)
	set_saiyan_aura(false)
	if is_instance_valid(_time_erasure_layer):
		_time_erasure_layer.visible = false
	if is_instance_valid(_revert_overlay_rect):
		_revert_overlay_rect.visible = false
		for child in _revert_overlay_rect.get_children():
			child.queue_free()
	if is_instance_valid(_player_node):
		for child in _player_node.get_children():
			if str(child.name).begins_with("HolyShieldBreakBurst") or str(child.name).begins_with("PlayerHitSlashVFX"):
				child.queue_free()
	if is_instance_valid(_enemy_node):
		for child in _enemy_node.get_children():
			if str(child.name).begins_with("SaiyanHitSparkVFX") or str(child.name).begins_with("TruthThunderBoltVFX") or str(child.name).begins_with("EnemyHitSlashVFX"):
				child.queue_free()
	if is_instance_valid(_battle_panel):
		for child in _battle_panel.get_children():
			var cname := str(child.name)
			if cname.begins_with("ErasureHandHolder") or cname.begins_with("DoubleScorePopHolder") or cname.begins_with("FrenzyPopHolder") or cname.begins_with("DoubleScoreOutcomeFloater") or cname.begins_with("SecondWindBanner"):
				child.queue_free()


# ------------------------------------------------------------------------------
# Character-Attached Aura & Shield Controls
# ------------------------------------------------------------------------------

func set_second_wind_aura(active: bool) -> void:
	if not is_instance_valid(_second_wind_sprite):
		return
	if active:
		_second_wind_sprite.visible = true
		_second_wind_sprite.modulate = Color(1.08, 1.02, 0.82, 0.95)
		_second_wind_sprite.play("default")
	else:
		if _second_wind_sprite.visible:
			var tw := create_tween()
			tw.tween_property(_second_wind_sprite, "modulate:a", 0.0, 0.22)
			tw.tween_callback(func():
				if is_instance_valid(_second_wind_sprite):
					_second_wind_sprite.visible = false
					_second_wind_sprite.stop()
			)


func set_frenzy_aura(active: bool) -> void:
	if not is_instance_valid(_frenzy_aura_sprite):
		return
	if active:
		_frenzy_aura_sprite.visible = true
		_frenzy_aura_sprite.modulate = Color(1.0, 1.0, 1.0, 0.94)
		_frenzy_aura_sprite.play("default")
	else:
		if _frenzy_aura_sprite.visible:
			var tw := create_tween()
			tw.tween_property(_frenzy_aura_sprite, "modulate:a", 0.0, 0.25)
			tw.tween_callback(func():
				if is_instance_valid(_frenzy_aura_sprite):
					_frenzy_aura_sprite.visible = false
					_frenzy_aura_sprite.stop()
			)


func set_oaa_golden_aura(active: bool) -> void:
	if not is_instance_valid(_oaa_golden_aura_sprite):
		return
	if active:
		_oaa_golden_aura_sprite.visible = true
		_oaa_golden_aura_sprite.modulate = Color(1.0, 0.92, 0.48, 0.65)
		_oaa_golden_aura_sprite.play("default")
	else:
		_oaa_golden_aura_sprite.visible = false
		_oaa_golden_aura_sprite.stop()


func set_holy_shield(active: bool) -> void:
	if not is_instance_valid(_holy_shield_sprite):
		return
	if _shield_pulse_tween and _shield_pulse_tween.is_running():
		_shield_pulse_tween.kill()
	if active:
		_holy_shield_sprite.visible = true
		_holy_shield_sprite.modulate = Color(1.0, 0.96, 0.72, 0.88)
		_holy_shield_sprite.play("default")
	else:
		_holy_shield_sprite.visible = false
		_holy_shield_sprite.stop()


func play_holy_shield_break() -> void:
	set_holy_shield(false)
	if not is_instance_valid(_player_node):
		return
	var brk := AnimatedSprite2D.new()
	brk.name = "HolyShieldBreakBurst"
	brk.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	brk.sprite_frames = _create_divine_barrier_frames(false)
	brk.z_index = 3
	brk.position = Vector2(0, -10)
	brk.scale = Vector2(1.16, 1.16)
	brk.modulate = Color(1.30, 1.22, 0.95, 1.0)
	_player_node.add_child(brk)
	brk.play("default")
	brk.animation_finished.connect(func():
		if is_instance_valid(brk):
			var fade_tw := create_tween()
			fade_tw.tween_property(brk, "modulate:a", 0.0, 0.38).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
			fade_tw.parallel().tween_property(brk, "scale", Vector2(1.32, 1.32), 0.38)
			fade_tw.tween_callback(func():
				if is_instance_valid(brk):
					brk.queue_free()
			)
	)


func set_saiyan_aura(active: bool) -> void:
	if not is_instance_valid(_saiyan_aura_sprite):
		return
	if active:
		_saiyan_aura_sprite.visible = true
		_saiyan_aura_sprite.modulate = Color(1.0, 1.0, 1.0, 0.96)
		_saiyan_aura_sprite.play("default")
	else:
		_saiyan_aura_sprite.visible = false
		_saiyan_aura_sprite.stop()


func play_saiyan_hit_spark() -> void:
	if not is_instance_valid(_enemy_node):
		return
	var spark := AnimatedSprite2D.new()
	spark.name = "SaiyanHitSparkVFX"
	spark.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	spark.sprite_frames = get_sprite_frames("saiyan_hit", false)
	spark.z_index = 8
	spark.position = Vector2(0, -12)
	spark.scale = Vector2(1.22, 1.22)
	_enemy_node.add_child(spark)
	spark.play("default")
	spark.animation_finished.connect(func():
		if is_instance_valid(spark):
			spark.queue_free()
	)


func play_attack_slash_on_enemy(slash_key: String = "slash_player") -> void:
	if not is_instance_valid(_enemy_node):
		return
	var slash := AnimatedSprite2D.new()
	slash.name = "EnemyHitSlashVFX"
	slash.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	slash.sprite_frames = get_sprite_frames(slash_key, false)
	slash.z_index = 9
	slash.position = Vector2(-6.0, -8.0)
	slash.scale = Vector2(1.18, 1.18)
	_enemy_node.add_child(slash)
	slash.play("default")
	slash.animation_finished.connect(func():
		if is_instance_valid(slash):
			slash.queue_free()
	)


func play_attack_slash_on_player(slash_key: String = "slash_grunt_claw") -> void:
	if not is_instance_valid(_player_node):
		return
	var slash := AnimatedSprite2D.new()
	slash.name = "PlayerHitSlashVFX"
	slash.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	slash.sprite_frames = get_sprite_frames(slash_key, false)
	slash.z_index = 9
	slash.position = Vector2(-2.0, -8.0)
	slash.scale = Vector2(1.24, 1.24) if slash_key == "slash_knight_pierce" else Vector2(1.18, 1.18)
	_player_node.add_child(slash)
	slash.play("default")
	slash.animation_finished.connect(func():
		if is_instance_valid(slash):
			slash.queue_free()
	)


# ------------------------------------------------------------------------------
# Screen & Localized Shader VFX (Time Stop, Time Erasure, Revert)
# ------------------------------------------------------------------------------

func start_time_stop_vfx() -> void:
	if not is_instance_valid(_arena) or not is_instance_valid(_time_stop_rect):
		return
	_sync_time_stop_rect_size()
	# Isolate player above the Time Stop shader layer (z=4) so player stays sharp & full-color
	if is_instance_valid(_player_node):
		_player_node.z_index = 6
	if is_instance_valid(_enemy_node):
		_enemy_node.z_index = 1
		var enemy_anim := _enemy_node.get_node_or_null("EnemyAnim") as AnimatedSprite2D
		if is_instance_valid(enemy_anim):
			enemy_anim.pause()

	_time_stop_rect.visible = true
	if _time_stop_mat != null:
		var vp_size := _battle_panel.get_viewport_rect().size
		if vp_size.x > 0.0 and vp_size.y > 0.0 and is_instance_valid(_player_node):
			var global_p := _player_node.get_global_transform_with_canvas().origin
			_time_stop_mat.set_shader_parameter("center_uv", Vector2(clampf(global_p.x / vp_size.x, 0.05, 0.95), clampf(global_p.y / vp_size.y, 0.05, 0.95)))
		_time_stop_mat.set_shader_parameter("shock_radius", 0.02)
		_time_stop_mat.set_shader_parameter("shock_strength", 0.055)
		_time_stop_mat.set_shader_parameter("invert_amount", 0.95)
		_time_stop_mat.set_shader_parameter("freeze_amount", 0.0)
		_time_stop_mat.set_shader_parameter("vignette_strength", 0.58)

		if _time_stop_tween and _time_stop_tween.is_running():
			_time_stop_tween.kill()
		_time_stop_tween = create_tween().set_parallel(true)
		_time_stop_tween.tween_property(_time_stop_mat, "shader_parameter/shock_radius", 1.45, 0.55).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		_time_stop_tween.tween_property(_time_stop_mat, "shader_parameter/shock_strength", 0.0, 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		_time_stop_tween.tween_property(_time_stop_mat, "shader_parameter/invert_amount", 0.0, 0.22).set_delay(0.16)
		_time_stop_tween.tween_property(_time_stop_mat, "shader_parameter/freeze_amount", 1.0, 0.28).set_delay(0.10)

	# Subtle slow camera zoom-in on ArenaScenery inside clipped CombatArena (1.0 -> 1.05)
	var scenery := _arena.get_node_or_null("ArenaScenery") as Control
	if is_instance_valid(scenery):
		scenery.pivot_offset = scenery.size * 0.5
		if _arena_zoom_tween and _arena_zoom_tween.is_running():
			_arena_zoom_tween.kill()
		_arena_zoom_tween = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		_arena_zoom_tween.tween_property(scenery, "scale", Vector2(1.05, 1.05), 0.45)


func stop_time_stop_vfx(immediate: bool = false) -> void:
	if _time_stop_tween and _time_stop_tween.is_running():
		_time_stop_tween.kill()
	if _arena_zoom_tween and _arena_zoom_tween.is_running():
		_arena_zoom_tween.kill()

	if is_instance_valid(_enemy_node):
		var enemy_anim := _enemy_node.get_node_or_null("EnemyAnim") as AnimatedSprite2D
		if is_instance_valid(enemy_anim) and enemy_anim.sprite_frames and enemy_anim.sprite_frames.has_animation("idle"):
			enemy_anim.play("idle")

	var scenery := _arena.get_node_or_null("ArenaScenery") as Control if is_instance_valid(_arena) else null

	if immediate:
		if is_instance_valid(_time_stop_rect):
			_time_stop_rect.visible = false
		if is_instance_valid(scenery):
			scenery.scale = Vector2.ONE
		if is_instance_valid(_arena):
			_arena.scale = Vector2.ONE
		if is_instance_valid(_player_node):
			_player_node.z_index = 2
		return

	if is_instance_valid(scenery):
		_arena_zoom_tween = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		_arena_zoom_tween.tween_property(scenery, "scale", Vector2.ONE, 0.30)

	if is_instance_valid(_time_stop_rect) and _time_stop_rect.visible and _time_stop_mat != null:
		_time_stop_tween = create_tween().set_parallel(true)
		_time_stop_tween.tween_property(_time_stop_mat, "shader_parameter/freeze_amount", 0.0, 0.28)
		_time_stop_tween.tween_property(_time_stop_mat, "shader_parameter/invert_amount", 0.0, 0.20)
		_time_stop_tween.chain().tween_callback(func():
			if is_instance_valid(_time_stop_rect):
				_time_stop_rect.visible = false
			if is_instance_valid(_player_node):
				_player_node.z_index = 2
		)
	else:
		if is_instance_valid(_time_stop_rect):
			_time_stop_rect.visible = false
		if is_instance_valid(_player_node):
			_player_node.z_index = 2


func play_time_erasure_vfx() -> void:
	if not is_instance_valid(_time_erasure_layer) or _time_erasure_mat == null:
		return
	var vp_size := _battle_panel.get_viewport_rect().size
	if vp_size.x > 0 and vp_size.y > 0:
		_time_erasure_rect.size = vp_size + Vector2(100, 100)
	_time_erasure_layer.visible = true
	_time_erasure_mat.set_shader_parameter("intensity", 0.0)
	_time_erasure_mat.set_shader_parameter("glitch_time", 0.0)

	if _time_erasure_tween and _time_erasure_tween.is_running():
		_time_erasure_tween.kill()
	_time_erasure_tween = create_tween()
	_time_erasure_tween.tween_property(_time_erasure_mat, "shader_parameter/intensity", 1.0, 0.14).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_time_erasure_tween.parallel().tween_property(_time_erasure_mat, "shader_parameter/glitch_time", 2.6, 1.10)
	_time_erasure_tween.tween_property(_time_erasure_mat, "shader_parameter/intensity", 0.85, 0.65)
	_time_erasure_tween.tween_property(_time_erasure_mat, "shader_parameter/intensity", 0.0, 0.28)
	_time_erasure_tween.tween_callback(func():
		if is_instance_valid(_time_erasure_layer):
			_time_erasure_layer.visible = false
	)


func play_revert_tray_vfx() -> void:
	if not is_instance_valid(_power_tray) or not is_instance_valid(_battle_panel):
		return
	if not is_instance_valid(_revert_overlay_rect):
		_revert_overlay_rect = ColorRect.new()
		_revert_overlay_rect.name = "RevertTrayShaderOverlay"
		_revert_overlay_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_revert_overlay_rect.z_index = 18
		if ResourceLoader.exists(REVERT_REWIND_SHADER_PATH):
			_revert_mat = ShaderMaterial.new()
			_revert_mat.shader = load(REVERT_REWIND_SHADER_PATH) as Shader
			_revert_overlay_rect.material = _revert_mat
		_battle_panel.add_child(_revert_overlay_rect)

	var tray_rect := _power_tray.get_global_rect()
	var panel_rect := _battle_panel.get_global_rect()
	_revert_overlay_rect.position = tray_rect.position - panel_rect.position - Vector2(6, 4)
	_revert_overlay_rect.size = tray_rect.size + Vector2(12, 8)
	_revert_overlay_rect.visible = true

	var burst := AnimatedSprite2D.new()
	burst.name = "RevertRewindSpriteBurst"
	burst.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	burst.sprite_frames = get_sprite_frames("revert", false)
	burst.position = _revert_overlay_rect.size * 0.5
	burst.scale = Vector2(0.82, 0.82)
	_revert_overlay_rect.add_child(burst)
	burst.play("default")
	burst.animation_finished.connect(func():
		if is_instance_valid(burst):
			burst.queue_free()
	)

	if _revert_mat != null:
		_revert_mat.set_shader_parameter("intensity", 1.0)
		_revert_mat.set_shader_parameter("rewind_time", 0.0)
		if _revert_tween and _revert_tween.is_running():
			_revert_tween.kill()
		_revert_tween = create_tween()
		_revert_tween.tween_property(_revert_mat, "shader_parameter/rewind_time", 1.5, 0.75)
		_revert_tween.parallel().tween_property(_revert_mat, "shader_parameter/intensity", 0.0, 0.25).set_delay(0.50)
		_revert_tween.tween_callback(func():
			if is_instance_valid(_revert_overlay_rect):
				_revert_overlay_rect.visible = false
		)
	else:
		await get_tree().create_timer(0.75).timeout
		if is_instance_valid(_revert_overlay_rect):
			_revert_overlay_rect.visible = false


# ------------------------------------------------------------------------------
# One-Shot UI & Combat Sprite Sheet Animations
# ------------------------------------------------------------------------------

func play_erasure_hand_on_button(target_button: Control) -> void:
	if not is_instance_valid(target_button) or not is_instance_valid(_battle_panel):
		return
	var btn_rect := target_button.get_global_rect()
	var panel_rect := _battle_panel.get_global_rect()
	var center_pos := (btn_rect.position - panel_rect.position) + btn_rect.size * 0.5

	var holder := Control.new()
	holder.name = "ErasureHandHolder"
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.z_index = 25
	holder.position = center_pos
	_battle_panel.add_child(holder)

	var hand := AnimatedSprite2D.new()
	hand.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	hand.sprite_frames = get_sprite_frames("erasure", false)
	hand.scale = Vector2(1.15, 1.15)
	holder.add_child(hand)
	hand.play("default")

	target_button.disabled = true
	var tw := create_tween().set_parallel(true)
	tw.tween_property(target_button, "modulate", Color(0.75, 0.50, 1.0, 0.0), 0.36)
	tw.chain().tween_callback(func():
		if is_instance_valid(target_button):
			target_button.visible = false
			target_button.modulate = Color.WHITE
	)
	hand.animation_finished.connect(func():
		if is_instance_valid(holder):
			holder.queue_free()
	)


func play_double_score_pop(anchor_control: Control) -> void:
	if not is_instance_valid(_battle_panel):
		return
	var pos := _battle_panel.size * 0.5
	if is_instance_valid(anchor_control):
		var r := anchor_control.get_global_rect()
		var pr := _battle_panel.get_global_rect()
		pos = (r.position - pr.position) + r.size * 0.5

	var holder := Control.new()
	holder.name = "DoubleScorePopHolder"
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.z_index = 26
	holder.position = pos
	_battle_panel.add_child(holder)

	var fx := AnimatedSprite2D.new()
	fx.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	fx.sprite_frames = get_sprite_frames("double_score", false)
	fx.scale = Vector2(1.15, 1.15)
	holder.add_child(fx)
	fx.play("default")
	fx.animation_finished.connect(func():
		if is_instance_valid(holder):
			holder.queue_free()
	)


func play_frenzy_pop(anchor_control: Control) -> void:
	if not is_instance_valid(_battle_panel):
		return
	var pos := _battle_panel.size * 0.5
	if is_instance_valid(anchor_control):
		var r := anchor_control.get_global_rect()
		var pr := _battle_panel.get_global_rect()
		pos = (r.position - pr.position) + r.size * 0.5

	var holder := Control.new()
	holder.name = "FrenzyPopHolder"
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.z_index = 26
	holder.position = pos
	_battle_panel.add_child(holder)

	var fx := AnimatedSprite2D.new()
	fx.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	fx.sprite_frames = get_sprite_frames("frenzy", false)
	fx.scale = Vector2(1.10, 1.10)
	holder.add_child(fx)
	fx.play("default")
	fx.animation_finished.connect(func():
		if is_instance_valid(holder):
			holder.queue_free()
	)


func play_truth_thunder_on_enemy() -> void:
	if not is_instance_valid(_enemy_node):
		return
	var bolt := AnimatedSprite2D.new()
	bolt.name = "TruthThunderBoltVFX"
	bolt.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	bolt.sprite_frames = get_sprite_frames("the_truth", false)
	bolt.z_index = 9
	bolt.position = Vector2(0, -92)
	bolt.scale = Vector2(1.25, 1.25)
	_enemy_node.add_child(bolt)
	bolt.play("default")

	var orig_mod := _enemy_node.modulate
	_enemy_node.modulate = Color(2.2, 2.1, 1.4, 1.0)
	var tw := create_tween()
	tw.tween_property(_enemy_node, "modulate", orig_mod, 0.32)

	if is_instance_valid(_arena):
		var orig_x := _arena.position.x
		var shake := create_tween()
		shake.tween_property(_arena, "position:x", orig_x - 8.0, 0.04)
		shake.tween_property(_arena, "position:x", orig_x + 8.0, 0.04)
		shake.tween_property(_arena, "position:x", orig_x - 5.0, 0.04)
		shake.tween_property(_arena, "position:x", orig_x, 0.04)

	bolt.animation_finished.connect(func():
		if is_instance_valid(bolt):
			bolt.queue_free()
	)
