extends Node2D

const THEME_TEXTURES := {
	1: "res://assets/campfire/theme_1_meadow.png",
	2: "res://assets/campfire/theme_2_autumn.png",
	3: "res://assets/campfire/theme_3_beach.png",
	4: "res://assets/campfire/theme_4_town.png",
	5: "res://assets/campfire/theme_5_snow.png",
	6: "res://assets/campfire/theme_6_volcano.png",
}

const BATTLE_SCENERY_TEXTURES := {
	1: "res://ui/assets/backgrounds/meadow_village.png",
	2: "res://ui/assets/backgrounds/autumn_farm.png",
	3: "res://ui/assets/backgrounds/beach_oasis.png",
	4: "res://ui/assets/backgrounds/market_town.png",
	5: "res://ui/assets/backgrounds/snow_highlands.png",
	6: "res://ui/assets/backgrounds/dragon_citadel.png",
}

# Color-matched directly to the 6 Battlefield Scenery PNGs + Battlefield UI Ink/Parchment palette
const THEME_PALETTES := {
	1: { # Meadow Village (Stages 1..3)
		"name": "Meadow Village Camp",
		"outer_bg": Color("203A32"),
		"border": Color("203A32"),
		"perimeter": Color("6E8E44"),
		"floor": Color("B59867"),
		"floor_alt": Color("AA8D5D"),
		"path": Color("9E8152"),
		"stone": Color("7D766C"),
		"prop_a": Color("F3E8C7"), # Wildflowers
		"prop_b": Color("4B6B2E"), # Meadow shrubs
		"hearth_outer": Color("6B5344"),
		"hearth_inner": Color("3E2D24"),
		"fire_outer": Color("D95B26"),
		"fire_mid": Color("F5A623"),
		"fire_core": Color("FFF099"),
	},
	2: { # Autumn Windmill Farm (Stages 4..6)
		"name": "Autumn Windmill Farm",
		"outer_bg": Color("203A32"),
		"border": Color("203A32"),
		"perimeter": Color("7A5C2E"),
		"floor": Color("BC8C58"),
		"floor_alt": Color("B0804D"),
		"path": Color("9E6F3E"),
		"stone": Color("735238"),
		"prop_a": Color("D96B27"), # Autumn leaves / pumpkins
		"prop_b": Color("5E341E"), # Wooden corral fence posts
		"hearth_outer": Color("5C4638"),
		"hearth_inner": Color("36261E"),
		"fire_outer": Color("E0531F"),
		"fire_mid": Color("F7B038"),
		"fire_core": Color("FFF3B0"),
	},
	3: { # Tropical Beach Oasis (Stages 7..9)
		"name": "Beach Oasis Camp",
		"outer_bg": Color("203A32"),
		"border": Color("203A32"),
		"perimeter": Color("15999B"),
		"floor": Color("EDB872"),
		"floor_alt": Color("E3AE68"),
		"path": Color("D9A15B"),
		"stone": Color("8A795D"),
		"prop_a": Color("E6FAF8"), # Seafoam / shells
		"prop_b": Color("3B5230"), # Coastal palm shrubs
		"hearth_outer": Color("8C694A"),
		"hearth_inner": Color("4F3A28"),
		"fire_outer": Color("E06324"),
		"fire_mid": Color("F7C244"),
		"fire_core": Color("FFF7C2"),
	},
	4: { # Market Town Square (Stages 10..12)
		"name": "Market Town Square",
		"outer_bg": Color("203A32"),
		"border": Color("203A32"),
		"perimeter": Color("5D6E49"),
		"floor": Color("957D5E"),
		"floor_alt": Color("8B7355"),
		"path": Color("A89C85"),
		"stone": Color("6E675F"),
		"prop_a": Color("D9A84E"), # Market crates / lanterns
		"prop_b": Color("4A3B2C"), # Timber posts
		"hearth_outer": Color("6E675F"),
		"hearth_inner": Color("36322E"),
		"fire_outer": Color("D94E28"),
		"fire_mid": Color("F5A623"),
		"fire_core": Color("FFEE99"),
	},
	5: { # Snow Highlands Cabin (Stages 13..15)
		"name": "Snow Highlands Hearth",
		"outer_bg": Color("203A32"),
		"border": Color("203A32"),
		"perimeter": Color("8FA6B5"),
		"floor": Color("D2DDDF"),
		"floor_alt": Color("C4D2D6"),
		"path": Color("ABBDC2"),
		"stone": Color("636E75"),
		"prop_a": Color("F2F7FA"), # Snow drifts
		"prop_b": Color("23362B"), # Alpine pine trees
		"hearth_outer": Color("5A6978"),
		"hearth_inner": Color("2E3740"),
		"fire_outer": Color("E06324"),
		"fire_mid": Color("FFA834"),
		"fire_core": Color("FFF5B8"),
	},
	6: { # Dragon Citadel Volcano (Stages 16..20)
		"name": "Dragon Citadel Approach",
		"outer_bg": Color("203A32"),
		"border": Color("203A32"),
		"perimeter": Color("382E24"),
		"floor": Color("54442D"),
		"floor_alt": Color("4A3B26"),
		"path": Color("635036"),
		"stone": Color("423833"),
		"prop_a": Color("FF7A24"), # Lava veins
		"prop_b": Color("1E261C"), # Dark charred pines / rock
		"hearth_outer": Color("3D3236"),
		"hearth_inner": Color("1F181B"),
		"fire_outer": Color("D94625"),
		"fire_mid": Color("FF9A2E"),
		"fire_core": Color("FFF0A6"),
	},
}

