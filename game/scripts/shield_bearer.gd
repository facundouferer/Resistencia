class_name ShieldBearer
extends Enemy
## Blocks hits from the front and turns slowly: jump over and hit the back.

const SHIELD_SHEET := preload("res://art/characters/shield.png")

@export var turn_time := 0.75

var _turn_left := 0.75


func take_damage(amount: int, source_x: float) -> void:
	if signf(source_x - global_position.x) == _direction and _stun_left <= 0.0:
		Sound.play("block")
		return
	super(amount, source_x)


func _walk() -> void:
	var facing := _direction
	super()
	if visible_player() == null or _direction == facing:
		_turn_left = turn_time
		return
	_turn_left -= get_physics_process_delta_time()
	if _turn_left > 0.0:
		_direction = facing
		velocity.x = 0.0


func _sheet() -> Texture2D:
	return SHIELD_SHEET
