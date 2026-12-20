extends Node2D
## 住宅关单房间场景共享基类：F1 / F1K / F2 / F2L / F2R / F3 / F3R 七个独立房间各自挂本脚本，靠 room_key 决定物件清单与背景。
## 物件数据与旧版 abandoned_house.gd::_entries 逐字一致；物件脚本沿用原有交互契约。

@export var room_key: String = "F1"

## 美术/交互调试开关（分支 art/house-no-puzzle 专用）：true = 隐藏住宅全部谜题物件，各房间只保留背景、门与可走动角色；
## 同时把门锁全部放开（不读 condition / enter_flag），可直接到达全部 7 个房间（F1/F1K/F2/F2L/F2R/F3/F3R）。
## 现已恢复正式玩法：此常量固定为 false，按 ENTRIES 正常生成物件与门锁。
const ART_SANDBOX_HIDE_PUZZLES: bool = false
const DOOR_SCRIPT := "door_house_room.gd"

const HOUSE_DIR := "res://scenes/levels/abandoned_house/"
const DOOR_TEX_A := "res://assets/art/props/abandoned_house/door_room_a.png"
const DOOR_TEX_B := "res://assets/art/props/abandoned_house/door_room_b.png"
const DOOR_TEX_C := "res://assets/art/props/abandoned_house/door_room_c.png"
## 各房门 id → 门贴图（二层左/右、三层最里间对应 a/b/c；出口、厨房回门复用 a 通用门）。
## 门扇贴图 32×64 画布内“门扇主体”的像素范围（x0..x1 / y0..y1，右下开区间）：
##   door_room_a: (5,8)-(26,53) 21×45 / door_room_b: (3,3)-(28,60) 25×57 / door_room_c: (3,3)-(30,60) 27×57
## 各门 visual.offset / visual.scale 由「门扇主体刚好填满背景门洞矩形」反算（scale = 门洞宽高 / 主体宽高，
## offset = 门洞内主体落位点 - 节点 pos），背景门框与门扇因此严丝合缝。
## 透视墙上的门（F2R 左墙，门洞为斜透视四边形）改用 visual.quad + visual_uv_rect：
## quad = 门扇主体四角（场景坐标 TL,TR,BR,BL），door_house_room.gd 用 Polygon2D 把贴图主体按 UV 透视贴合。
## visual.hidden=true：不生成门扇 Sprite2D，只保留交互热区（楼梯口等已直接画进背景美术的交互点）。
const DOOR_TEX_BY_ID: Dictionary = {
	"door_house_exit": DOOR_TEX_A,
	"door_kitchen_house": DOOR_TEX_A,
	"door_kitchen_back": DOOR_TEX_A,
	"door_room_2f_left": DOOR_TEX_A,
	"door_room_2f_left_out": DOOR_TEX_A,
	"door_room_2f_right": DOOR_TEX_B,
	# F2R 出门门（左墙透视门框）：改用通用门贴图 door_room_a，与 F1K / F2L / F3R 同款
	"door_room_2f_right_out": DOOR_TEX_A,
	"door_room_3f": DOOR_TEX_C,
	"door_room_3f_out": DOOR_TEX_C,
}

