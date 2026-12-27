extends Node
## Plays the 3D game with simulated input. Run with:
##   godot --headless --fixed-fps 60 --path game res://tests/test_3d.tscn

const STREET := "res://3d/world/city.tscn"
const YARD := "res://3d/world/test_yard.tscn"
const ACTIONS := ["walk_left", "walk_right", "walk_forward", "walk_back", "walk_slow", "dodge", "attack", "interact", "eat", "drink"]

var _failures := 0
## "-- 1/3" runs one test of every three, to share the work.
var _part := 0
var _parts := 1
var _count := 0
var _scene: Node3D
var _hero: Hero
var _off_screen := false


func _ready() -> void:
	# Without a window the screen would be square and show less at the sides.
	get_window().size = Vector2i(1280, 720)
	for argument in OS.get_cmdline_user_args():
		if argument.contains("/"):
			_part = int(argument.get_slice("/", 0)) - 1
			_parts = int(argument.get_slice("/", 1))
	GameState.save_path = "user://test_save_%s_%d.json" % [name, _part]
	await _all()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(GameState.save_path))
	print("FAILED: %d" % _failures if _failures else "ALL TESTS PASSED")
	get_tree().quit(1 if _failures else 0)


func _all() -> void:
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
	await _test("ropes must be broken before moving", _ropes, STREET)
	await _test("a blow turns to the nearest enemy and hurts once", _soft_aim, STREET)
	await _test("three blows defeat a raider, who leaves scrap", _defeat, STREET)
	await _test("a raider warns before hitting", _raider_hits, STREET)
	await _test("dodging avoids the blow", _dodge_blow, STREET)
	await _test("walls hide the hero from raiders", _sight, STREET)
	await _test("the machete hits harder", _machete, STREET)
	await _test("vines need the machete", _vines, STREET)
	await _test("the shutter only opens from the alley", _shutter, STREET)
	await _test("the plaza is reached walking from the street", _exit, STREET)
	await _test("eating and drinking use the backpack", _eat, STREET)
	await _test("needs grow, and starving hurts", _needs, STREET)
	await _test("sleeping passes the night, saves and brings raiders back", _sleep, STREET)
	await _test("the light follows the clock", _light, STREET)
	await _test("a click walks there, and the keys take over", _click_ground, STREET)
	await _test("a click goes around walls", _click_around, STREET)
	await _test("holding the button follows the cursor", _click_hold, STREET)
	await _test("a click on an enemy gets close and strikes once", _click_enemy, STREET)
	await _test("a click on vines cuts them", _click_vines, STREET)
	await _test("a click before a closed gate gives up", _click_gate, STREET)
	await _test("the right button uses things", _click_use, STREET)
	await _test("a click passes the dialogue without walking", _click_talk, STREET)
	await _test("the wheel and the trackpad zoom within limits", _zoom, STREET)
	await _test("Tito talks, gives his mission and stops calling", _tito, STREET)
	await _test("every survivor and child has a body", _cast, STREET)
	await _test("Ignacio warns, charges and hurts whoever stays", _ignacio_hits, STREET)
	await _test("stepping aside avoids Ignacio", _ignacio_misses, STREET)
	await _test("Ignacio falls after sixteen points and does not return", _ignacio_falls, STREET)
	await _test("the creator dresses the hero", _creator)
	await _test("the map shows only what was explored", _map, STREET)
	await _test("tracks advance the mission", _tracks, STREET)
	await _test("the captive is freed once", _captive, STREET)
	await _test("progress survives saving and loading", _save, STREET)
	await _test("dying returns to the shelter with progress", _death, STREET)
	await _test("the workbench improves the hero for good", _bench, STREET)
	await _test("a 2D save is converted without touching it", _old_save, STREET)
	await _test("a damaged save is rejected", _bad_save)
	await _test("the ending depends on days and freed children", _endings)
	await _test("every sound exists and songs loop", _sounds)
	await _test("sound can be muted", _mute)
	await _test("being tired slows the hero", _tired)
	await _test("the whole street can be walked", _walkthrough, STREET)


func _test(title: String, body: Callable, scene := YARD) -> void:
	_count += 1
	if _count % _parts != _part:
		return
	GameState.reset()
	GameState.data.hour = 20.0
	_open(scene)
	await _frames(20)
	_off_screen = false
	var passed: bool = await body.call() and not _off_screen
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


func _reopen() -> void:
	_scene.free()
	_open(STREET)
	await _frames(10)


