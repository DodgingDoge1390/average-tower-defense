extends Node3D

#signals for wave started, whether a tower can be placed or not, and game won or lost
signal wave_started
signal tower_placed
signal tower_rejected
signal castle_hit
signal game_lost
signal game_won

#editable seettings in the inspector for level
@export var starting_money := 400
@export var castle_health := 100
@export var waves: Array[WaveData] = [] #array of waves for this level, there are 30, can be manually adjusted through the inspector
@export var difficulty_hp_mult := 1.0        #scales all enemy health
@export var hp_growth_after_last := 0.15    #extra hp per wave past the waves lists
@export var final_wave := 30 # final wave
@export var path_clearance := 1.5             #minimum distance from the path (tower placement)
@export var tower_spacing := 1.5               #minimum distance between towers (tower placement)
@export var map_limits := Vector2(16, 10.4)     #how far out towers can go (tower placement)
@export_file("*.tscn") var menu_scene := "res://scenes/main_menu.tscn"

@onready var path: Path3D = $Path3D 
@onready var camera: Camera3D = $Camera3D
var ghost: Tower  #ghost is for the tower being dragged, not placed 
var wave_running := false
var wave_token := 0    #lets old waves know they were skipped
var over := false  #true once won or lost

func _ready():
	get_tree().paused = false  #unpause in case we can from a paused screen
	Game.reset(starting_money, castle_health)  #reset money,health, wave
	#listens for casstle hit or gameover
	Game.castle_damaged.connect(_on_castle_damaged)
	Game.game_over.connect(_on_game_over)
	#shop buttons start a tower drag
	for b in get_tree().get_nodes_in_group("tower_buttons"):
		b.picked.connect(begin_drag)
	# put thee castlee at the end of the path
	var castle := get_node_or_null("Castle") as Node3D
	if castle and _has_path():
		castle.global_position = path.to_global(
			path.curve.get_point_position(path.curve.point_count - 1))

#disconnect from the autoload when leaving the level
func _exit_tree():
	if Game.castle_damaged.is_connected(_on_castle_damaged):
		Game.castle_damaged.disconnect(_on_castle_damaged)
	if Game.game_over.is_connected(_on_game_over):
		Game.game_over.disconnect(_on_game_over)

#pass caastle hits to thee UI
func _on_castle_damaged():
	castle_hit.emit()

#castle health hit 0
func _on_game_over():
	over = true
	_cancel_ghost()
	game_lost.emit()
	get_tree().paused = true

#back to main menu
func go_to_menu():
	get_tree().paused = false
	get_tree().change_scene_to_file(menu_scene)

#path needs 2 or more points to be walkable, checks if enemies can walk
func _has_path():
	return path.curve != null and path.curve.point_count >= 2

#TOWER PLACEMENT
#starts drag from shop
func begin_drag(scene: PackedScene):
	if scene == null or over:
		return
	_cancel_ghost()       #drop any tower already held
	var t := scene.instantiate() as Tower     #assign t to a copy of the scene for the tower
	# if can't afford tower/ get rid of t
	if Game.money < t.cost:
		t.free() 
		tower_rejected.emit()
		return
	ghost = t  #creates ghost of t
	add_child(ghost)
	ghost.show_ring(true)  #shows range
	ghost.set_valid(false)   #invalid until over a good spot
	var pos = mouse_to_ground(get_viewport().get_mouse_position())   #starts under the mouse
	if pos != null:   #if pos isn't null
		ghost.global_position = pos   #the ghost goes right under the cursor
	else: #if not
		ghost.global_position = Vector3(0, -50, 0) #ghost goes outside of the map.


#deletes held tower
func _cancel_ghost():
	if ghost:
		ghost.queue_free()
		ghost = null

#ghost follows the mouse and shows if the spoit is valid
func _process(_d: float):
	if ghost:
		var pos = mouse_to_ground(get_viewport().get_mouse_position())
		if pos != null:
			ghost.global_position = pos
			ghost.set_valid(can_place(pos))


