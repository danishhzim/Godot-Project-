extends RefCounted

static var _cached_player_texture: Texture2D


static func get_player_texture() -> Texture2D:
	if _cached_player_texture != null:
		return _cached_player_texture

	var image := Image.create(96, 128, false, Image.FORMAT_RGBA8)
	image.fill(Color(0, 0, 0, 0))
	var ink := Color("20312C")
	image.fill_rect(Rect2i(33, 8, 30, 29), Color("F0BF91"))
	image.fill_rect(Rect2i(27, 39, 42, 42), Color("26785E"))
	image.fill_rect(Rect2i(21, 46, 9, 31), Color("185A47"))
	image.fill_rect(Rect2i(66, 46, 9, 31), Color("185A47"))
	image.fill_rect(Rect2i(31, 80, 14, 35), Color("185A47"))
	image.fill_rect(Rect2i(51, 80, 14, 35), Color("185A47"))
	image.fill_rect(Rect2i(25, 114, 23, 7), ink)
	image.fill_rect(Rect2i(48, 114, 23, 7), ink)
	image.fill_rect(Rect2i(31, 4, 34, 9), Color("263B35"))
	image.fill_rect(Rect2i(39, 20, 5, 5), ink)
	image.fill_rect(Rect2i(53, 20, 5, 5), ink)
	_cached_player_texture = ImageTexture.create_from_image(image)
	return _cached_player_texture