func _tap(action: String) -> void:
	Input.action_press(action)
	await _frames(2)
	Input.action_release(action)
	await _frames(2)


## Real mouse events, at the place of the screen where that point of the world is seen.
func _mouse(button: MouseButton, at: Vector3, frames := 2) -> void:
	_hero.camera.snap()
	if not get_viewport().get_visible_rect().has_point(_hero.camera.unproject_position(at)):
		push_error("Nobody can click there: %s" % at)
		_off_screen = true
	_point(at)
	_press(button, true, at)
	await _frames(frames)
	_press(button, false, at)
	await _frames(2)


func _point(at: Vector3) -> void:
	var move := InputEventMouseMotion.new()
	move.position = _on_screen(at)
	move.global_position = move.position
	Input.parse_input_event(move)


func _press(button: MouseButton, is_down: bool, at: Vector3) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = button
	event.pressed = is_down
	event.position = _on_screen(at)
	event.global_position = event.position
	Input.parse_input_event(event)


func _on_screen(at: Vector3) -> Vector2:
	return get_viewport().get_screen_transform() * _hero.camera.unproject_position(at)


func _gap(to: Vector3) -> float:
	return Vector2(_hero.global_position.x - to.x, _hero.global_position.z - to.z).length()


## Leaves a single raider, standing still at `at` with the hero in front.
func _duel(gap: float) -> Raider:
	var raider: Raider = _scene.get_node("Street/Raider1")
	for other: Raider in get_tree().get_nodes_in_group("raiders"):
		if other != raider:
			other.free()
	raider.global_position = Vector3(22, 0.05, 5)
	raider.velocity = Vector3.ZERO
	raider.reset()
	raider.set_physics_process(false)
	await _place(Vector3(22 - gap, 0.05, 5))
	return raider


func _blow() -> void:
	await _tap("attack")
	await _frames(32)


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
	await _frames(26)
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


func _ropes() -> bool:
	GameState.data.bound = true
	await _reopen()
	var from := _hero.global_position
	Input.action_press("walk_back")
	await _frames(20)
	var stuck := from.distance_to(_hero.global_position) < 0.1
	Input.action_release("walk_back")
	for i in 6:
		await _tap("dodge")
	await _frames(30)
	Input.action_press("walk_back")
	await _frames(20)
	return stuck and not GameState.data.bound and from.distance_to(_hero.global_position) > 0.5 and Missions.status("trail") == Missions.ACTIVE


func _soft_aim() -> bool:
	var raider := await _duel(1.4)
	_hero.facing = Vector3.FORWARD
	await _blow()
	return _hero.facing.dot(Vector3.RIGHT) > 0.9 and raider.health == raider.max_health - 1


func _defeat() -> bool:
	var raider := await _duel(1.4)
	for i in 3:
		await _place(raider.global_position + Vector3(-1.3, 0, 0))
		await _blow()
	return raider.is_down() and _hero.backpack.count(Backpack.Item.SCRAP) == 1


func _raider_hits() -> bool:
	var raider := await _duel(1.4)
	raider.set_physics_process(true)
	raider.look_towards(Vector3.LEFT)
	var warned := false
	for i in 200:
		await _frames(1)
		warned = warned or raider.is_warning()
		if _hero.vitals.health < _hero.vitals.max_health:
			return warned and i > 20
	return false


func _dodge_blow() -> bool:
	var raider := await _duel(1.4)
	raider.set_physics_process(true)
	raider.look_towards(Vector3.LEFT)
	for i in 200:
		await _frames(1)
		if raider.is_warning():
			break
	await _frames(20)
	Input.action_press("walk_left")
	await _tap("dodge")
	await _frames(15)
	return _hero.vitals.health == _hero.vitals.max_health


func _sight() -> bool:
	var raider := await _duel(6.0)
	raider.look_towards(Vector3.LEFT)
	await _frames(2)
	var open := raider.sees_hero()
	await _place(Vector3(37, 0.05, -4))
	raider.global_position = Vector3(37, 0.05, 3)
	raider.look_towards(Vector3.FORWARD)
	_hero.global_position.x = 40.5
	await _frames(2)
	return open and not raider.sees_hero()


func _machete() -> bool:
	var raider := await _duel(1.4)
	_hero.collect(Backpack.Item.MACHETE)
	await _blow()
	return raider.health == raider.max_health - 2


