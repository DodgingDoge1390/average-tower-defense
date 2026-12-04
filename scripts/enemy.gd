extends PathFollow3D
class_name Enemy


signal hurt 
signal died 

@export var max_health := 10.0
@export var speed := 1.5  
@export var reward := 5       
@export var death_delay := 1.0  

var hp_mult := 1.0
var health := 0.0
var dead := false

func _ready() -> void:
	health = max_health * hp_mult
	loop = false
	add_to_group("enemies")

func _process(delta: float) -> void:
	if dead:
		return
	progress += speed * delta
	if progress_ratio >= 1.0:
		dead = true
		remove_from_group("enemies")
		Game.damage_castle(ceili(health))
		queue_free()

func take_damage(amount: float) -> void:
	if dead:
		return
	health -= amount
	if health > 0.0:
		hurt.emit()
		return
	dead = true
	remove_from_group("enemies")
	Game.add_money(reward)
	died.emit()
	await get_tree().create_timer(death_delay).timeout
	queue_free()
