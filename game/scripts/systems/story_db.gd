extends Node

var letters: Dictionary = {}
var prompts: Dictionary = {}
var dialogues: Dictionary = {}
var ui: Dictionary = {}


func _ready() -> void:
	_load_letters()
	_load_dialogues()


func get_letter(id: String) -> Dictionary:
	return letters.get(id, {})


func get_prompt(id: String) -> String:
	return prompts.get(id, "")


func get_lines(id: String) -> Array:
	if dialogues.has(id) and typeof(dialogues[id]) == TYPE_ARRAY:
		return (dialogues[id] as Array).duplicate()
	return []


func get_ui(id: String) -> String:
	return ui.get(id, "")


func _load_letters() -> void:
	var parsed = _read_json("res://data/letters.json")
	if typeof(parsed) != TYPE_ARRAY:
		push_error("StoryDB: letters.json 解析失败或顶层不是数组")
		return
	for entry in parsed:
		if typeof(entry) == TYPE_DICTIONARY and entry.has("id"):
			letters[String(entry["id"])] = entry


func _load_dialogues() -> void:
	var parsed = _read_json("res://data/dialogues.json")
	if typeof(parsed) != TYPE_DICTIONARY:
		push_error("StoryDB: dialogues.json 解析失败或顶层不是对象")
		return
	if parsed.has("prompts") and typeof(parsed["prompts"]) == TYPE_DICTIONARY:
		prompts = parsed["prompts"]
	if parsed.has("dialogues") and typeof(parsed["dialogues"]) == TYPE_DICTIONARY:
		dialogues = parsed["dialogues"]
	if parsed.has("ui") and typeof(parsed["ui"]) == TYPE_DICTIONARY:
		ui = parsed["ui"]


func _read_json(path: String):
	if not FileAccess.file_exists(path):
		push_error("StoryDB: 文件缺失 %s" % path)
		return null
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		push_error("StoryDB: 无法打开 %s" % path)
		return null
	var text := file.get_as_text()
	file.close()
	var result = JSON.parse_string(text)
	if result == null:
		push_error("StoryDB: JSON 解析失败 %s" % path)
		return null
	return result
