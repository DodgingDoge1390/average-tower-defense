extends Node3D

@export var speed := 15.0 #units per sec
var target: Enemy #set by the tower when it fires
var damage := 1.0 #set by the tower

func _process(delta: float):
	# target is gone
	if not is_instance_valid(target) or target.dead:
		queue_free()
		return
	# arrow pointing from the projectile to the enemy, +0.6 on y aims at the body instead of the feet
	var to := (target.global_position + Vector3(0, 0.6, 0)) - global_position
	var step := speed * delta # how far it can move this frame
	# close enough to reach it this frame: hit
	if to.length() <= step:
		target.take_damage(damage)
		queue_free()
	# otherwise move toward the enemy
	else:
		global_position += to.normalized() * step
