extends Node2D


func _draw() -> void:
	draw_rect(Rect2(16, 232, 688, 1032), Color("526A4B"), true)
	draw_rect(Rect2(28, 244, 664, 1008), Color("6D8057"), true)
	draw_circle(Vector2(360, 1030), 88.0, Color("6B4B32"))
	draw_circle(Vector2(360, 1030), 64.0, Color("4E3828"))
	draw_circle(Vector2(360, 1030), 43.0, Color("D76A2B"))
	draw_circle(Vector2(360, 1030), 26.0, Color("F2B642"))
	draw_circle(Vector2(360, 1030), 12.0, Color("FFE18A"))
	for x in range(44, 690, 42):
		draw_circle(Vector2(x, 258), 9.0, Color("41583F"))
		draw_circle(Vector2(x, 1238), 9.0, Color("41583F"))
	for y in range(288, 1220, 42):
		draw_circle(Vector2(38, y), 9.0, Color("41583F"))
		draw_circle(Vector2(682, y), 9.0, Color("41583F"))
