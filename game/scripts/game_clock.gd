class_name GameClock
extends Node
## Tracks in-game days and hours. Time matters: later systems read `day`.

signal advanced(hours: float)

@export var seconds_per_hour := 25.0
@export var hour := 20.0

var day := 1


func _process(delta: float) -> void:
	advance(delta / seconds_per_hour)


func advance(hours: float) -> void:
	hour += hours
	while hour >= 24.0:
		hour -= 24.0
		day += 1
	advanced.emit(hours)


## 0 at night, 1 in full daylight, with a gradual dawn and dusk.
func daylight() -> float:
	return smoothstep(5.0, 8.0, hour) * (1.0 - smoothstep(18.0, 20.0, hour))
