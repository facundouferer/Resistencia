class_name StoryStage3D
extends Node3D
## Acts the cutscenes with the people of the 3D game. Each shot has two functions: `_start_` puts
## everybody in place and `_play_` directs them. A shot is always acted from its beginning.

## Middle of the clothes shop, where the protagonist faces the raiders.
const STAND := Vector3(-1.7, 0, 0)
## Where the protagonist lies unconscious, on the right side with the head towards +Z.
const FAINTED := Vector3(-1.5, 0.17, -0.55)
const ON_ONE_SIDE := -1.35
const HERO_BED := Vector3(-2.6, StorySet.BED, -0.42)
const SON_BED := Vector3(-2.72, StorySet.BED, 0.44)
const TO_STREET := -PI / 2.0
const TO_BEDS := PI / 2.0
const SON := "Male_Child_01"
const COLLECTORS := ["Business_Male_04", "Male_Adult_04"]
const COLLECTOR_AT := Vector3(1.2, 0, 0)
## When the club lands, in the shot of the blow.
const BLOW := 1.0
const ROPE := 0.007
const ROPE_COLOR := Color("b59a68")
## From the chest bone to the surface of each body with the arms tied, from the front to the back
## in steps of an eighth of a half turn.
const GIRTHS := [
	[0.11, 0.115, 0.14, 0.145, 0.16, 0.22, 0.275, 0.21, 0.2],
	[0.175, 0.175, 0.18, 0.195, 0.225, 0.285, 0.315, 0.24, 0.22],
]
const KEYS_AT := Vector3(0.55, 0.02, 0.15)
const LAPACHO := Color("f08fb8")
const SETS := {
	"flood": "flood", "asleep": "shop", "break_in": "shop", "blow": "shop", "tie": "shop", "taken": "shop",
	"faint": "shop", "night_falls": "shop", "toll": "toll", "toll_talk": "toll", "far_bank": "far_bank",
}

var shot := ""
var time := 0.0

var _before := 0.0
var _place := ""
var _set: StorySet
var _hero: StoryActor
var _son: StoryActor
var _raiders: Array[StoryActor] = []
var _collector: StoryActor
var _ropes: Array[Node3D] = []
## Models loaded ahead, kept until the end of the story.
var _models: Array[Resource] = []


## The people of the shop are heavy: better a wait before the story than a stop in the middle.
## Not in the background: skipping shots while Godot loads there froze the game.
func _ready() -> void:
	if GameState.story != "intro":
		return
	for who: String in [Hero.BODIES[int(GameState.data.look.body)], SON] + Raider.LOOKS.slice(0, 3):
		_models.append(load(Person.FOLDER + who + ".glb"))


## Prepares a shot. The set and its people stay while the next shots happen in the same place.
func begin(id: String) -> void:
	shot = id
	time = 0.0
	_before = 0.0
	if _place != SETS[id]:
		_change_set(SETS[id])
	call("_start_" + id)
	step(0.0)
	for actor in _actors():
		actor.settle()


func step(delta: float) -> void:
	_before = time
	time += delta
	call("_play_" + shot)
	if delta > 0.0:
		for actor in _actors():
			actor.live(delta)


## How much of the unconscious afternoon has gone by, from 0 to 1.
func day_passed() -> float:
	return _ramp(0.8, 4.8)


func _change_set(place: String) -> void:
	if _set:
		_set.free()
	_raiders.clear()
	_ropes.clear()
	_hero = null
	_son = null
	_collector = null
	_place = place
	_set = StorySet.new()
	add_child(_set)
	_set.build(place)
	match place:
		"shop":
			_cast_hero()
			_son = _cast(SON, {}, 0.2)
			for i in 3:
				_raiders.append(_cast(Raider.LOOKS[i], {"clothes": Raider.DYES[i]}, 0.75))
				_raiders[i].hold(_club())
				_pin_flower(_raiders[i])
		"toll":
			_cast_hero()
			for who: String in COLLECTORS:
				if _collector == null and ResourceLoader.exists(Person.FOLDER + who + ".glb"):
					_collector = _cast(who, {}, 0.6)


