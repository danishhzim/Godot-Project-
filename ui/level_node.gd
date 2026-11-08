class_name LevelNode
extends TextureButton

## Interactive Level Node for Mandarin Conquest World Map
## Handles states (LOCKED, UNLOCKED, COMPLETED), micro-animations, and audio cues.

enum State {
	LOCKED,
	UNLOCKED,
	COMPLETED
}

signal level_selected(level_id: int, scene_path: String)
signal level_locked_pressed(level_id: int)

@export_group("Level Configuration")
@export var level_id: int = 1
@export var is_boss: bool = false
@export var target_scene_path: String = ""

@export_group("Custom Textures")
@export var locked_texture: Texture2D
@export var unlocked_texture: Texture2D
@export var completed_texture: Texture2D

var current_state: State = State.LOCKED: set = set_state

var _tween: Tween
var _shake_tween: Tween
var _base_position: Vector2 = Vector2.ZERO
var _base_scale: Vector2 = Vector2.ONE

const PRESS_DIM := Color(0.75, 0.75, 0.75, 1.0)
const NORMAL_MODULATE := Color.WHITE
const HOVER_SCALE := Vector2(1.06, 1.06)
const PRESS_OFFSET_Y := 3.0


func _ready() -> void:
	ignore_texture_size = true
	stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
	pivot_offset = size * 0.5
	_base_position = position
	_base_scale = scale
	
	# Connect interaction signals
	mouse_entered.connect(_on_mouse_entered)
	mouse_exited.connect(_on_mouse_exited)
	button_down.connect(_on_button_down)
	button_up.connect(_on_button_up)
	pressed.connect(_on_pressed)
	
	# Apply initial textures
	_update_visuals()


func set_state(new_state: State) -> void:
	current_state = new_state
	_update_visuals()


func set_textures(locked: Texture2D, unlocked: Texture2D, completed: Texture2D) -> void:
	locked_texture = locked
	unlocked_texture = unlocked
	completed_texture = completed
	_update_visuals()


func _update_visuals() -> void:
	match current_state:
		State.LOCKED:
			texture_normal = locked_texture
			texture_hover = locked_texture
			texture_pressed = locked_texture
			texture_disabled = locked_texture
			tooltip_text = "Stage %d • Locked (Clear earlier stages to unlock)" % level_id
		State.UNLOCKED:
			texture_normal = unlocked_texture
			texture_hover = unlocked_texture
			texture_pressed = unlocked_texture
			texture_disabled = locked_texture
			tooltip_text = "Stage %d • Current Challenge (Tap to Play)" % level_id
		State.COMPLETED:
			texture_normal = completed_texture
			texture_hover = completed_texture
			texture_pressed = completed_texture
			texture_disabled = locked_texture
			tooltip_text = "Stage %d • Completed (Tap to Replay)" % level_id


func _on_mouse_entered() -> void:
	if current_state == State.LOCKED:
		return
	_kill_tween()
	_tween = create_tween().set_parallel(true).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_tween.tween_property(self, "scale", HOVER_SCALE, 0.12)


func _on_mouse_exited() -> void:
	if current_state == State.LOCKED:
		return
	_kill_tween()
	_tween = create_tween().set_parallel(true).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_tween.tween_property(self, "scale", _base_scale, 0.15)
	_tween.tween_property(self, "position:y", _base_position.y, 0.15)
	_tween.tween_property(self, "modulate", NORMAL_MODULATE, 0.15)


func _on_button_down() -> void:
	_kill_tween()
	_tween = create_tween().set_parallel(true).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_tween.tween_property(self, "position:y", _base_position.y + PRESS_OFFSET_Y, 0.08)
	_tween.tween_property(self, "scale", Vector2(0.95, 0.95), 0.08)
	_tween.tween_property(self, "modulate", PRESS_DIM, 0.08)


func _on_button_up() -> void:
	_kill_tween()
	_tween = create_tween().set_parallel(true).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	var target_s := HOVER_SCALE if is_hovered() and current_state != State.LOCKED else _base_scale
	_tween.tween_property(self, "position:y", _base_position.y, 0.12)
	_tween.tween_property(self, "scale", target_s, 0.12)
	_tween.tween_property(self, "modulate", NORMAL_MODULATE, 0.12)


func _on_pressed() -> void:
	if current_state == State.LOCKED:
		_play_shake_animation()
		level_locked_pressed.emit(level_id)
		return
	
	level_selected.emit(level_id, target_scene_path)


func _play_shake_animation() -> void:
	if _shake_tween and _shake_tween.is_running():
		_shake_tween.kill()
	
	_shake_tween = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	var shake_dist := 5.0
	var dur := 0.04
	_shake_tween.tween_property(self, "position:x", _base_position.x - shake_dist, dur)
	_shake_tween.tween_property(self, "position:x", _base_position.x + shake_dist, dur)
	_shake_tween.tween_property(self, "position:x", _base_position.x - shake_dist * 0.5, dur)
	_shake_tween.tween_property(self, "position:x", _base_position.x + shake_dist * 0.5, dur)
	_shake_tween.tween_property(self, "position:x", _base_position.x, dur)
	_shake_tween.parallel().tween_property(self, "modulate", Color("FF6B6B"), dur * 2.0)
	_shake_tween.chain().tween_property(self, "modulate", NORMAL_MODULATE, dur * 3.0)


func _kill_tween() -> void:
	if _tween and _tween.is_running():
		_tween.kill()

