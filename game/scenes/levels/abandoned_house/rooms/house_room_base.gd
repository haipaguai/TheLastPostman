extends Node2D
## 住宅关单房间场景共享基类：A–G 七个独立房间各自挂本脚本，靠 room_key 决定物件清单与背景。
## 物件数据与旧版 abandoned_house.gd::_entries 逐字一致；物件脚本沿用原有交互契约。

@export var room_key: String = "A"

## 美术/交互调试开关（分支 art/house-no-puzzle 专用）：true = 隐藏住宅全部谜题物件，各房间只保留背景、门与可走动角色；
## 同时把门锁全部放开（不读 condition / enter_flag），可直接到达 A–G 任意房间。
## 回到正常玩法：把此常量改回 false，或切回 main 分支。
const ART_SANDBOX_HIDE_PUZZLES: bool = true
const DOOR_SCRIPT := "door_house_room.gd"

const HOUSE_DIR := "res://scenes/levels/abandoned_house/"
const DOOR_TEX_A := "res://assets/art/props/abandoned_house/door_room_a.png"
const DOOR_TEX_B := "res://assets/art/props/abandoned_house/door_room_b.png"
const DOOR_TEX_C := "res://assets/art/props/abandoned_house/door_room_c.png"
## 各房门 id → 门贴图（二层左/右、三层最里间各对应 a/b/c；出口、厨房、楼梯口复用 a 通用门）
const DOOR_TEX_BY_ID: Dictionary = {
	"door_room_2f_left": DOOR_TEX_A,
	"door_room_2f_left_out": DOOR_TEX_A,
	"door_room_2f_right": DOOR_TEX_B,
	"door_room_2f_right_out": DOOR_TEX_B,
	"door_room_3f": DOOR_TEX_C,
	"door_room_3f_out": DOOR_TEX_C,
}