func _cast(who: String, dyes: Dictionary, dirt: float) -> StoryActor:
	var actor := StoryActor.new()
	_set.add_child(actor)
	actor.dress(who, dyes, dirt)
	return actor


func _cast_hero() -> void:
	var look: Dictionary = GameState.data.look
	_hero = _cast(Hero.BODIES[int(look.body)], Hero.dyes(look), 0.3)
	_ropes.append(_wrist_rope())
	for up: float in [0.1, 0.122, 0.078]:
		_ropes.append(_rope(up))


func _actors() -> Array[StoryActor]:
	var all: Array[StoryActor] = _raiders.duplicate()
	for actor: StoryActor in [_hero, _son, _collector]:
		if actor:
			all.append(actor)
	return all


# Opening


## Years go by: days and nights, the water climbs and the jungle grows.
func _start_flood() -> void:
	_set.aim_sun(-0.7, 0.5)


func _play_flood() -> void:
	_set.show_daylight(0.4 - 0.3 * cos(time * TAU / 2.7))
	if fmod(time + 1.2, 3.1) < 0.09:
		_set.night.environment.ambient_light_energy = 2.5
	_set.water.position.y = lerpf(0.02, 0.85, _ramp(0.3, 7.5))
	for i in _set.jungle.size():
		_set.jungle[i].scale = Vector3.ONE * lerpf(0.15, 1.0, _ramp(i * 0.25, 4.5 + i * 0.35))
	for i in _set.floating.size():
		_set.floating[i].position.y = 0.02 + 0.03 * sin(time * 1.7 + i * 2.0)
		_set.floating[i].rotation.z = 0.05 * sin(time * 1.3 + i)


func _start_asleep() -> void:
	_go_to_bed()
	_light_shop(0.75)


func _play_asleep() -> void:
	_sleep(_hero, 0, 4.2)
	_sleep(_son, 1, 3.4)


## The shutter shakes, falls, and three raiders run in. The protagonist gets between them and the son.
func _start_break_in() -> void:
	_go_to_bed()
	_light_shop(1.0)
	_set.shutter.rotation.z = 0.0
	for i in 3:
		_raiders[i].place(Vector3(6.3 + i * 0.8, 0, [0.1, -0.7, 0.8][i]), TO_BEDS)


func _play_break_in() -> void:
	_sleep(_hero, 0, 4.2, 1.0 - _ramp(0.6, 1.3))
	_sleep(_son, 1, 3.4, 1.0 - _ramp(1.2, 1.9))
	var shake := 0.0
	for knock: float in [0.5, 1.2]:
		shake += sin(time * 90.0) * 0.035 * (1.0 - _ramp(knock, knock + 0.35)) * float(time > knock)
	var fall := clampf((time - 1.9) / 0.45, 0.0, 1.0)
	_set.shutter.rotation.z = shake + fall * fall * PI / 2.0
	_set.door_light.light_energy = 22.0 * _ramp(1.9, 2.2)
	if _at(0.6):
		_hero.look_to(Vector3(4.5, 1.3, 0))
		_hero.change_pose(&"crouch", 0.9)
	if _at(1.25):
		_son.look_to(Vector3(4.5, 1.3, 0))
		_son.change_pose(&"crouch", 0.8)
	if _at(1.9):
		Impact.burst(_set, Vector3(4.3, 1.0, 0), Color("9a8f80"), 40)
	if _at(2.0):
		_hero.change_pose(&"", 0.8)
		for i in 3:
			_raiders[i].walk_to([Vector3(-0.35, 0, 0), Vector3(0.3, 0, -1.15), Vector3(0.55, 0, 1.15)][i], 2.9 - i * 0.15)
	if _at(2.3):
		_son.change_pose(&"", 0.8)
	if _at(2.6):
		_hero.walk_to(STAND, 1.3)
	if _at(3.0):
		_son.walk_to(Vector3(-2.45, StorySet.BED, 0.3), 0.6)
	if time > 2.6:
		_hero.look_to(_raiders[0].bone_at("Head"))
		_son.look_to(_raiders[2].bone_at("Head"))
	if time > 3.6:
		# Keeps the son behind with an arm.
		_hero.reach("RightArm", _hero.position + Vector3(-0.35, 0.95, 0.6))
	for raider in _raiders:
		raider.look_to(_hero.bone_at("Head"))


