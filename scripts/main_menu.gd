extends Control

@export var grass_level: PackedScene
@export var volcano_level: PackedScene

#Swaps to grass level
func play_grass():
	get_tree().change_scene_to_packed(grass_level)

#Swaps to volcano level
func play_volcano():
	get_tree().change_scene_to_packed(volcano_level)

#closes the game
func quit_game():
	get_tree().quit()
