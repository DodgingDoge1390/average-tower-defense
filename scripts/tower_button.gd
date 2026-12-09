extends Button

signal picked(scene: PackedScene)
@export var tower_scene: PackedScene

func _ready():
	add_to_group("tower_buttons")
	if tower_scene:
		#make a temp tower just to read cost
		var t := tower_scene.instantiate() as Tower
		#button text for price
		text = "%s\n$%d" % [name.replace("Button", ""), t.cost]
		t.free() #never added tower to the scene
	#strat dragging as soon as button is pressed
	button_down.connect(func(): picked.emit(tower_scene))
