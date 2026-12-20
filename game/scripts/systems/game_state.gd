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
## 森林重构谜题的通关标记：false 时 B 段右侧为空气墙，true 时可向右走进住宅（旧谜题脚本已不接入场景，暂由调试面板/后续谜题写入）
var forest_puzzle_done: bool = false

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
var has_ticket: bool = false        # 相框背后拿到的南下火车票（F2L 火车票锁）
var has_pillow: bool = false        # F2 走廊捡到的枕头（F2R 枕头锁）
var f1k_unlocked: bool = false      # F1K 厨房门（火柴盒）已开锁
var f2l_unlocked: bool = false      # F2L 二楼左间门（火车票）已开锁
var f2r_unlocked: bool = false      # F2R 二楼右间门（枕头）已开锁
var f1k_entered: bool = false       # 进过 F1K
var f2l_entered: bool = false       # 进过 F2L
var f2r_entered: bool = false       # 进过 F2R
var f3r_entered: bool = false       # 进过 F3R（只用于首次进门旁白）
var wall_letter_read: bool = false  # 读过二楼走廊墙上的信
## 门锁小游戏通关标记（F1K 一笔画 / F2L 数字华容道 / F2R 5×5 扫雷）：解开后置 true，读档沿用、不再弹面板
var f1k_puzzle_done: bool = false
var f2l_puzzle_done: bool = false
var f2r_puzzle_done: bool = false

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


## 邮包里尚未送出的信数量：已取的信数 - 已送达的信数（供 HUD「信 X/3」显示）
func remaining_letter_count() -> int:
	var delivered: int = 0
	if letter_1_delivered:
		delivered += 1
	if letter_2_delivered:
		delivered += 1
	if letter_3_delivered:
		delivered += 1
	return maxi(0, letters_taken.size() - delivered)


func trigger_hidden(key: String) -> bool:
	if hidden_found.has(key):
		return false
	hidden_found.append(key)
	state_changed.emit()
	return true


# ── 存档序列化 / 重置 / 按关卡重置 ─────────────────────────────

const BOOL_FIELDS: Array = [
	"prologue_done", "has_lens", "office_sign_moved",
	"sign_read", "has_wood", "bridge_repaired", "letter_1_delivered", "xiulan_talked", "forest_puzzle_done",
	"family_photo_found", "has_match", "candle_lit", "diary_found", "diary_dried",
	"diary_complete", "correct_room_found", "chime_heard", "box_latch_open", "box_lid_open",
	"house_passage_open", "letter_2_delivered",
	"has_ticket", "has_pillow", "f1k_unlocked", "f2l_unlocked", "f2r_unlocked",
	"f1k_puzzle_done", "f2l_puzzle_done", "f2r_puzzle_done",
	"f1k_entered", "f2l_entered", "f2r_entered", "f3r_entered", "wall_letter_read",
	"lamp_lit", "has_copper_wire", "has_fuse_tube", "has_fuse", "fuse_installed",
	"wire_linked", "lighthouse_powered", "mirror_aimed", "log_page_folded",
	"letter_3_found", "weight_on", "letter_3_delivered", "game_completed",
]

const INT_FIELDS: Array = ["crate_pushed", "bridge_crank", "mirror_angle", "telescope_angle", "symbols_solved"]

const STRING_ARRAY_FIELDS: Array = ["letters_taken", "hidden_found", "clues_found", "word_tokens"]


func serialize() -> Dictionary:
	var d: Dictionary = {}
	for f in STRING_ARRAY_FIELDS:
		d[f] = (get(f) as Array).duplicate()
	for f in BOOL_FIELDS:
		d[f] = bool(get(f))
	for f in INT_FIELDS:
		d[f] = int(get(f))
	return d


func restore_from_dict(d: Dictionary) -> void:
	for f in STRING_ARRAY_FIELDS:
		var arr: Array = get(f)
		arr.clear()
		if d.has(f) and typeof(d[f]) == TYPE_ARRAY:
			for item in d[f]:
				arr.append(String(item))
	for f in BOOL_FIELDS:
		if d.has(f):
			set(f, bool(d[f]))
	for f in INT_FIELDS:
		if d.has(f):
			set(f, int(d[f]))
	state_changed.emit()


func reset_all() -> void:
	restore_from_dict({})


