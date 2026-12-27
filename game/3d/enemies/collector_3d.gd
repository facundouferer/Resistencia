class_name Collector3D
extends Boss3D
## Toll keeper: throws bags of coins from afar, lunges up close, then runs out of breath.
## At half health he gets faster and, if nobody helps, his bodyguards arrive.

enum Phase { WALK, THROW, WINDUP, LUNGE, REST }

const RAIDER := preload("res://3d/enemies/raider.tscn")
const THROW_TIME := 0.42

@export var lunge_speed := 9.6
@export var guard_distance := 7.0
## Bodyguards arrive between these places, from west to east.
@export var arena := Vector2(4, 46)
@export var rest_seconds := 1.2

var _phase := Phase.REST
var _phase_left := 1.0
var _bags_left := 0
var _taunt := 0
var _is_furious := false
var _has_hit := false
var _bodyguards: Array[Raider] = []


func reset() -> void:
	super()
	_is_furious = false
	for raider in _bodyguards:
		if is_instance_valid(raider):
			raider.queue_free()
	_bodyguards.clear()
	_go(Phase.REST, 1.0)


## Out of breath he receives twice the damage.
func take_damage(amount: int, from: Vector3) -> void:
	super(amount * (2 if _phase == Phase.REST and _is_engaged else 1), from)
	if _is_furious or health <= 0 or health * 2 > max_health:
		return
	_is_furious = true
	if Missions.status("radio") == Missions.DONE:
		spoke.emit("Recaudador: ¡Guardias! ¿Dónde están mis guardias?")
	else:
		spoke.emit("Recaudador: ¡Guardias! ¡Que pague con los huesos!")
		_call_bodyguards.call_deferred()


func is_resting() -> bool:
	return _phase == Phase.REST


func _dress() -> void:
	person.dress("Business_Male_04", {"clothes": Color("4a2430")}, 0.35, 1.1)


func _tool() -> Node3D:
	var bag := Node3D.new()
	Shapes.ball(bag, Vector3(0.24, 0.28, 0.24), Vector3(0, -0.12, 0), Color("8a6a3a"))
	return bag


func _fall() -> void:
	for raider in _bodyguards:
		if is_instance_valid(raider) and not raider.is_down():
			raider.take_damage(99, global_position)
	spoke.emit("Recaudador: El río... Se lo llevaron por el río...")


func _call_bodyguards() -> void:
	for side: float in [-1.0, 1.0]:
		var raider: Raider = RAIDER.instantiate()
		raider.position = position + Vector3(side * guard_distance, 0, 0)
		raider.position.x = clampf(raider.position.x, arena.x, arena.y)
		raider.sight = 18.0
		raider.hearing = 18.0
		raider.scrap = 1
		get_parent().add_child(raider)
		_bodyguards.append(raider)


func _act(delta: float) -> Vector3:
	if is_down():
		return Vector3.ZERO
	var hero := _opponent()
	if hero == null:
		return Vector3.ZERO
	var haste := 1.35 if _is_furious else 1.0
	_phase_left -= delta * haste
	match _phase:
		Phase.WALK:
			_face_hero()
			if _gap(hero) < 2.4:
				_go(Phase.WINDUP, 0.5)
				person.play(&"windup", 0.5)
				Sound.play("windup")
			elif _phase_left <= 0.0:
				_bags_left = 5 if _is_furious else 3
				_go(Phase.THROW, 0.5)
				person.play(&"windup", 0.5)
			else:
				return _way_to(hero.global_position) * chase_speed * haste
		Phase.THROW:
			_face_hero()
			if _phase_left <= 0.0:
				_throw(hero)
		Phase.WINDUP:
			# The last instant he no longer aims, so that stepping aside works.
			if _phase_left > 0.18:
				_face_hero()
			if _phase_left <= 0.0:
				_go(Phase.LUNGE, 0.4)
				_has_hit = false
				person.play(&"strike")
				Sound.play("charge")
				velocity = _facing * lunge_speed
		Phase.LUNGE:
			_hit_on_the_way(hero)
			if _phase_left <= 0.0 or is_on_wall():
				_go(Phase.REST, rest_seconds)
			else:
				return _facing * lunge_speed
		Phase.REST:
			if _phase_left <= 0.0:
				spoke.emit(Conversations.TAUNTS.collector[_taunt % Conversations.TAUNTS.collector.size()])
				_taunt += 1
				_go(Phase.WALK, 1.6)
	return Vector3.ZERO


## The bags fall around the hero, side by side.
func _throw(hero: Hero) -> void:
	var side := _facing.cross(Vector3.UP) * (_bags_left - 2) * 1.6
	Projectile3D.throw(self, global_position + Vector3(0, 1.7, 0) + _facing * 0.4, hero.global_position + side, 0.9, "coins")
	person.play(&"strike")
	Sound.play("slash")
	_bags_left -= 1
	_phase_left = THROW_TIME
	if _bags_left <= 0:
		_go(Phase.REST, rest_seconds)


func _hit_on_the_way(hero: Hero) -> void:
	if _has_hit or _gap(hero) > 1.4:
		return
	_has_hit = true
	hero.take_damage(damage, global_position)


func _go(phase: Phase, seconds: float) -> void:
	_phase = phase
	_phase_left = seconds
	person.set_pose(&"crouch" if phase == Phase.REST and _is_engaged else &"")
