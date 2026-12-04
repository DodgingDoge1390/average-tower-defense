extends Node3D
class_name Tower

signal fired

@export var cost := 100
@export var damage := 5.0
@export var shots_per_second := 2.0      # = DPS / damage
@export var projectile_scene: PackedScene  # leave empty for instant hits

var active := false
var cooldown := 0.0
var targets: Array = []

@onready var area: Area3D = $RangeArea
@onready var muzzle: Marker3D = $Muzzle
@onready var ring: MeshInstance3D = $RangeRing

func _ready() -> void:
	var r: float = ($RangeArea/CollisionShape3D.shape as SphereShape3D).radius
	ring.scale = Vector3(r, 1, r)
	area.area_entered.connect(func(a): if a.get_parent() is Enemy: targets.append(a.get_parent()))
	area.area_exited.connect(func(a): targets.erase(a.get_parent()))

func activate() -> void:
	active = true
	ring.visible = false
	add_to_group("towers")

func show_ring(on: bool) -> void:
	ring.visible = on

func set_valid(ok: bool) -> void:
	var m := ring.material_override as StandardMaterial3D
	m.albedo_color = Color(0.2, 1, 0.2, 0.3) if ok else Color(1, 0.2, 0.2, 0.3)

func _process(delta: float) -> void:
	if not active:
		return
	cooldown -= delta
	var t := _best_target()
	if t == null:
		cooldown = max(cooldown, 0.0)
		return
	look_at(Vector3(t.global_position.x, global_position.y, t.global_position.z))
	var n := 0
	while cooldown <= 0.0 and n < 5:
		_fire(t)
		cooldown += 1.0 / shots_per_second
		n += 1

func _best_target() -> Enemy:
	var best: Enemy = null
	for e in targets:
		if is_instance_valid(e) and not e.dead and (best == null or e.progress > best.progress):
			best = e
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
