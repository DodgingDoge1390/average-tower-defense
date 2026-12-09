extends PathFollow3D
class_name Enemy

#signals for when enemy gets hit and dies
signal hurt 
signal died 

#export variables that can be changed in each enemy mode
@export var max_health := 10.0
@export var speed := 2.5 
@export var reward := 5       
@export var death_delay := 1.0  

#variables for enemy health, the multipler, and when they die
var hp_mult := 1.0
var health := 0.0
var dead := false

func _ready():
	#health gets increased each round through the health_mulp
	health = max_health * hp_mult
	#don't loop back to the start when the end of the path is reached
	loop = false
	#join the "enemies" grou so towers can find it
	add_to_group("enemies")

func _process(delta: float):
	#if the enemy is dead/ stops the enemy from moving
	if dead:
		return
	#move along the Path3D
	progress += speed * delta
	#reached end of the path
	if progress_ratio >= 1.0:
		dead = true
		#leave the group so towers will stop targeting it
		remove_from_group("enemies")
		#the castle takes damage equal to the enemy's remaing health, rounded up
		Game.damage_castle(ceili(health))
		queue_free()

func take_damage(amount: float):
	#if the enemy is dead/stops the enemy from getting hit
	if dead:
		return
	health -= amount
	#if still alive/ send the hurt signal
	if health > 0.0:
		hurt.emit()
		return
	#health hit = 0/ enemy dies
	dead = true
	remove_from_group("enemies")
	#gives the player their reward
	Game.add_money(reward)
	#sends signal to play death sound
	died.emit()
	#wait for the death_delay, then delete the enemy
	await get_tree().create_timer(death_delay).timeout
	queue_free()
