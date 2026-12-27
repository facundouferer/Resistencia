class_name Raider
extends CharacterBody3D
## Lapachos raider: patrols, chases on sight, raises the club as a warning and strikes.

## The tribe is made of all kinds of people. The lapacho pink of their clothes tells who they are.
const LOOKS := ["Delivery_Male_01", "Male_Adult_18", "Male_Adult_06", "Male_Adult_04"]
const DYES := [Color("6e2f4a"), Color("85506a"), Color("5a2540"), Color("8a4a66")]

enum State { PATROL, CHASE, WARN, STRIKE, REST, STUNNED, DOWN }

## Which of LOOKS, or -1 to pick one by name.
@export var look := -1
@export var max_health := 3
@export var damage := 1
@export var scrap := 1
@export var patrol_speed := 1.4
@export var chase_speed := 3.1
## Patrols between its place and this offset.
@export var patrol := Vector3(4, 0, 0)
@export var sight := 9.0
## Notices the hero at this distance even from behind.
@export var hearing := 3.0
@export var reach := 1.75
@export var warn_time := 0.5
@export var rest_time := 0.7
@export var stun_time := 0.32
@export var patience := 4.0

var health := 0
## Something to break when the hero is not in sight, like the radio.
var target: Node3D

var _state := State.PATROL
var _left := 0.0
var _facing := Vector3.BACK
var _is_going_out := true
var _lost := 0.0
var _hold := 0.0
var _target_wait := 0.0
## Moves without turning, to step back while looking at the hero.
var _keeps_facing := false
var _path := NavigationAgent3D.new()
## Where the path being followed ends.
var _path_goal := Vector3.INF

@onready var person: Person = $Person
@onready var _home := global_position


func _ready() -> void:
	add_to_group("raiders")
	add_child(_path)
	_path.path_desired_distance = 0.6
	_path.target_desired_distance = 0.6
	# The baked paths float over the ground, more so on the stairs.
	_path.path_height_offset = 0.5
	_dress()
	person.hold(_tool())
	reset()


func _dress() -> void:
	var number := absi(hash(name)) % LOOKS.size() if look < 0 else look
	person.dress(LOOKS[number], {"clothes": DYES[number]}, 0.75)


## Back to its place, healthy.
func reset() -> void:
	health = max_health
	collision_layer = 4
	velocity = Vector3.ZERO
	person.set_pose(&"")
	show()
	_enter(State.PATROL, 0.0)


func return_home() -> void:
	global_position = _home
	reset()


func is_down() -> bool:
	return _state == State.DOWN


func is_warning() -> bool:
	return _state == State.WARN


func look_towards(way: Vector3) -> void:
	_facing = way


func take_damage(amount: int, from: Vector3) -> void:
	if is_down():
		return
	health -= amount
	var push := global_position - from
	push.y = 0.0
	velocity = push.normalized() * 5.5
	_facing = -push.normalized() if push else _facing
	_hold = 0.06
	Impact.burst(self, Vector3(0, 1.2, 0), Color("ffcf7a"))
	Sound.play("hit" if health > 0 else "defeat")
	if health > 0:
		person.play(&"hurt", stun_time)
		_enter(State.STUNNED, stun_time)
		return
	person.set_pose(&"down")
	collision_layer = 0
	_enter(State.DOWN, 5.0)
	var hero := _hero()
	if hero and scrap:
		hero.backpack.add(Backpack.Item.SCRAP, scrap)


func sees_hero() -> bool:
	var hero := _hero()
	if hero == null or hero.is_hidden():
		return false
	var to := hero.global_position - global_position
	var distance := to.length()
	if distance > sight or (distance > hearing and _facing.dot(to / distance) < 0.35):
		return false
	return Sight.is_clear(self, hero, 1.5)


func _physics_process(delta: float) -> void:
	_hold -= delta
	if _hold > 0.0:
		return
	_left -= delta
	_move(_act(delta), delta)