func _click_ground() -> bool:
	_no_raiders()
	await _place(Vector3(4, 0.05, 4))
	var goal := Vector3(7, 0, 6)
	await _mouse(MOUSE_BUTTON_LEFT, goal)
	await _frames(90)
	var arrived := _gap(goal) < 0.35 and _hero.velocity.length() < 0.1
	await _mouse(MOUSE_BUTTON_LEFT, Vector3(4, 0, 6))
	Input.action_press("walk_right")
	await _frames(20)
	Input.action_release("walk_right")
	await _frames(40)
	return arrived and _hero.global_position.x > 7.5


func _click_around() -> bool:
	_no_raiders()
	var machete: Vector3 = _scene.get_node("Street/Machete").global_position
	HeroCamera.chosen = 16.0
	await _place(Vector3(machete.x - 3.0, 0.05, 1.5))
	await _frames(60)
	await _mouse(MOUSE_BUTTON_LEFT, Vector3(machete.x, 0, machete.z))
	await _frames(240)
	HeroCamera.chosen = 10.0
	return _hero.backpack.has(Backpack.Item.MACHETE)


func _click_hold() -> bool:
	_no_raiders()
	await _place(Vector3(4, 0.05, 4))
	# The cursor stays still on the screen while the camera travels with the hero.
	await _mouse(MOUSE_BUTTON_LEFT, Vector3(7, 0, 4), 120)
	var far := _hero.global_position.x > 11.0
	# It still reaches the last place.
	await _frames(100)
	return far and _hero.velocity.length() < 0.1


func _click_enemy() -> bool:
	var raider := await _duel(4.0)
	raider.health = raider.max_health
	await _mouse(MOUSE_BUTTON_LEFT, raider.global_position + Vector3(0, 0.9, 0))
	await _frames(120)
	return raider.health == raider.max_health - 1 and _gap(raider.global_position) < 2.2


func _click_vines() -> bool:
	_no_raiders()
	var vines: Gate = _scene.get_node("Street/Vines")
	_hero.collect(Backpack.Item.MACHETE)
	await _place(vines.global_position + Vector3(-3.5, 0.05, 0))
	await _mouse(MOUSE_BUTTON_LEFT, vines.global_position + Vector3(0, 1.2, 0))
	await _frames(100)
	return vines.is_open


func _click_gate() -> bool:
	_no_raiders()
	var gate: Gate = _scene.get_node("Plaza/TollGate")
	await _place(gate.global_position + Vector3(-2.5, 0.05, 0))
	await _mouse(MOUSE_BUTTON_LEFT, gate.global_position + Vector3(2.0, 0, 0))
	await _frames(150)
	return not gate.is_open and _hero.velocity.length() < 0.1 and _hero.global_position.x < gate.global_position.x


func _click_use() -> bool:
	await _place(_scene.get_node("Street/Captive1").global_position + Vector3(0, 0.05, 0.9))
	await _mouse(MOUSE_BUTTON_RIGHT, _hero.global_position)
	return int(GameState.data.freed) == 1


func _click_talk() -> bool:
	_no_raiders()
	await _place(Vector3(4, 0.05, 4))
	var from := _hero.global_position
	var hud: Node = _scene.get_node("HUD")
	hud.start_talk([["hero", "Hola"]], func() -> void: pass)
	for i in 4:
		await _frames(5)
		await _mouse(MOUSE_BUTTON_LEFT, Vector3(7, 0, 5), 4)
		if not hud.is_talking():
			break
	await _frames(30)
	return not hud.is_talking() and _hero.global_position.distance_to(from) < 0.1


func _zoom() -> bool:
	var camera := _hero.camera
	var before := camera.distance
	for i in 3:
		await _mouse(MOUSE_BUTTON_WHEEL_UP, _hero.global_position)
	await _frames(40)
	var closer := camera.distance < before - 2.0
	for i in 40:
		await _mouse(MOUSE_BUTTON_WHEEL_DOWN, _hero.global_position)
	await _frames(60)
	var limited := absf(camera.distance - camera.farthest) < 0.1
	var pan := InputEventPanGesture.new()
	pan.delta = Vector2(0, -8)
	Input.parse_input_event(pan)
	await _frames(40)
	var panned := camera.distance < camera.farthest - 1.0
	HeroCamera.chosen = 10.0
	return closer and limited and panned


func _tito() -> bool:
	_no_raiders()
	var tito: SurvivorPoint = _scene.get_node("Street/Tito")
	var hud: Node = _scene.get_node("HUD")
	await _place(tito.global_position + Vector3(0, 0.05, 1.2))
	var called := tito.has_news() and _hero.nearby_usable() == tito
	await _tap("interact")
	var talked: bool = hud.is_talking()
	for i in 12:
		await _tap("attack")
		await _frames(3)
		if not hud.is_talking():
			break
	await _frames(3)
	return called and talked and not hud.is_talking() and Missions.status("radio") == Missions.ACTIVE and not tito.has_news()


