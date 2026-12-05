extends CanvasLayer

@onready var money_label: Label = %MoneyLabel
@onready var health_label: Label = %HealthLabel
@onready var wave_label: Label = %WaveLabel

func _ready() -> void:
	Game.money_changed.connect(func(v): money_label.text = "$ %d" % v)
	Game.health_changed.connect(func(v): health_label.text = "Castle: %d" % v)
	Game.wave_changed.connect(func(v): wave_label.text = "Wave %d / 30" % v)
