class_name CampfirePanel
extends Control

signal battle_start_requested(stage_level: int)
signal return_requested

const VOCAB_ITEM_SCENE: PackedScene = preload("res://ui/vocab_item.tscn")
const PLAYER_SCENE: PackedScene = preload("res://ui/campfire_player.tscn")
const DOOR_SCENE: PackedScene = preload("res://ui/campfire_door.tscn")
const WORLD_WIDTH := 720.0
const WORD_GRID_COLUMNS := 7
const WORD_GRID_SPACING_X := 92.0
const WORD_GRID_SPACING_Y := 116.0
const WORD_GRID_START_Y := 360.0

var _learned_ids: Dictionary = {}
var _initial_gate_complete := false
var _stage_level := 1
var _stage_words: Array[Dictionary] = []
var _items: Array[Area2D] = []
var _door: Area2D
var _player: CharacterBody2D
var _door_hint_timer := 0.0


func _ready() -> void:
	%BackButton.pressed.connect(_on_back_pressed)
	%ReadyButton.pressed.connect(_on_ready_pressed)
	%NotYetButton.pressed.connect(_on_not_yet_pressed)
	if has_node("%VirtualJoystick"):
		%VirtualJoystick.joystick_vector_changed.connect(_on_joystick_vector_changed)
	_set_fixed_button_width(%ReadyButton, 320)
	_set_fixed_button_width(%NotYetButton, 320)
	start_learning(1)
	%World.queue_redraw()


func _process(_delta: float) -> void:
	if _door == null or not is_visible_in_tree():
		return
	var required_word_count := _stage_words.size()
	var unlocked := required_word_count > 0 and (_initial_gate_complete or _learned_ids.size() >= required_word_count)
	_door.call("set_unlocked", unlocked)
	if _door_hint_timer > 0.0:
		_door_hint_timer -= _delta
	else:
		%DoorHint.text = "Press ↑ to enter" if unlocked else "Learn all %d words first!" % required_word_count


func start_learning(stage_level: int = 1, stage_vocabulary: Array[Dictionary] = []) -> void:
	_stage_level = clampi(stage_level, 1, Global.MAX_STAGES)
	%ConfirmOverlay.visible = false
	_learned_ids.clear()
	if not _load_words(stage_vocabulary):
		return
	%World.queue_redraw()
	for item in _items:
		var unique_id := str(item.get("unique_id"))
		if Global.has_learned_vocabulary(unique_id):
			_learned_ids[unique_id] = true
		item.call("set_read_state", Global.has_learned_vocabulary(unique_id))
	if _player != null:
		_player.position = Vector2(360, 1030)
	_initial_gate_complete = Global.is_stage_learning_complete(_stage_level) or _learned_ids.size() >= _stage_words.size()
	if _initial_gate_complete:
		Global.set_stage_learning_complete(_stage_level)
	%Title.text = "Stage %d • Campfire Vocabulary" % _stage_level
	%Instructions.text = "Move around and read each vocabulary card. Learn all %d words, then approach the door." % _stage_words.size()
	%ProgressLabel.text = "Stage %d learning complete — review these words anytime." % _stage_level if _initial_gate_complete else "Words learned: %d / %d" % [_learned_ids.size(), _stage_words.size()]
	%DoorHint.text = "Press ↑ to enter" if _initial_gate_complete else "Learn all %d words first!" % _stage_words.size()


func has_completed_initial_check() -> bool:
	return _initial_gate_complete


