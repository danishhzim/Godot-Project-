class_name WorldMap
extends Control

## World Map Manager for Mandarin Conquest
## Coordinates stage buttons, progression state, and animated level indicators.

signal stage_selected(stage_id: int)
signal stage_locked_attempt(stage_id: int)

const BOSS_STAGES: Array[int] = [3, 6, 9, 12, 15, 18, 20]
const MAX_STAGES: int = 20

# Normalized positions for 2252 x 24000 Frame 2 (1) artwork
const MAP_STAGE_NORMALIZED: Array[Vector2] = [
	# Zone 1 (Meadow, Stages 1..3)
	Vector2(180.0 / 360.0, 5846.0 / 6000.0), # Stage 1
	Vector2(265.0 / 360.0, 5546.0 / 6000.0), # Stage 2
	Vector2(180.0 / 360.0, 5246.0 / 6000.0), # Stage 3 (Boss)
	# Zone 2 (Autumn, Stages 4..6)
	Vector2(95.0 / 360.0, 4946.0 / 6000.0),  # Stage 4
	Vector2(180.0 / 360.0, 4646.0 / 6000.0), # Stage 5
	Vector2(265.0 / 360.0, 4346.0 / 6000.0), # Stage 6 (Boss)
	# Zone 3 (Beach, Stages 7..9)
	Vector2(180.0 / 360.0, 4046.0 / 6000.0), # Stage 7
	Vector2(95.0 / 360.0, 3746.0 / 6000.0),  # Stage 8
	Vector2(180.0 / 360.0, 3446.0 / 6000.0), # Stage 9 (Boss)
	# Zone 4 (Town, Stages 10..12)
	Vector2(265.0 / 360.0, 3146.0 / 6000.0), # Stage 10
	Vector2(180.0 / 360.0, 2846.0 / 6000.0), # Stage 11
	Vector2(95.0 / 360.0, 2548.0 / 6000.0),  # Stage 12 (Boss)
	# Zone 5 (Snow, Stages 13..15)
	Vector2(180.0 / 360.0, 2246.0 / 6000.0), # Stage 13
	Vector2(265.0 / 360.0, 1946.0 / 6000.0), # Stage 14
	Vector2(180.0 / 360.0, 1635.0 / 6000.0), # Stage 15 (Boss)
	# Zone 6 (Volcano / Castle, Stages 16..20)
	Vector2(95.0 / 360.0, 1346.0 / 6000.0),  # Stage 16
	Vector2(180.0 / 360.0, 1046.0 / 6000.0), # Stage 17
	Vector2(265.0 / 360.0, 736.0 / 6000.0),  # Stage 18 (Boss)
	Vector2(180.0 / 360.0, 446.0 / 6000.0),  # Stage 19
	Vector2(95.0 / 360.0, 148.0 / 6000.0),   # Stage 20 (Final Boss)
]

const NORMAL_NODE_SIZE := Vector2(96, 96)
const BOSS_NODE_SIZE := Vector2(136, 136)

@onready var background: TextureRect = get_node_or_null("%Background") as TextureRect
@onready var level_container: Control = get_node_or_null("%LevelContainer") as Control
@onready var indicators_layer: Control = get_node_or_null("%Indicators") as Control

var _level_nodes: Array[LevelNode] = []
var _indicator_node: Control = null
var _indicator_tween: Tween = null
var _active_stage: int = 1


func _ready() -> void:
	_setup_level_nodes()
	refresh_progression()


func _setup_level_nodes() -> void:
	if not is_instance_valid(level_container):
		return
		
	# Clear existing children if any
	for child in level_container.get_children():
		child.queue_free()
	_level_nodes.clear()

	var generic_locked := load("res://assets/world_map/sliced/normal_locked.png") as Texture2D

	for stage in range(1, MAX_STAGES + 1):
		var node := LevelNode.new()
		var is_boss := BOSS_STAGES.has(stage)
		var node_size := BOSS_NODE_SIZE if is_boss else NORMAL_NODE_SIZE
		
		node.name = "LevelNode_%d" % stage
		node.level_id = stage
		node.is_boss = is_boss
		node.custom_minimum_size = node_size
		node.size = node_size
		
		# Load sliced textures
		var locked_tex: Texture2D
		if is_boss:
			locked_tex = load("res://assets/world_map/sliced/stage_%d_locked.png" % stage) as Texture2D
		else:
			locked_tex = generic_locked
			
		var unlocked_tex := load("res://assets/world_map/sliced/stage_%d_unlocked.png" % stage) as Texture2D
		var completed_tex := load("res://assets/world_map/sliced/stage_%d_completed.png" % stage) as Texture2D
		
		node.set_textures(locked_tex, unlocked_tex, completed_tex)
		node.level_selected.connect(_on_node_level_selected)
		node.level_locked_pressed.connect(_on_node_locked_pressed)
		
		level_container.add_child(node)
		_level_nodes.append(node)
	
	layout_nodes()