func _start_blow() -> void:
	_open_shop()
	_hero.place(STAND, TO_STREET)
	_son.place(Vector3(-2.5, StorySet.BED, 0.5), TO_STREET)
	_raiders[0].place(Vector3(-0.55, 0, 0), TO_BEDS)
	_raiders[1].place(Vector3(0.3, 0, -1.15), TO_BEDS)
	_raiders[2].place(Vector3(1.3, 0, -0.3), TO_BEDS)


func _play_blow() -> void:
	_look_at_hero()
	_son.look_to(_hero.bone_at("Head"))
	if _at(0.25):
		# Longer than the wait, so that the blow continues it.
		_raiders[0].play(&"windup", 0.95)
	if _at(0.9):
		_raiders[0].play(&"strike")
	if time > 0.88 and time < 1.3:
		# The captured swing goes to the legs: this one is for the head.
		_raiders[0].reach("RightArm", _hero.bone_at("Head") + Vector3(0.55, -0.05, -0.1))
	_raiders[0].lean = -0.3 * _ramp(0.85, 1.0) * (1.0 - _ramp(1.3, 1.8))
	if _at(BLOW):
		_hero.play(&"hurt")
		Impact.burst(_set, _hero.bone_at("Head"), Color("ffcf7a"))
	if _at(BLOW + 0.2):
		_hero.change_pose(&"tied", 0.75)
	if time < BLOW:
		_hero.look_to(_raiders[0].bone_at("Head"))
	elif time < BLOW + 0.1:
		_hero.look_to(STAND + Vector3(0.6, 0, -0.5))
	if time > 1.4:
		_son.reach("RightArm", _hero.bone_at("Chest"))


## One raider ties the hands behind the back while another holds the son.
func _start_tie() -> void:
	_open_shop()
	_kneel_hero()
	_raiders[0].place(Vector3(0.1, 0, -1.6), TO_BEDS)
	_raiders[1].place(STAND + Vector3(-0.72, 0, 0.12), TO_STREET, &"crouch")
	_son.place(Vector3(-1.35, 0, -1.5), PI)
	_raiders[2].place(Vector3(-1.35, 0, -1.95), PI)
	_raiders[1].hold(null)
	_raiders[2].hold(null)


func _play_tie() -> void:
	_look_at_hero()
	for i in 2:
		var pull: float = [0.6, 1.7][i]
		if _at(pull):
			_hero.struggle()
			_show_ropes(i * 2 + 2)
	var tug := 0.09 * maxf(sin((time - 0.35) * TAU / 1.1), 0.0)
	var wrists := (_hero.bone_at("LeftHand") + _hero.bone_at("RightHand")) / 2.0
	_raiders[1].look_to(wrists)
	_raiders[1].reach("LeftArm", wrists + Vector3(-tug, 0.03, -0.06 - tug))
	_raiders[1].reach("RightArm", wrists + Vector3(-tug, 0.03, 0.06 + tug))
	_hero.look_to(Vector3(0.6, 1.0, 0.7))
	_hold_son()


## A raider drags the son out to the street, both backwards, while he stretches an arm to the hero.
func _start_taken() -> void:
	_open_shop()
	_kneel_hero()
	_show_ropes()
	_son.place(Vector3(-0.5, 0, -0.1), TO_BEDS)
	_raiders[2].place(Vector3(-0.08, 0, -0.12), TO_BEDS)
	_raiders[2].hold(null)
	_raiders[0].place(Vector3(0.1, 0, 1.3), TO_BEDS + 0.5)
	_raiders[1].place(Vector3(2.7, 0, 1.0), TO_BEDS)


func _play_taken() -> void:
	_look_at_hero()
	if _at(1.7):
		_raiders[2].walk_to(Vector3(8.0, 0, -0.12), 1.15, true)
	if _at(1.75):
		_son.walk_to(Vector3(7.58, 0, -0.1), 1.15, true)
	if _at(5.0):
		_raiders[1].walk_to(Vector3(8.0, 0, 0.6), 1.3)
	for pull: float in [2.3, 3.6, 4.7]:
		if _at(pull):
			_hero.struggle()
	# The son pulls forward and the raider, with his weight, back.
	_son.lean = 0.2 * _ramp(1.5, 2.2) + 0.05 * sin(time * 6.0)
	_raiders[2].lean = -0.12 * _ramp(1.5, 2.2)
	_son.look_to(_hero.bone_at("Head"))
	_son.reach("RightArm", _hero.bone_at("Head") + Vector3(0, 0, -0.15))
	_grab_son()
	_hero.look_to(_son.bone_at("Head"))


