extends CanvasLayer

@export var final_wave := 30

@onready var money_label: Label = %MoneyLabel
@onready var health_label: Label = %HealthLabel
@onready var wave_label: Label = %WaveLabel

func _ready() -> void:
	Game.money_changed.connect(_on_money)
	Game.health_changed.connect(_on_health)
	Game.wave_changed.connect(_on_wave)
	_on_money(Game.money)
	_on_health(Game.castle_health)
	_on_wave(Game.wave)

func _exit_tree() -> void:
	Game.money_changed.disconnect(_on_money)
	Game.health_changed.disconnect(_on_health)
	Game.wave_changed.disconnect(_on_wave)

func _on_money(v: int) -> void:
	money_label.text = "$ %d" % v

func _on_health(v: int) -> void:
	health_label.text = "Castle: %d" % v

func _on_wave(v: int) -> void:
	wave_label.text = "Wave %d / %d" % [v, final_wave]
