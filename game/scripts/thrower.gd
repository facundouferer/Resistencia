class_name Thrower
extends Enemy
## Keeps its distance and throws stones.

const THROWER_SHEET := preload("res://art/characters/thrower.png")
const WINDUP := 0.42
const RECOVERY := 0.28
const NEAR := 190.0
const FAR := 330.0

@export var throw_interval := 1.7

var _throw_left := 0.8


func _walk() -> void:
	var player := visible_player()
	if player == null:
		super()
		return
	_throw_left -= get_physics_process_delta_time()
	var offset := player.global_position.x - global_position.x
	_direction = signf(offset)
	velocity.x = 0.0
	if absf(offset) > FAR:
		velocity.x = _direction * patrol_speed
	elif absf(offset) < NEAR:
		velocity.x = -_direction * patrol_speed * 1.3
	if _throw_left < WINDUP or _throw_left > throw_interval - RECOVERY:
		velocity.x = 0.0
	if velocity.x and not _has_ground_ahead(signf(velocity.x)):
		velocity.x = 0.0
	if _throw_left <= 0.0:
		_throw_left = throw_interval
		Sound.play("slash")
		Projectile.throw(self, position + Vector2(18 * _direction, -52), position + player.global_position - global_position, 0.85, "stone")


func _sheet() -> Texture2D:
	return THROWER_SHEET


func _frame(delta: float) -> int:
	if _stun_left <= 0.0 and _throw_left < WINDUP:
		return CharacterArt.once(Clips.THROW, 0.6 * (1.0 - _throw_left / WINDUP))
	if _stun_left <= 0.0 and _throw_left > throw_interval - RECOVERY:
		return CharacterArt.once(Clips.THROW, 0.6 + 0.4 * (throw_interval - _throw_left) / RECOVERY)
	return super(delta)
