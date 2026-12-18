extends Node2D
## 灯塔楼层场景基类：L1/L2/L3 三个独立 .tscn 挂本脚本并设置 room_id。
## _ready 按旧 lighthouse.gd._build_rooms() 的完整定义构造本层全部谜题物件；
## 物件不存状态，状态只读写 GameState。坐标与旧版一一对应。

const _SCRIPT_DIR := "res://scenes/levels/lighthouse/"

@export var room_id: String = "L1"

static func _entries() -> Dictionary:
	return {
		"L1": [
			{"script": "device_oil_lamp_lighthouse.gd", "pos": Vector2(100, 200)},
			{"script": "device_power_box_lighthouse.gd", "pos": Vector2(240, 240)},
			{"script": "container_drawer_lighthouse.gd", "pos": Vector2(470, 272)},
			{"script": "item_notice_lighthouse.gd", "pos": Vector2(560, 170)},
			# L1→L2 楼梯口：交互点放在背景楼梯底部（x≈400 台阶前），hide_visual 不叠门贴图；
			# 原 (48,280) 塔门与 (612,280) 楼梯门贴图与背景不符，已撤掉
			{"script": "door_lamp_room_lighthouse.gd", "pos": Vector2(400, 268), "target": "L2", "target_pos": Vector2(90, 300), "hide_visual": true},
		],
		"L2": [
			# 原 (200/244/288,140) 三幅墙上小画与背景自带的相框不符，已撤掉
			{"script": "device_mirror_lighthouse.gd", "pos": Vector2(300, 280)},
			{"script": "item_duty_log_lighthouse.gd", "pos": Vector2(420, 262)},
			{"script": "item_telescope_lighthouse.gd", "pos": Vector2(560, 250)},
			{"script": "item_toolbox_lighthouse.gd", "pos": Vector2(500, 298)},
			{"script": "device_weight_lift_lighthouse.gd", "pos": Vector2(546, 306)},
			{"script": "door_top_deck_lighthouse.gd", "pos": Vector2(610, 240)},
			{"script": "door_lamp_room_lighthouse.gd", "pos": Vector2(40, 280), "target": "L1", "target_pos": Vector2(580, 300)},
		],
		"L3": [
			# 原 (48,280) 的 door_top_deck 梯子与背景左下自带的梯子开口重叠，已撤掉
			{"script": "container_top_mailbox_lighthouse.gd", "pos": Vector2(320, 240)},
		],
	}


func _ready() -> void:
	_build()


func _build() -> void:
	var entries: Array = _entries().get(room_id, [])
	for entry in entries:
		var script = load(_SCRIPT_DIR + String(entry["script"]))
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
		add_child(node)
