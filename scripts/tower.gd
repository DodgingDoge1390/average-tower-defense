extends Node3D
class_name Tower

signal fired # for attack anim

@export var cost := 100
@export var damage := 5.0
@export var shots_per_second := 2.0    
@export var projectile_scene: PackedScene    

var active := false   #false while its a ghost
var cooldown := 0.0  #time until next shot
var targets: Array = []  #enemies in range 

@onready var area: Area3D = $RangeArea   #detect enemies in range
@onready var muzzle: Marker3D = $Muzzle   #where projectiles spawn
@onready var ring: MeshInstance3D = $RangeRing  #range circle

func _ready():
	#size of ring to match range sphere
	var shape := $RangeArea/CollisionShape3D.shape as SphereShape3D
	if shape:
		ring.scale = Vector3(shape.radius, 1, shape.radius)
	ring.visible = false
	#track enemies entering and leaving the range
	area.area_entered.connect(_on_area_entered)
	area.area_exited.connect(_on_area_exited)

# an enmies hitbox entered the range; the eneemy is its parent
func _on_area_entered(a: Area3D):
	if a.get_parent() is Enemy:
		targets.append(a.get_parent())

#left range stop tracking
func _on_area_exited(a: Area3D):
	targets.erase(a.get_parent())

#called by level once toweer has been placed and paid for
func activate():
	active = true
	ring.visible = false
	add_to_group("towers")

func show_ring(on: bool):
	ring.visible = on

#sets the color of the ring to green if good if not then red
func set_valid(ok: bool):
	var m := ring.get_surface_override_material(0) as StandardMaterial3D
	if m:
		m.albedo_color = Color(0.2, 1, 0.2, 0.3) if ok else Color(1, 0.2, 0.2, 0.3)

func _process(delta: float):
	if not active: #ghosts cant shoot
		return
	cooldown -= delta
	var t := _best_target()
	# nobody to shoot: don't let cooldown go negative and "save up" shots
	if t == null:
		cooldown = maxf(cooldown, 0.0)
		return
	# turn to face the enemy (only turns left and right since there is no point of going up or down)
	var flat := Vector3(t.global_position.x, global_position.y, t.global_position.z)
	if flat.distance_to(global_position) > 0.05:
		look_at(flat, Vector3.UP)
	# fire as many shots as are due this frame
	var n := 0
	while cooldown <= 0.0 and n < 5:
		_fire(t)
		cooldown += 1.0 / shots_per_second
		n += 1
	
# pick the enemy furthest along the path
func _best_target() -> Enemy:
	var best: Enemy = null
	var alive: Array = []
	for e in targets:
		if not is_instance_valid(e):
			continue #drops the enemy not in range
		alive.append(e)
		if not e.dead and (best == null or e.progress > best.progress):
			best = e
	targets = alive #clean droppeed enemies out of list
	return best


func _fire(t: Enemy):
	fired.emit()
	#tower spawn a projectile aimed at the target
	if projectile_scene:
		var p = projectile_scene.instantiate()
		p.target = t
		p.damage = damage
		get_parent().add_child(p) # add to the level, not the tower
		p.global_position = muzzle.global_position
	# no projectile hit instantly
	else:
		t.take_damage(damage)
