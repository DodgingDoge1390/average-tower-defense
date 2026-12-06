extends Control

@export var grass_level: PackedScene
@export var volcano_level: PackedScene

func play_grass():
	get_tree().change_scene_to_packed(grass_level)

func play_volcano():
	get_tree().change_scene_to_packed(volcano_level)

func quit_game():
	get_tree().quit()
