extends Node3D
class_name ModelAnim

@export_group("Animations")
@export var loop_animation := "walk"  
@export var hurt_animation := "hit"  
@export var death_animation := "death"  
@export var attack_animation := "" 

@export_group("Tint")
@export var tint := Color(1, 1, 1, 0)

var player: AnimationPlayer
var _loop := ""
var _death := ""
var _warned := {}

func _ready() -> void:
	if tint.a > 0.0:
		_apply_tint(self)
	player = find_child("AnimationPlayer", true, false) as AnimationPlayer
	if player == null:
		return
	_loop = _find(loop_animation)
	_death = _find(death_animation)
	if _loop != "":
		player.get_animation(_loop).loop_mode = Animation.LOOP_LINEAR
		player.play(_loop)
	player.animation_finished.connect(_on_finished)

func on_hurt() -> void:
	_play_once(hurt_animation)

func on_died() -> void:
	_play_once(death_animation)

func on_attack() -> void:
	_play_once(attack_animation)

func _find(keyword: String) -> String:
	if player == null or keyword == "":
		return ""
	var k := keyword.to_lower()
	var names := player.get_animation_list()
	for a in names:  
		if String(a).to_lower().get_slice("|", String(a).count("|")) == k:
			return a
	for a in names:
		if String(a).to_lower().contains(k):
			return a
	if not _warned.has(keyword):
		_warned[keyword] = true
		var who: String = owner.scene_file_path.get_file() if owner else str(get_path())
		push_warning("%s: no animation matching '%s'. This model has: %s" % [who, keyword, names])
	return ""

func _play_once(keyword: String) -> void:
	var n := _find(keyword)
	if n == "" or n == _loop:
		return
	if player.current_animation == n and player.is_playing():
		return  
	if player.current_animation == _death and _death != "":
		return 
	player.get_animation(n).loop_mode = Animation.LOOP_NONE
	player.play(n)

func _on_finished(n: StringName) -> void:
	if n == _death:
		return
	if _loop != "":
		player.play(_loop)

func _apply_tint(n: Node) -> void:
	if n is MeshInstance3D:
		var m := StandardMaterial3D.new()
		m.albedo_color = tint
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		(n as MeshInstance3D).material_overlay = m
	for c in n.get_children():
		_apply_tint(c)