## Decides, and answers the velocity it wants.
func _act(delta: float) -> Vector3:
	if is_instance_valid(target) and _state in [State.PATROL, State.CHASE] and not sees_hero():
		return _attack_target(delta)
	var wish := Vector3.ZERO
	match _state:
		State.PATROL:
			wish = _patrol()
		State.CHASE:
			wish = _chase(delta)
		State.WARN:
			_face_hero()
			if _left <= 0.0:
				_strike()
		State.STRIKE:
			if _left <= 0.0:
				_enter(State.REST, rest_time)
		State.REST, State.STUNNED:
			if _left <= 0.0:
				_enter(State.CHASE, 0.0)
		State.DOWN:
			if _left <= 0.0:
				hide()
	return wish


func _move(wish: Vector3, delta: float) -> void:
	var flat := Vector3(velocity.x, 0, velocity.z).move_toward(wish, 18.0 * delta)
	velocity = Vector3(flat.x, 0.0 if is_on_floor() and velocity.y <= 0.0 else velocity.y - 24.0 * delta, flat.z)
	move_and_slide()
	if wish and not _keeps_facing:
		_look(wish.normalized())
	person.rotation.y = lerp_angle(person.rotation.y, atan2(-_facing.x, -_facing.z), 1.0 - exp(-10.0 * delta))
	person.advance(Vector2(velocity.x, velocity.z).dot(Vector2(_facing.x, _facing.z)), delta)


func _attack_target(delta: float) -> Vector3:
	_target_wait -= delta
	var to := target.global_position - global_position
	if to.length() > 1.5:
		return _way_to(target.global_position) * chase_speed
	_look(Vector3(to.x, 0, to.z).normalized())
	if _target_wait <= 0.0:
		_target_wait = 1.2
		person.play(&"strike")
		target.call("take_hit")
	return Vector3.ZERO


## Turns to a direction. Heavy enemies take their time.
func _look(way: Vector3) -> void:
	_facing = way


func _patrol() -> Vector3:
	if sees_hero():
		_lost = 0.0
		_enter(State.CHASE, 0.0)
		return Vector3.ZERO
	if _left > 0.0:
		return Vector3.ZERO
	var goal := _home + (patrol if _is_going_out else Vector3.ZERO)
	if Vector2(goal.x - global_position.x, goal.z - global_position.z).length() < 0.7:
		_is_going_out = not _is_going_out
		_left = 1.4
		return Vector3.ZERO
	return _way_to(goal) * patrol_speed


func _chase(delta: float) -> Vector3:
	var hero := _hero()
	_lost = 0.0 if sees_hero() else _lost + delta
	if hero == null or _lost > patience:
		_enter(State.PATROL, 0.0)
		return Vector3.ZERO
	if _gap(hero) < reach * 0.85 and _lost == 0.0 and Sight.is_clear(self, hero):
		_face_hero()
		_enter(State.WARN, warn_time)
		person.play(&"windup", warn_time)
		Sound.play("windup")
		return Vector3.ZERO
	return _way_to(hero.global_position) * chase_speed


func _strike() -> void:
	person.play(&"strike")
	Sound.play("slash")
	_enter(State.STRIKE, 0.35)
	var hero := _hero()
	if hero == null or _gap(hero) > reach or not Sight.is_clear(self, hero):
		return
	if _facing.dot((hero.global_position - global_position).normalized()) > 0.4:
		hero.take_damage(damage, global_position)


func _enter(state: State, seconds: float) -> void:
	_state = state
	_left = seconds


func _face_hero() -> void:
	var hero := _hero()
	if hero:
		var to := hero.global_position - global_position
		_look(Vector3(to.x, 0, to.z).normalized())


func _gap(hero: Hero) -> float:
	return global_position.distance_to(hero.global_position)


## Direction around the walls. Goes straight when there is no path.
func _way_to(goal: Vector3) -> Vector3:
	# Asking for a path is expensive, so it is done again only when the goal moves.
	if goal.distance_to(_path_goal) > 0.4:
		_path_goal = goal
		_path.target_position = goal
	var next := _path.get_next_path_position()
	if next.distance_to(global_position) < 0.2:
		next = goal
	var to := next - global_position
	return Vector3(to.x, 0, to.z).normalized()


func _hero() -> Hero:
	return get_tree().get_first_node_in_group("hero")


func _tool() -> Node3D:
	var club := Node3D.new()
	Shapes.tube(club, 0.075, 0.035, 0.75, Vector3(0, -0.3, 0), Color("5b4030"), 6)
	return club