const ENTRIES: Dictionary = {
	"F1": [
		# 出口门：嵌入背景 raw 左门框，门扇主体填满门洞 [46,134]-[108,251]
		{"path": "door_house_room.gd", "pos": Vector2(77, 192.5), "id": "door_house_exit",
			"visual": {"offset": Vector2(1.476, 3.9), "scale": Vector2(2.9524, 2.6)},
			"extras": {"interact_size": Vector2(72, 127)},
			"door": {"prompt_id": "door_house_exit", "condition": "letter_2_delivered",
				"locked_dialogue_id": "house_exit_locked", "locked_prompt_id": "door_house_exit_locked",
				"action": "goto_lighthouse"}},
		# 厨房门：占用原黄色告示牌位置的木门框，门洞 [146,134]-[208,251]；item 锁（火柴盒）+ 小游戏「一笔画」
		{"path": "door_house_room.gd", "pos": Vector2(177, 192.5), "id": "door_kitchen_house",
			"visual": {"offset": Vector2(1.476, 3.9), "scale": Vector2(2.9524, 2.6)},
			"extras": {"interact_size": Vector2(72, 127)},
			"door": {"prompt_id": "door_kitchen_house", "target_room": "F1K", "target_position": Vector2(185, 300),
				"lock_kind": "item", "unlock_flag": "f1k_unlocked", "item_flag": "has_match",
				"puzzle_kind": "one_stroke", "puzzle_flag": "f1k_puzzle_done",
				"lock_prompt_id": "door_kitchen_house_locked", "place_prompt_id": "door_kitchen_house_place",
				"lock_dialogue_id": "house_door_kitchen_locked", "place_dialogue_id": "house_door_kitchen_unlock",
				"lock_visual": true, "lock_offset": Vector2(10, 2), "lock_scale": Vector2(1.5, 1.5)}},
		# ── F1 物件摆位（与背景 house_room_f1.png 对齐）──
		# 热区重叠用 interact_priority 分层（大者优先），保证每个物件都有真实可站窗口：
		#   楼梯口 1（S:[320,440]×[195,275]）> 烛台 2（C:[434,470]×[208,252]）
		#   > 写字台相框 3（F:[469.5,529.5]×[196.5,252.5]）> 写字台抽屉 4（D:[490,580]×[206,252]）
		#   > 右墙日历 5（K:[580,634]×[214,286]）
		# 站位窗口（玩家右脚 px）：楼梯 [320,434) / 烛台 [434,469.5) / 相框 [469.5,490) / 抽屉 [490,580) / 日历 [580,614.4]
		# 日历：右墙（铜铃右侧，不盖铜铃）x 580..634，贴图 56×88 调大适配右墙画幅；右墙是透视侧墙，
		# Polygon2D 按墙面四边形贴图（visual_subdiv 单应网格细分，贴图不再被两三角仿射折偏）
		{"path": "item_calendar_house.gd", "pos": Vector2(607, 142), "id": "item_calendar_house", "prio": 5,
			"visual": {"quad": [Vector2(580, 110), Vector2(634, 86.5), Vector2(634, 185.4), Vector2(580, 186)], "uv": [0, 0, 56, 88]},
			"extras": {"interact_size": Vector2(54, 72), "shape_offset": Vector2(0, 108)}},
		# 合影：窗下矮木桌桌面上（桌面沿 y≈215，贴图 48×32 → 中心 y=200 时底边正好落在桌沿）
		{"path": "item_photo_1_group_house.gd", "pos": Vector2(253, 200), "id": "item_photo_1_group_house"},
		# 抽屉：写字台右半边，抽屉贴图 32×24 居中 (519.5,218.5) 正好重合背景自带的抽屉 [506,533]×[211,224]；
		# 热区 [490,580]×[206,252]（interact_size + shape_offset），覆盖写字台右半并向右延展，层 prio 4
		{"path": "container_drawer_living_house.gd", "pos": Vector2(519.5, 218.5), "id": "container_drawer_living_house", "prio": 4,
			"extras": {"interact_size": Vector2(90, 46), "shape_offset": Vector2(15.5, 10.5)}},
		# 相框：嵌进右墙空挂框内沿 [466,533]×[146,175]（67×29）：pos 取内框中心，贴图 48×40 按 67/48、29/40 缩放；层 prio 3
		{"path": "container_photo_frame_house.gd", "pos": Vector2(499.5, 160.5), "id": "container_photo_frame_house", "prio": 3,
			"visual": {"scale": Vector2(1.3958, 0.725)},
			"extras": {"interact_size": Vector2(60, 56), "shape_offset": Vector2(0, 64)}},
		# 烛台：摆在写字台桌面左端（贴图 32×40 中心 (452,189)，底座底 y≈207 落在桌面顶沿；不挡挂框与抽屉）；
		# 热区 [434,470]×[208,252] 落到玩家可达高度（interact_size + shape_offset），层 prio 2
		{"path": "device_candle_house.gd", "pos": Vector2(452, 189), "id": "device_candle_house", "prio": 2,
			"extras": {"interact_size": Vector2(36, 44), "shape_offset": Vector2(0, 41)}},
		# 上楼楼梯口：最右侧不再画门，直接在木楼梯处交互（热区 [320,195]-[440,275]）
		{"path": "door_house_room.gd", "pos": Vector2(380, 235), "id": "door_stairs_1f_up", "prio": 1,
			"visual": {"hidden": true},
			"extras": {"interact_size": Vector2(120, 80)},
			"door": {"prompt_id": "door_stairs_1f_up", "target_room": "F2", "target_position": Vector2(100, 300)}},
	],
	"F1K": [
		# 回客厅门：左墙重画的木门框，门洞 [106,152]-[162,268]
		{"path": "door_house_room.gd", "pos": Vector2(134, 210), "id": "door_kitchen_back",
			"visual": {"offset": Vector2(1.333, 3.867), "scale": Vector2(2.6667, 2.5778)},
			"extras": {"interact_size": Vector2(66, 126)},
			"door": {"prompt_id": "door_kitchen_back", "target_room": "F1", "target_position": Vector2(230, 300)}},
		# 灶台热区（位置由脚本默认值与背景灶台对位）
		{"path": "device_stove_house.gd", "pos": Vector2(252, 262), "id": "device_stove_house"},
	],
	"F2": [
		# 左端下楼楼梯口：不再画门，背景已重画为从楼下延伸上来的下行楼梯（热区 [15,215]-[98,315]）
		# pos 用玩家脚边锚点(72,285)，与左房门(115,285)同 prio，重叠时按距离就近选择（x<93 选楼梯，x≥94 选门）
		{"path": "door_house_room.gd", "pos": Vector2(72, 285), "id": "door_stairs_2f_down", "prio": 1,
			"visual": {"hidden": true},
			"extras": {"interact_size": Vector2(83, 100), "shape_offset": Vector2(-15.5, -20)},
			"door": {"prompt_id": "door_stairs_2f_down", "target_room": "F1", "target_position": Vector2(390, 300)}},
		# 二层左房门：嵌入背景 raw 左内门洞 [102,152]-[128,282]；item 锁（车票）+ 小游戏「数字华容道」
		{"path": "door_house_room.gd", "pos": Vector2(115, 285), "id": "door_room_2f_left", "prio": 1,
			"visual": {"offset": Vector2(0.619, -63.667), "scale": Vector2(1.2381, 2.8889)},
			"extras": {"interact_size": Vector2(36, 140), "shape_offset": Vector2(0, -68)},
			"door": {"prompt_id": "door_room_2f_left", "target_room": "F2L", "target_position": Vector2(100, 300),
				"lock_kind": "item", "unlock_flag": "f2l_unlocked", "item_flag": "has_ticket",
				"puzzle_kind": "slide_ticket", "puzzle_flag": "f2l_puzzle_done",
				"lock_prompt_id": "door_room_2f_left_locked", "place_prompt_id": "door_room_2f_left_place",
				"lock_dialogue_id": "house_door_f2l_locked", "place_dialogue_id": "house_door_f2l_unlock",
				"lock_visual": true, "lock_offset": Vector2(7, -64), "lock_scale": Vector2(1.25, 1.25)}},
		# 挂墙的信（墙面 x≈160..192, y≈146..186）
		{"path": "item_wall_letter_house.gd", "pos": Vector2(182, 166), "id": "item_wall_letter_house",
			"extras": {"shape_offset": Vector2(0, 46), "interact_size": Vector2(50, 60)}},
		{"path": "item_photo_2_portrait_house.gd", "pos": Vector2(320, 250), "id": "item_photo_2_portrait_house"},
		# 枕头（从 F2R 挪到走廊地面，靠右侧木箱前）
		{"path": "item_pillow_house.gd", "pos": Vector2(432, 272), "id": "item_pillow_house",
			"extras": {"shape_offset": Vector2(0, -10), "interact_size": Vector2(52, 40)}},
		# 二层右房门：嵌入背景 raw 右内门洞 [514,153]-[539,282]；item 锁（枕头）+ 小游戏「5×5 扫雷」
		{"path": "door_house_room.gd", "pos": Vector2(526, 285), "id": "door_room_2f_right", "prio": 1,
			"visual": {"offset": Vector2(1.0, -66.368), "scale": Vector2(1.0, 2.2632)},
			"extras": {"interact_size": Vector2(36, 140), "shape_offset": Vector2(0, -67)},
			"door": {"prompt_id": "door_room_2f_right", "target_room": "F2R", "target_position": Vector2(100, 300),
				"lock_kind": "item", "unlock_flag": "f2r_unlocked", "item_flag": "has_pillow",
				"puzzle_kind": "minesweeper", "puzzle_flag": "f2r_puzzle_done",
				"lock_prompt_id": "door_room_2f_right_locked", "place_prompt_id": "door_room_2f_right_place",
				"lock_dialogue_id": "house_door_f2r_locked", "place_dialogue_id": "house_door_f2r_unlock",
				"lock_visual": true, "lock_offset": Vector2(-5, -63), "lock_scale": Vector2(1.25, 1.25)}},
		# 右端上三楼楼梯口：不再画门，保留背景上行楼梯（热区 [564,215]-[640,315]）
		# 锚点(600,285)与右房门(526,285)同 prio，重叠时按距离就近（x<563 选门，x>563 选楼梯）
		{"path": "door_house_room.gd", "pos": Vector2(600, 285), "id": "door_stairs_2f_up", "prio": 1,
			"visual": {"hidden": true},
			"extras": {"interact_size": Vector2(76, 100), "shape_offset": Vector2(2, -20)},
			"door": {"prompt_id": "door_stairs_2f_up", "target_room": "F3", "target_position": Vector2(110, 300)}},
	],
	"F2L": [
		# 回 F2：门扇 door_room_a 嵌入背景后墙门洞 [171,131]-[219,246]（raw 原斜门洞已抹平为墙）
		{"path": "door_house_room.gd", "pos": Vector2(196.143, 280), "id": "door_room_2f_left_out",
			"visual": {"offset": Vector2(0.0, -87.667), "scale": Vector2(2.2857, 2.5556)},
			"extras": {"interact_size": Vector2(48, 115), "shape_offset": Vector2(-1.143, -91.5)},
			"door": {"prompt_id": "door_room_2f_left_out", "target_room": "F2", "target_position": Vector2(160, 300)}},
		# 大姐房床铺：独立木床贴图 bed_f2l.png（150×92）居中 (380,252) → 场景 [305,455]×[206,298]，
		# 摆在后墙右侧地板空地上（左半空床板 + 右半仅剩一床被子）；热区 [314,446]×[224,296]，
		# 站位窗口 px∈[314,535.6] 与出门门窗口 [171,308.6] 不重叠，无需 prio。
		{"path": "item_quilt_house.gd", "pos": Vector2(380, 252), "id": "item_quilt_house",
			"extras": {"interact_size": Vector2(132, 72), "shape_offset": Vector2(0, 8)}},
	],
	"F2R": [
		# 出门回 F2：左墙透视门洞（QUAD 见下），门扇 door_room_a 主体 (5,8)-(26,53) 用 Polygon2D 按 UV 贴合
		# 门洞四角 TL(52,152) TR(104,170) BR(104,301) BL(52,329)：上/下沿沿左墙透视收拢，底边落在墙地交线
		# uv = 贴图内门扇主体 bbox [x, y, w, h]（door_room_a.png：(5,8)-(26,53) → 21×45）
		{"path": "door_house_room.gd", "pos": Vector2(76.6, 285), "id": "door_room_2f_right_out",
			"visual": {"quad": [Vector2(52, 152), Vector2(104, 170), Vector2(104, 301), Vector2(52, 329)],
				"uv": [5, 8, 21, 45]},
			"extras": {"interact_size": Vector2(70, 186), "shape_offset": Vector2(1.4, -44.0)},
			"door": {"prompt_id": "door_room_2f_right_out", "target_room": "F2", "target_position": Vector2(485, 300)}},
	],
	"F3": [
		# 左端下楼口：去掉多余门扇，门洞内改画向下楼梯井（热区 [24,180]-[86,312]）
		{"path": "door_house_room.gd", "pos": Vector2(55, 246), "id": "door_stairs_3f_down",
			"visual": {"hidden": true},
			"extras": {"interact_size": Vector2(62, 132)},
			"door": {"prompt_id": "door_stairs_3f_down", "target_room": "F2", "target_position": Vector2(580, 300)}},
		# 三层最里间门：嵌入背景 raw 右门洞 [563,158]-[598,310]；family 认人锁（F1K/F2L/F2R 三间都进过）
		{"path": "door_house_room.gd", "pos": Vector2(580, 233), "id": "door_room_3f", "prio": 1,
			"visual": {"offset": Vector2(-0.148, 2.333), "scale": Vector2(1.2963, 2.6667)},
			"extras": {"interact_size": Vector2(45, 160)},
			"door": {"prompt_id": "door_room_3f", "target_room": "F3R", "target_position": Vector2(100, 300),
				"lock_kind": "family", "unlock_flag": "correct_room_found",
				"lock_prompt_id": "door_room_3f_locked", "lock_dialogue_id": "house_door_f3r_locked",
				"lock_visual": true, "lock_offset": Vector2(-8, 2), "lock_scale": Vector2(1.25, 1.25)}},
	],
	"F3R": [
		# 出门回 F3：门扇 door_room_c 嵌入背景左墙门洞 [50,178]-[110,310]（门框比门洞外扩约 7px）
		{"path": "door_house_room.gd", "pos": Vector2(78.889, 285), "id": "door_room_3f_out",
			"visual": {"offset": Vector2(0.0, -39.842), "scale": Vector2(2.2222, 2.3158)},
			"extras": {"interact_size": Vector2(60, 132), "shape_offset": Vector2(1.111, -41)},
			"door": {"prompt_id": "door_room_3f_out", "target_room": "F3", "target_position": Vector2(525, 300)}},
		{"path": "container_wooden_box_house.gd", "pos": Vector2(404, 246), "id": "container_wooden_box_house"},
	],
}


