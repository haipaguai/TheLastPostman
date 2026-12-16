extends Node

signal state_changed

var letters_taken: Array[String] = []
var prologue_done: bool = false
var hidden_found: Array[String] = []
var clues_found: Array[String] = []


func take_letter(id: String) -> bool:
	if letters_taken.has(id):
		return false
	letters_taken.append(id)
	state_changed.emit()
	return true


func has_letter(id: String) -> bool:
	return letters_taken.has(id)


func trigger_hidden(key: String) -> bool:
	if hidden_found.has(key):
		return false
	hidden_found.append(key)
	state_changed.emit()
	return true