func _start_faint() -> void:
	_open_shop()
	_kneel_hero()
	_show_ropes()
	_son.place(Vector3(12, 0, 6), 0.0)
	_raiders[2].place(Vector3(12, 0, 7), 0.0)
	_raiders[1].place(Vector3(6.5, 0, 0.5), TO_STREET)
	_raiders[0].place(Vector3(0.4, 0, -0.9), TO_STREET)
	_raiders[0].walk_to(Vector3(7, 0, 0.2), 1.3)


func _play_faint() -> void:
	_hero.look_to(Vector3(1.5, lerpf(0.9, 0.0, _ramp(0.2, 0.9)), 0))
	_hero.lean = 0.3 * _ramp(0.1, 0.8)
	if _at(0.7):
		_hero.shift_to(FAINTED, 0.0, ON_ONE_SIDE, &"down", 0.65, true)
	if time > 0.7:
		_rest_on_one_side()
	_hero.has_eyes_closed = time > 0.75


## The afternoon passes over the body, and at night the protagonist sits up, still tied.
func _start_night_falls() -> void:
	_open_shop()
	_show_ropes()
	_hero.place(FAINTED, 0.0, &"down")
	_hero.roll = ON_ONE_SIDE
	_hero.is_tied = true
	_rest_on_one_side()
	_son.place(Vector3(12, 0, 6), 0.0)
	for i in 3:
		_raiders[i].place(Vector3(12, 0, 7 + i), 0.0)


func _play_night_falls() -> void:
	var day := 1.0 - _ramp(2.6, 4.8)
	_light_shop(day, day_passed())
	_set.door_light.light_energy = 22.0 * day
	_set.door_light.light_color = Color("ffe6bd").lerp(Color("ff8a4a"), _ramp(1.5, 3.2))
	_hero.has_eyes_closed = time < 5.4
	if _at(5.7):
		_hero.shift_to(STAND, TO_STREET, 0.0, &"tied", 1.3)
	if time < 5.7:
		_rest_on_one_side()
	# First the head and the chest, then the rest of the body.
	_hero.lean = 0.3 * _ramp(5.4, 6.0) * (1.0 - _ramp(6.4, 7.2))
	if _at(7.0):
		_hero.struggle()
	if time > 5.4:
		_hero.look_to(Vector3(1.5, 1.0, 0.3))


# End of the first chapter


## The collector falls and gives up the keys.
func _start_toll() -> void:
	_set.show_daylight(0.12)
	_show_ropes(0)
	_hero.place(Vector3(-0.6, 0, 0), TO_STREET)
	_collector.place(COLLECTOR_AT, TO_BEDS, &"crouch")


func _play_toll() -> void:
	var hand := _collector.bone_at("LeftHand") + Vector3(0, -0.08, 0)
	var fall := clampf((time - 1.5) / 0.4, 0.0, 1.0)
	if time < 1.5:
		_set.keys.position = hand
		_collector.reach("LeftArm", KEYS_AT + Vector3(-0.45, 0.75, 0.15))
	elif _set.keys.position.y > KEYS_AT.y:
		_set.keys.position = Vector3(lerpf(hand.x, KEYS_AT.x, fall), lerpf(hand.y, KEYS_AT.y, fall * fall), lerpf(hand.z, KEYS_AT.z, fall))
	_set.keys.rotation.x = (1.0 - fall) * PI / 2.0
	if _at(2.1):
		_collector.change_pose(&"down", 0.9)
	_prop_collector(_ramp(2.1, 3.0))
	_hero.look_to(_collector.bone_at("Head"))


func _start_toll_talk() -> void:
	_start_toll()
	_set.keys.position = KEYS_AT
	_set.keys.rotation.x = 0.0
	_collector.place(COLLECTOR_AT, TO_BEDS, &"down")


