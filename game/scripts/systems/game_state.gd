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
## 森林重构谜题的通关标记：false 时 B 段右侧为空气墙，true 时可向右走进住宅（屋顶唯一最右侧漏点补好时置 true）
var forest_puzzle_done: bool = false
# ── 森林重构谜题：木箱数字锁 9173 → 木板 → 交信得修屋顶请求 → 木板拨草找梯子 → 上屋顶补右侧唯一漏点 ──
var forest_box_opened: bool = false
var has_plank_forest: bool = false
var forest_roof_requested: bool = false
var forest_ladder_found: bool = false
var forest_ladder_placed: bool = false
var forest_on_roof: bool = false
var forest_roof_repaired: bool = false
## 屋顶唯一（最右侧）漏点；补好即 forest_puzzle_done
var forest_leak_1: bool = false

# ── 森林 A 段：被撕碎的寻人启事拼图（可选隐藏收集 forest_photo，不阻塞主线）──
const FOREST_PHOTO_TOTAL: int = 6
var forest_photo_pieces: int = 0
var forest_photo_picked_1: bool = false
var forest_photo_picked_2: bool = false
var forest_photo_picked_3: bool = false
var forest_photo_picked_4: bool = false
var forest_photo_picked_5: bool = false
var forest_photo_picked_6: bool = false
var forest_photo_done: bool = false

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
var lighthouse_closet_open: bool = false
var has_lighthouse_oil: bool = false
var oil_poured: bool = false
var wick_lit: bool = false
var lens_turns: int = 0
var lighthouse_match_taken: bool = false   # 灯塔抽屉的受潮火柴是否已取（与住宅共用 has_match，但灯塔抽屉独立一次性）
var lighthouse_chess_solved: bool = false  # 上塔顶前的象棋残局已解开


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


## 值班小间滚轮锁解开：小间门开 + 拿到灯油（发 state_changed）
func open_lighthouse_closet() -> bool:
	if lighthouse_closet_open:
		return false
	lighthouse_closet_open = true
	has_lighthouse_oil = true
	state_changed.emit()
	return true


# ── 森林重构谜题动作（均发 state_changed，节点脚本据此刷新视觉/提示）──

## 木箱转盘锁对上 9173：开箱并拿到木板
func open_forest_box() -> bool:
	if forest_box_opened:
		return false
	forest_box_opened = true
	has_plank_forest = true
	state_changed.emit()
	return true


## 交信后秀兰拜托修屋顶
func request_roof_repair() -> bool:
	if forest_roof_requested:
		return false
	forest_roof_requested = true
	state_changed.emit()
	return true


## 用木板拨开荒草，发现藏在里面的旧木梯
func find_forest_ladder() -> bool:
	if forest_ladder_found or not has_plank_forest:
		return false
	forest_ladder_found = true
	state_changed.emit()
	return true


## 把梯子靠到屋檐
func place_forest_ladder() -> bool:
	if forest_ladder_placed or not forest_ladder_found:
		return false
	forest_ladder_placed = true
	state_changed.emit()
	return true


## 角色是否在屋顶
func set_forest_on_roof(v: bool) -> void:
	if forest_on_roof == v:
		return
	forest_on_roof = v
	state_changed.emit()


## 屋顶唯一漏点是否已补好
func is_forest_leak_patched() -> bool:
	return forest_leak_1


## 用木板补屋顶唯一（最右侧）漏点；若已补过直接返回 forest_roof_repaired；
## 本次补好后同时置 forest_roof_repaired / forest_puzzle_done，返回 true
func patch_forest_leak() -> bool:
	if forest_roof_repaired:
		return forest_roof_repaired
	forest_leak_1 = true
	forest_roof_repaired = true
	forest_puzzle_done = true
	state_changed.emit()
	return true


# ── 森林 A 段：寻人启事拼图（6 张纸片；可选隐藏收集，不自动完成 done）──

## 第 idx 张纸片（1..6）是否已拾取；越界返回 false
func is_forest_photo_picked(idx: int) -> bool:
	match idx:
		1: return forest_photo_picked_1
		2: return forest_photo_picked_2
		3: return forest_photo_picked_3
		4: return forest_photo_picked_4
		5: return forest_photo_picked_5
		6: return forest_photo_picked_6
	return false


## 拾取第 idx 张纸片（1..6）；越界/已拾取返回 false；否则置位并重算计数，返回 true
func pick_forest_photo_piece(idx: int) -> bool:
	if idx < 1 or idx > FOREST_PHOTO_TOTAL or is_forest_photo_picked(idx):
		return false
	match idx:
		1: forest_photo_picked_1 = true
		2: forest_photo_picked_2 = true
		3: forest_photo_picked_3 = true
		4: forest_photo_picked_4 = true
		5: forest_photo_picked_5 = true
		6: forest_photo_picked_6 = true
	sync_forest_photo_count()
	return true


