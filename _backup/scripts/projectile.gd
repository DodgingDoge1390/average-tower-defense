extends Node3D

@export var speed := 15.0
var target: Enemy
var damage := 1.0

func _process(delta: float) -> void:
	if not is_instance_valid(target) or target.dead:
		queue_free()
		return
	var to := (target.global_position + Vector3(0, 0.8, 0)) - global_position
	var step := speed * delta
	if to.length() <= step:
		target.take_damage(damage)
		queue_free()
	else:
		global_position += to.normalized() * step
