extends CharacterBody2D

signal auto_walk_finished

const PLAYER_ART := preload("res://ui/player_art.gd")
const CAMPFIRE_CENTER := Vector2(360.0, 680.0)
const CAMPFIRE_BLOCK_RADIUS := 92.0

@export var move_speed := 280.0

@onready var _player_sprite: Sprite2D = %PlayerSprite
@onready var _player_anim: AnimatedSprite2D = %PlayerAnim

var _last_facing: String = "south"
var _auto_walking: bool = false
var _auto_walk_waypoints: Array[Vector2] = []


func _ready() -> void:
	add_to_group("vocabulary_player")
	_refresh_character_texture()
	Global.progress_changed.connect(_refresh_character_texture)


func start_auto_walk(waypoints: Array[Vector2]) -> void:
	_auto_walk_waypoints = waypoints.duplicate()
	_auto_walking = not _auto_walk_waypoints.is_empty()
	if not _auto_walking:
		auto_walk_finished.emit()


func stop_auto_walk() -> void:
	_auto_walking = false
	_auto_walk_waypoints.clear()
	velocity = Vector2.ZERO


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


func _physics_process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	if _auto_walking:
		if _auto_walk_waypoints.is_empty():
			_auto_walking = false
			velocity = Vector2.ZERO
			_update_animation(velocity)
			auto_walk_finished.emit()
			return
		var target: Vector2 = _auto_walk_waypoints[0]
		var to_target := target - position
		var step := move_speed * 1.15 * delta
		if to_target.length() <= maxf(14.0, step):
			position = target
			_auto_walk_waypoints.remove_at(0)
			if _auto_walk_waypoints.is_empty():
				_auto_walking = false
				velocity = Vector2.ZERO
				_update_animation(velocity)
				auto_walk_finished.emit()
				return
			target = _auto_walk_waypoints[0]
			to_target = target - position
		var dir := to_target.normalized()
		velocity = dir * (move_speed * 1.15)
		position += velocity * delta
		_update_animation(velocity)
		return

	var direction := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	velocity = direction * move_speed
	move_and_slide()
	# Clamped movement bounds: keeps player strictly in the open clearing below the northern gate (Y >= 350)
	# and above the bottom study dock (Y <= 790) so the player never walks over the vocabulary card
	position.y = clampf(position.y, 350.0, 790.0)
	if position.y < 460.0:
		var road_t := clampf((position.y - 350.0) / 110.0, 0.0, 1.0)
		var half_w := lerpf(52.0, 235.0, road_t)
		position.x = clampf(position.x, 360.0 - half_w, 360.0 + half_w)
	else:
		position.x = clampf(position.x, 130.0, 590.0)

	# Solid radial collision around the central campfire pit so the player never walks over the fire
	var to_player := position - CAMPFIRE_CENTER
	var dist := to_player.length()
	if dist < CAMPFIRE_BLOCK_RADIUS:
		if dist < 0.001:
			to_player = Vector2(0.0, 1.0)
		else:
			to_player = to_player / dist
		position = CAMPFIRE_CENTER + to_player * CAMPFIRE_BLOCK_RADIUS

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