## 按 6 个 picked bool 重算 forest_photo_pieces（0..6）并发 state_changed（供 dev_panel 切单个 bool 后纠偏）
func sync_forest_photo_count() -> void:
	var n: int = 0
	for i in range(1, FOREST_PHOTO_TOTAL + 1):
		if is_forest_photo_picked(i):
			n += 1
	forest_photo_pieces = n
	state_changed.emit()


## 调试用：clamp 0..6，picked_1..n=true 其余=false，计数=n 并发 state_changed
func set_forest_photo_count_debug(n: int) -> void:
	n = clampi(n, 0, FOREST_PHOTO_TOTAL)
	forest_photo_picked_1 = n >= 1
	forest_photo_picked_2 = n >= 2
	forest_photo_picked_3 = n >= 3
	forest_photo_picked_4 = n >= 4
	forest_photo_picked_5 = n >= 5
	forest_photo_picked_6 = n >= 6
	forest_photo_pieces = n
	state_changed.emit()


## 拼图完成：置 forest_photo_done，并把 hidden 收集 "forest_photo" 记入 hidden_found；重复完成返回 false
func complete_forest_photo() -> bool:
	if forest_photo_done:
		return false
	forest_photo_done = true
	if not hidden_found.has("forest_photo"):
		hidden_found.append("forest_photo")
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
	"forest_box_opened", "has_plank_forest", "forest_roof_requested", "forest_ladder_found", "forest_ladder_placed",
	"forest_on_roof", "forest_roof_repaired", "forest_leak_1",
	"forest_photo_picked_1", "forest_photo_picked_2", "forest_photo_picked_3",
	"forest_photo_picked_4", "forest_photo_picked_5", "forest_photo_picked_6", "forest_photo_done",
	"family_photo_found", "has_match", "candle_lit", "diary_found", "diary_dried",
	"diary_complete", "correct_room_found", "chime_heard", "box_latch_open", "box_lid_open",
	"house_passage_open", "letter_2_delivered",
	"has_ticket", "has_pillow", "f1k_unlocked", "f2l_unlocked", "f2r_unlocked",
	"f1k_puzzle_done", "f2l_puzzle_done", "f2r_puzzle_done",
	"f1k_entered", "f2l_entered", "f2r_entered", "f3r_entered", "wall_letter_read",
	"lamp_lit", "has_copper_wire", "has_fuse_tube", "has_fuse", "fuse_installed",
	"wire_linked", "lighthouse_powered", "mirror_aimed", "log_page_folded",
	"letter_3_found", "weight_on", "letter_3_delivered", "game_completed",
	"lighthouse_closet_open", "has_lighthouse_oil", "oil_poured", "wick_lit", "lighthouse_match_taken",
	"lighthouse_chess_solved",
]

const INT_FIELDS: Array = ["crate_pushed", "bridge_crank", "mirror_angle", "telescope_angle", "symbols_solved", "lens_turns", "forest_photo_pieces"]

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
			forest_box_opened = false
			has_plank_forest = false
			forest_roof_requested = false
			forest_ladder_found = false
			forest_ladder_placed = false
			forest_on_roof = false
			forest_roof_repaired = false
			forest_leak_1 = false
			forest_photo_pieces = 0
			forest_photo_picked_1 = false
			forest_photo_picked_2 = false
			forest_photo_picked_3 = false
			forest_photo_picked_4 = false
			forest_photo_picked_5 = false
			forest_photo_picked_6 = false
			forest_photo_done = false
			for c in ["forest_sign"]:
				clues_found.erase(c)
			for h in ["forest_notice", "forest_net", "forest_stove", "forest_photo"]:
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
			lighthouse_closet_open = false
			has_lighthouse_oil = false
			oil_poured = false
			wick_lit = false
			lens_turns = 0
			lighthouse_match_taken = false
			lighthouse_chess_solved = false
			for c in ["lighthouse_handover", "lighthouse_map", "lighthouse_log_signs", "symbol_sea",
					"symbol_boat", "symbol_shore", "lighthouse_log_back", "symbol_sun", "symbol_wave"]:
				clues_found.erase(c)
			for h in ["lighthouse_notice", "lighthouse_symbols", "lighthouse_window",
					"lighthouse_flag", "lighthouse_mailbox_early", "lighthouse_telescope"]:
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
			forest_box_opened = true
			has_plank_forest = true
			forest_roof_requested = true
			forest_ladder_found = true
			forest_ladder_placed = true
			forest_on_roof = false
			forest_roof_repaired = true
			forest_leak_1 = true
			forest_photo_pieces = 6
			forest_photo_picked_1 = true
			forest_photo_picked_2 = true
			forest_photo_picked_3 = true
			forest_photo_picked_4 = true
			forest_photo_picked_5 = true
			forest_photo_picked_6 = true
			forest_photo_done = true
			if not hidden_found.has("forest_photo"):
				hidden_found.append("forest_photo")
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
			lighthouse_closet_open = true
			has_lighthouse_oil = true
			oil_poured = true
			wick_lit = true
			lens_turns = 4
			lighthouse_match_taken = true
			lighthouse_chess_solved = true
			lighthouse_powered = true
			mirror_aimed = true
			log_page_folded = true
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
