extends CharacterBody2D

@export var speed: float = 120.0
@export var min_x: float = 24.0
@export var max_x: float = 616.0
@export var input_enabled: bool = true

signal prompt_changed(text: String)

@onready var interact_area: Area2D = $InteractArea

var _current_target: Area2D = null
var _initial_y: float = 0.0


func _ready() -> void:
	_initial_y = position.y


func _physics_process(delta: float) -> void:
	if input_enabled:
		var axis: float = Input.get_axis("move_left", "move_right")
		velocity.x = axis * speed
	else:
		velocity.x = 0.0

	move_and_slide()

	position.x = clamp(position.x, min_x, max_x)
	position.y = _initial_y

	if input_enabled:
		_update_target()
	else:
		_clear_target()


func _update_target() -> void:
	var best: Area2D = null
	var best_dist: float = INF
	for area in interact_area.get_overlapping_areas():
		if not _is_valid_target(area):
			continue
		var dist: float = global_position.distance_squared_to(area.global_position)
		if dist < best_dist:
			best_dist = dist
			best = area

	if best != _current_target:
		_current_target = best
		if _current_target != null and is_instance_valid(_current_target):
			prompt_changed.emit(_current_target.get_prompt())
		else:
			prompt_changed.emit("")


func _clear_target() -> void:
	if _current_target != null:
		_current_target = null
		prompt_changed.emit("")


func _is_valid_target(area) -> bool:
	if area == null or not area.is_inside_tree():
		return false
	if not (area is Area2D):
		return false
	if not area.visible:
		return false
	if area.get("monitorable") != true:
		return false
	if not area.has_method("interact") or not area.has_method("get_prompt"):
		return false
	if area.has_method("can_interact") and not area.can_interact():
		return false
	return true


func _unhandled_input(event: InputEvent) -> void:
	if not input_enabled:
		return
	if not event.is_action_pressed("interact"):
		return
	if _current_target == null or not is_instance_valid(_current_target):
		return
	if not _is_valid_target(_current_target):
		return
	_current_target.interact()
	get_viewport().set_input_as_handled()


func set_input_enabled(b: bool) -> void:
	input_enabled = b
	if not b:
		velocity.x = 0.0
		_clear_target()