var current_theme_id: int = 1
var _custom_textures: Dictionary = {}
var _scenery_textures: Dictionary = {}
var _anim_time: float = 0.0


func set_theme_for_stage(stage_level: int) -> Dictionary:
	if stage_level >= 16:
		current_theme_id = 6
	else:
		current_theme_id = clampi(int(ceil(float(stage_level) / 3.0)), 1, 6)
	queue_redraw()
	return THEME_PALETTES.get(current_theme_id, THEME_PALETTES[1])


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_anim_time += delta
	queue_redraw()


func _load_cached_texture(cache: Dictionary, key: int, path: String) -> Texture2D:
	if cache.has(key):
		return cache[key]
	var tex: Texture2D = null
	if not path.is_empty():
		if ResourceLoader.exists(path):
			tex = load(path) as Texture2D
		else:
			var global_path := ProjectSettings.globalize_path(path)
			if FileAccess.file_exists(path) or FileAccess.file_exists(global_path):
				var img := Image.load_from_file(global_path)
				if img and not img.is_empty():
					tex = ImageTexture.create_from_image(img)
	cache[key] = tex
	return tex


func _draw() -> void:
	var pal: Dictionary = THEME_PALETTES.get(current_theme_id, THEME_PALETTES[1])
	var custom_tex := _load_cached_texture(_custom_textures, current_theme_id, THEME_TEXTURES.get(current_theme_id, ""))
	var vp_size := get_viewport_rect().size
	if vp_size.x <= 10.0 or vp_size.y <= 10.0:
		vp_size = Vector2(720.0, 1280.0)

	if custom_tex != null:
		draw_texture_rect(custom_tex, Rect2(0, 0, vp_size.x, 1280.0), false)
		# Seamlessly extend the bottom terrain strip on tall phone screens (20:9 / expand aspect)
		if vp_size.y > 1280.0:
			var tex_sz := custom_tex.get_size()
			var strip_h := minf(48.0, tex_sz.y * 0.15)
			var src_rect := Rect2(0.0, tex_sz.y - strip_h, tex_sz.x, strip_h)
			var dst_rect := Rect2(0.0, 1280.0, vp_size.x, vp_size.y - 1280.0)
			draw_texture_rect_region(custom_tex, dst_rect, src_rect)
		_draw_animated_campfire(Vector2(360, 668), pal, true)
	else:
		_draw_battlefield_matched_room(pal)
		_draw_animated_campfire(Vector2(360, 680), pal, false)