func _play_toll_talk() -> void:
	_prop_collector(1.0)
	_hero.look_to(_collector.bone_at("Head"))


func _start_far_bank() -> void:
	_set.show_daylight(0.08)


func _play_far_bank() -> void:
	pass


# Directions used in several shots


## On the knees, with the hands tied behind the back.
func _kneel_hero() -> void:
	_hero.place(STAND, TO_STREET, &"tied")
	_hero.is_tied = true


func _go_to_bed() -> void:
	_show_ropes(0)
	_set.shutter.rotation.z = 0.0
	_set.door_light.light_energy = 0.0
	_hero.place(HERO_BED, TO_STREET, &"down")
	_son.place(SON_BED, TO_STREET, &"down")
	for i in 3:
		_raiders[i].place(Vector3(12, 0, 7 + i), TO_BEDS)
		_raiders[i].hold(_club())


## Lying on the back with the arms close, breathing. `rest` goes to 0 as the person wakes up.
func _sleep(actor: StoryActor, bed: int, breath: float, rest := 1.0) -> void:
	var blanket := _set.blankets[bed]
	blanket.scale = Vector3(lerpf(0.5, 1.0, rest), lerpf(0.35, 1.0, rest) + 0.05 * rest * sin(time * TAU / breath), 1.0)
	blanket.position.x = StorySet.BLANKET + bed * 0.1 + 0.35 * (1.0 - rest)
	actor.has_eyes_closed = rest == 1.0
	if rest < 1.0:
		return
	var chest := actor.bone_at("Chest")
	actor.reach("LeftArm", chest + Vector3(0.24, 0.14, -0.1))
	actor.reach("RightArm", chest + Vector3(0.24, 0.14, 0.1))
	actor.reach("LeftLeg", actor.position + Vector3(0.6, 0.05, -0.1))
	actor.reach("RightLeg", actor.position + Vector3(0.6, 0.05, 0.1))
	actor.look_to(chest + Vector3(-0.2, 0.6, 0.9 if bed == 0 else -0.9))


## The shop after the shutter fell, by day.
func _open_shop() -> void:
	_light_shop(1.0)
	_show_ropes(0)
	_set.shutter.rotation.z = PI / 2.0
	_set.door_light.light_energy = 22.0
	_set.door_light.light_color = Color("ffe6bd")
	for blanket in _set.blankets:
		blanket.scale = Vector3(0.5, 0.35, 1.0)
	for raider in _raiders:
		raider.hold(_club())


## `passed` moves the light of the window across the floor.
func _light_shop(day: float, passed := 0.0) -> void:
	_set.show_daylight(day)
	_set.aim_sun(-0.55, lerpf(2.75, 3.6, passed))
	_set.street_lamp.show_daylight(day)
	var sky := Color("14233d").lerp(Color("ff9a5c"), smoothstep(0.0, 0.5, day)).lerp(Color("dfe6dc"), smoothstep(0.5, 1.0, day))
	(_set.window.material_override as StandardMaterial3D).albedo_color = sky


func _look_at_hero() -> void:
	for raider in _raiders:
		raider.look_to(_hero.bone_at("Head"))


## The son struggles in the hands of the raider behind him.
func _hold_son() -> void:
	_grab_son()
	_son.look_to(_hero.bone_at("Head"))
	_son.reach("LeftArm", _hero.bone_at("Chest"))
	_son.lean = 0.12 + 0.06 * sin(time * 5.0)


## The raider behind the son holds him by both arms.
func _grab_son() -> void:
	for side: String in ["Left", "Right"]:
		var arm := _son.bone_at(side + "UpperArm").lerp(_son.bone_at(side + "LowerArm"), 0.35)
		var outside := _son.axes_of("Chest") * Vector3(0.05 if side == "Left" else -0.05, 0, -0.05)
		_raiders[2].reach(side + "Arm", arm + outside)


## Lying on one side: a leg rests over the other, with the knees bent, and the head on the ground.
func _rest_on_one_side() -> void:
	var hips := FAINTED + Vector3(0, 0, 0.5)
	_hero.reach("RightLeg", Vector3(hips.x + 0.05, 0.12, hips.z - 0.66), Vector3.RIGHT)
	_hero.reach("LeftLeg", Vector3(hips.x + 0.22, 0.16, hips.z - 0.58), Vector3.RIGHT)
	_hero.look_to(Vector3(hips.x + 1.0, 0.0, hips.z + 0.9))


