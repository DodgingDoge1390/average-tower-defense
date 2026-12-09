extends Node

#signals for UI so the game can update it when the value changes
signal money_changed(value)
signal health_changed(value)
signal wave_changed(value)
signal castle_damaged 
signal game_over

#the main game state (money, castle health, and the wave count)
var money := 0
var castle_health := 100
var wave := 0

#start or restart a game, starting health is set to 100 by default
func reset(starting_money: int, starting_health: int = 100):
	money = starting_money
	castle_health = starting_health
	wave = 0
	#tells the UI the new values so it resets
	money_changed.emit(money)
	health_changed.emit(castle_health)
	wave_changed.emit(wave)

#gives the player money (when enemy dies)
func add_money(amount: int):
	money += amount
	money_changed.emit(money)

#tries to spend money 
func spend(amount: int) -> bool:
	#if not enough money; nothing happens
	if money < amount:
		return false
	#if then it takes away that amount from the total money
	money -= amount
	money_changed.emit(money)
	return true

# hurt the castle (is called when the enemy reaches the castle)
func damage_castle(amount: int):
	#if the castle is already destroyed, then ignore it
	if castle_health <= 0:
		return
	#subtract the damage, but still keep at or above 0
	castle_health = maxi(0, castle_health - amount)
	health_changed.emit(castle_health)
	castle_damaged.emit()
	#game is lost if the castle hits 0
	if castle_health == 0:
		game_over.emit()

#moves onto the next wave and update the UI
func next_wave():
	wave += 1
	wave_changed.emit(wave)
