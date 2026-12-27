class_name Vitals
extends Node
## Health, and what the workbench and the missions have improved. Shared by the 2D and 3D games.

signal changed(current: int, maximum: int)
signal died

const BASE_HEALTH := 5

var max_health := BASE_HEALTH
var attack_damage := 1
var machete_damage := 2
var food_value := 35.0
var water_value := 40.0
var health := BASE_HEALTH


func refresh_upgrades() -> void:
	var upgrades: Dictionary = GameState.data.upgrades
	var strength := int(upgrades.get("strength", 0))
	max_health = BASE_HEALTH + int(upgrades.get("health", 0)) * 2
	attack_damage = 1 + strength
	machete_damage = 2 + strength
	food_value = 35.0 + 15.0 * int(upgrades.get("food", 0))
	water_value = 60.0 if Missions.status("water") == Missions.DONE else 40.0


func lose(amount: int) -> void:
	health = maxi(health - amount, 0)
	changed.emit(health, max_health)
	if health == 0:
		died.emit()


func fill() -> void:
	health = max_health
	changed.emit(health, max_health)