func _ready() -> void:
	_build_background()
	_spawn_entries()
	if room_key == "F2" and not ART_SANDBOX_HIDE_PUZZLES:
		var marker := Marker2D.new()
		marker.name = "passage_exit_house"
		marker.position = Vector2(80, 290)
		add_child(marker)


func _build_background() -> void:
	# 背景文件名 = room_key 小写：house_room_f1 / f1k / f2 / f2l / f2r / f3 / f3r.png
	var bg := Sprite2D.new()
	bg.name = "Background"
	bg.texture = load("res://assets/art/bg/house_room_%s.png" % room_key.to_lower())
	bg.centered = false
	bg.position = Vector2.ZERO
	bg.texture_filter = 1
	bg.z_index = -10
	add_child(bg)


func _spawn_entries() -> void:
	var entries: Array = ENTRIES.get(room_key, [])
	for entry in entries:
		# 调试分支：只有通用门脚本出场，其余（饰品/照片/容器/木盒/日历/壁橱暗门等）一律不生成
		if ART_SANDBOX_HIDE_PUZZLES and String(entry["path"]) != DOOR_SCRIPT:
			continue
		_spawn_entry(entry)


func _spawn_entry(entry: Dictionary) -> void:
	var script: Script = load(HOUSE_DIR + String(entry["path"]))
	if script == null:
		push_warning("House: 脚本加载失败 %s" % String(entry["path"]))
		return
	var node: Node2D = script.new()
	node.position = entry["pos"]
	node.set("object_id", String(entry["id"]))
	if String(entry["path"]) == "door_house_room.gd":
		node.set("texture_path", DOOR_TEX_BY_ID.get(String(entry["id"]), DOOR_TEX_A))
	if entry.has("visual"):
		var v: Dictionary = entry["visual"]
		if v.has("offset"):
			node.set("visual_offset", v["offset"])
		if v.has("scale"):
			node.set("visual_scale", v["scale"])
		if v.has("quad"):
			node.set("visual_quad", PackedVector2Array(v["quad"]))
		if v.has("uv"):
			var uvv: Array = v["uv"]
			node.set("visual_uv_rect", Rect2(float(uvv[0]), float(uvv[1]), float(uvv[2]), float(uvv[3])))
		if v.get("hidden", false):
			# 纯交互热区（楼梯口等）：门扇已画进背景美术，不再叠加 Sprite2D
			node.set("show_visual", false)
	if entry.has("prio"):
		node.set("interact_priority", int(entry["prio"]))
	if entry.has("door"):
		var d: Dictionary = entry["door"]
		if d.has("prompt_id"):
			node.set("prompt_id", String(d["prompt_id"]))
		if d.has("locked_prompt_id"):
			node.set("locked_prompt_id", String(d["locked_prompt_id"]))
		if d.has("locked_dialogue_id"):
			node.set("locked_dialogue_id", String(d["locked_dialogue_id"]))
		if d.has("condition") and not ART_SANDBOX_HIDE_PUZZLES:
			node.set("condition", String(d["condition"]))
		if d.has("target_room"):
			node.set("target_room", String(d["target_room"]))
		if d.has("target_position"):
			node.set("target_position", d["target_position"])
		if d.has("enter_flag") and not ART_SANDBOX_HIDE_PUZZLES:
			node.set("enter_flag", String(d["enter_flag"]))
		if d.has("action"):
			node.set("action", String(d["action"]))
		# 新主线门锁字段透传
		if d.has("lock_kind"):
			node.set("lock_kind", String(d["lock_kind"]))
		if d.has("unlock_flag"):
			node.set("unlock_flag", String(d["unlock_flag"]))
		if d.has("item_flag"):
			node.set("item_flag", String(d["item_flag"]))
		if d.has("lock_prompt_id"):
			node.set("lock_prompt_id", String(d["lock_prompt_id"]))
		if d.has("place_prompt_id"):
			node.set("place_prompt_id", String(d["place_prompt_id"]))
		if d.has("lock_dialogue_id"):
			node.set("lock_dialogue_id", String(d["lock_dialogue_id"]))
		if d.has("place_dialogue_id"):
			node.set("place_dialogue_id", String(d["place_dialogue_id"]))
		# 门锁小游戏（item 锁叠一层小游戏）：puzzle_kind = 面板类型，puzzle_flag = 通关后置 true 的 GameState 字段
		if d.has("puzzle_kind"):
			node.set("puzzle_kind", String(d["puzzle_kind"]))
		if d.has("puzzle_flag"):
			node.set("puzzle_flag", String(d["puzzle_flag"]))
		if d.has("lock_visual"):
			node.set("lock_visual", bool(d["lock_visual"]))
		if d.has("lock_offset"):
			node.set("lock_offset", d["lock_offset"])
		if d.has("lock_scale"):
			node.set("lock_scale", d["lock_scale"])
	if entry.has("extras"):
		var ex: Dictionary = entry["extras"]
		if ex.has("shape_offset"):
			node.set("shape_offset", ex["shape_offset"])
		if ex.has("interact_size"):
			node.set("interact_size", ex["interact_size"])
	add_child(node)
