class_name StoryActor
extends Person
## A person who follows directions in a cutscene: walks to a place, changes pose without jumps,
## looks at things and stretches the arms. Whoever directs calls `live` once per frame.

const TURNING := 8.0
const WALK_CHANGE := 5.0
## Farthest the neck and the head turn, in radians each.
const NECK_LIMIT := 0.5
## Bones that aim, and the end of each one.
const LIMBS := {
	"LeftArm": [["LeftUpperArm", "LeftLowerArm"], ["LeftLowerArm", "LeftHand"]],
	"RightArm": [["RightUpperArm", "RightLowerArm"], ["RightLowerArm", "RightHand"]],
	"LeftLeg": [["LeftUpperLeg", "LeftLowerLeg"], ["LeftLowerLeg", "LeftFoot"]],
	"RightLeg": [["RightUpperLeg", "RightLowerLeg"], ["RightLowerLeg", "RightFoot"]],
}
## Where the wrists meet when they are tied, from the chest bone: down and back, in metres.
const TIED_WRISTS := Vector3(0, -0.12, -0.19)
## Right eye measured from the head bone, in metres. Who is not here never closes the eyes.
const EYES := {
	"Female_Adult_08": Vector3(0.032, 0.09, 0.097),
	"Male_Adult_20": Vector3(0.034, 0.098, 0.1),
	"Male_Child_01": Vector3(0.0265, 0.077, 0.079),
}
const BLINK_EVERY := 3.7
const BLINK_SECONDS := 0.13

## Falls to one side, in radians, around the point it stands on.
var roll := 0.0
## Leans the chest forward (positive) or back, in radians.
var lean := 0.0
var has_eyes_closed := false
## The hands stay together behind the back.
var is_tied := false

var _goal := Vector3.ZERO
var _pace := 0.0
var _speed := 0.0
var _yaw := 0.0
var _is_backwards := false
var _gaze: Variant = null
var _gaze_weight := 0.0
var _struggle := 0.0
## Limb: [point, weight, whether it was asked in this frame, bend, fingers].
var _reaches := {}
## The body when a change of pose began: turns of the bones, and the hips and legs in the world.
var _old_turns: Array[Quaternion] = []
var _old_hips := Transform3D.IDENTITY
var _old_knees := {}
var _old_feet := {}
var _change := 1.0
var _change_seconds := 1.0
var _is_falling := false
var _lids: Node3D
var _blink := randf() * BLINK_EVERY


func dress(who: String, dyes := {}, dirt := 0.3, tall := 1.0) -> void:
	super(who, dyes, dirt, tall)
	# In the cutscenes "crouch" is one knee on the ground, without standing up at the end.
	var kneel: AnimationNodeAnimation = (_tree.tree_root as AnimationNodeBlendTree).get_node("crouch")
	kneel.animation = "people/kneel"
	kneel.use_custom_timeline = true
	kneel.stretch_time_scale = false
	kneel.start_offset = 1.3
	kneel.timeline_length = 2.4
	kneel.loop_mode = Animation.LOOP_PINGPONG
	# And "down" is already on the ground: the captured fall begins standing.
	var lying: AnimationNodeAnimation = (_tree.tree_root as AnimationNodeBlendTree).get_node("die")
	lying.use_custom_timeline = true
	lying.stretch_time_scale = false
	lying.start_offset = 2.2
	lying.timeline_length = 0.2
	if EYES.has(who):
		_make_lids(who, dyes)


## Appears somewhere, already in a pose and forgetting earlier directions.
func place(at: Vector3, yaw: float, pose := &"") -> void:
	position = at
	rotation = Vector3(0, yaw, 0)
	_yaw = yaw
	_pace = 0.0
	_speed = 0.0
	_is_backwards = false
	_change = 1.0
	_gaze = null
	_reaches.clear()
	_struggle = 0.0
	roll = 0.0
	lean = 0.0
	has_eyes_closed = false
	is_tied = false
	set_pose(pose)
	for i in 30:
		live(0.1)


## Walks in a straight line. `is_backwards` keeps looking at the place it leaves.
func walk_to(goal: Vector3, pace: float, is_backwards := false) -> void:
	_goal = goal
	_pace = pace
	_is_backwards = is_backwards


func face(point: Vector3) -> void:
	_yaw = _yaw_to(point - position)


## Goes to another pose of Person.POSES in this many seconds.
func change_pose(pose: StringName, seconds: float) -> void:
	_old_turns.clear()
	for bone in _skeleton.get_bone_count():
		_old_turns.append(_skeleton.get_bone_pose_rotation(bone))
	_old_hips = _in_world("Hips")
	for limb: String in ["LeftLeg", "RightLeg"]:
		_old_knees[limb] = bone_at(LIMBS[limb][0][1])
		_old_feet[limb] = _in_world(LIMBS[limb][1][1])
	_change = 0.0
	_change_seconds = seconds
	_is_falling = false
	set_pose(pose)


## Goes to a pose in another place, without walking. `is_falling` gains speed until the ground.
func shift_to(at: Vector3, yaw: float, side: float, pose: StringName, seconds: float, is_falling := false) -> void:
	change_pose(pose, seconds)
	_is_falling = is_falling
	position = at
	rotation.y = yaw
	_yaw = yaw
	roll = side


