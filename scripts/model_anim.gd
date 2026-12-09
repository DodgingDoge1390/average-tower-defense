extends Node3D
class_name ModelAnim

#for the animations
@export_group("Animations")
@export var loop_animation := "walk"  #plays nonstop
@export var hurt_animation := "hit"   
@export var death_animation := "death"  
@export var attack_animation := "" 

#color laid oveer the model
@export_group("Tint")
@export var tint := Color(1, 1, 1, 0)

var player: AnimationPlayer  #the model's animation player
var _loop := ""  #real name of loop animation
var _death := ""  #real name of death animation
var _warned := {}

func _ready():
	# only tint if alpha is above zero
	if tint.a > 0.0:
		_apply_tint(self)
	#seearch all children for AnimationPlayer the model comes with
	player = find_child("AnimationPlayer", true, false) as AnimationPlayer
	if player == null:
		return
	#turn keywords into the model's real animation names
	_loop = _find(loop_animation)
	_death = _find(death_animation)
	#make the loop animation repeat over and over
	if _loop != "":
		player.get_animation(_loop).loop_mode = Animation.LOOP_LINEAR
		player.play(_loop)
	# know when a one-time animtion ends so we can go back to the loop
	player.animation_finished.connect(_on_finished)

#plays each of these animations once
func on_hurt():
	_play_once(hurt_animation)

func on_died():
	_play_once(death_animation)

func on_attack():
	_play_once(attack_animation)

#finds the animation name
func _find(keyword: String) -> String:
	if player == null or keyword == "":
		return ""
	var k := keyword.to_lower() #ignores uppercase
	var names := player.get_animation_list()
	#tries to find it after the last |
	for a in names:  
		if String(a).to_lower().get_slice("|", String(a).count("|")) == k:
			return a
	#any word that contains the keyword
	for a in names:
		if String(a).to_lower().contains(k):
			return a
	#sends a warning that it couldn't find the animation
	if not _warned.has(keyword):
		_warned[keyword] = true
		#name the scene file if possible
		var who: String = owner.scene_file_path.get_file() if owner else str(get_path())
		push_warning("%s: no animation matching '%s'. This model has: %s" % [who, keyword, names])
	return ""

#play the animation once
func _play_once(keyword: String):
	var n := _find(keyword)
	if n == "" or n == _loop:
		return #not found
	if player.current_animation == n and player.is_playing():
		return   #already playing
	if player.current_animation == _death and _death != "":
		return  #dead
	player.get_animation(n).loop_mode = Animation.LOOP_NONE
	player.play(n)

#one time animation finished
func _on_finished(n: StringName):
	if n == _death:
		return #stay on the last frame of death
	#back to normal (walk)
	if _loop != "":
		player.play(_loop)

#put a see-through colored layer on every meesh in the model
func _apply_tint(n: Node):
	if n is MeshInstance3D:
		var m := StandardMaterial3D.new()
		m.albedo_color = tint
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		(n as MeshInstance3D).material_overlay = m
	#do the same for every child
	for c in n.get_children():
		_apply_tint(c)
