extends AnimationPlayer

@export var default_animation := "Walk"             # e.g. Walk (enemies) or Idle (towers)
@export var looping: PackedStringArray = []     # animations that should loop
@export var stay_on: PackedStringArray = ["Death"]     # e.g. Death: don't return to default after

func _ready() -> void:
	for n in looping:
		if has_animation(n):
			get_animation(n).loop_mode = Animation.LOOP_LINEAR
	if has_animation(default_animation):
		play(default_animation)
	animation_finished.connect(func(n):
		if not (n in stay_on) and has_animation(default_animation):
			play(default_animation))
