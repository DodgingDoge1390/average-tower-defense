extends Node3D
class_name Tower


signal fired

@export var cost := 100
@export var damage := 5.0
@export var shots_per_second := 2.0    
@export var projectile_scene: PackedScene    

var active := false
var cooldown := 0.0
var targets: Array = []

@onready var area: Area3D = $RangeArea
@onready var muzzle: Marker3D = $Muzzle
@onready var ring: MeshInstance3D = $RangeRing

func _ready() -> void:
	var shape := $RangeArea/CollisionShape3D.shape as SphereShape3D
	if shape:
		ring.scale = Vector3(shape.radius, 1, shape.radius)
	ring.visible = false
	area.area_entered.connect(_on_area_entered)
	area.area_exited.connect(_on_area_exited)

func _on_area_entered(a: Area3D) -> void:
	if a.get_parent() is Enemy:
		targets.append(a.get_parent())

func _on_area_exited(a: Area3D) -> void:
	targets.erase(a.get_parent())

func activate() -> void:
	active = true
	ring.visible = false
	add_to_group("towers")

func show_ring(on: bool) -> void:
	ring.visible = on

func set_valid(ok: bool) -> void:
	var m := ring.get_surface_override_material(0) as StandardMaterial3D
	if m:
		m.albedo_color = Color(0.2, 1, 0.2, 0.3) if ok else Color(1, 0.2, 0.2, 0.3)

func _process(delta: float) -> void:
	if not active:
		return
	cooldown -= delta
	var t := _best_target()
	if t == null:
		cooldown = maxf(cooldown, 0.0)
		return
	var flat := Vector3(t.global_position.x, global_position.y, t.global_position.z)
	if flat.distance_to(global_position) > 0.05:
		look_at(flat, Vector3.UP)
	var n := 0
	while cooldown <= 0.0 and n < 5:
		_fire(t)
		cooldown += 1.0 / shots_per_second
		n += 1

func _best_target() -> Enemy:
	var best: Enemy = null
	var alive: Array = []
	for e in targets:
		if not is_instance_valid(e):
			continue
		alive.append(e)
		if not e.dead and (best == null or e.progress > best.progress):
			best = e
	targets = alive
	return best

func _fire(t: Enemy) -> void:
	fired.emit()
	if projectile_scene:
		var p = projectile_scene.instantiate()
		p.target = t
		p.damage = damage
		get_parent().add_child(p)
		p.global_position = muzzle.global_position
	else:
		t.take_damage(damage)
