extends Node3D

signal wave_started
signal tower_placed
signal tower_rejected
signal castle_hit
signal game_lost

@export var waves: Array[WaveData] = []
@export var hp_growth_after_last := 0.15   # extra HP per wave beyond your authored list
@export var path_clearance := 1.5
@export var tower_spacing := 1.5
@export var map_limits := Vector2(16, 10.4)

@onready var path: Path3D = $Path3D
@onready var camera: Camera3D = $Camera3D
var ghost: Tower
var wave_running := false

func _ready() -> void:
	Game.reset()
	Game.health_changed.connect(func(_v): castle_hit.emit())
	Game.game_over.connect(func(): game_lost.emit())
	for b in get_tree().get_nodes_in_group("tower_buttons"):
		b.picked.connect(begin_drag)

# ---------- Drag and drop ----------
func begin_drag(scene: PackedScene) -> void:
	if ghost:
		ghost.queue_free()
	var t := scene.instantiate() as Tower
	if Game.money < t.cost:
		t.free()
		tower_rejected.emit()
		return
	ghost = t
	add_child(ghost)
	ghost.show_ring(true)

func _process(_d: float) -> void:
	if ghost:
		var pos = mouse_to_ground()
		if pos != null:
			ghost.global_position = pos
			ghost.set_valid(can_place(pos))

func _input(event: InputEvent) -> void:
	if ghost and event is InputEventMouseButton \
			and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed:
		var pos = mouse_to_ground()
		if pos != null and can_place(pos) and Game.spend(ghost.cost):
			ghost.global_position = pos
			ghost.activate()
			tower_placed.emit()
		else:
			ghost.queue_free()
			tower_rejected.emit()
		ghost = null

func mouse_to_ground():
	var m := get_viewport().get_mouse_position()
	return Plane(Vector3.UP, 0.0).intersects_ray(
		camera.project_ray_origin(m), camera.project_ray_normal(m))

func can_place(pos: Vector3) -> bool:
	if abs(pos.x) > map_limits.x or abs(pos.z) > map_limits.y:
		return false
	var local := path.to_local(pos)
	if path.curve.get_closest_point(local).distance_to(local) < path_clearance:
		return false
	for t in get_tree().get_nodes_in_group("towers"):
		if t.global_position.distance_to(pos) < tower_spacing:
			return false
	return true

# ---------- Waves ----------
func start_wave() -> void:
	if wave_running:
		return
	if waves.is_empty():
		push_warning("Level has no waves set in the Inspector.")
		return
	wave_running = true
	Game.next_wave()
	wave_started.emit()
	var w := Game.wave
	var data: WaveData = waves[min(w, waves.size()) - 1]
	var hp := data.hp_mult + max(0, w - waves.size()) * hp_growth_after_last
	for g in data.groups:
		for i in g.count:
			var e: Enemy = g.enemy.instantiate()
			e.hp_mult = hp
			path.add_child(e)
			await get_tree().create_timer(g.delay).timeout
	while get_tree().get_nodes_in_group("enemies").size() > 0:
		await get_tree().create_timer(0.5).timeout
	wave_running = false
