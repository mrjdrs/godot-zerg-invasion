extends Node


func _ready() -> void:
	if GameState.joined_army:
		get_tree().change_scene_to_file("res://scenes/hub/barracks.tscn")
	else:
		get_tree().change_scene_to_file("res://scenes/story/prologue.tscn")
