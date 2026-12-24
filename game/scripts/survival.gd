class_name Survival
extends Node
## Food, water and energy, from 0 (empty) to 100 (full).

## Emitted once per damage interval while food or water is empty.
signal starving

const FULL := 100.0

@export var food_per_hour := 4.0
@export var water_per_hour := 6.0
@export var energy_per_hour := 5.0
@export var hours_between_damage := 1.0
@export var tired_below := 15.0
@export var can_sleep_below := 70.0

var food := 80.0
var water := 80.0
var energy := 80.0

var _hours_empty := 0.0


func advance(hours: float) -> void:
	food = maxf(food - food_per_hour * hours, 0.0)
	water = maxf(water - water_per_hour * hours, 0.0)
	energy = maxf(energy - energy_per_hour * hours, 0.0)
	if food > 0.0 and water > 0.0:
		_hours_empty = 0.0
		return
	_hours_empty += hours
	if _hours_empty >= hours_between_damage:
		_hours_empty = 0.0
		starving.emit()


func eat(amount: float) -> void:
	food = minf(food + amount, FULL)


func drink(amount: float) -> void:
	water = minf(water + amount, FULL)


func rest() -> void:
	energy = FULL


func is_tired() -> bool:
	return energy < tired_below


func can_sleep() -> bool:
	return energy < can_sleep_below


## Guarantees a playable minimum after a respawn, avoiding a starvation loop.
func recover(minimum := 40.0) -> void:
	food = maxf(food, minimum)
	water = maxf(water, minimum)
	energy = maxf(energy, minimum)
	_hours_empty = 0.0
