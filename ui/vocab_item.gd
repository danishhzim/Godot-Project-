extends Area2D

signal word_read(unique_id: String)

@export var unique_id := ""
@export var hanzi := ""
@export var pinyin := ""
@export var english_meaning := ""

var has_been_read := false
var _player_nearby := false

@onready var _hanzi_label: Label = %HanziIcon
@onready var _word_popup: PanelContainer = %WordPopup
@onready var _word_text: Label = %WordText


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	_hanzi_label.text = hanzi
	_word_text.text = "%s\n%s" % [pinyin, english_meaning]
	_word_popup.visible = false
	queue_redraw()


func _draw() -> void:
	var fill := Color("F2D792") if has_been_read else Color("FFF9E8")
	draw_circle(Vector2.ZERO, 40.0, fill)
	draw_arc(Vector2.ZERO, 40.0, 0.0, TAU, 48, Color("8B7141"), 3.0)


func reset_word() -> void:
	has_been_read = false
	_player_nearby = false
	_word_popup.visible = false
	queue_redraw()


func set_read_state(read: bool) -> void:
	has_been_read = read
	queue_redraw()


func _on_body_entered(body: Node2D) -> void:
	if not body.is_in_group("vocabulary_player"):
		return
	_player_nearby = true
	_word_popup.visible = true
	if not has_been_read:
		has_been_read = true
		queue_redraw()
		word_read.emit(unique_id)


func _on_body_exited(body: Node2D) -> void:
	if body.is_in_group("vocabulary_player"):
		_player_nearby = false
		_word_popup.visible = false