func _cast() -> bool:
	for who: String in SurvivorPoint.LOOKS:
		var made := SurvivorPoint.new()
		made.who = who
		_scene.add_child(made)
		await _frames(2)
		if made.person.skeleton().get_bone_count() < 20 or made.prompt == "Usar":
			return false
	return true


## Ignacio alone, in front of the hero.
func _meet(gap: float) -> Ignacio3D:
	_no_raiders()
	var boss: Ignacio3D = load("res://3d/enemies/ignacio_3d.tscn").instantiate()
	boss.position = Vector3(20 + gap, 0.05, 5)
	boss.id = "street/Ignacio"
	_scene.add_child(boss)
	boss.look_towards(Vector3.LEFT)
	await _place(Vector3(20, 0.05, 5))
	return boss


func _ignacio_hits() -> bool:
	var boss := await _meet(4.0)
	var said := [0]
	boss.spoke.connect(func(_text: String) -> void: said[0] += 1)
	var warned := false
	# He may leap over the hero, so he gets a few tries.
	for i in 900:
		await _frames(1)
		warned = warned or boss.is_warning()
		if _hero.vitals.health < _hero.vitals.max_health:
			return warned and said[0] > 0
	return false


func _ignacio_misses() -> bool:
	var boss := await _meet(4.0)
	for i in 300:
		await _frames(1)
		if boss.is_warning():
			break
	# A person takes a moment to react.
	await _frames(9)
	Input.action_press("walk_forward" if _hero.global_position.z > 4.0 else "walk_back")
	await _frames(75)
	return _hero.vitals.health == _hero.vitals.max_health


func _ignacio_falls() -> bool:
	var boss := await _meet(1.5)
	boss.set_physics_process(false)
	var ended := [false]
	boss.defeated.connect(func() -> void: ended[0] = true)
	for i in 15:
		boss.take_damage(1, _hero.global_position)
	var stood := not boss.is_down()
	boss.take_damage(1, _hero.global_position)
	boss.return_home()
	return stood and boss.is_down() and ended[0] and GameState.is_marked("street/Ignacio")


func _creator() -> bool:
	var asked := [""]
	var changer := GameState.scene_changer
	GameState.scene_changer = func(scene: String) -> void: asked[0] = scene
	var creator: Node = load("res://3d/creator.tscn").instantiate()
	add_child(creator)
	await _frames(3)
	creator.get_node("Options/body").pressed.emit()
	creator.get_node("Options/hair").pressed.emit()
	await _frames(3)
	creator.get_node("Options/Start").pressed.emit()
	GameState.scene_changer = changer
	creator.free()
	return int(GameState.data.look.body) == 1 and int(GameState.data.look.hair) == 1 and GameState.story == "intro" and asked[0] == Save3D.STORY


func _no_raiders() -> void:
	for raider in get_tree().get_nodes_in_group("raiders"):
		raider.free()


func _vines() -> bool:
	var vines: Gate = _scene.get_node("Street/Vines")
	await _place(vines.global_position + Vector3(-1.2, 0.05, 0))
	_hero.facing = Vector3.RIGHT
	await _blow()
	var held := not vines.is_open
	_hero.collect(Backpack.Item.MACHETE)
	await _blow()
	if not held or not vines.is_open:
		return false
	await _reopen()
	return (_scene.get_node("Street/Vines") as Gate).is_open


func _shutter() -> bool:
	var shutter: Gate = _scene.get_node("Street/Shutter")
	await _place(shutter.global_position + Vector3(0, 0.05, 1.2))
	await _tap("interact")
	var held := not shutter.is_open
	await _place(shutter.global_position + Vector3(0, 0.05, -1.2))
	await _tap("interact")
	return held and shutter.is_open


func _exit() -> bool:
	_no_raiders()
	await _place(Vector3(88, 0.05, 6))
	var before: String = _scene.district.id
	return before == "street" and await _go([Vector2(106, 6)]) and _scene.district.id == "plaza"


func _eat() -> bool:
	_hero.survival.food = 20.0
	_hero.survival.water = 20.0
	_hero.backpack.add(Backpack.Item.FOOD)
	_hero.backpack.add(Backpack.Item.WATER)
	await _tap("eat")
	await _tap("drink")
	return _hero.survival.food > 50.0 and _hero.survival.water > 55.0 and not _hero.backpack.has(Backpack.Item.FOOD)


