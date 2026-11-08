extends Area2D

signal interact_requested

var _player_nearby := false
var _interaction_latched := false


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)


func _process(_delta: float) -> void:
	if not is_visible_in_tree():
		return
	if not _player_nearby:
		return
	if Input.is_action_just_pressed("ui_up") and not _interaction_latched:
		_interaction_latched = true
		interact_requested.emit()
	elif not Input.is_action_pressed("ui_up"):
		_interaction_latched = false


func _draw() -> void:
	draw_rect(Rect2(-39, -52, 78, 104), Color("6B472E"), true)
	draw_rect(Rect2(-31, -44, 62, 91), Color("9B7048"), true)
	draw_circle(Vector2(20, 5), 4.0, Color("F5D33D"))


func set_unlocked(unlocked: bool) -> void:
	modulate = Color.WHITE if unlocked else Color("B7A38D")


func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("vocabulary_player"):
		_player_nearby = true
		# If the player is holding Up to walk into the door, don't miss the interaction.
		if Input.is_action_pressed("ui_up") and not _interaction_latched:
			_interaction_latched = true
			interact_requested.emit()


func _on_body_exited(body: Node2D) -> void:
	if body.is_in_group("vocabulary_player"):
		_player_nearby = false
		_interaction_latched = false
