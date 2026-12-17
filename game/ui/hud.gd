extends CanvasLayer

signal modal_changed(is_open: bool)

@onready var letter_count_label: Label = $LetterCount
@onready var prompt_label: Label = $Prompt
@onready var dialogue_box: Panel = $DialogueBox
@onready var dialogue_label: Label = $DialogueBox/DialogueLabel
@onready var dialogue_hint: Label = $DialogueBox/ContinueHint
@onready var letter_box: Panel = $LetterBox
@onready var letter_title: Label = $LetterBox/LetterTitle
@onready var letter_body: Label = $LetterBox/Body
@onready var letter_hint: Label = $LetterBox/ContinueHint
@onready var result_box: Panel = $ResultBox
@onready var result_title: Label = $ResultBox/RatingTitle
@onready var result_detail: Label = $ResultBox/RatingDetail
@onready var result_hint: Label = $ResultBox/ResultHint

var _dialogue_lines: Array = []
var _dialogue_index: int = 0
var _dialogue_active: bool = false
var _letter_active: bool = false
var _result_active: bool = false
var _last_prompt: String = ""


func set_letter_count(taken: int, total: int) -> void:
	letter_count_label.text = StoryDB.get_ui("hud_letters").format([taken, total])


func set_prompt(text: String) -> void:
	_last_prompt = text
	_refresh_prompt()


func show_dialogue(id: String) -> void:
	if id.begins_with("letter:"):
		show_letter(id.substr(7))
		return
	var lines: Array = StoryDB.get_lines(id)
	if lines.is_empty():
		return
	_close_letter_box()
	_close_result_box()
	_dialogue_lines = lines
	_dialogue_index = 0
	_dialogue_active = true
	dialogue_box.visible = true
	dialogue_label.text = String(_dialogue_lines[0])
	dialogue_hint.text = StoryDB.get_ui("dialogue_continue")
	_sync_modal()


func show_letter(letter_id: String) -> void:
	var letter: Dictionary = StoryDB.get_letter(letter_id)
	if letter.is_empty():
		return
	_close_dialogue_box()
	_close_result_box()
	letter_title.text = String(letter.get("title", ""))
	letter_body.text = String(letter.get("body", ""))
	letter_hint.text = StoryDB.get_ui("dialogue_continue")
	letter_box.visible = true
	_letter_active = true
	_sync_modal()


func show_result(rating: String, time_sec: float, hidden_hits: int, hidden_total: int) -> void:
	_close_dialogue_box()
	_close_letter_box()
	result_box.visible = true
	_result_active = true
	result_title.text = StoryDB.get_ui("rating_title").format([rating])
	result_detail.text = StoryDB.get_ui("rating_detail").format([int(round(time_sec)), hidden_hits, hidden_total])
	result_hint.text = StoryDB.get_ui("result_switching")
	_sync_modal()


func is_result_open() -> bool:
	return _result_active


func set_result_hint(text: String) -> void:
	result_hint.text = text


func dismiss_result() -> void:
	if not _result_active:
		return
	_close_result_box()
	_sync_modal()


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed("interact"):
		return
	if _result_active:
		get_viewport().set_input_as_handled()
		return
	if _dialogue_active:
		get_viewport().set_input_as_handled()
		_advance_dialogue()
	elif _letter_active:
		get_viewport().set_input_as_handled()
		_close_letter_box()
		_sync_modal()


func _is_modal_open() -> bool:
	return _dialogue_active or _letter_active or _result_active


func _advance_dialogue() -> void:
	_dialogue_index += 1
	if _dialogue_index >= _dialogue_lines.size():
		_close_dialogue_box()
		_sync_modal()
	else:
		dialogue_label.text = String(_dialogue_lines[_dialogue_index])


func _close_dialogue_box() -> void:
	dialogue_box.visible = false
	_dialogue_active = false
	_dialogue_lines = []
	_dialogue_index = 0


func _close_letter_box() -> void:
	letter_box.visible = false
	_letter_active = false


func _close_result_box() -> void:
	result_box.visible = false
	_result_active = false


func _sync_modal() -> void:
	var open: bool = _is_modal_open()
	LevelManager.set_timer_paused(open)
	modal_changed.emit(open)
	_refresh_prompt()


func _refresh_prompt() -> void:
	if _is_modal_open():
		prompt_label.visible = false
		return
	if _last_prompt.is_empty():
		prompt_label.visible = false
		return
	prompt_label.text = StoryDB.get_ui("prompt_format").format([_last_prompt])
	prompt_label.visible = true
