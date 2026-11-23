extends Area2D

signal interact_requested

var _player_nearby := false
var _interaction_latched := false
var _unlocked := false
var _pulse_time := 0.0


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_pulse_time += delta
	queue_redraw()
	if not _player_nearby:
		return
	if Input.is_action_just_pressed("ui_up") and not _interaction_latched:
		_interaction_latched = true
		interact_requested.emit()
	elif not Input.is_action_pressed("ui_up"):
		_interaction_latched = false


func _draw() -> void:
	var pulse := 0.55 + 0.30 * sin(_pulse_time * 3.8)
	if _unlocked:
		draw_circle(Vector2(0, 10), 34.0, Color(0.95, 0.78, 0.25, 0.22 * pulse))
		draw_arc(Vector2(0, 10), 30.0, 0.0, TAU, 36, Color(0.98, 0.85, 0.35, 0.85 * pulse), 3.0)
	else:
		draw_arc(Vector2(0, 10), 26.0, 0.0, TAU, 32, Color(0.25, 0.32, 0.28, 0.45), 2.0)


func set_unlocked(unlocked: bool) -> void:
	_unlocked = unlocked
	queue_redraw()


func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("vocabulary_player"):
		_player_nearby = true
		if not _interaction_latched:
			_interaction_latched = true
			interact_requested.emit()


func _on_body_exited(body: Node2D) -> void:
	if body.is_in_group("vocabulary_player"):
		_player_nearby = false
		_interaction_latched = false
