extends Node

signal state_changed

var letters_taken: Array[String] = []
var prologue_done: bool = false
var hidden_found: Array[String] = []
var clues_found: Array[String] = []
var has_wood: bool = false
var bridge_repaired: bool = false
var letter_1_delivered: bool = false
var xiulan_talked: bool = false


func take_wood() -> bool:
	if has_wood:
		return false
	has_wood = true
	state_changed.emit()
	return true


func repair_bridge() -> bool:
	if bridge_repaired or not has_wood:
		return false
	bridge_repaired = true
	state_changed.emit()
	return true


func mark_xiulan_talked() -> bool:
	if xiulan_talked:
		return false
	xiulan_talked = true
	state_changed.emit()
	return true


func deliver_letter_1() -> bool:
	if letter_1_delivered:
		return false
	letter_1_delivered = true
	state_changed.emit()
	return true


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
