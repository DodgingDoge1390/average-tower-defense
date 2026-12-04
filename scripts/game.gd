extends Node

signal money_changed(value)
signal health_changed(value)
signal wave_changed(value)
signal castle_damaged
signal game_over

var money := 0
var castle_health := 100
var wave := 0

func reset(starting_money: int, starting_health: int = 100) -> void:
	money = starting_money
	castle_health = starting_health
	wave = 0
	money_changed.emit(money)
	health_changed.emit(castle_health)
	wave_changed.emit(wave)

func add_money(amount: int) -> void:
	money += amount
	money_changed.emit(money)

func spend(amount: int) -> bool:
	if money < amount:
		return false
	money -= amount
	money_changed.emit(money)
	return true

func damage_castle(amount: int) -> void:
	if castle_health <= 0:
		return
	castle_health = maxi(0, castle_health - amount)
	health_changed.emit(castle_health)
	castle_damaged.emit()
	if castle_health == 0:
		game_over.emit()

func next_wave() -> void:
	wave += 1
	wave_changed.emit(wave)