func _clock() -> GameClock:
	return _scene.get_node("Clock")


func _needs() -> bool:
	_clock().advance(2.0)
	var hungry := _hero.survival.food < 73.0
	_hero.survival.food = 0.0
	_clock().advance(1.1)
	return hungry and _hero.vitals.health == _hero.vitals.max_health - 1


func _sleep() -> bool:
	var raider := await _duel(1.4)
	raider.take_damage(99, _hero.global_position)
	await _frames(5)
	_hero.survival.energy = 20.0
	await _place(_scene.get_node("Street/Shelter").global_position + Vector3(0, 0.05, 1.0))
	await _tap("interact")
	return _clock().day == 2 and _hero.survival.energy > 99.0 and GameState.has_save() and not raider.is_down()


func _light() -> bool:
	var night: Night = _scene.night
	var dark := night.brightness()
	_clock().advance(16.0)
	await _frames(2)
	return night.brightness() > dark * 2.0


func _map() -> bool:
	var explored: Explored = _scene.explored
	var near := explored.has_seen(_hero.global_position)
	var far := explored.has_seen(Vector3(80, 0, 5))
	await _place(Vector3(80, 0.05, 5))
	await _frames(20)
	var view: Control = _scene.map_view
	await _tap("map")
	return near and not far and explored.has_seen(Vector3(80, 0, 5)) and view.visible and view.size.x > 1000.0 and get_tree().get_nodes_in_group("shelters").size() == 3


func _tracks() -> bool:
	for title: String in ["Track1", "Track2", "Track3"]:
		await _place((_scene.get_node("Street/" + title) as Node3D).global_position + Vector3(0, 0.05, 0.6))
		await _tap("interact")
	return Missions.step("trail") == 1 and _scene.get_node_or_null("Street/Track1") == null


func _captive() -> bool:
	await _place(_scene.get_node("Street/Captive1").global_position + Vector3(0, 0.05, 0.9))
	await _tap("interact")
	await _reopen()
	return int(GameState.data.freed) == 1 and _scene.get_node_or_null("Street/Captive1") == null


func _save() -> bool:
	await _place(_scene.get_node("Street/Machete").global_position)
	_hero.survival.energy = 20.0
	await _place(_scene.get_node("Street/Shelter").global_position + Vector3(0, 0.05, 1.0))
	await _tap("interact")
	GameState.reset()
	if not GameState.load_game():
		return false
	await _reopen()
	return (
		_hero.backpack.has(Backpack.Item.MACHETE)
		and _scene.get_node_or_null("Street/Machete") == null
		and _clock().day == 2
		and _scene.explored.has_seen(Vector3(37, 0, -4))
	)


func _death() -> bool:
	_hero.collect(Backpack.Item.MACHETE)
	await _place(Vector3(66, 0.05, 5))
	_hero.survival.food = 0.0
	_hero.survival.water = 0.0
	_hero.vitals.lose(99)
	await _frames(100)
	var home: Vector3 = _scene.get_node("Street").entrance()
	return _hero.global_position.distance_to(home) < 4.0 and _hero.vitals.health == _hero.vitals.max_health and _hero.backpack.has(Backpack.Item.MACHETE) and _hero.survival.food >= 39.0 and _hero.survival.water >= 39.0


func _bench() -> bool:
	_hero.collect(Backpack.Item.SCRAP, 7)
	await _place(_scene.get_node("Street/Workbench").global_position + Vector3(0, 0.05, 0.8))
	await _tap("interact")
	await _tap("interact")
	var improved := _hero.vitals.max_health == 7 and _hero.vitals.health == 7 and _hero.backpack.count(Backpack.Item.SCRAP) == 1
	_scene.save()
	GameState.reset()
	if not GameState.load_game():
		return false
	await _reopen()
	return improved and _hero.vitals.max_health == 7 and _hero.vitals.health == 7


func _old_save() -> bool:
	var path := "user://test_old_save.json"
	var text := JSON.stringify({
		"day": 2, "hour": 1.5, "health": 4, "bound": false, "freed": 1,
		"zone": "res://scenes/zones/rooftop.tscn", "entry": "Door", "items": {"0": 3, "2": 1, "5": 12},
		"look": {"body": 0, "skin": 2, "hair": 3, "clothes": 0},
		"missions": {"trail": {"status": "active", "step": 0, "count": 1}},
		"taken": {"res://scenes/zones/street.tscn/Vines": true, "res://scenes/zones/street.tscn/Machete": true},
	})
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(text)
	file.close()
	var imported := Save3D.import_old(path)
	await _reopen()
	var kept := FileAccess.get_file_as_string(path) == text
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	return (
		imported and kept and _clock().day == 2 and _hero.backpack.has(Backpack.Item.MACHETE)
		and _scene.get_node_or_null("Street/Machete") == null and (_scene.get_node("Street/Vines") as Gate).is_open
	)


