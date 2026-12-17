extends Node

const LEVELS: Dictionary = {
	"old_post_office": "res://scenes/levels/old_post_office/old_post_office.tscn",
	"forest": "res://scenes/levels/forest/forest.tscn",
	"abandoned_house": "res://scenes/levels/abandoned_house/abandoned_house.tscn",
	"lighthouse": "res://scenes/levels/lighthouse/lighthouse.tscn",
}

var elapsed_time: float = 0.0
var timer_paused: bool = false


func _ready() -> void:
	set_process(false)


func goto(level_key: String) -> void:
	if not LEVELS.has(level_key):
		push_error("LevelManager: 未知关卡 key '%s'" % level_key)
		return
	elapsed_time = 0.0
	timer_paused = false
	set_process(true)
	get_tree().change_scene_to_file(LEVELS[level_key])


func _process(delta: float) -> void:
	if timer_paused:
		return
	elapsed_time += delta


func set_timer_paused(p: bool) -> void:
	timer_paused = p


func compute_rating(hidden_keys: Array, hidden_total: int, t_a: float, t_b: float) -> String:
	# hidden_total == 0 时表示隐藏点尚未接入（森林关切片）：只按用时判 A/B/C
	if hidden_total == 0:
		if elapsed_time <= t_a:
			return "A"
		if elapsed_time <= t_b:
			return "B"
		return "C"

	var hits: int = 0
	for key in hidden_keys:
		if GameState.hidden_found.has(key):
			hits += 1

	var ratio: float = 0.0
	if hidden_total > 0:
		ratio = float(hits) / float(hidden_total)

	if ratio == 1.0 and elapsed_time <= t_a:
		return "A"
	if ratio >= 0.5 and elapsed_time <= t_b:
		return "B"
	return "C"
