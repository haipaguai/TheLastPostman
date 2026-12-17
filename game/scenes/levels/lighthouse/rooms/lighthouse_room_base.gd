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
			{"script": "door_tower_entrance_lighthouse.gd", "pos": Vector2(48, 280)},
			{"script": "door_lamp_room_lighthouse.gd", "pos": Vector2(612, 280), "target": "L2", "target_pos": Vector2(90, 300)},
		],
		"L2": [
			{"script": "item_painting_sun_lighthouse.gd", "pos": Vector2(200, 140)},
			{"script": "item_painting_wave_lighthouse.gd", "pos": Vector2(244, 140)},
			{"script": "item_painting_boat_lighthouse.gd", "pos": Vector2(288, 140)},
			{"script": "device_mirror_lighthouse.gd", "pos": Vector2(300, 280)},
			{"script": "item_duty_log_lighthouse.gd", "pos": Vector2(420, 262)},
			{"script": "item_telescope_lighthouse.gd", "pos": Vector2(560, 250)},
			{"script": "item_toolbox_lighthouse.gd", "pos": Vector2(500, 298)},
			{"script": "device_weight_lift_lighthouse.gd", "pos": Vector2(546, 306)},
			{"script": "door_top_deck_lighthouse.gd", "pos": Vector2(610, 240)},
			{"script": "door_lamp_room_lighthouse.gd", "pos": Vector2(40, 280), "target": "L1", "target_pos": Vector2(580, 300)},
		],
		"L3": [
			{"script": "container_top_mailbox_lighthouse.gd", "pos": Vector2(320, 240)},
			{"script": "door_top_deck_lighthouse.gd", "pos": Vector2(48, 280)},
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
		add_child(node)
