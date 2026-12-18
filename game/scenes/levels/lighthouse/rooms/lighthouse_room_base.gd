extends Node2D
## 灯塔楼层场景基类：L1/L2/L3 三个独立 .tscn 挂本脚本并设置 room_id。
## 当前处于「场景开发期」：全部谜题物件已暂时撤掉，各层只保留楼层通行交互（不叠贴图），
## 便于单独打磨背景与场景；谜题重构时往 _entries() 里重新挂回即可。
## 物件不存状态，状态只读写 GameState。

const _SCRIPT_DIR := "res://scenes/levels/lighthouse/"

@export var room_id: String = "L1"

static func _entries() -> Dictionary:
	return {
		# L1：只保留楼梯口交互（背景楼梯底部 x≈400 台阶前，hide_visual 不叠门贴图）→ L2
		"L1": [
			{"script": "door_lamp_room_lighthouse.gd", "pos": Vector2(400, 268), "target": "L2", "target_pos": Vector2(90, 300), "hide_visual": true},
		],
		# L2：只保留背景右侧木梯的交互（位置对齐背景梯子中段，hide_visual 不叠绳梯贴图）→ L3
		"L2": [
			{"script": "door_top_deck_lighthouse.gd", "pos": Vector2(536, 244), "hide_visual": true},
		],
		# L3：信箱已放回 (320,240) 并放大到 2 倍
		"L3": [
			{"script": "container_top_mailbox_lighthouse.gd", "pos": Vector2(320, 240), "scale": 2.0},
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
		if entry.has("scale"):
			var sc: float = float(entry["scale"])
			node.scale = Vector2(sc, sc)
		add_child(node)
