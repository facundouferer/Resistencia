class_name Person
extends Node3D
## Provisional human body, 1.76 m tall, made of simple shapes. It only shows what it is told:
## replace it with a real model by keeping `dress`, `advance`, `play` and `set_pose`.
## The supporting foot moves back exactly as fast as the body moves forward, so it never slides.

const THIGH := 0.42
const SHIN := 0.42
const ANKLE := 0.08
const HIP_WIDTH := 0.11
const SHOULDER := Vector3(0.21, 0.5, 0.0)

## Height relative to an adult.
@export var tallness := 1.0

var _phase := 0.0
var _speed := 0.0
var _action := &""
var _action_left := 0.0
var _action_seconds := 1.0
var _pose := &""
## The last pose, still visible while it fades.
var _shown_pose := &""
var _pose_blend := 0.0

var _body: Node3D
var _torso: Node3D
var _head: Node3D
var _arms: Array[Node3D] = []
var _legs: Array[Node3D] = []
var _hand: Node3D
var _feet := [Vector3.ZERO, Vector3.ZERO]
var _planted := -1


func _ready() -> void:
	if _body == null:
		dress(Color("bd7a4a"), Color("4a332a"), Color("e85a52"))


func dress(skin: Color, hair: Color, clothes: Color, trousers := Color("39424f"), long_hair := false) -> void:
	if _body:
		_body.free()
	_arms.clear()
	_legs.clear()
	scale = Vector3.ONE * tallness
	_body = _joint(self, Vector3(0, THIGH + SHIN + ANKLE, 0))
	for side: float in [-1.0, 1.0]:
		var hip := _joint(_body, Vector3(side * HIP_WIDTH, 0, 0))
		_limb(hip, 0.085, 0.065, THIGH, trousers)
		var knee := _joint(hip, Vector3(0, -THIGH, 0))
		_limb(knee, 0.062, 0.045, SHIN, trousers.darkened(0.12))
		var ankle := _joint(knee, Vector3(0, -SHIN, 0))
		Shapes.box(ankle, Vector3(0.1, 0.08, 0.26), Vector3(0, -0.04, -0.06), Color("2b2422"))
		_legs.append(hip)
	Shapes.ball(_body, Vector3(0.34, 0.24, 0.24), Vector3(0, 0.03, 0), trousers)
	_torso = _joint(_body, Vector3(0, 0.05, 0))
	Shapes.tube(_torso, 0.13, 0.19, 0.46, Vector3(0, 0.26, 0), clothes).scale.z = 0.68
	Shapes.ball(_torso, Vector3(0.44, 0.16, 0.24), Vector3(0, 0.48, 0), clothes)
	for side: float in [-1.0, 1.0]:
		var shoulder := _joint(_torso, SHOULDER * Vector3(side, 1, 1))
		_limb(shoulder, 0.055, 0.045, 0.28, clothes.darkened(0.08))
		var elbow := _joint(shoulder, Vector3(0, -0.28, 0))
		_limb(elbow, 0.042, 0.034, 0.25, skin)
		var hand := _joint(elbow, Vector3(0, -0.29, 0))
		Shapes.ball(hand, Vector3(0.08, 0.11, 0.09), Vector3.ZERO, skin, 6)
		_arms.append(shoulder)
		_hand = hand
	Shapes.tube(_torso, 0.055, 0.05, 0.12, Vector3(0, 0.58, 0), skin)
	_head = _joint(_torso, Vector3(0, 0.62, 0))
	Shapes.ball(_head, Vector3(0.185, 0.25, 0.215), Vector3(0, 0.12, 0), skin, 10)
	if hair.a > 0.0:
		Shapes.ball(_head, Vector3(0.205, 0.2, 0.225), Vector3(0, 0.165, 0.025), hair, 10)
		if long_hair:
			Shapes.ball(_head, Vector3(0.19, 0.3, 0.1), Vector3(0, 0.03, 0.1), hair, 8)
	_show()


## Puts something in the right hand.
func hold(item: Node3D) -> void:
	for child in _hand.get_children():
		if child.is_in_group("held"):
			child.free()
	if item:
		item.add_to_group("held")
		_hand.add_child(item)