## Looks at a global point until told otherwise. Null looks ahead.
func look_to(point: Variant) -> void:
	if point != null:
		_gaze = point
	_gaze_weight = 0.0 if point == null else 1.0


## Puts the end of one of LIMBS on a global point, or as near as it gets. It lasts one frame.
## `bend` is where the elbow or the knee points to, and `fingers` lays the hand flat that way.
func reach(limb: String, point: Vector3, bend := Vector3.ZERO, fingers := Vector3.ZERO) -> void:
	var weight: float = _reaches[limb][1] if _reaches.has(limb) else 0.0
	_reaches[limb] = [point, weight, true, bend, fingers]


## Pulls once against the ropes.
func struggle() -> void:
	_struggle = 1.0


## The limbs that were just told to reach are already there. For the first instant of a shot.
func settle() -> void:
	for limb: String in _reaches:
		_reaches[limb][1] = 1.0
	live(0.001)


func bone_at(bone: String) -> Vector3:
	return _in_world(bone).origin


## Axes of a part of the body in the world, as if it stood: Y up, Z to its front and X to its left.
func axes_of(bone: String) -> Basis:
	return (_in_world(bone).basis * _skeleton.get_bone_global_rest(_skeleton.find_bone(bone)).basis.inverse()).orthonormalized()


## A place that follows a bone. Its axes are those of a standing body: Y up and Z to the front.
func pin(bone: String) -> Node3D:
	var follower := BoneAttachment3D.new()
	follower.bone_name = bone
	_skeleton.add_child(follower)
	var place_there := Node3D.new()
	place_there.basis = _skeleton.get_bone_global_rest(_skeleton.find_bone(bone)).basis.inverse()
	follower.add_child(place_there)
	return place_there


func live(delta: float) -> void:
	if _lids:
		_blink = fmod(_blink + delta, BLINK_EVERY)
		_lids.visible = has_eyes_closed or _blink < BLINK_SECONDS
	_walk(delta)
	rotation = Vector3(0, lerp_angle(rotation.y, _yaw, 1.0 - exp(-TURNING * delta)), roll)
	advance(-_speed if _is_backwards else _speed, delta)
	_finish_change(delta)
	_struggle = maxf(_struggle - delta * 1.6, 0.0)
	var bend := lean + 0.3 * _struggle * sin(_struggle * 14.0)
	if bend:
		_turn_bone("Spine", Quaternion(Vector3.RIGHT, bend))
	if _gaze != null:
		_turn_head()
	for limb: String in _reaches:
		var data: Array = _reaches[limb]
		data[1] = move_toward(data[1], 1.0 if data[2] else 0.0, delta * 3.0)
		data[2] = false
		var weight := smoothstep(0.0, 1.0, data[1])
		_stretch(limb, data[0], weight, data[3])
		if data[4]:
			_lay_hand(LIMBS[limb][1][1], data[4], weight)
	if is_tied:
		_tie_arms()


## The models cannot close their eyes: small pieces of skin cover them.
func _make_lids(who: String, dyes: Dictionary) -> void:
	_lids = pin("Head")
	var means: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(FOLDER + who + ".json"))
	var skin: Color = dyes.get("skin", Color(means.skin[0], means.skin[1], means.skin[2]).linear_to_srgb())
	for side: float in [-1.0, 1.0]:
		var eye: Vector3 = EYES[who] * Vector3(side, 1, 1)
		Shapes.ball(_lids, Vector3(0.034, 0.017, 0.018), eye, skin.darkened(0.12), 16)
		Shapes.ball(_lids, Vector3(0.031, 0.003, 0.0185), eye + Vector3(0, -0.0055, 0), Color("241712"), 16)


func _walk(delta: float) -> void:
	var to := _goal - position
	var left := Vector2(to.x, to.z).length()
	if _pace == 0.0 or left < 0.02:
		_pace = 0.0
		_speed = 0.0
		return
	# Slows down when it arrives.
	_speed = move_toward(_speed, minf(_pace, left * 4.0 + 0.2), WALK_CHANGE * delta)
	var step := minf(_speed * delta, left)
	_speed = step / delta
	position += to * step / left
	_yaw = _yaw_to(-to if _is_backwards else to)


## Blends in the world and not inside the body, so that the feet stay on the ground and the hips go
## straight from one pose to the other.
func _finish_change(delta: float) -> void:
	if _change >= 1.0:
		return
	_change = minf(_change + delta / _change_seconds, 1.0)
	var weight := _change * _change if _is_falling else smoothstep(0.0, 1.0, _change)
	var knees := {}
	var feet := {}
	for limb: String in _old_feet:
		knees[limb] = (_old_knees[limb] as Vector3).lerp(bone_at(LIMBS[limb][0][1]), weight)
		feet[limb] = _blend(_old_feet[limb], _in_world(LIMBS[limb][1][1]), weight)
	var hips := _skeleton.global_transform.affine_inverse() * _blend(_old_hips, _in_world("Hips"), weight)
	for bone in range(1, _old_turns.size()):
		_skeleton.set_bone_pose_rotation(bone, _old_turns[bone].slerp(_skeleton.get_bone_pose_rotation(bone), weight))
	_skeleton.set_bone_pose_position(0, hips.origin)
	_skeleton.set_bone_pose_rotation(0, hips.basis.get_rotation_quaternion())
	for limb: String in feet:
		var foot: Transform3D = feet[limb]
		_stretch(limb, foot.origin, 1.0, knees[limb] - bone_at(LIMBS[limb][0][0]))
		_turn_to(LIMBS[limb][1][1], foot.basis, 1.0)


