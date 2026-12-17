extends Node
## 全局游戏状态（唯一状态源）：所有关卡、谜题只读写这里，节点本身不存状态。

signal state_changed

# ── 序章 ──
var letters_taken: Array[String] = []
var prologue_done: bool = false
var hidden_found: Array[String] = []
var clues_found: Array[String] = []
var has_lens: bool = false
var office_sign_moved: bool = false

# ── 森林 Forest ──
var crate_pushed: int = 0
var sign_read: bool = false
var has_wood: bool = false
var bridge_crank: int = 0
var bridge_repaired: bool = false
var letter_1_delivered: bool = false
var xiulan_talked: bool = false

# ── 住宅 AbandonedHouse ──
var family_photo_found: bool = false
var has_match: bool = false
var candle_lit: bool = false
var diary_found: bool = false
var diary_dried: bool = false
var word_tokens: Array[String] = []
var diary_complete: bool = false
var correct_room_found: bool = false
var chime_heard: bool = false
var box_latch_open: bool = false
var box_lid_open: bool = false
var house_passage_open: bool = false
var letter_2_delivered: bool = false

# ── 灯塔 Lighthouse ──
var lamp_lit: bool = false
var has_copper_wire: bool = false
var has_fuse_tube: bool = false
var has_fuse: bool = false
var fuse_installed: bool = false
var wire_linked: bool = false
var lighthouse_powered: bool = false
var mirror_angle: int = 0
var mirror_aimed: bool = false
var log_page_folded: bool = false
var letter_3_found: bool = false
var weight_on: bool = false
var telescope_angle: int = 0
var symbols_solved: int = 0
var letter_3_delivered: bool = false
var game_completed: bool = false


func notify_changed() -> void:
	state_changed.emit()


func add_clue(key: String) -> bool:
	if key.is_empty() or clues_found.has(key):
		return false
	clues_found.append(key)
	state_changed.emit()
	return true


func has_clue(key: String) -> bool:
	return clues_found.has(key)


func add_word_token(token: String) -> bool:
	if token.is_empty() or word_tokens.has(token):
		return false
	word_tokens.append(token)
	state_changed.emit()
	return true


func has_word_token(token: String) -> bool:
	return word_tokens.has(token)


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