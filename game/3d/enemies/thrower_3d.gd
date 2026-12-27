class_name Thrower3D
extends Raider
## Keeps its distance and throws stones.

const WINDUP := 0.42
const RECOVERY := 0.28

@export var throw_interval := 1.7
## Steps back when closer than `near`, and gets closer beyond `far`.
@export var near := 3.8
@export var far := 6.6

var _throw_left := 0.8
var _is_winding := false


func _chase(delta: float) -> Vector3:
	var hero := _hero()
	_lost = 0.0 if sees_hero() else _lost + delta
	_keeps_facing = false
	if hero == null or _lost > patience:
		_enter(State.PATROL, 0.0)
		return Vector3.ZERO
	if _lost > 0.0:
		return _way_to(hero.global_position) * patrol_speed
	_throw_left -= delta
	_face_hero()
	if _throw_left < WINDUP and not _is_winding:
		_is_winding = true
		person.play(&"windup", WINDUP)
	if _throw_left <= 0.0:
		_is_winding = false
		_throw_left = throw_interval
		person.play(&"strike")
		Sound.play("slash")
		Projectile3D.throw(self, global_position + Vector3(0, 1.6, 0) + _facing * 0.4, hero.global_position, 0.85, "stone")
	if _is_winding or _throw_left > throw_interval - RECOVERY:
		return Vector3.ZERO
	_keeps_facing = true
	if _gap(hero) > far:
		return _way_to(hero.global_position) * patrol_speed
	return -_facing * patrol_speed * 1.3 if _gap(hero) < near else Vector3.ZERO


func _tool() -> Node3D:
	var stone := Node3D.new()
	Shapes.ball(stone, Vector3(0.14, 0.13, 0.13), Vector3.ZERO, Color("8b8f94"), 6)
	return stone