static func _blend(from: Transform3D, to: Transform3D, weight: float) -> Transform3D:
	var turn := from.basis.get_rotation_quaternion().slerp(to.basis.get_rotation_quaternion(), weight)
	return Transform3D(Basis(turn), from.origin.lerp(to.origin, weight))


func _tie_arms() -> void:
	var axes := axes_of("Chest")
	var wrists := bone_at("Chest") + axes * TIED_WRISTS * _size
	for side: float in [-1.0, 1.0]:
		var limb := "LeftArm" if side > 0.0 else "RightArm"
		_stretch(limb, wrists + axes.x * side * 0.035, 1.0, axes.x * side - axes.z)


func _turn_head() -> void:
	for title: String in ["Neck", "Head"]:
		var bone := _skeleton.find_bone(title)
		var pose := _skeleton.get_bone_global_pose(bone)
		var ahead := pose.basis * _skeleton.get_bone_global_rest(bone).basis.inverse() * Vector3.BACK
		var turn := Quaternion(ahead.normalized(), _way_from(pose.origin, _gaze))
		var limit := minf(1.0, NECK_LIMIT / maxf(turn.get_angle(), 0.01))
		_turn_bone(title, Quaternion.IDENTITY.slerp(turn, limit * _gaze_weight))


## Bends the limb like a triangle whose sides are the two bones and the way to the point.
func _stretch(limb: String, point: Vector3, weight: float, bend := Vector3.ZERO) -> void:
	var parts: Array = LIMBS[limb]
	var root := bone_at(parts[0][0])
	var middle := bone_at(parts[0][1])
	var upper := root.distance_to(middle)
	var lower := middle.distance_to(bone_at(parts[1][1]))
	var way := (point - root).normalized()
	var far := clampf(root.distance_to(point), absf(upper - lower) + 0.02, (upper + lower) * 0.998)
	var side := (bend if bend else middle - root).slide(way)
	if side.length() < 0.01:
		side = axes_of("Hips").z.slide(way)
	var along := (upper * upper + far * far - lower * lower) / (2.0 * far)
	middle = root + way * along + side.normalized() * sqrt(maxf(upper * upper - along * along, 0.0))
	_aim(parts[0], middle, weight)
	_aim(parts[1], root + way * far, weight)


## Turns a bone so that its end goes towards a global point.
func _aim(part: Array, point: Vector3, weight: float) -> void:
	var from := _skeleton.get_bone_global_pose(_skeleton.find_bone(part[0])).origin
	var to := _skeleton.get_bone_global_pose(_skeleton.find_bone(part[1])).origin
	var turn := Quaternion((to - from).normalized(), _way_from(from, point))
	_turn_bone(part[0], Quaternion.IDENTITY.slerp(turn, weight))


## The palm on the ground, with the fingers towards a global direction.
func _lay_hand(bone: String, fingers: Vector3, weight: float) -> void:
	var x := fingers.slide(Vector3.UP).normalized()
	_turn_to(bone, Basis(x, Vector3.DOWN, x.cross(Vector3.DOWN)), weight)


## Gives a bone these axes of the world.
func _turn_to(bone: String, axes: Basis, weight: float) -> void:
	var now := _skeleton.get_bone_global_pose(_skeleton.find_bone(bone)).basis.get_rotation_quaternion()
	var wanted := (_skeleton.global_basis.inverse() * axes).get_rotation_quaternion()
	_turn_bone(bone, Quaternion.IDENTITY.slerp(wanted * now.inverse(), weight))


## Turns a bone, and everything that hangs from it, in the space of the skeleton.
func _turn_bone(title: String, turn: Quaternion) -> void:
	var bone := _skeleton.find_bone(title)
	var above := _skeleton.get_bone_global_pose(_skeleton.get_bone_parent(bone)).basis.get_rotation_quaternion()
	var now := _skeleton.get_bone_global_pose(bone).basis.get_rotation_quaternion()
	# Only the turn is written: the motion clips never restore a length or a size.
	_skeleton.set_bone_pose_rotation(bone, above.inverse() * turn * now)


func _way_from(origin: Vector3, point: Vector3) -> Vector3:
	return (_skeleton.global_transform.affine_inverse() * point - origin).normalized()


func _in_world(bone: String) -> Transform3D:
	return _skeleton.global_transform * _skeleton.get_bone_global_pose(_skeleton.find_bone(bone))


func _yaw_to(way: Vector3) -> float:
	return atan2(-way.x, -way.z)
