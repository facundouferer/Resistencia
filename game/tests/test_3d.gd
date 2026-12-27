extends Node
## Plays the 3D game with simulated input. Run with:
##   godot --headless --fixed-fps 60 --path game res://tests/test_3d.tscn

const YARD := "res://3d/world/test_yard.tscn"
const ACTIONS := ["walk_left", "walk_right", "walk_forward", "walk_back", "walk_slow", "dodge", "attack", "interact", "eat", "drink"]

var _failures := 0
var _scene: Node3D
var _hero: Hero


func _ready() -> void:
	GameState.save_path = "user://test_save_3d.json"
	await _test("walks the same speed in every direction", _same_speed)
	await _test("half a stick walks slower", _analog)
	await _test("moves relative to the camera", _relative_to_camera)
	await _test("walls stop the hero", _walls)
	await _test("ramps can be climbed", _ramp)
	await _test("dodging is fast, safe and has a pause", _dodge)
	await _test("falling returns to the start", _fall)
	await _test("the camera keeps its angle and follows", _camera)
	await _test("whatever hides the hero fades and comes back", _fading)
	await _test("entering a building hides its roof", _roof)
	await _test("feet stay planted while moving", _feet)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(GameState.save_path))
	print("FAILED: %d" % _failures if _failures else "ALL TESTS PASSED")
	get_tree().quit(1 if _failures else 0)


func _test(title: String, body: Callable, scene := YARD) -> void:
	GameState.reset()
	_open(scene)
	await _frames(20)
	var passed: bool = await body.call()
	print("%s %s" % ["PASS" if passed else "FAIL", title])
	if not passed:
		_failures += 1
	_release()
	_scene.free()
	await _frames(2)


func _open(scene: String) -> void:
	_scene = load(scene).instantiate()
	add_child(_scene)
	_hero = get_tree().get_first_node_in_group("hero")


func _release() -> void:
	for action: String in ACTIONS:
		Input.action_release(action)


func _frames(count: int) -> void:
	for i in count:
		await get_tree().physics_frame


func _place(at: Vector3) -> void:
	_hero.velocity = Vector3.ZERO
	_hero.global_position = at
	_hero.reset_physics_interpolation()
	await _frames(12)


func _distance_walking(actions: Array, strength := 1.0) -> float:
	await _place(Vector3(0, 0.05, 4))
	for action: String in actions:
		Input.action_press(action, strength)
	await _frames(20)
	var from := _hero.global_position
	await _frames(30)
	_release()
	return from.distance_to(_hero.global_position)


func _same_speed() -> bool:
	var straight := await _distance_walking(["walk_left"])
	var diagonal := await _distance_walking(["walk_left", "walk_back"])
	return straight > 2.0 and absf(straight - diagonal) < 0.1


func _analog() -> bool:
	var full := await _distance_walking(["walk_left"])
	var half := await _distance_walking(["walk_left"], 0.5)
	return half > 0.3 and half < full * 0.7


func _relative_to_camera() -> bool:
	await _place(Vector3(0, 0.05, 4))
	var camera := get_viewport().get_camera_3d()
	var before := camera.unproject_position(_hero.global_position)
	Input.action_press("walk_forward")
	await _frames(8)
	return camera.unproject_position(_hero.global_position).y < before.y - 2.0 and _hero.velocity.z < -1.0


func _walls() -> bool:
	await _place(Vector3(-8, 0.05, 1.5))
	Input.action_press("walk_forward")
	await _frames(90)
	return _hero.global_position.z > -0.1


func _ramp() -> bool:
	await _place(Vector3(9, 0.05, 6))
	Input.action_press("walk_forward")
	await _frames(100)
	return _hero.global_position.y > 1.3


func _dodge() -> bool:
	await _place(Vector3(0, 0.05, 4))
	var from := _hero.global_position
	Input.action_press("walk_left")
	Input.action_press("dodge")
	await _frames(6)
	var was_safe := _hero.is_invulnerable()
	Input.action_release("dodge")
	await _frames(12)
	var distance := from.distance_to(_hero.global_position)
	Input.action_press("dodge")
	await _frames(3)
	return was_safe and distance > 2.0 and not _hero.is_dodging()


func _fall() -> bool:
	var start := _hero.global_position
	await _place(Vector3(0, -30, 0))
	return _hero.global_position.distance_to(start) < 1.0


func _camera() -> bool:
	var camera: HeroCamera = get_viewport().get_camera_3d()
	var turned := camera.global_basis
	var pitch := rad_to_deg(asin(camera.global_basis.z.y))
	await _place(Vector3(-4, 0.05, 6))
	await _frames(90)
	var screen := camera.unproject_position(_hero.global_position + Vector3.UP)
	var centre := get_viewport().get_visible_rect().get_center()
	return pitch >= 45.0 and pitch <= 50.0 and camera.global_basis.is_equal_approx(turned) and screen.distance_to(centre) < 60.0


func _fading() -> bool:
	var wall: Fadeable = _scene.get_node("Screen")
	await _place(Vector3(0, 0.05, 6))
	await _frames(30)
	var clear := wall.amount
	await _place(Vector3(3, 0.05, 8.6))
	await _frames(40)
	var hidden := wall.amount
	await _place(Vector3(0, 0.05, 4))
	await _frames(60)
	return clear == 0.0 and hidden > 0.6 and wall.amount == 0.0


func _roof() -> bool:
	var roof: Fadeable = _scene.get_node("Shop").roof
	await _place(Vector3(-3, 0.05, 6))
	await _frames(30)
	var outside := roof.amount
	await _place(Vector3(0, 0.05, -4))
	await _frames(40)
	return outside == 0.0 and roof.amount > 0.8


## The lowest foot must not travel over the ground.
func _feet() -> bool:
	for slow: bool in [true, false]:
		await _place(Vector3(4, 0.05, 4))
		if slow:
			Input.action_press("walk_slow")
		Input.action_press("walk_left")
		await _frames(30)
		var worst := 0.0
		var person: Person = _hero.person
		var planted := person.planted_foot()
		var from := person.foot_position(planted)
		for i in 40:
			await _frames(1)
			if person.planted_foot() != planted or planted < 0:
				planted = person.planted_foot()
				from = person.foot_position(planted) if planted >= 0 else Vector3.ZERO
				continue
			var slip := person.foot_position(planted) - from
			worst = maxf(worst, Vector2(slip.x, slip.z).length())
		print("  slip %.3f m" % worst)
		_release()
		if worst > 0.04:
			return false
	return true
