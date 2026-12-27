class_name Person
extends Node3D
## A real-looking human: body, clothes and captured motion. It only knows how to look;
## whoever owns it says how fast it goes and what it does. The body faces -Z.

const FOLDER := "res://3d/people/"
## Actions: clip, first second, last second, rate. Rate 0 fits the clip in the time given to `play`.
const ACTIONS := {
	&"punch": ["punch", 0.05, 0.75, 1.2],
	&"slash": ["slash", 0.18, 1.1, 1.3],
	&"windup": ["slash", 0.0, 0.32, 0.0],
	&"strike": ["slash", 0.32, 1.25, 1.2],
	&"hurt": ["hurt", 0.0, 0.33, 0.85],
	&"dodge": ["roll", 0.12, 1.15, 0.0],
	&"pick": ["pick", 0.0, 0.83, 1.3],
	&"use": ["use", 0.0, 1.4, 1.2],
}
## Poses that last: "" walks and runs.
const POSES := {&"": "move", &"down": "die", &"tied": "tied", &"crouch": "crouch"}
## Real tones for the choices of the character creator, in the same order.
const SKINS := [Color("e0b294"), Color("c68f69"), Color("99633f"), Color("5e3a26")]
const HAIRS := [Color("38241a"), Color("6e4526"), Color("b8935a"), Color("84351c"), Color("8f8c88")]
const CLOTHES := [Color("7c3631"), Color("3a5068"), Color("94783f"), Color("54486a"), Color("a5a196")]
const SHADER := preload("res://3d/visuals/person.gdshader")
## In the hand bone X runs along the fingers and Z towards the thumb: things are held across the
## palm, pointing forward and a little down.
const GRIP := Transform3D(Vector3(0, -1, 0), Vector3(-0.35, 0, -0.94), Vector3(0.94, 0, -0.35), Vector3(0.08, 0.03, 0))
## Height of the toes, over the ground, up to which a foot carries weight.
const PLANTED := 0.012
## Metres from the camera where nobody can be seen, so the body stays still. The camera of the game
## goes 16 metres away, and the top of its picture shows the ground at 24.
const UNSEEN := 32.0
const GAITS := ["idle", "walk", "run", "sprint"]

static var _libraries := {}
static var _facts := {}

var _sex := "f"
var _skeleton: Skeleton3D
var _tree: AnimationTree
var _clip: AnimationNodeAnimation
var _held: BoneAttachment3D
var _pose := &""
var _size := 1.0


## `who` is a file of the people folder. `dyes` may have "skin", "hair" and "clothes".
## `tall` makes the whole body bigger.
## Must be called before anything else.
func dress(who: String, dyes := {}, dirt := 0.3, tall := 1.0) -> void:
	for child in get_children():
		child.free()
	var body: Node3D = (load(FOLDER + who + ".glb") as PackedScene).instantiate()
	body.rotation.y = PI
	body.scale = Vector3.ONE * tall
	add_child(body)
	_paint(body, who, dyes, dirt)
	_sex = "f" if who.contains("Female") else "m"
	_skeleton = body.find_children("*", "Skeleton3D")[0]
	_load_motion(_sex)
	# Shorter people move their hips less.
	_size = _skeleton.get_bone_global_rest(_skeleton.find_bone("Hips")).origin.y / float(_facts[_sex].hips)
	_skeleton.motion_scale = _size
	_size *= tall
	_held = BoneAttachment3D.new()
	_held.bone_name = "RightHand"
	_skeleton.add_child(_held)
	_build_tree(body)
	_tree.advance(randf() * 2.0)


## Puts something in the right hand, or empties it with null.
func hold(item: Node3D) -> void:
	for child in _held.get_children():
		child.free()
	if item:
		_held.add_child(item)
		item.transform = GRIP


## Moves the body. `speed` is metres per second along the way it faces. `always` is for whoever
## advances only once and cannot wait for the camera to come near.
func advance(speed: float, delta: float, always := false) -> void:
	var camera := get_viewport().get_camera_3d()
	if not always and camera and camera.global_position.distance_to(global_position) > UNSEEN:
		return
	var pace := absf(speed) / _size
	_tree.set("parameters/move/blend_position", pace)
	_tree.set("parameters/pace/scale", _rate(pace) * signf(speed) if pace > 0.05 else 1.0)
	_tree.advance(delta)


## Plays an action of ACTIONS once, over whatever the body is doing.
func play(action: StringName, seconds := 0.0) -> void:
	var data: Array = ACTIONS[action]
	_clip.animation = "people/" + data[0]
	_clip.start_offset = data[1]
	_clip.timeline_length = data[2] - data[1]
	_tree.set("parameters/speed/scale", data[3] if data[3] else (data[2] - data[1]) / seconds)
	_tree.set("parameters/act/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_FIRE)


## The pose the body is really in, which changes only when it advances.
func shown_pose() -> StringName:
	return _tree.get("parameters/pose/current_state")


## Holds a pose of POSES until it is set to "".
func set_pose(pose: StringName) -> void:
	if pose == _pose or _tree == null:
		return
	_pose = pose
	_tree.set("parameters/act/request", AnimationNodeOneShot.ONE_SHOT_REQUEST_FADE_OUT)
	_tree.set("parameters/pose/transition_request", POSES[pose])


func _paint(body: Node3D, who: String, dyes: Dictionary, dirt: float) -> void:
	var means: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(FOLDER + who + ".json"))
	for mesh: MeshInstance3D in body.find_children("*", "MeshInstance3D"):
		for i in mesh.mesh.get_surface_count():
			var plain: BaseMaterial3D = mesh.mesh.surface_get_material(i)
			var part := plain.resource_name.get_slice(".", 0)
			var made := ShaderMaterial.new()
			made.shader = SHADER
			made.set_shader_parameter("photo", plain.albedo_texture)
			made.set_shader_parameter("relief", plain.normal_texture)
			made.set_shader_parameter("rough", plain.roughness)
			made.set_shader_parameter("dirt", dirt)
			made.set_shader_parameter("is_hair", part == "opacity")
			var mask := "%s%s_mask_%s.png" % [FOLDER, who, part]
			if ResourceLoader.exists(mask):
				made.set_shader_parameter("parts", load(mask))
			for key: String in dyes:
				made.set_shader_parameter(key, dyes[key])
				if means.has(key):
					made.set_shader_parameter(key + "_mean", Vector3(means[key][0], means[key][1], means[key][2]))
			mesh.set_surface_override_material(i, made)


