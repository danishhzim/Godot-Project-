extends RefCounted
## Shared pixel-art style factory for Mandarin Conquest UI.
## One place for the look: 4px corners, 2px ink borders, a tactile bottom lip,
## and no soft web-style drop shadows. Use through a preload const:
##   const PIXEL_STYLE := preload("res://ui/pixel_style.gd")

const INK := Color("203A32")
const PARCHMENT := Color("F5E8D3")
const GOLD := Color("E5A823")
const GOLD_LIGHT := Color("FFD966")
const DARK_JADE := Color("16261E")
const RECESS := Color("1D2B24")
const RADIUS := 4


## Standard card / tile / banner panel. `lip` is the bottom border thickness.
static func panel(
	bg: Color,
	border: Color = INK,
	lip: int = 4,
	margin_h: int = 12,
	margin_v: int = 8
) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = bg
	style.border_color = border
	style.set_corner_radius_all(RADIUS)
	style.border_width_left = 2
	style.border_width_top = 2
	style.border_width_right = 2
	style.border_width_bottom = lip
	style.content_margin_left = margin_h
	style.content_margin_right = margin_h
	style.content_margin_top = margin_v
	style.content_margin_bottom = margin_v
	return style


## Transparent outline used as the outer page frame.
static func frame(border: Color = INK, lip: int = 6) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0, 0, 0, 0)
	style.border_color = border
	style.set_corner_radius_all(RADIUS)
	style.border_width_left = 3
	style.border_width_top = 3
	style.border_width_right = 3
	style.border_width_bottom = lip
	return style


## Recessed trough behind a progress bar.
static func bar_background() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = RECESS
	style.border_color = INK
	style.set_border_width_all(2)
	style.set_corner_radius_all(3)
	return style


## Progress bar fill with a thin highlight on top.
static func bar_fill(fill: Color, highlight: Color = GOLD_LIGHT) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = highlight
	style.border_width_top = 2
	style.set_corner_radius_all(3)
	return style
