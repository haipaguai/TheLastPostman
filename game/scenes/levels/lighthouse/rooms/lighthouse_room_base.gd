extends Node2D
## 灯塔楼层场景基类：L1/L2/L3 三个独立 .tscn 挂本脚本并设置 room_id。
## 重构稿 v1：每层按 _entries() 挂回全部交互物（不存状态，状态只读写 GameState）。
## v2 追加：删去 L2→L1 / L3→L2 两处下行梯（全程单向向上：L1 → L2 → L3）；
##   L1 加窗边隐藏点 item_window_lighthouse；L2 加灯油罐标志物 item_oil_can_lighthouse。
## entry 字段：
##   script        交互脚本文件名（本目录）
##   pos           场景坐标（节点中心）
##   target / target_pos / hide_visual / scale   透传给局部变量
##   prio          → interact_priority（热区重叠时大者优先）
##   props         任意导出属性字典（如 visual_texture / visual_offset / interact_size / shape_offset）
## 热区重叠用 prio 分层：同层物件 prio 自左向右递增，站位窗口 = [本物件热区左沿, 右侧更高 prio 热区左沿)
## （玩家 InteractArea 覆盖 [px-84, px] × [216, 300]，故每个墙面热区底部都要探到 y≥216）。

const _SCRIPT_DIR := "res://scenes/levels/lighthouse/"

@export var room_id: String = "L1"


static func _entries() -> Dictionary:
	return {
		# ── L1 一层（值班间 / 门厅）──
		# 站位窗口（玩家 px）：布告板 [24,77) / 通知 [77,126) / 抽屉 [126,168) / 窗边(隐藏点) [168,244) /
		#                     值班小间 [244,368) / 楼梯口 [368,516) / 海图 [555,612)
		"L1": [
			{"script": "item_corkboard_lighthouse.gd", "pos": Vector2(60, 172), "prio": 1},
			{"script": "item_notice_lighthouse.gd", "pos": Vector2(101, 143), "prio": 2},
			{"script": "container_drawer_lighthouse.gd", "pos": Vector2(110, 252), "prio": 3},
			# 背景中左的窗（望得见海和远处的灯）：v2 隐藏点 lighthouse_window，热区 (30,110) 下探到窗台
			{"script": "item_window_lighthouse.gd", "pos": Vector2(183, 145), "prio": 4},
			{"script": "container_closet_lighthouse.gd", "pos": Vector2(307, 182), "prio": 5},
			# 背景右侧木楼梯底部：hide_visual 不叠门贴图 → L2（v2：火柴+灯油没带齐只给提示，不切房间）
			{"script": "door_lamp_room_lighthouse.gd", "pos": Vector2(400, 268), "prio": 6, "target": "L2", "target_pos": Vector2(90, 300), "hide_visual": true},
			{"script": "item_map_lighthouse.gd", "pos": Vector2(591, 155), "prio": 1, "props": {"visual_offset": Vector2(4.5, 0.5)}},
		],
		# ── L2 灯室 ──
		# 站位窗口（玩家 px）：画①海 [208,254) / 画②船 [254,294) / 画③岸 [294,323) / 灯座透镜 [323,390) /
		#                     值班日志 [390,436) / 灯油罐 [436,504) / 上塔顶木梯(残局门禁) [504,616)
		#（v2：删去左侧 (100,284) 的 L2→L1 下行梯；全程单向向上）
		"L2": [
			{"script": "item_painting_sea_lighthouse.gd", "pos": Vector2(223, 209), "prio": 1},
			{"script": "item_painting_boat_lighthouse.gd", "pos": Vector2(269, 206), "prio": 2},
			{"script": "item_painting_shore_lighthouse.gd", "pos": Vector2(309, 217), "prio": 3},
			{"script": "device_lighthouse_lamp.gd", "pos": Vector2(322, 158), "prio": 4},
			{"script": "item_duty_log_lighthouse.gd", "pos": Vector2(416, 262), "prio": 5},
			# 值班日志旁的空灯油罐（标志物，美术落点：金属桶前/黄木桶左侧地板，罐底贴地）：
			# 热区偏右 (26,44)+offset(5,0) → x∈[436,462]，不抢日志的站位窗口 [390,436)
			{"script": "item_oil_can_lighthouse.gd", "pos": Vector2(444, 270), "prio": 6,
				"props": {"interact_size": Vector2(26, 44), "shape_offset": Vector2(5, 0)}},
			# 背景右侧木梯中段：hide_visual 不叠绳梯贴图；v2 起未解残局不开门 → 残局解开且拿到信后 → L3
			{"script": "door_top_deck_lighthouse.gd", "pos": Vector2(536, 244), "prio": 7, "hide_visual": true},
		],
		# ── L3 塔顶平台 ──
		# 站位窗口：信箱 [256,468) / 旗杆 [522,616)（v2：删去左侧 (140,286) 的 L3→L2 下行舱口，塔顶为终局段）
		"L3": [
			{"script": "container_top_mailbox_lighthouse.gd", "pos": Vector2(320, 240), "prio": 1, "scale": 2.0},
			{"script": "item_flag_lighthouse.gd", "pos": Vector2(562, 165), "prio": 1},
		],
	}


func _ready() -> void:
	_build()


func _build() -> void:
	var entries: Array = _entries().get(room_id, [])
	for entry in entries:
		var script: Script = load(_SCRIPT_DIR + String(entry["script"]))
		if script == null:
			push_warning("Lighthouse room: 脚本加载失败 %s" % entry["script"])
			continue
		var node: Node2D = script.new()
		node.position = entry["pos"]
		if entry.has("target"):
			node.set("target_room", String(entry["target"]))
			node.set("target_position", entry["target_pos"])
		if entry.has("hide_visual"):
			node.set("hide_visual", bool(entry["hide_visual"]))
		if entry.has("scale"):
			var sc: float = float(entry["scale"])
			node.scale = Vector2(sc, sc)
		if entry.has("prio"):
			node.set("interact_priority", int(entry["prio"]))
		if entry.has("props"):
			var props: Dictionary = entry["props"]
			for key in props:
				node.set(key, props[key])
		add_child(node)