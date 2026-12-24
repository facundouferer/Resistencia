class_name Flood
extends Node2D
## Water that starts rising once the filter is taken. Staying under it costs health.

@export var rise_speed := 34.0
@export var highest := 640.0
@export var width := 1400.0
@export var damage_interval := 1.1

var _is_rising := false
var _damage_left := 1.1

@onready var _start_y := position.y


func _physics_process(delta: float) -> void:
	queue_redraw()
	var player := get_tree().get_first_node_in_group("player") as Player
	if player == null:
		return
	if not _is_rising and player.backpack.has(Backpack.Item.FILTER) and Missions.step("water") == 0:
		_is_rising = true
		Sound.play("alarm", 0.0)
		player.noticed.emit("¡El sótano se llena! Subí ya")
	if _is_rising:
		position.y = maxf(position.y - rise_speed * delta, highest)
	if player.global_position.y - 20.0 < global_position.y:
		_damage_left = damage_interval
		return
	_damage_left -= delta
	if _damage_left <= 0.0:
		_damage_left = damage_interval
		player.lose_health(1)


## Puts the water back, for another attempt.
func reset() -> void:
	_is_rising = false
	position.y = _start_y


func _draw() -> void:
	draw_rect(Rect2(0, 0, width, 1800), Color(0.13, 0.36, 0.42, 0.62))
	draw_rect(Rect2(0, 0, width, 4), Color(0.72, 0.92, 0.88))
	var time := Time.get_ticks_msec() / 1000.0
	for i in 50:
		var x := floorf(fposmod(i * 97.0 + time * (12.0 + i % 4 * 8.0), width) / 2.0) * 2.0
		draw_rect(Rect2(x, 14.0 + (i * 53) % 600, 24, 2), Color(0.45, 0.76, 0.75, 0.6))
