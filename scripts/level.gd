extends Node3D


signal wave_started
signal tower_placed
signal tower_rejected
signal castle_hit
signal game_lost
signal game_won

@export var starting_money := 400
@export var castle_health := 100
@export var waves: Array[WaveData] = []
@export var difficulty_hp_mult := 1.0         
@export var hp_growth_after_last := 0.15    
@export var final_wave := 30
@export var path_clearance := 1.5            
@export var tower_spacing := 1.5               
@export var map_limits := Vector2(16, 10.4)    
@export_file("*.tscn") var menu_scene := "res://scenes/main_menu.tscn"

@onready var path: Path3D = $Path3D
@onready var camera: Camera3D = $Camera3D
var ghost: Tower
var wave_running := false
var wave_token := 0   # changes when a wave is skipped, so the old one stops spawning
var over := false

func _ready() -> void:
	get_tree().paused = false
	Game.reset(starting_money, castle_health)
	Game.castle_damaged.connect(_on_castle_damaged)
	Game.game_over.connect(_on_game_over)
	for b in get_tree().get_nodes_in_group("tower_buttons"):
		b.picked.connect(begin_drag)
	# Move the castle to the end of the path you drew
	var castle := get_node_or_null("Castle") as Node3D
	if castle and _has_path():
		castle.global_position = path.to_global(
			path.curve.get_point_position(path.curve.point_count - 1))

func _exit_tree() -> void:
	# Game is an autoload, so drop our connections when the level closes
	if Game.castle_damaged.is_connected(_on_castle_damaged):
		Game.castle_damaged.disconnect(_on_castle_damaged)
	if Game.game_over.is_connected(_on_game_over):
		Game.game_over.disconnect(_on_game_over)

func _on_castle_damaged() -> void:
	castle_hit.emit()

func _on_game_over() -> void:
	over = true
	_cancel_ghost()
	game_lost.emit()
	get_tree().paused = true

func go_to_menu() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file(menu_scene)

func _has_path() -> bool:
	return path.curve != null and path.curve.point_count >= 2


func begin_drag(scene: PackedScene) -> void:
	if scene == null or over:
		return
	_cancel_ghost()
	var t := scene.instantiate() as Tower
	if Game.money < t.cost:
		t.free()
		tower_rejected.emit()
		return
	ghost = t
	add_child(ghost)
	ghost.show_ring(true)
	ghost.set_valid(false)
	var pos = mouse_to_ground(get_viewport().get_mouse_position())
	ghost.global_position = pos if pos != null else Vector3(0, -50, 0)

func _cancel_ghost() -> void:
	if ghost:
		ghost.queue_free()
		ghost = null

func _process(_d: float) -> void:
	if ghost:
		var pos = mouse_to_ground(get_viewport().get_mouse_position())
		if pos != null:
			ghost.global_position = pos
			ghost.set_valid(can_place(pos))

func _input(event: InputEvent) -> void:
	if ghost == null:
		return
	if (event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE) \
			or (event is InputEventMouseButton and event.pressed \
			and event.button_index == MOUSE_BUTTON_RIGHT):
		_cancel_ghost()
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT \
			and not event.pressed:
		if get_viewport().gui_get_hovered_control() != null:
			return  
		try_place(event.position)

func try_place(screen_pos: Vector2) -> bool:
	if ghost == null:
		return false
	var pos = mouse_to_ground(screen_pos)
	if pos != null and can_place(pos) and Game.spend(ghost.cost):
		ghost.global_position = pos
		ghost.activate()
		ghost = null
		tower_placed.emit()
		return true
	tower_rejected.emit()
	return false

func mouse_to_ground(screen_pos: Vector2):
	return Plane(Vector3.UP, 0.0).intersects_ray(
		camera.project_ray_origin(screen_pos), camera.project_ray_normal(screen_pos))

func can_place(pos: Vector3) -> bool:
	if abs(pos.x) > map_limits.x or abs(pos.z) > map_limits.y:
		return false
	if _has_path():
		var local := path.to_local(pos)
		if path.curve.get_closest_point(local).distance_to(local) < path_clearance:
			return false
	for t in get_tree().get_nodes_in_group("towers"):
		if t.global_position.distance_to(pos) < tower_spacing:
			return false
	return true

func start_wave() -> void:
	if wave_running or over:
		return
	if waves.is_empty():
		push_warning("This level has no waves. Add some in the Inspector (Waves).")
		return
	if not _has_path():
		push_warning("Path3D needs at least 2 points. Draw the path first.")
		return
	wave_running = true
	wave_token += 1
	var my_token := wave_token
	Game.next_wave()
	wave_started.emit()
	var w: int = Game.wave
	var data: WaveData = waves[mini(w, waves.size()) - 1]
	var hp: float = (data.hp_mult + maxi(0, w - waves.size()) * hp_growth_after_last) \
			* difficulty_hp_mult
	for g in data.groups:
		if g == null or g.enemy == null:
			continue
		for i in g.count:
			if over or not is_inside_tree() or my_token != wave_token:
				return
			var e: Enemy = g.enemy.instantiate()
			e.hp_mult = hp
			path.add_child(e)
			await get_tree().create_timer(g.delay, false).timeout
	while is_inside_tree() and get_tree().get_nodes_in_group("enemies").size() > 0:
		await get_tree().create_timer(0.5, false).timeout
		if my_token != wave_token:
			return
	if not is_inside_tree() or my_token != wave_token:
		return
	wave_running = false
	if w >= final_wave and not over:
		over = true
		game_won.emit()
		get_tree().paused = true

func skip_wave() -> void:
	if over:
		return
	if wave_running:
		wave_token += 1
		wave_running = false
	elif Game.wave < final_wave - 1:
		Game.next_wave()
	for e in get_tree().get_nodes_in_group("enemies"):
		e.remove_from_group("enemies")
		e.queue_free()