## Moves the legs. `speed` is metres per second along the way the body faces.
func advance(speed: float, delta: float) -> void:
	_speed = speed
	if absf(speed) > 0.05:
		_phase = fposmod(_phase + speed * delta / (_stride() * tallness), 1.0)
	_action_left = maxf(_action_left - delta, 0.0)
	_pose_blend = move_toward(_pose_blend, 1.0 if _pose else 0.0, delta * 5.0)
	_show()


## Plays "punch", "slash", "windup", "hurt", "dodge" or "pick" once.
func play(action: StringName, seconds: float) -> void:
	_action = action
	_action_seconds = seconds
	_action_left = seconds


## Holds "down", "tied" or "crouch" until it is set to "".
func set_pose(pose: StringName) -> void:
	_pose = pose
	if pose:
		_shown_pose = pose

## Where to pin things on the clothes.
func chest() -> Node3D:
	return _torso


## 0 left, 1 right, or -1 when no foot carries the weight.
func planted_foot() -> int:
	return _planted


func foot_position(foot: int) -> Vector3:
	return global_transform * (_feet[foot] as Vector3)


func _stride() -> float:
	return lerpf(1.15, 2.7, clampf(inverse_lerp(1.0, 6.0, absf(_speed)), 0.0, 1.0))


func _show() -> void:
	var pace := clampf(absf(_speed) / tallness / 1.2, 0.0, 1.0)
	var run := clampf(inverse_lerp(2.2, 5.0, absf(_speed)), 0.0, 1.0)
	var support := lerpf(0.62, 0.3, clampf(inverse_lerp(1.0, 6.0, absf(_speed)), 0.0, 1.0))
	var breath := sin(Time.get_ticks_msec() / 620.0) * 0.012
	var bob := absf(sin(_phase * TAU)) * (0.02 + 0.045 * run) * pace
	_body.position = Vector3(0, THIGH + SHIN + ANKLE - 0.035 - 0.035 * pace + bob, 0)
	_body.rotation = Vector3.ZERO
	_torso.rotation = Vector3(-0.05 - 0.2 * run * pace, sin(_phase * TAU) * 0.13 * pace, 0)
	_head.rotation = Vector3(0.1 * run + breath, -_torso.rotation.y, 0)
	_planted = -1
	for i in 2:
		_step(i, fposmod(_phase + 0.5 * i, 1.0), support, pace, run)
		var swing := sin((_phase + 0.5 * i) * TAU) * (0.45 + 0.35 * run) * pace
		_arm(i, swing, 0.2 + 1.2 * run * pace, 0.09)
	_show_action()
	_show_pose()


func _step(i: int, phase: float, support: float, pace: float, run: float) -> void:
	var reach := _stride() * support / 2.0
	var foot := Vector3((HIP_WIDTH if i else -HIP_WIDTH), 0, 0)
	if pace > 0.05:
		if phase < support:
			foot.z = lerpf(-reach, reach, phase / support)
			if phase > support * 0.08 and phase < support * 0.92:
				_planted = i
		else:
			var swing := (phase - support) / (1.0 - support)
			foot.z = lerpf(reach, -reach, smoothstep(0.0, 1.0, swing))
			foot.y = sin(swing * PI) * (0.1 + 0.2 * run) * pace
	_feet[i] = foot
	_aim_leg(i, foot)


## Bends hip and knee so the ankle reaches the foot.
func _aim_leg(i: int, foot: Vector3) -> void:
	var hip := _legs[i]
	var knee: Node3D = hip.get_child(1)
	var ankle: Node3D = knee.get_child(1)
	var to := foot + Vector3(0, ANKLE, 0) - _body.position - hip.position
	var length := clampf(Vector2(to.y, to.z).length(), 0.2, THIGH + SHIN - 0.001)
	var bend := PI - acos((THIGH * THIGH + SHIN * SHIN - length * length) / (2.0 * THIGH * SHIN))
	var lead := acos((THIGH * THIGH + length * length - SHIN * SHIN) / (2.0 * THIGH * length))
	hip.rotation.x = atan2(-to.z, -to.y) + lead
	knee.rotation.x = -bend
	ankle.rotation.x = -hip.rotation.x - knee.rotation.x - clampf(foot.y * 2.0, 0.0, 0.6)