func _load_words(stage_vocabulary: Array[Dictionary]) -> bool:
	for item in _items:
		if is_instance_valid(item):
			item.queue_free()
	_items.clear()
	if is_instance_valid(_player):
		_player.queue_free()
		_player = null
	if is_instance_valid(_door):
		_door.queue_free()
		_door = null
	_stage_words = stage_vocabulary.duplicate(true) if not stage_vocabulary.is_empty() else Curriculum.get_vocabulary_for_stage(_stage_level)
	if _stage_words.size() < 4:
		%ProgressLabel.text = "Stage %d could not load its vocabulary (%d words found)." % [_stage_level, _stage_words.size()]
		%Instructions.text = Curriculum.get_load_error() if not Curriculum.get_load_error().is_empty() else "Check the category mapping in curriculum.gd."
		return false
	var column_count := mini(WORD_GRID_COLUMNS, _stage_words.size())
	var start_x := (WORLD_WIDTH - float(column_count - 1) * WORD_GRID_SPACING_X) * 0.5
	for index in range(_stage_words.size()):
		var entry: Dictionary = _stage_words[index]
		var item := VOCAB_ITEM_SCENE.instantiate() as Area2D
		item.set("unique_id", str(entry.get("UniqueID", "")))
		item.set("hanzi", str(entry.get("Mandarin", "")))
		item.set("pinyin", str(entry.get("Pinyin", "")))
		item.set("english_meaning", str(entry.get("English", "")))
		var row := floori(float(index) / float(WORD_GRID_COLUMNS))
		var column := index % WORD_GRID_COLUMNS
		item.position = Vector2(start_x + float(column) * WORD_GRID_SPACING_X, WORD_GRID_START_Y + float(row) * WORD_GRID_SPACING_Y)
		var was_learned := Global.has_learned_vocabulary(str(entry.get("UniqueID", "")))
		if was_learned:
			_learned_ids[str(entry.get("UniqueID", ""))] = true
		item.set("has_been_read", was_learned)
		item.connect("word_read", _on_word_read)
		%World.add_child(item)
		_items.append(item)
	_player = PLAYER_SCENE.instantiate() as CharacterBody2D
	_player.position = Vector2(360, 1030)
	if has_node("%VirtualJoystick") and _player.has_method("set_joystick_vector"):
		_player.call("set_joystick_vector", %VirtualJoystick.output)
	%World.add_child(_player)
	_door = DOOR_SCENE.instantiate() as Area2D
	_door.position = Vector2(360, 285)
	_door.connect("interact_requested", _try_enter_stage)
	%World.add_child(_door)
	%ProgressLabel.text = "Words learned: 0 / %d" % _stage_words.size()
	return true


func _on_word_read(unique_id: String) -> void:
	if unique_id.is_empty() or _learned_ids.has(unique_id):
		return
	_learned_ids[unique_id] = true
	Global.mark_vocabulary_learned(unique_id)
	%ProgressLabel.text = "Words learned: %d / %d" % [_learned_ids.size(), _stage_words.size()]
	if _learned_ids.size() >= _stage_words.size() and not _initial_gate_complete:
		_initial_gate_complete = true
		Global.set_stage_learning_complete(_stage_level)


func _try_enter_stage() -> void:
	if has_node("%VirtualJoystick"):
		%VirtualJoystick.reset()
	for action_name in ["ui_up", "ui_down", "ui_left", "ui_right"]:
		Input.action_release(action_name)
	if not _initial_gate_complete and _learned_ids.size() < _stage_words.size():
		%DoorHint.text = "Learn all %d words first!" % _stage_words.size()
		_door_hint_timer = 1.6
		return
	%ConfirmOverlay.visible = true


func _on_ready_pressed() -> void:
	%ConfirmOverlay.visible = false
	battle_start_requested.emit(_stage_level)


func _on_not_yet_pressed() -> void:
	%ConfirmOverlay.visible = false


func _on_joystick_vector_changed(vec: Vector2) -> void:
	if is_instance_valid(_player) and _player.has_method("set_joystick_vector"):
		_player.call("set_joystick_vector", vec)


func _on_back_pressed() -> void:
	if has_node("%VirtualJoystick"):
		%VirtualJoystick.reset()
	for action_name in ["ui_up", "ui_down", "ui_left", "ui_right"]:
		Input.action_release(action_name)
	return_requested.emit()


func _set_fixed_button_width(button: Button, width: float) -> void:
	button.custom_minimum_size = Vector2(width, button.custom_minimum_size.y)
	button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