## Sitting on the ground, leaning back on his hands.
func _prop_collector(amount: float) -> void:
	_collector.lean = 0.75 * amount
	# Leaning, the body sinks a little: it goes up and the feet stay.
	_collector.position.y = 0.075 * amount
	_collector.look_to(_hero.bone_at("Head"))
	if amount > 0.2:
		for side: float in [-1.0, 1.0]:
			var limb := "LeftArm" if side > 0.0 else "RightArm"
			var shoulder := _collector.bone_at("LeftUpperArm" if side > 0.0 else "RightUpperArm")
			# As far as the arm gets almost straight.
			var back := sqrt(maxf(0.47 * 0.47 - pow(shoulder.y - 0.05, 2), 0.04))
			_collector.reach(limb, Vector3(shoulder.x + back, 0.05, shoulder.z + side * 0.12), Vector3(0.3, 0, side), Vector3(1, 0, side * 0.5))
			_collector.reach("LeftLeg" if side > 0.0 else "RightLeg", COLLECTOR_AT + Vector3(-0.29, 0.07, side * 0.2), Vector3.UP)


func _show_ropes(amount := 4) -> void:
	for i in _ropes.size():
		_ropes[i].visible = i < amount


## A loop tight around the chest and the arms, `up` metres over the chest bone.
func _rope(up: float) -> Node3D:
	var pin := _hero.pin("Chest")
	var girth: Array = GIRTHS[int(GameState.data.look.body)]
	var points: Array[Vector3] = []
	for i in 16:
		var way := Vector3(0, 0, girth[mini(i, 16 - i)] + 0.004).rotated(Vector3.UP, i * TAU / 16.0)
		points.append(way + Vector3(0, up, 0))
	for i in 16:
		var side := points[(i + 1) % 16] - points[i]
		var piece := Shapes.tube(pin, ROPE, ROPE, side.length() + ROPE, points[i] + side / 2.0, ROPE_COLOR, 8)
		piece.quaternion = Quaternion(Vector3.UP, side.normalized())
	return pin


## A loop around both wrists.
func _wrist_rope() -> Node3D:
	var pin := _hero.pin("LeftHand")
	var bones := _hero.skeleton()
	var elbow := bones.get_bone_global_rest(bones.find_bone("LeftLowerArm")).origin
	var wrist := bones.get_bone_global_rest(bones.find_bone("LeftHand")).origin
	var way := (elbow - wrist).normalized()
	for i in 3:
		var ring := TorusMesh.new()
		ring.inner_radius = 0.044
		ring.outer_radius = 0.044 + ROPE * 2.0
		var loop := Shapes.add(pin, ring, way * (0.01 + i * 0.014), ROPE_COLOR)
		loop.quaternion = Quaternion(Vector3.UP, way)
	return pin


## The lapacho flower that the raiders wear on the chest.
func _pin_flower(raider: StoryActor) -> void:
	var pin := raider.pin("UpperChest")
	var flower := Node3D.new()
	flower.position = Vector3(0.09, 0.0, 0.14)
	pin.add_child(flower)
	for i in 5:
		var way := Vector3(cos(i * TAU / 5.0), sin(i * TAU / 5.0), 0)
		Shapes.ball(flower, Vector3(0.055, 0.055, 0.025), way * 0.032, LAPACHO, 12)
	Shapes.ball(flower, Vector3(0.03, 0.03, 0.035), Vector3(0, 0, 0.004), Color("f3d36b"), 10)


func _club() -> Node3D:
	var club := Node3D.new()
	Shapes.tube(club, 0.075, 0.035, 0.75, Vector3(0, -0.3, 0), Color("5b4030"), 10)
	return club


## Whether this moment has just gone by.
func _at(moment: float) -> bool:
	return _before < moment and time >= moment


## 0 before `from`, 1 after `to`, smooth in between.
func _ramp(from: float, to: float) -> float:
	return smoothstep(from, to, time)
