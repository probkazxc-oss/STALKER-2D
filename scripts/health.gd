extends Node
## Reusable health state. Gameplay systems call take_damage() and heal(); UI listens to health_changed.

signal health_changed(current_health: int, maximum_health: int)
signal died

@export_range(1, 1000, 1) var maximum_health := 100

var current_health: int = 100

func _ready() -> void:
	maximum_health = maxi(1, maximum_health)
	current_health = maximum_health

func is_alive() -> bool:
	return current_health > 0

func take_damage(amount: int) -> bool:
	if amount <= 0 or not is_alive():
		return false

	var previous_health := current_health
	current_health = maxi(0, current_health - amount)
	if current_health == previous_health:
		return false

	health_changed.emit(current_health, maximum_health)
	if current_health == 0:
		died.emit()
	return true

func heal(amount: int) -> bool:
	if amount <= 0 or not is_alive() or current_health >= maximum_health:
		return false

	var previous_health := current_health
	current_health = mini(maximum_health, current_health + amount)
	if current_health == previous_health:
		return false

	health_changed.emit(current_health, maximum_health)
	return true

func reset() -> void:
	current_health = maximum_health
	health_changed.emit(current_health, maximum_health)