func _draw_battlefield_matched_room(pal: Dictionary) -> void:
	# Outer deep-ink frame matching BattlePanel's INK border (#203A32)
	draw_rect(Rect2(16, 212, 688, 1052), pal["border"], true)
	draw_rect(Rect2(20, 216, 680, 1044), pal["perimeter"], true)
	draw_rect(Rect2(28, 444, 664, 808), pal["floor"], true)

	# Subtle pixel-art ground texture patches matching the battlefield clearing
	for gx in range(36, 668, 64):
		for gy in range(460, 1220, 64):
			if ((gx / 64) + (gy / 64)) % 2 == 0:
				draw_rect(Rect2(gx, gy, 54, 48), pal["floor_alt"], true)

	# Render the actual Battlefield Scenery Panorama across the upper horizon!
	var scenery_tex := _load_cached_texture(_scenery_textures, current_theme_id, BATTLE_SCENERY_TEXTURES.get(current_theme_id, ""))
	if scenery_tex != null:
		draw_texture_rect(scenery_tex, Rect2(20, 216, 680, 248), false)
		# Soft blend strip where the scenery ground meets the walkable clearing floor
		for step in range(8):
			var t := float(step) / 8.0
			var strip_y := 432.0 + float(step) * 4.5
			var blend_col := Color(pal["floor"].r, pal["floor"].g, pal["floor"].b, t)
			draw_rect(Rect2(20, strip_y, 680, 5.0), blend_col, true)
		# Crisp 2px INK frame line around the arena inner bounds
		draw_rect(Rect2(20, 216, 680, 1044), pal["border"], false, 2.0)

	# Central footpath / flagstones leading from Campfire (360, 1030) to Gate Door (360, 285)
	draw_rect(Rect2(306, 320, 108, 710), Color(pal["path"].r, pal["path"].g, pal["path"].b, 0.55), true)
	for sy in range(340, 960, 58):
		var offset_x := -10.0 if (sy / 58) % 2 == 0 else 10.0
		draw_rect(Rect2(332 + offset_x, sy, 56, 32), pal["stone"], true)

	# Biome-specific floor accents matching the 6 battlefield scenes
	if current_theme_id == 1:
		# Grass tufts along the left & right clearing edges
		for y in range(470, 1220, 48):
			draw_rect(Rect2(20, y, 18, 36), pal["perimeter"], true)
			draw_rect(Rect2(682, y, 18, 36), pal["perimeter"], true)
	elif current_theme_id == 2:
		# Wooden post-and-rail corral fence along left, right, and bottom edges
		draw_rect(Rect2(26, 460, 8, 780), pal["prop_b"], true)
		draw_rect(Rect2(686, 460, 8, 780), pal["prop_b"], true)
		for fy in range(468, 1230, 52):
			draw_rect(Rect2(22, fy, 16, 14), pal["stone"], true)
			draw_rect(Rect2(682, fy, 16, 14), pal["stone"], true)
	elif current_theme_id == 3:
		# Gentle turquoise ocean tide washing along the right shoreline (matching beach_oasis.png)
		var wave_shift := sin(_anim_time * 2.2) * 5.0
		draw_rect(Rect2(656 + wave_shift, 464, 44 - wave_shift, 780), Color("15999B", 0.85), true)
		draw_rect(Rect2(650 + wave_shift, 464, 6, 780), Color("E6FAF8", 0.9), true)
	elif current_theme_id == 4:
		# Paved cobblestone courtyard grid in the center (matching market_town.png)
		draw_rect(Rect2(110, 480, 500, 440), Color(pal["path"].r, pal["path"].g, pal["path"].b, 0.45), true)
		draw_rect(Rect2(110, 480, 500, 440), pal["stone"], false, 2.0)
	elif current_theme_id == 5:
		# Warm melted snow ring around the alpine campfire
		draw_circle(Vector2(360, 1030), 132.0, Color("8C8275", 0.55))
	elif current_theme_id == 6:
		# Glowing volcanic lava fissures on the left and right edges (matching dragon_citadel.png)
		var pulse := 0.6 + 0.35 * sin(_anim_time * 3.0)
		var lava_col := Color(pal["prop_a"].r, pal["prop_a"].g, pal["prop_a"].b, pulse)
		draw_line(Vector2(48, 500), Vector2(125, 590), lava_col, 4.0)
		draw_line(Vector2(125, 590), Vector2(95, 700), lava_col, 3.0)
		draw_line(Vector2(660, 520), Vector2(585, 620), lava_col, 4.0)


func _draw_animated_campfire(center: Vector2, pal: Dictionary, has_custom_bg: bool) -> void:
	var flicker := sin(_anim_time * 7.5) * 3.5 + cos(_anim_time * 11.0) * 2.0
	var glow_alpha := 0.22 + 0.06 * sin(_anim_time * 5.0)
	var fire_outer: Color = pal["fire_outer"]
	var fire_mid: Color = pal["fire_mid"]
	var fire_core: Color = pal["fire_core"]

	# Warm ambient firelight glow on ground
	draw_circle(center, 118.0 + flicker * 2.0, Color(fire_outer.r, fire_outer.g, fire_outer.b, glow_alpha))

	if not has_custom_bg:
		# Hearth stone ring & charred logs with crisp dark INK outline
		draw_circle(center, 90.0, pal["border"])
		draw_circle(center, 86.0, pal["hearth_outer"])
		draw_circle(center, 64.0, pal["hearth_inner"])
		for i in range(8):
			var angle := float(i) * PI * 0.25
			var stone_pos := center + Vector2(cos(angle), sin(angle)) * 75.0
			draw_circle(stone_pos, 15.0, pal["border"])
			draw_circle(stone_pos, 13.0, pal["stone"])

	# Animated dancing flame layers
	draw_circle(center + Vector2(0, -2), 44.0 + flicker, fire_outer)
	draw_circle(center + Vector2(sin(_anim_time * 6.0) * 3.0, -5), 28.0 + flicker * 0.7, fire_mid)
	draw_circle(center + Vector2(cos(_anim_time * 8.0) * 2.0, -8), 14.0 + flicker * 0.4, fire_core)

	# Rising ember sparks
	for e in range(5):
		var phase := fmod(_anim_time * 1.4 + float(e) * 0.62, 2.0) / 2.0
		var spark_x := center.x + sin(_anim_time * 3.0 + float(e) * 2.1) * 22.0
		var spark_y := center.y - 12.0 - phase * 58.0
		var spark_alpha := 1.0 - phase
		draw_circle(Vector2(spark_x, spark_y), 3.5 * (1.0 - phase * 0.5), Color(fire_core.r, fire_core.g, fire_core.b, spark_alpha))