func skeleton() -> Skeleton3D:
	return _skeleton


## 0 left, 1 right, or -1 when no foot carries the weight.
func planted_foot() -> int:
	var heights := [foot_position(0).y, foot_position(1).y]
	var lowest := 0 if heights[0] < heights[1] else 1
	return lowest if heights[lowest] - global_position.y < PLANTED * _size else -1


func foot_position(foot: int) -> Vector3:
	var bone := _skeleton.find_bone(["LeftToes", "RightToes"][foot])
	return _skeleton.global_transform * _skeleton.get_bone_global_pose(bone).origin


## How much faster than captured the gait must go so that the feet do not slide.
func _rate(pace: float) -> float:
	var facts: Dictionary = _facts[_sex]
	for i in GAITS.size() - 1:
		var slow: Dictionary = facts[GAITS[i]]
		var fast: Dictionary = facts[GAITS[i + 1]]
		if pace > fast.speed and i < GAITS.size() - 2:
			continue
		var mix := clampf(inverse_lerp(slow.speed, fast.speed, pace), 0.0, 1.0)
		var stride := lerpf(slow.speed * slow.seconds, fast.speed * fast.seconds, mix)
		return pace * lerpf(slow.seconds, fast.seconds, mix) / stride
	return 1.0


## Motion shared by everybody of the same sex. Only turns are kept, plus the movement of the hips,
## so that a clip never changes the length of a limb.
static func _load_motion(sex: String) -> void:
	if _libraries.has(sex):
		return
	var facts: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(FOLDER + "motion_%s.json" % sex))
	var scene: Node = (load(FOLDER + "motion_%s.glb" % sex) as PackedScene).instantiate()
	var source: AnimationPlayer = scene.find_children("*", "AnimationPlayer")[0]
	var library := AnimationLibrary.new()
	for title in source.get_animation_list():
		var clip: Animation = source.get_animation(title).duplicate()
		for i in range(clip.get_track_count() - 1, -1, -1):
			var is_hips := str(clip.track_get_path(i)).ends_with(":Hips")
			var type := clip.track_get_type(i)
			if type == Animation.TYPE_SCALE_3D or (type == Animation.TYPE_POSITION_3D and not is_hips):
				clip.remove_track(i)
		clip.loop_mode = Animation.LOOP_LINEAR if facts[title].loops else Animation.LOOP_NONE
		library.add_animation(title, clip)
	scene.free()
	_libraries[sex] = library
	_facts[sex] = facts


func _build_tree(body: Node3D) -> void:
	var tree := AnimationNodeBlendTree.new()
	var move := AnimationNodeBlendSpace1D.new()
	move.max_space = 10.0
	move.sync_mode = AnimationNodeBlendSpace1D.SYNC_MODE_CYCLIC_MUTABLE
	for gait: String in GAITS:
		move.add_blend_point(_animation(gait), _facts[_sex][gait].speed, -1, gait)
	tree.add_node(&"move", move)
	tree.add_node(&"pace", AnimationNodeTimeScale.new())
	tree.connect_node(&"pace", 0, &"move")
	var pose := AnimationNodeTransition.new()
	pose.xfade_time = 0.18
	pose.input_count = POSES.size()
	tree.add_node(&"pose", pose)
	for i in POSES.size():
		var title: String = POSES.values()[i]
		pose.set_input_name(i, title)
		if title != "move":
			tree.add_node(title, _animation(title))
		tree.connect_node(&"pose", i, &"pace" if title == "move" else StringName(title))
	_clip = _animation("punch")
	_clip.use_custom_timeline = true
	_clip.stretch_time_scale = false
	tree.add_node(&"clip", _clip)
	tree.add_node(&"speed", AnimationNodeTimeScale.new())
	tree.connect_node(&"speed", 0, &"clip")
	var act := AnimationNodeOneShot.new()
	act.fadein_time = 0.06
	act.fadeout_time = 0.2
	tree.add_node(&"act", act)
	tree.connect_node(&"act", 0, &"pose")
	tree.connect_node(&"act", 1, &"speed")
	tree.connect_node(&"output", 0, &"act")
	_tree = AnimationTree.new()
	_tree.add_animation_library("people", _libraries[_sex])
	_tree.tree_root = tree
	_tree.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	body.add_child(_tree)
	_tree.root_node = _tree.get_path_to(body)
	_tree.active = true


static func _animation(clip: String) -> AnimationNodeAnimation:
	var node := AnimationNodeAnimation.new()
	node.animation = "people/" + clip
	return node
