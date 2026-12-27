class_name Ignacio3D
extends Boss3D
## Leader of the Lapachos: stalks, warns with a raised club, then charges or leaps.

enum Phase { STALK, WINDUP, CHARGE, REST }

@export var charge_speed := 8.6
@export var leap_speed := 8.5
@export var windup_time := 0.55
@export var commit_time := 0.25
@export var charge_time := 0.8
@export var pause_time := 0.9
## Taller than anybody else.
@export var tall := 1.14

var _phase := Phase.REST
var _phase_left := 0.6
var _taunt := 0
var _has_hit := false


func is_warning() -> bool:
	return _phase == Phase.WINDUP and not is_down()


func is_charging() -> bool:
	return _phase == Phase.CHARGE and not is_down()


func reset() -> void:
	super()
	_go(Phase.REST, 0.6)


func _dress() -> void:
	person.dress("Ignacio", {}, 0.12, tall)


func _fall() -> void:
	spoke.emit("Ignacio cayó. Los Lapachos huyen.")


func _act(delta: float) -> Vector3:
	if is_down():
		return Vector3.ZERO
	var hero := _opponent()
	if hero == null:
		return Vector3.ZERO
	_phase_left -= delta
	match _phase:
		Phase.STALK:
			if _phase_left <= 0.0:
				_go(Phase.WINDUP, windup_time)
				person.play(&"windup", windup_time)
				Sound.play("windup")
				return Vector3.ZERO
			if _gap(hero) < 1.6:
				_face_hero()
				return Vector3.ZERO
			return _way_to(hero.global_position) * chase_speed
		Phase.WINDUP:
			# He stops aiming a moment before, which gives time to step aside.
			if _phase_left > commit_time:
				_face_hero()
			if _phase_left <= 0.0:
				_charge()
		Phase.CHARGE:
			_hit_on_the_way(hero)
			if _phase_left <= 0.0 or (is_on_wall() and _phase_left < charge_time - 0.1):
				person.play(&"strike")
				_go(Phase.REST, pause_time)
				return Vector3.ZERO
			return _facing * charge_speed
		Phase.REST:
			if _phase_left <= 0.0:
				spoke.emit(Conversations.TAUNTS.ignacio[_taunt % Conversations.TAUNTS.ignacio.size()])
				_taunt += 1
				_go(Phase.STALK, 1.6)
	return Vector3.ZERO


## Goes straight ahead: stepping aside avoids it.
func _charge() -> void:
	_go(Phase.CHARGE, charge_time)
	_has_hit = false
	Sound.play("charge")
	velocity = _facing * charge_speed
	if randf() < 0.4:
		velocity.y = leap_speed


func _hit_on_the_way(hero: Hero) -> void:
	var to := hero.global_position - global_position
	if _has_hit or to.length() > 1.35 or _facing.dot(to.normalized()) < 0.35:
		return
	_has_hit = true
	hero.take_damage(damage, global_position)


func _go(phase: Phase, seconds: float) -> void:
	_phase = phase
	_phase_left = seconds
