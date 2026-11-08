extends CharacterBody2D

const PLAYER_ART := preload("res://ui/player_art.gd")

@export var move_speed := 280.0

@onready var _player_sprite: Sprite2D = %PlayerSprite
@onready var _player_anim: AnimatedSprite2D = %PlayerAnim

var _joystick_vector: Vector2 = Vector2.ZERO
var _last_facing: String = "south"


func _ready() -> void:
	add_to_group("vocabulary_player")
	_refresh_character_texture()
	Global.progress_changed.connect(_refresh_character_texture)


func set_joystick_vector(vec: Vector2) -> void:
	_joystick_vector = vec


func _refresh_character_texture() -> void:
	var gender := Global.selected_character.to_lower() if not Global.selected_character.is_empty() else "male"
	if gender != "male" and gender != "female":
		gender = "male"
	var frames_path := "res://assets/characters/%s/%s_frames.tres" % [gender, gender]
	
	if is_instance_valid(_player_anim) and ResourceLoader.exists(frames_path):
		_player_anim.sprite_frames = load(frames_path)
		_player_anim.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_player_anim.visible = true
		if is_instance_valid(_player_sprite):
			_player_sprite.visible = false
		_play_directional_anim(Vector2.ZERO)
	elif is_instance_valid(_player_sprite):
		var path := "res://assets/characters/%s/campfire_idle/campfire_idle_0.png" % gender
		if not ResourceLoader.exists(path):
			path = "res://assets/characters/%s/idle/idle_0.png" % gender
		if ResourceLoader.exists(path):
			_player_sprite.texture = load(path)
		else:
			_player_sprite.texture = PLAYER_ART.get_player_texture()
		_player_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_player_sprite.visible = true
		if is_instance_valid(_player_anim):
			_player_anim.visible = false


func _physics_process(_delta: float) -> void:
	if not is_visible_in_tree():
		return
	var direction := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	if _joystick_vector.length_squared() > 0.01:
		direction = _joystick_vector
	velocity = direction * move_speed
	move_and_slide()
	position.x = clampf(position.x, 44.0, 676.0)
	position.y = clampf(position.y, 250.0, 1090.0)

	_update_animation(velocity)


func _update_animation(vel: Vector2) -> void:
	if not is_instance_valid(_player_anim) or _player_anim.sprite_frames == null:
		return
	_play_directional_anim(vel)


func _play_directional_anim(move_vec: Vector2) -> void:
	if not is_instance_valid(_player_anim) or _player_anim.sprite_frames == null:
		return

	if move_vec.length() < 10.0:
		if _player_anim.sprite_frames.has_animation("campfire_idle"):
			_player_anim.play("campfire_idle")
			_player_anim.flip_h = false
		elif _player_anim.sprite_frames.has_animation("idle"):
			_player_anim.play("idle")
			_player_anim.flip_h = false
		return

	if abs(move_vec.x) > abs(move_vec.y):
		if move_vec.x < 0.0:
			_last_facing = "west"
			_player_anim.flip_h = true
			if _player_anim.sprite_frames.has_animation("walk_side"):
				_player_anim.play("walk_side")
		else:
			_last_facing = "east"
			_player_anim.flip_h = false
			if _player_anim.sprite_frames.has_animation("walk_side"):
				_player_anim.play("walk_side")
	else:
		if move_vec.y < 0.0:
			_last_facing = "north"
			_player_anim.flip_h = false
			if _player_anim.sprite_frames.has_animation("walk_north"):
				_player_anim.play("walk_north")
		else:
			_last_facing = "south"
			_player_anim.flip_h = false
			if _player_anim.sprite_frames.has_animation("walk_south"):
				_player_anim.play("walk_south")
			elif _player_anim.sprite_frames.has_animation("walk"):
				_player_anim.play("walk")