func _bad_save() -> bool:
	var file := FileAccess.open(GameState.save_path, FileAccess.WRITE)
	file.store_string("[]")
	file.close()
	var loaded := GameState.load_game()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(GameState.save_path))
	return not loaded


func _endings() -> bool:
	return (
		Endings.choose(1, 0) == "together"
		and Endings.choose(8, 0) == "together"
		and Endings.choose(9, 5) == "way_back"
		and Endings.choose(9, 4) == "too_late"
	)


func _scripts(folder: String) -> Array[String]:
	var found: Array[String] = []
	for file in DirAccess.get_files_at(folder):
		if file.ends_with(".gd"):
			found.append(folder.path_join(file))
	for inner in DirAccess.get_directories_at(folder):
		found.append_array(_scripts(folder.path_join(inner)))
	return found


func _sounds() -> bool:
	var calls := 0
	for path in _scripts("res://scripts") + _scripts("res://3d"):
		for line in RegEx.create_from_string('Sound\\.play\\((.*)\\)').search_all(FileAccess.get_file_as_string(path)):
			for id in RegEx.create_from_string('(?<!== )"([a-z_]+)"').search_all(line.get_string(1)):
				calls += 1
				if not ResourceLoader.exists(Sound.FOLDER % id.get_string(1)):
					print("  missing sound %s in %s" % [id.get_string(1), path])
					return false
	for song in ["title", "city", "jungle", "camp", "boss", "story", "ending", "ambience"]:
		var stream: AudioStreamWAV = Sound._load(song, true)
		if stream.loop_mode != AudioStreamWAV.LOOP_FORWARD or stream.loop_end < 10 * stream.mix_rate:
			return false
	return calls > 20


func _mute() -> bool:
	Sound.toggle_mute()
	var muted := AudioServer.is_bus_mute(0)
	Sound.toggle_mute()
	return muted and not AudioServer.is_bus_mute(0)


func _tired() -> bool:
	var rested := await _distance_walking(["walk_left"])
	_hero.survival.energy = 5.0
	var tired := await _distance_walking(["walk_left"])
	return tired > 0.3 * rested and tired < 0.8 * rested


## Walks with simulated keys towards each point. Returns false when it gets stuck.
func _go(points: Array) -> bool:
	for point: Vector2 in points:
		var left := 1500
		while true:
			var to := point - Vector2(_hero.global_position.x, _hero.global_position.z)
			if to.length() < 0.5:
				break
			left -= 1
			if left <= 0:
				print("  stuck at %s going to %s" % [_hero.global_position, point])
				return false
			var way := to.normalized()
			for pair: Array in [["walk_left", -way.x], ["walk_right", way.x], ["walk_forward", -way.y], ["walk_back", way.y]]:
				if pair[1] > 0.0:
					Input.action_press(pair[0], pair[1])
				else:
					Input.action_release(pair[0])
			await _frames(1)
	_release()
	return true


func _walkthrough() -> bool:
	for raider in get_tree().get_nodes_in_group("raiders"):
		raider.free()
	var start := Engine.get_physics_frames()
	if not await _go([Vector2(8, 3), Vector2(17, 5), Vector2(37, 3), Vector2(37, -4)]):
		return false
	var machete: Node3D = _scene.get_node("Street/Machete")
	if not await _go([Vector2(machete.global_position.x, machete.global_position.z)]):
		return false
	if not _hero.backpack.has(Backpack.Item.MACHETE):
		return false
	if not await _go([Vector2(37, -4), Vector2(37, 3), Vector2(55.6, 5.5)]):
		return false
	_hero.facing = Vector3.RIGHT
	await _blow()
	if not await _go([Vector2(74, 5), Vector2(74, -10), Vector2(14.5, -10), Vector2(14.5, -8.2)]):
		return false
	await _tap("interact")
	var arrived := await _go([Vector2(14.5, 3), Vector2(8, 3), Vector2(8, -2)])
	print("  loop %.0f s" % ((Engine.get_physics_frames() - start) / 60.0))
	return arrived
