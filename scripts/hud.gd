extends CanvasLayer

#the last wave, which can get changed in the inspector
@export var final_wave := 30

#grab the each label when the scene is ready, 
@onready var money_label: Label = %MoneyLabel
@onready var health_label: Label = %HealthLabel
@onready var wave_label: Label = %WaveLabel

func _ready():
	#listen to the Game's singal to update the labels whenever they get changed
	Game.money_changed.connect(_on_money)
	Game.health_changed.connect(_on_health)
	Game.wave_changed.connect(_on_wave)
	#fill the labels with placeholder numbers (0, 100, 0)
	_on_money(Game.money)
	_on_health(Game.castle_health)
	_on_wave(Game.wave)

#when the HUD is exited (exiting level)
func _exit_tree():
	#disconnects the signals, since the Game runs behind the levels and is autoloaded
	Game.money_changed.disconnect(_on_money)
	Game.health_changed.disconnect(_on_health)
	Game.wave_changed.disconnect(_on_wave)

#updates money label
func _on_money(v: int):
	money_label.text = "$ %d" % v

#updates castle label
func _on_health(v: int):
	health_label.text = "Castle: %d" % v

#updates wave label
func _on_wave(v: int):
	wave_label.text = "Wave %d / %d" % [v, final_wave]
