extends Interactable
## item_family_photo_office：公示板上的战乱时期全家福（黑白老照片）。
## 靠近后可交互；交互后由序章控制器放大展示照片（可重复观看，不改变任何解谜状态）。
## 节点原点放在玩家可触及的高度 (515,232)，Visual 子节点向上偏移贴到公示板上。

func _ready() -> void:
	if object_id.is_empty():
		object_id = "item_family_photo_office"
	if interact_type.is_empty():
		interact_type = "item"
	add_to_group("interactables")
	collision_layer = 2
	collision_mask = 0
	monitoring = false
	monitorable = true


func get_prompt() -> String:
	return StoryDB.get_prompt("item_family_photo_office")


func can_interact() -> bool:
	return true


func _do_interact() -> void:
	# 由 old_post_office.gd 拦截并打开 PhotoViewer 放大展示
	dialogue_requested.emit("photo:family_photo")