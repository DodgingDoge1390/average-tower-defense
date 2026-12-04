extends Control

@export var grass_level: PackedScene
@export var volcano_level: PackedScene

func play_grass() -> void:
	get_tree().change_scene_to_packed(grass_level)

func play_volcano() -> void:
	get_tree().change_scene_to_packed(volcano_level)

func quit_game() -> void:
	get_tree().quit()