const ENTRIES: Dictionary = {
	"A": [
		{"path": "door_house_room.gd", "pos": Vector2(32, 280), "id": "door_house_exit",
			"visual": {"offset": Vector2(0, -64), "scale": Vector2(1.12, 1.06)},
			"door": {"prompt_id": "door_house_exit", "condition": "letter_2_delivered",
				"locked_dialogue_id": "house_exit_locked", "locked_prompt_id": "door_house_exit_locked",
				"action": "goto_lighthouse"}},
		{"path": "door_house_room.gd", "pos": Vector2(128, 280), "id": "door_kitchen_house",
			"visual": {"offset": Vector2(0, -64), "scale": Vector2(1.12, 1.06)},
			"door": {"prompt_id": "door_kitchen_house", "target_room": "B", "target_position": Vector2(100, 300)}},
		{"path": "item_calendar_house.gd", "pos": Vector2(86, 140), "id": "item_calendar_house"},
		{"path": "item_photo_1_group_house.gd", "pos": Vector2(270, 250), "id": "item_photo_1_group_house"},
		{"path": "container_drawer_living_house.gd", "pos": Vector2(300, 270), "id": "container_drawer_living_house"},
		{"path": "container_photo_frame_house.gd", "pos": Vector2(380, 140), "id": "container_photo_frame_house"},
		{"path": "device_candle_house.gd", "pos": Vector2(440, 262), "id": "device_candle_house"},
		{"path": "container_desk_drawer_house.gd", "pos": Vector2(540, 268), "id": "container_desk_drawer_house"},
		{"path": "item_diary_house.gd", "pos": Vector2(528, 250), "id": "item_diary_house", "prio": 1},
		{"path": "door_house_room.gd", "pos": Vector2(612, 280), "id": "door_stairs_1f_up",
			"visual": {"offset": Vector2(0, -64), "scale": Vector2(1.12, 1.06)},
			"door": {"prompt_id": "door_stairs_1f_up", "target_room": "C", "target_position": Vector2(100, 300)}},
	],
	"B": [
		{"path": "door_house_room.gd", "pos": Vector2(40, 280), "id": "door_kitchen_back",
			"visual": {"offset": Vector2(0, -32), "scale": Vector2(1.12, 1.06)},
			"door": {"prompt_id": "door_kitchen_back", "target_room": "A", "target_position": Vector2(160, 300)}},
		{"path": "container_closet_kitchen_house.gd", "pos": Vector2(420, 260), "id": "container_closet_kitchen_house"},
		{"path": "door_passage_house.gd", "pos": Vector2(420, 260), "id": "door_passage_house"},
	],
	"C": [
		{"path": "door_house_room.gd", "pos": Vector2(40, 280), "id": "door_stairs_2f_down",
			"visual": {"offset": Vector2(0, -42), "scale": Vector2(1.12, 1.06)},
			"door": {"prompt_id": "door_stairs_2f_down", "target_room": "A", "target_position": Vector2(580, 300)}},
		{"path": "door_house_room.gd", "pos": Vector2(180, 255), "id": "door_room_2f_left", "prio": 1,
			"visual": {"offset": Vector2(0, -17), "scale": Vector2(1.12, 1.06)},
			"door": {"prompt_id": "door_room_2f_left", "target_room": "D", "target_position": Vector2(100, 300)}},
		{"path": "item_ornament_2f_left_house.gd", "pos": Vector2(180, 210), "id": "item_ornament_2f_left_house",
			"extras": {"shape_offset": Vector2(64, 70), "interact_size": Vector2(56, 80)}},
		{"path": "item_photo_2_portrait_house.gd", "pos": Vector2(320, 250), "id": "item_photo_2_portrait_house"},
		{"path": "door_house_room.gd", "pos": Vector2(460, 255), "id": "door_room_2f_right", "prio": 1,
			"visual": {"offset": Vector2(0, -17), "scale": Vector2(1.12, 1.06)},
			"door": {"prompt_id": "door_room_2f_right", "target_room": "E", "target_position": Vector2(100, 300)}},
		{"path": "item_ornament_2f_right_house.gd", "pos": Vector2(460, 210), "id": "item_ornament_2f_right_house",
			"extras": {"shape_offset": Vector2(64, 70), "interact_size": Vector2(56, 80)}},
		{"path": "door_house_room.gd", "pos": Vector2(612, 280), "id": "door_stairs_2f_up",
			"visual": {"offset": Vector2(0, -42), "scale": Vector2(1.12, 1.06)},
			"door": {"prompt_id": "door_stairs_2f_up", "target_room": "F", "target_position": Vector2(100, 300)}},
	],
	"D": [
		{"path": "door_house_room.gd", "pos": Vector2(40, 280), "id": "door_room_2f_left_out",
			"visual": {"offset": Vector2(0, -56), "scale": Vector2(1.12, 1.06)},
			"door": {"prompt_id": "door_room_2f_left_out", "target_room": "C", "target_position": Vector2(210, 300)}},
		{"path": "item_quilt_house.gd", "pos": Vector2(300, 250), "id": "item_quilt_house"},
	],
	"E": [
		{"path": "door_house_room.gd", "pos": Vector2(40, 280), "id": "door_room_2f_right_out",
			"visual": {"offset": Vector2(0, -30), "scale": Vector2(1.12, 1.06)},
			"door": {"prompt_id": "door_room_2f_right_out", "target_room": "C", "target_position": Vector2(480, 300)}},
		{"path": "item_pillow_house.gd", "pos": Vector2(300, 245), "id": "item_pillow_house"},
	],
	"F": [
		{"path": "door_house_room.gd", "pos": Vector2(40, 280), "id": "door_stairs_3f_down",
			"visual": {"offset": Vector2(0, -22), "scale": Vector2(1.12, 1.06)},
			"door": {"prompt_id": "door_stairs_3f_down", "target_room": "C", "target_position": Vector2(580, 300)}},
		{"path": "item_photo_3_sisters_house.gd", "pos": Vector2(140, 160), "id": "item_photo_3_sisters_house"},
		{"path": "door_house_room.gd", "pos": Vector2(480, 255), "id": "door_room_3f", "prio": 1,
			"visual": {"offset": Vector2(0, 3), "scale": Vector2(1.12, 1.06)},
			"door": {"prompt_id": "door_room_3f", "target_room": "G", "target_position": Vector2(100, 300),
				"enter_flag": "correct_room_found"}},
		{"path": "item_ornament_3f_house.gd", "pos": Vector2(480, 205), "id": "item_ornament_3f_house",
			"extras": {"shape_offset": Vector2(64, 70), "interact_size": Vector2(56, 80)}},
	],
	"G": [
		{"path": "door_house_room.gd", "pos": Vector2(40, 280), "id": "door_room_3f_out",
			"visual": {"offset": Vector2(0, -26), "scale": Vector2(1.12, 1.06)},
			"door": {"prompt_id": "door_room_3f_out", "target_room": "F", "target_position": Vector2(500, 300)}},
		{"path": "container_wooden_box_house.gd", "pos": Vector2(404, 246), "id": "container_wooden_box_house"},
	],
}


func _ready() -> void:
	_build_background()
	_spawn_entries()
	if room_key == "C" and not ART_SANDBOX_HIDE_PUZZLES:
		var marker := Marker2D.new()
		marker.name = "passage_exit_house"
		marker.position = Vector2(80, 290)
		add_child(marker)


func _build_background() -> void:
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
	if entry.has("extras"):
		var ex: Dictionary = entry["extras"]
		if ex.has("shape_offset"):
			node.set("shape_offset", ex["shape_offset"])
		if ex.has("interact_size"):
			node.set("interact_size", ex["interact_size"])
	add_child(node)
