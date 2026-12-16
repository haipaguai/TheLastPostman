extends Node2D

func _ready() -> void:
	LevelManager.goto.call_deferred("old_post_office")