## 回到某关时把该关的关卡内状态重置为「入口初始态」，保留更早关卡的已完成进度，避免死锁
func reset_level_fields(level_key: String) -> void:
	match level_key:
		"old_post_office":
			for id in ["letter_01", "letter_02", "letter_03"]:
				letters_taken.erase(id)
			prologue_done = false
			has_lens = false
			office_sign_moved = false
			for c in ["office_lens", "office_route_map", "office_word_plate", "office_rule_sign", "office_drawer_unlocked"]:
				clues_found.erase(c)
			for h in ["office_front_door", "office_route_map", "office_rule_sign"]:
				hidden_found.erase(h)
		"forest":
			crate_pushed = 0
			sign_read = false
			has_wood = false
			bridge_crank = 0
			bridge_repaired = false
			letter_1_delivered = false
			xiulan_talked = false
			forest_puzzle_done = false
			for c in ["forest_sign"]:
				clues_found.erase(c)
			for h in ["forest_notice", "forest_net", "forest_stove"]:
				hidden_found.erase(h)
		"abandoned_house":
			family_photo_found = false
			has_match = false
			candle_lit = false
			diary_found = false
			diary_dried = false
			diary_complete = false
			correct_room_found = false
			chime_heard = false
			box_latch_open = false
			box_lid_open = false
			house_passage_open = false
			letter_2_delivered = false
			has_ticket = false
			has_pillow = false
			f1k_unlocked = false
			f2l_unlocked = false
			f2r_unlocked = false
			f1k_puzzle_done = false
			f2l_puzzle_done = false
			f2r_puzzle_done = false
			f1k_entered = false
			f2l_entered = false
			f2r_entered = false
			f3r_entered = false
			wall_letter_read = false
			word_tokens.clear()
			for c in ["house_photo_group", "house_photo_2", "house_overlay_scarf", "house_photo_3",
					"house_overlay_room", "house_word_quilt", "house_word_pillow", "house_chime",
					"house_word_box", "house_diary", "house_diary_wet", "house_word_frame"]:
				clues_found.erase(c)
			for h in ["house_quilt", "house_ticket", "house_calendar", "house_passage",
					"house_diary_complete"]:
				hidden_found.erase(h)
		"lighthouse":
			lamp_lit = false
			has_copper_wire = false
			has_fuse_tube = false
			has_fuse = false
			fuse_installed = false
			wire_linked = false
			lighthouse_powered = false
			mirror_angle = 0
			mirror_aimed = false
			log_page_folded = false
			letter_3_found = false
			weight_on = false
			telescope_angle = 0
			symbols_solved = 0
			letter_3_delivered = false
			game_completed = false
			for c in ["lighthouse_log_signs", "symbol_sun", "symbol_wave", "symbol_boat", "lighthouse_log_back"]:
				clues_found.erase(c)
			for h in ["lighthouse_notice", "lighthouse_telescope", "lighthouse_mailbox_early",
					"lighthouse_symbols"]:
				hidden_found.erase(h)
	state_changed.emit()


## 跳过某关时写入下一关入口所需的最小状态（保证不会因跳过卡死）
func apply_skip_state(level_key: String) -> void:
	match level_key:
		"old_post_office":
			for id in ["letter_01", "letter_02", "letter_03"]:
				if not letters_taken.has(id):
					letters_taken.append(id)
			prologue_done = true
		"forest":
			crate_pushed = 2
			has_wood = true
			bridge_crank = 3
			bridge_repaired = true
			forest_puzzle_done = true
			letter_1_delivered = true
		"abandoned_house":
			letter_2_delivered = true
			has_match = true
			has_ticket = true
			has_pillow = true
			f1k_unlocked = true
			f2l_unlocked = true
			f2r_unlocked = true
			f1k_puzzle_done = true
			f2l_puzzle_done = true
			f2r_puzzle_done = true
			f1k_entered = true
			f2l_entered = true
			f2r_entered = true
			f3r_entered = true
			wall_letter_read = true
			correct_room_found = true
			box_latch_open = true
			box_lid_open = true
		"lighthouse":
			lighthouse_powered = true
			mirror_aimed = true
			letter_3_found = true
			letter_3_delivered = true
			game_completed = true
	state_changed.emit()


## F3R 认人锁条件：F1K/F2L/F2R 三间都进过
func house_family_met() -> bool:
	return f1k_entered and f2l_entered and f2r_entered


# ── 住宅三房门锁小游戏通关标记 ────────────────────────────────────

## 小游戏通过：写入对应谜题完成标记并发 state_changed；已是 true 则返回 false（不重复触发）
## kind: "one_stroke"（F1K 一笔画）→ f1k_puzzle_done / "slide_ticket"（F2L 数字华容道）→ f2l_puzzle_done /
##       "minesweeper"（F2R 5×5 扫雷）→ f2r_puzzle_done
func mark_house_puzzle_done(kind: String) -> bool:
	var field: String = ""
	match kind:
		"one_stroke":
			field = "f1k_puzzle_done"
		"slide_ticket":
			field = "f2l_puzzle_done"
		"minesweeper":
			field = "f2r_puzzle_done"
		_:
			return false
	if bool(get(field)):
		return false
	set(field, true)
	state_changed.emit()
	return true


func is_house_puzzle_done(kind: String) -> bool:
	match kind:
		"one_stroke":
			return f1k_puzzle_done
		"slide_ticket":
			return f2l_puzzle_done
		"minesweeper":
			return f2r_puzzle_done
	return false