func _arm(i: int, lift: float, bend: float, spread: float) -> void:
	_arms[i].rotation = Vector3(lift, 0, spread * (1.0 if i else -1.0))
	(_arms[i].get_child(1) as Node3D).rotation.x = bend


func _show_action() -> void:
	if _action_left <= 0.0:
		return
	var t := 1.0 - _action_left / _action_seconds
	var hit := smoothstep(0.12, 0.34, t) * (1.0 - smoothstep(0.5, 1.0, t))
	match _action:
		&"punch":
			_torso.rotation += Vector3(-0.12, 0.65, 0) * hit
			_arm(1, lerpf(0.5, 1.5, hit), lerpf(2.0, 0.1, hit), 0.05)
			_arm(0, 0.8, 1.9, 0.1)
		&"slash":
			var cut := smoothstep(0.18, 0.5, t)
			_torso.rotation.y += lerpf(-0.6, 0.7, cut) * (1.0 - smoothstep(0.7, 1.0, t))
			_arm(1, lerpf(2.6, 0.5, cut), lerpf(0.9, 0.15, cut), lerpf(0.5, -0.35, cut))
		&"windup":
			var raised := smoothstep(0.0, 0.5, t)
			_torso.rotation += Vector3(0.12, -0.45, 0) * raised
			_arm(1, 2.7 * raised, 0.9 * raised, 0.35)
		&"hurt":
			var jolt := 1.0 - smoothstep(0.1, 1.0, t)
			_torso.rotation.x += 0.45 * jolt
			_head.rotation.x += 0.3 * jolt
			_arm(0, 0.5 * jolt, 0.9, 0.5 * jolt)
			_arm(1, 0.4 * jolt, 0.8, 0.5 * jolt)
		&"dodge":
			var low := sin(t * PI)
			_lower(0.26 * low)
			_torso.rotation.x -= 0.75 * low
			_arm(0, -0.5 * low, 1.3, 0.2)
			_arm(1, -0.5 * low, 1.3, 0.2)
		&"pick":
			var down := sin(t * PI)
			_lower(0.34 * down)
			_torso.rotation.x -= 0.85 * down
			_arm(1, 0.9 * down, 0.1, 0.05)


func _show_pose() -> void:
	if _pose_blend <= 0.0:
		return
	var k := smoothstep(0.0, 1.0, _pose_blend)
	match _shown_pose:
		&"down":
			_body.rotation.x = PI / 2.0 * k
			_body.position.y = lerpf(_body.position.y, 0.16, k)
			for leg in _legs:
				leg.rotation.x = lerpf(leg.rotation.x, 0.15, k)
				(leg.get_child(1) as Node3D).rotation.x = -0.3 * k
			_arm(0, 0.3, 0.3, 0.8 * k)
			_arm(1, -0.2, 0.5, 1.0 * k)
		&"tied":
			_lower(0.52 * k)
			_torso.rotation.x = -0.25 * k + sin(Time.get_ticks_msec() / 300.0) * 0.03
			_arm(0, -0.75 * k, 0.5, -0.25)
			_arm(1, -0.75 * k, 0.5, -0.25)
		&"crouch":
			_lower(0.3 * k)
			_torso.rotation.x -= 0.5 * k


## Bends the knees, keeping both feet where they are.
func _lower(amount: float) -> void:
	_body.position.y -= amount
	for i in 2:
		_aim_leg(i, _feet[i])


func _joint(parent: Node3D, at: Vector3) -> Node3D:
	var joint := Node3D.new()
	joint.position = at
	parent.add_child(joint)
	return joint


func _limb(parent: Node3D, top: float, bottom: float, length: float, color: Color) -> void:
	Shapes.tube(parent, bottom, top, length, Vector3(0, -length / 2.0, 0), color)
