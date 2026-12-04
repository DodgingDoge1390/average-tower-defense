extends Button

signal picked(scene: PackedScene)
@export var tower_scene: PackedScene

func _ready() -> void:
	add_to_group("tower_buttons")
	if tower_scene:
		var t := tower_scene.instantiate() as Tower
		text = "%s\n$%d" % [name.replace("Button", ""), t.cost]
		t.free()
	button_down.connect(func(): picked.emit(tower_scene))
