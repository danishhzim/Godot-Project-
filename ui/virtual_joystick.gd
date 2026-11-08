class_name AnalogJoystick
extends Control

signal joystick_vector_changed(vector: Vector2)

@export var base_radius: float = 62.0
@export var stick_radius: float = 28.0
@export var deadzone: float = 0.08

# Visual styling matching reference image (crosshair circle + translucent thumb knob)
@export var ring_color: Color = Color(1.0, 1.0, 1.0, 0.45)
@export var ring_width: float = 3.6
@export var crosshair_color: Color = Color(1.0, 1.0, 1.0, 0.35)
@export var crosshair_width: float = 1.6
@export var knob_color: Color = Color(0.85, 0.88, 0.86, 0.52)
@export var knob_border_color: Color = Color(1.0, 1.0, 1.0, 0.65)
@export var knob_border_width: float = 1.5

# Active pressed highlights
@export var active_ring_color: Color = Color(1.0, 1.0, 1.0, 0.75)
@export var active_crosshair_color: Color = Color(1.0, 1.0, 1.0, 0.60)
@export var active_knob_color: Color = Color(1.0, 1.0, 1.0, 0.68)
@export var active_knob_border_color: Color = Color(1.0, 1.0, 1.0, 0.90)

var output: Vector2 = Vector2.ZERO
var _knob_offset: Vector2 = Vector2.ZERO
var _is_dragging: bool = false
var _touch_index: int = -1
var _simulated_actions: Array[String] = ["ui_left", "ui_right", "ui_up", "ui_down"]


func _ready() -> void:
	custom_minimum_size = Vector2(base_radius * 2.0 + 30.0, base_radius * 2.0 + 30.0)
	mouse_filter = Control.MOUSE_FILTER_STOP


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				_start_drag(mb.position, -1)
				accept_event()
			elif _touch_index == -1:
				_stop_drag()
				accept_event()
	elif event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		if st.pressed and not _is_dragging:
			_start_drag(st.position, st.index)
			accept_event()
		elif not st.pressed and st.index == _touch_index:
			_stop_drag()
			accept_event()


func _input(event: InputEvent) -> void:
	if not _is_dragging:
		return
	if event is InputEventMouseMotion and _touch_index == -1:
		_update_knob_drag(get_local_mouse_position())
	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT and not mb.pressed and _touch_index == -1:
			_stop_drag()
	elif event is InputEventScreenDrag and event.index == _touch_index:
		var sd := event as InputEventScreenDrag
		var local_pos: Vector2 = get_global_transform().affine_inverse() * sd.position
		_update_knob_drag(local_pos)
	elif event is InputEventScreenTouch and event.index == _touch_index:
		var st := event as InputEventScreenTouch
		if not st.pressed:
			_stop_drag()


func _start_drag(local_pos: Vector2, touch_idx: int) -> void:
	_is_dragging = true
	_touch_index = touch_idx
	_update_knob_drag(local_pos)


func _update_knob_drag(local_pos: Vector2) -> void:
	var center := size * 0.5
	var delta := local_pos - center
	var dist := delta.length()
	if dist > base_radius:
		delta = delta.normalized() * base_radius
	_knob_offset = delta

	var normalized_dist := dist / base_radius
	if normalized_dist < deadzone:
		output = Vector2.ZERO
	else:
		var magnitude := clampf((normalized_dist - deadzone) / (1.0 - deadzone), 0.0, 1.0)
		output = delta.normalized() * magnitude

	_sync_input_actions()
	joystick_vector_changed.emit(output)
	queue_redraw()


func _stop_drag() -> void:
	_is_dragging = false
	_touch_index = -1
	_knob_offset = Vector2.ZERO
	output = Vector2.ZERO
	_release_all_actions()
	joystick_vector_changed.emit(output)
	queue_redraw()


func reset() -> void:
	_stop_drag()


func _sync_input_actions() -> void:
	if output.x < -0.2:
		Input.action_press("ui_left", -output.x)
		Input.action_release("ui_right")
	elif output.x > 0.2:
		Input.action_press("ui_right", output.x)
		Input.action_release("ui_left")
	else:
		Input.action_release("ui_left")
		Input.action_release("ui_right")

	if output.y < -0.2:
		Input.action_press("ui_up", -output.y)
		Input.action_release("ui_down")
	elif output.y > 0.2:
		Input.action_press("ui_down", output.y)
		Input.action_release("ui_up")
	else:
		Input.action_release("ui_up")
		Input.action_release("ui_down")


func _release_all_actions() -> void:
	for action in _simulated_actions:
		Input.action_release(action)


func _draw() -> void:
	var center := size * 0.5
	var curr_ring_color := active_ring_color if _is_dragging else ring_color
	var curr_crosshair_color := active_crosshair_color if _is_dragging else crosshair_color
	var curr_knob_color := active_knob_color if _is_dragging else knob_color
	var curr_border_color := active_knob_border_color if _is_dragging else knob_border_color

	# Crosshair lines (+) inside the circle
	draw_line(Vector2(center.x - base_radius, center.y), Vector2(center.x + base_radius, center.y), curr_crosshair_color, crosshair_width, true)
	draw_line(Vector2(center.x, center.y - base_radius), Vector2(center.x, center.y + base_radius), curr_crosshair_color, crosshair_width, true)

	# Outer ring circle
	draw_arc(center, base_radius, 0.0, TAU, 64, curr_ring_color, ring_width, true)

	# Thumb knob (filled circle + outline)
	var knob_center := center + _knob_offset
	draw_circle(knob_center, stick_radius, curr_knob_color)
	draw_arc(knob_center, stick_radius, 0.0, TAU, 48, curr_border_color, knob_border_width, true)
