class_name Boss
extends Enemy
## What every boss shares: it speaks, never flinches and shows a wide health bar.

signal spoke(text: String)
## Emitted once, when the fight begins.
signal engaged
signal defeated

var _flash_left := 0.0
var _is_engaged := false


func take_damage(amount: int, source_x: float) -> void:
	health -= amount
	_flash_left = 0.12
	Burst.spawn(self, position + Vector2(0, -10), 0.7 if health > 0 else 1.6)
	Sound.play("hit" if health > 0 else "boss_fall")
	if health <= 0:
		_fall()
		Fallen.spawn(self, _sheet(), _direction, 120.0 if global_position.x >= source_x else -120.0)
		defeated.emit()
		queue_free()


func _physics_process(delta: float) -> void:
	_flash_left = maxf(_flash_left - delta, 0.0)
	super(delta)


func _fall() -> void:
	pass


## Returns the player once in range, and starts the fight the first time.
func _opponent() -> Player:
	var player := get_tree().get_first_node_in_group("player") as Player
	if player == null or global_position.distance_to(player.global_position) > sight_distance:
		return null
	if not _is_engaged:
		_is_engaged = true
		engaged.emit()
	return player


func _draw() -> void:
	var tint := Color(2.5, 2.5, 2.5) if _flash_left > 0.0 else Color.WHITE
	CharacterArt.sprite(self, _sheet(), Vector2(0, 45), _shown_frame, _shown_facing, tint)
	draw_rect(Rect2(-42, -96, 84, 10), Color(0.09, 0.07, 0.11))
	draw_rect(Rect2(-40, -94, 80.0 * health / max_health, 6), Color(1.0, 0.45, 0.25))