func layout_nodes() -> void:
	if not is_instance_valid(background) or _level_nodes.is_empty():
		return
		
	var map_size := background.size
	if map_size.x <= 0 or map_size.y <= 0:
		map_size = background.custom_minimum_size
		
	for i in range(_level_nodes.size()):
		var node := _level_nodes[i]
		var norm_pos := MAP_STAGE_NORMALIZED[i]
		var target_pos := Vector2(norm_pos.x * map_size.x, norm_pos.y * map_size.y)
		node.position = target_pos - node.size * 0.5


func refresh_progression() -> void:
	_active_stage = 1
	var found_active := false

	for i in range(_level_nodes.size()):
		var stage := i + 1
		var node := _level_nodes[i]
		
		var unlocked := Global.is_stage_unlocked(stage)
		var completed := bool(Global.completed_stages.get(stage, false))
		
		if completed:
			node.set_state(LevelNode.State.COMPLETED)
		elif unlocked:
			node.set_state(LevelNode.State.UNLOCKED)
			if not found_active:
				_active_stage = stage
				found_active = true
		else:
			node.set_state(LevelNode.State.LOCKED)
			
	if not found_active:
		_active_stage = clampi(Global.highest_unlocked_stage, 1, MAX_STAGES)
		
	_attach_indicator_to_stage(_active_stage)


func _attach_indicator_to_stage(stage: int) -> void:
	if not is_instance_valid(indicators_layer) or stage < 1 or stage > _level_nodes.size():
		return
		
	var target_node := _level_nodes[stage - 1]
	var is_boss := BOSS_STAGES.has(stage)

	# Clean up previous indicator
	if is_instance_valid(_indicator_node):
		_indicator_node.queue_free()
		_indicator_node = null
	if _indicator_tween and _indicator_tween.is_running():
		_indicator_tween.kill()

	# Create indicator container
	_indicator_node = Control.new()
	_indicator_node.name = "ActiveIndicator"
	_indicator_node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	indicators_layer.add_child(_indicator_node)

	# 1. Pointer arrow hovering above the button
	var arrow := TextureRect.new()
	arrow.name = "PointerArrow"
	arrow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var arrow_tex := load("res://assets/world_map/sliced/%s" % ("pointer_boss.png" if is_boss else "pointer_normal.png")) as Texture2D
	arrow.texture = arrow_tex
	arrow.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	arrow.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	arrow.size = Vector2(28, 36)
	arrow.position = Vector2(target_node.position.x + (target_node.size.x - 28) * 0.5, target_node.position.y - 42)
	_indicator_node.add_child(arrow)

	# 2. Glowing pulse selection ring centered on the button
	var ring := TextureRect.new()
	ring.name = "SelectionRing"
	ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ring_prefix := "selection_boss_" if is_boss else "selection_normal_"
	var ring_tex := load("res://assets/world_map/sliced/%s0.png" % ring_prefix) as Texture2D
	ring.texture = ring_tex
	ring.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ring.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	var ring_size := Vector2(170, 160) if is_boss else Vector2(125, 110)
	ring.size = ring_size
	ring.position = target_node.position + (target_node.size - ring_size) * 0.5 + Vector2(12 if is_boss else 8, 0)
	_indicator_node.add_child(ring)

	var frames: Array[Texture2D] = []
	for f in range(4):
		var p := "res://assets/world_map/sliced/%s%d.png" % [ring_prefix, f]
		if ResourceLoader.exists(p):
			frames.append(load(p) as Texture2D)
	if frames.size() > 1:
		var pulse_timer := Timer.new()
		pulse_timer.wait_time = 0.2
		pulse_timer.autostart = true
		var frame_idx := [0]
		pulse_timer.timeout.connect(func():
			frame_idx[0] = (frame_idx[0] + 1) % frames.size()
			if is_instance_valid(ring):
				ring.texture = frames[frame_idx[0]]
		)
		_indicator_node.add_child(pulse_timer)

	# 3. Smooth floating bob animation via Tween (Sine wave loop)
	_indicator_tween = create_tween().set_loops().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	var base_arrow_y := arrow.position.y
	_indicator_tween.tween_property(arrow, "position:y", base_arrow_y - 7.0, 0.65)
	_indicator_tween.tween_property(arrow, "position:y", base_arrow_y + 1.0, 0.65)


func _on_node_level_selected(stage_id: int, scene_path: String) -> void:
	stage_selected.emit(stage_id)


func _on_node_locked_pressed(stage_id: int) -> void:
	stage_locked_attempt.emit(stage_id)