func _input(event: InputEvent):
	if ghost == null: #checks if the ghost is held
		return
	# Basically right click or escape key cancls the ghost
	if (event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE) \
			or (event is InputEventMouseButton and event.pressed \
			and event.button_index == MOUSE_BUTTON_RIGHT):
		_cancel_ghost()
		return
	# releasing left click places the toweer
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT \
			and not event.pressed:
		if get_viewport().gui_get_hovered_control() != null: 
			return  
		try_place(event.position)

#place the held tower and returns true if it actually worked
func try_place(screen_pos: Vector2) -> bool:
	if ghost == null:
		return false
	var pos = mouse_to_ground(screen_pos)
	# spend only runs if the spot is valid
	if pos != null and can_place(pos) and Game.spend(ghost.cost):
		ghost.global_position = pos
		ghost.activate()  #make it a real tower
		ghost = null  #no longer a ghost
		tower_placed.emit()
		return true
	tower_rejected.emit()  #rejects tower if it cant place it
	return false

#where the mouse ray hits the ground, we have a tilted 2D camera with a 3D space, we have to find this, and basically it solves it for us
func mouse_to_ground(screen_pos: Vector2):
	return Plane(Vector3.UP, 0.0).intersects_ray(
		camera.project_ray_origin(screen_pos), camera.project_ray_normal(screen_pos))

#finds if the tower can be placed
func can_place(pos: Vector3) -> bool:
	#outside of the map
	if abs(pos.x) > map_limits.x or abs(pos.z) > map_limits.y:
		return false
	#too close to path
	if _has_path():
		var local := path.to_local(pos)
		if path.curve.get_closest_point(local).distance_to(local) < path_clearance:
			return false
	#too close to another tower
	for t in get_tree().get_nodes_in_group("towers"):
		if t.global_position.distance_to(pos) < tower_spacing:
			return false
	return true

#WAVES
func start_wave():
	#no starting the wave midwave or at the end of the gamee
	if wave_running or over:
		return
	if waves.is_empty():
		push_warning("This level has no waves.")
		return
	if not _has_path():
		push_warning("Path needs at least 2 points.")
		return
	wave_running = true
	wave_token += 1 #new token for this wave, used for skips
	var my_token := wave_token #remebers it to detect a skip later
	Game.next_wave()
	wave_started.emit()
	var w: int = Game.wave
	# reuse the last WaveData once the end of the list
	var data: WaveData = waves[mini(w, waves.size()) - 1]
	#hp = wave's mult + growth past the list, times difficulity 
	var hp: float = (data.hp_mult + maxi(0, w - waves.size()) * hp_growth_after_last) \
			* difficulty_hp_mult
	#spawn each group
	for g in data.groups:
		if g == null or g.enemy == null: #skip empty group
			continue
		for i in g.count:
			#stop if skipped, game ended, or level left
			if over or not is_inside_tree() or my_token != wave_token:
				return
			var e: Enemy = g.enemy.instantiate()
			e.hp_mult = hp
			path.add_child(e)
			await get_tree().create_timer(g.delay, false).timeout  # false = pauses the game
	#wait until all enemies are gone
	while is_inside_tree() and get_tree().get_nodes_in_group("enemies").size() > 0:
		await get_tree().create_timer(0.5, false).timeout
		if my_token != wave_token:
			return
	# skipped or left while waiting
	if not is_inside_tree() or my_token != wave_token:
		return
	wave_running = false
	#cleared the final wave = WIN
	if w >= final_wave and not over:
		over = true
		game_won.emit()
		get_tree().paused = true

#skip the wave
func skip_wave():
	if over:
		return
	if wave_running:
		wave_token += 1 #makes start_wave stop
		wave_running = false
	elif Game.wave < final_wave - 1: # can't skip past final wave
		Game.next_wave() 
	#clear all enemies
	for e in get_tree().get_nodes_in_group("enemies"):
		e.remove_from_group("enemies")
		e.queue_free()
