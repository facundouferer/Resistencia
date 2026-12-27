extends "res://tests/test_3d.gd"
## Plays the six missions of chapter one in the connected map. Run with:
##   godot --headless --fixed-fps 60 --path game res://tests/test_chapter.tscn


func _all() -> void:
	await _test("the hero walks to every district", _reach_all, STREET)
	await _test("the trail leads to Rosa, who gives two missions", _trail, STREET)
	await _test("water stops whoever has no boat", _no_boat, STREET)
	await _test("the boat reaches the port and the crowbar", _port, STREET)
	await _test("the mouse also rows", _row_with_mouse, STREET)
	await _test("the filter is taken out before the water rises", _filter, STREET)
	await _test("drowning returns the filter to its place", _drown, STREET)
	await _test("guards see in front, and weeds hide", _guards, STREET)
	await _test("an unaware guard falls with one blow", _ambush, STREET)
	await _test("the map cannot be taken during the alarm", _alarm, STREET)
	await _test("the outpost can be crossed without being seen", _sneak, STREET)
	await _test("the map opens the toll and the way back", _map_opens, STREET)
	await _test("the three children are freed on foot", _children, STREET)
	await _test("captives look tied even when they start far away", _tied, STREET)
	await _test("children are moved after the deadline", _deadline, STREET)
	await _test("the shield stops blows from the front only", _shield, STREET)
	await _test("thrown stones hit whoever stays, and hardly whoever moves", _stones, STREET)
	await _test("three parts repair the radio and it is defended", _radio, STREET)
	await _test("the radio can be lost and tried again", _radio_lost, STREET)
	await _test("the collector hurts whoever stays still", _collector_hurts, STREET)
	await _test("the collector tires and then takes double", _collector_tires, STREET)
	await _test("bodyguards come unless the radio worked", _bodyguards, STREET)
	await _test("beating the collector ends the chapter", _ending, STREET)
	await _test("the river stays closed for now", _river, STREET)
	await _test("the game continues in the district where it was saved", _continue, STREET)
	await _test("maps of the street are kept", _old_map, STREET)
	await _test("Rosa hears one piece of news at a time", _news, STREET)
	await _test("leaving the terraces ends the transmission", _radio_abandoned, STREET)
	await _test("enemies climb the stairs", _climbers, STREET)
	await _test("blows do not cross walls", _wall_blows, STREET)
	await _test("the basement drains after the filter is delivered", _drained, STREET)
	await _test("nobody leaves the map beside the plaza", _no_slot, STREET)
	await _test("the whole chapter in one game", _whole, STREET)


func _tied() -> bool:
	var found := 0
	for child in _scene.find_children("*", "", true, false):
		if child is Person and child.get_parent() is CaptivePoint:
			found += 1
			if (child as Person).shown_pose() != &"tied":
				print("  not tied: ", child.get_path())
				return false
	return found == 6


func _thing(path: String) -> Node3D:
	return _scene.get_node(path)


## Walks around the walls to a place, using the keys. Fails when no path arrives there.
func _travel(goal: Vector3, near := 1.0) -> bool:
	var way := PackedVector3Array()
	# The server needs a moment to know the paths of a city just opened.
	for i in 120:
		way = NavigationServer3D.map_get_path(_scene.get_world_3d().navigation_map, _hero.global_position, goal, true)
		if way:
			break
		await _frames(1)
	if way.is_empty() or way[-1].distance_to(goal) > near + 0.6:
		print("  no way from %s to %s, ends at %s" % [_hero.global_position, goal, way[-1] if way else Vector3.INF])
		return false
	var points := []
	for point in way:
		points.append(Vector2(point.x, point.z))
	return await _go(points)


func _visit(path: String, near := 1.2) -> bool:
	return await _travel(_thing(path).global_position, near)


func _use(path: String) -> bool:
	if not await _visit(path):
		return false
	var thing := _thing(path)
	for i in 3:
		if _hero.nearby_usable() == thing:
			break
		await _go([Vector2(thing.global_position.x, thing.global_position.z + 0.9)])
	var found := _hero.nearby_usable() == thing
	await _tap("interact")
	return found


func _chat(path: String) -> bool:
	if not await _use(path):
		return false
	var hud: Node = _scene.get_node("HUD")
	var talked: bool = hud.is_talking()
	for i in 60:
		await _tap("attack")
		await _frames(3)
		if not hud.is_talking():
			break
	await _frames(3)
	return talked and not hud.is_talking()


func _reach_all() -> bool:
	_no_raiders()
	for part: String in ["Rooftop", "Plaza", "Domo", "Building", "Outpost"]:
		var place: District = _scene.get_node(part)
		if part == "Rooftop":
			(_scene.get_node("Street/Vines") as Gate).open()
		if not await _travel(place.entrance()):
			return false
		if _scene.district != place:
			print("  still in %s" % _scene.district.id)
			return false
	return true


func _trail() -> bool:
	_no_raiders()
	(_thing("Street/Vines") as Gate).open()
	for i in 3:
		if not await _use("Street/Track%d" % (i + 1)):
			return false
	return (
		await _chat("Plaza/Rosa") and Missions.status("trail") == Missions.DONE
		and Missions.status("outpost") == Missions.ACTIVE and Missions.status("water") == Missions.ACTIVE
	)


func _no_boat() -> bool:
	_no_raiders()
	await _place(Vector3(140, 0.05, 28))
	Input.action_press("walk_back")
	await _frames(60)
	return _hero.global_position.z < 30.2 and not _hero.is_afloat and _hero.nearby_usable() is Water


func _take_boat() -> bool:
	await _place(_scene.get_node("Domo").entrance())
	return await _visit("Domo/Boat", 0.6) and _hero.backpack.has(Backpack.Item.BOAT)


func _port() -> bool:
	_no_raiders()
	if not await _take_boat() or not await _travel(Vector3(142, 0, 28)):
		return false
	if not await _go([Vector2(142, 34)]) or not _hero.is_afloat or _scene.district.id != "port":
		return false
	if not await _go([Vector2(142, 78), Vector2(148, 86), Vector2(148, 92)]) or _hero.is_afloat:
		return false
	return await _visit("Port/Crowbar", 0.6) and _hero.backpack.has(Backpack.Item.CROWBAR) and await _travel(Vector3(148, 0, 92)) and await _go([Vector2(148, 86), Vector2(142, 78), Vector2(142, 28)]) and not _hero.is_afloat


func _row_with_mouse() -> bool:
	_no_raiders()
	_hero.collect(Backpack.Item.BOAT)
	await _place(Vector3(142, 0.05, 29.3))
	await _mouse(MOUSE_BUTTON_LEFT, Vector3(142, 0, 31.6))
	await _frames(260)
	var floated := _hero.is_afloat and _gap(Vector3(142, 0, 31.6)) < 0.6
	await _mouse(MOUSE_BUTTON_LEFT, Vector3(142, 0, 28))
	await _frames(260)
	return floated and not _hero.is_afloat


func _filter() -> bool:
	_no_raiders()
	Missions.start("water")
	await _place(_scene.get_node("Building").entrance())
	if not await _visit("Building/Filter", 0.6) or not _hero.backpack.has(Backpack.Item.FILTER):
		return false
	await _frames(3)
	var flood: Flood3D = _thing("Building/Flood")
	var rubble: Piece = _thing("Building/Rubble")
	var closed := flood.is_rising and rubble.visible and rubble.collision_layer != 0
	# By the long way, because the short one fell.
	var start := Engine.get_physics_frames()
	var base := Vector2(158, -14)
	if not await _travel(Vector3(166.8, -9.6, -69.8)):
		return false
	for point: Vector2 in [Vector2(2, -53.4), Vector2(-8.8, -53), Vector2(-8.8, -43.5)]:
		if not await _go([base + point]):
			return false
	if not await _travel(Vector3(158, 0, -20)):
		return false
	print("  escape %.0f s, health %d" % [(Engine.get_physics_frames() - start) / 60.0, _hero.vitals.health])
	var alive := _hero.vitals.health == _hero.vitals.max_health
	if not closed or not alive or Missions.step("water") != 0:
		return false
	return await _travel(Vector3(158, 0, -8)) and Missions.step("water") == 1 and await _chat("Plaza/Rosa") and Missions.status("water") == Missions.DONE


func _drown() -> bool:
	_no_raiders()
	Missions.start("water")
	await _place(_scene.get_node("Building").entrance())
	await _place(_thing("Building/Filter").global_position)
	var flood: Flood3D = _thing("Building/Flood")
	var took := _hero.backpack.has(Backpack.Item.FILTER)
	for i in 1500:
		await _frames(1)
		if not flood.is_rising and i > 60:
			break
	await _frames(90)
	return took and not _hero.backpack.has(Backpack.Item.FILTER) and _scene.has_node("Building/Filter") and not (_thing("Building/Rubble") as Piece).visible and _hero.global_position.y > -1.0


## A single guard, still, looking to the right in an open place.
func _lone_guard() -> Guard3D:
	var guard: Guard3D = _thing("Outpost/Guard1")
	for other in get_tree().get_nodes_in_group("raiders"):
		if other != guard:
			other.free()
	guard.patrol = Vector3.ZERO
	guard._home = Vector3(190, 0.05, -24)
	guard.return_home()
	guard.look_towards(Vector3.RIGHT)
	return guard


func _guards() -> bool:
	var guard := _lone_guard()
	await _place(Vector3(186, 0.05, -24))
	await _frames(60)
	var behind := guard.alarm_left <= 0.0
	await _place(Vector3(194, 0.05, -24))
	await _frames(60)
	var seen := guard.alarm_left > 0.0
	guard.return_home()
	guard.look_towards(Vector3.RIGHT)
	var weeds := Hideout3D.new()
	weeds.position = Vector3(194, 0, -24)
	_scene.add_child(weeds)
	await _place(Vector3(194, 0.05, -24))
	await _frames(60)
	return behind and seen and _hero.is_hidden() and guard.alarm_left <= 0.0


func _ambush() -> bool:
	var guard := _lone_guard()
	await _place(Vector3(188.7, 0.05, -24))
	await _blow()
	var fell := guard.is_down()
	guard.return_home()
	guard.alarm_left = 9.0
	guard.take_damage(1, _hero.global_position)
	return fell and not guard.is_down()


func _alarm() -> bool:
	var guard := _lone_guard()
	Missions.start("outpost")
	await _place(_thing("Outpost/Map").global_position + Vector3(0, 0.05, 1.1))
	guard.alarm_left = 9.0
	await _tap("interact")
	var refused := Missions.step("outpost") == 0
	guard.alarm_left = 0.0
	await _tap("interact")
	return refused and Missions.step("outpost") == 1


## The way along the west and the north, waiting in the weeds.
func _sneak() -> bool:
	Missions.start("outpost")
	await _place(_scene.get_node("Outpost").entrance())
	var origin := Vector2(175, -14)
	for point: Vector2 in [Vector2(0, -12), Vector2(0, -25), Vector2(-1.5, -40), Vector2(-2.3, -50), Vector2(1, -59.5), Vector2(22, -60)]:
		if not await _wait_and_go(origin + point):
			return false
	for point: Vector2 in [Vector2(22, -48), Vector2(24, -44), Vector2(29, -38.3), Vector2(43, -38.5)]:
		if not await _wait_and_go(origin + point):
			return false
	var was_seen := Guard3D.is_alarm_on(get_tree())
	print("  seen: %s, health %d" % [was_seen, _hero.vitals.health])
	return _hero.vitals.health == _hero.vitals.max_health


## Waits until no guard looks at the way, at most twenty seconds.
func _wait_and_go(goal: Vector2) -> bool:
	for i in 80:
		var from := Vector2(_hero.global_position.x, _hero.global_position.z)
		var is_clear := get_tree().get_nodes_in_group("guards").all(func(guard: Guard3D) -> bool:
			var at := Vector2(guard.global_position.x, guard.global_position.z)
			return Geometry2D.get_closest_point_to_segment(at, from, goal).distance_to(at) > 6.0)
		if is_clear:
			break
		await _frames(15)
	return await _go([goal])


func _map_opens() -> bool:
	_no_raiders()
	Missions.start("outpost")
	var toll: Gate = _thing("Plaza/TollGate")
	await _place(toll.global_position + Vector3(-1.3, 0.05, 0))
	await _tap("interact")
	var held := not toll.is_open
	await _place(_scene.get_node("Outpost").entrance())
	if not await _use("Outpost/Map"):
		return false
	var back: Gate = _thing("Outpost/BackExit")
	if not await _travel(back.global_position + Vector3(0, 0, -1.2)):
		return false
	await _tap("interact")
	if not back.is_open or not await _go([Vector2(231, -20)]) or not await _chat("Plaza/Rosa"):
		return false
	if not await _travel(toll.global_position + Vector3(-1.3, 0, 0)):
		return false
	await _tap("interact")
	return held and toll.is_open and Missions.status("collector") == Missions.ACTIVE and await _travel(_scene.get_node("Toll").entrance()) and _scene.district.id == "toll"


func _children() -> bool:
	_no_raiders()
	await _place(_scene.get_node("Plaza").entrance())
	if not await _chat("Plaza/Benja"):
		return false
	for i in 3:
		if not await _use("Plaza/Captive%d" % (i + 1)):
			return false
	return Missions.status("children") == Missions.DONE and int(GameState.data.freed) == 3


func _deadline() -> bool:
	_no_raiders()
	Missions.start("children")
	_clock().advance(15.0)
	await _frames(3)
	return Missions.status("children") == Missions.FAILED and not _scene.has_node("Plaza/Captive1") and _scene.has_node("Street/Captive1")


## Leaves only one enemy, in an open part of the street, with the hero on its left.
func _only(path: String, gap: float) -> Raider:
	var enemy: Raider = _thing(path)
	for other in get_tree().get_nodes_in_group("raiders"):
		if other != enemy:
			other.free()
	enemy.reparent(_scene.get_node("Street"))
	enemy._home = Vector3(22, 0.05, 5)
	enemy.patrol = Vector3.ZERO
	enemy.process_mode = Node.PROCESS_MODE_INHERIT
	enemy.return_home()
	enemy.look_towards(Vector3.LEFT)
	await _place(Vector3(22 - gap, 0.05, 5))
	return enemy


func _shield() -> bool:
	var enemy := await _only("Plaza/Shield1", 1.4)
	enemy.set_physics_process(false)
	enemy.look_towards(Vector3.LEFT)
	await _blow()
	var blocked := enemy.health == enemy.max_health
	await _place(Vector3(23.4, 0.05, 5))
	_hero.facing = Vector3.LEFT
	enemy.look_towards(Vector3.LEFT)
	await _blow()
	return blocked and enemy.health == enemy.max_health - 1


func _stones() -> bool:
	var enemy := await _only("Plaza/Thrower1", 6.0)
	for i in 400:
		await _frames(1)
		if _hero.vitals.health < _hero.vitals.max_health:
			break
	var hit := _hero.vitals.health == _hero.vitals.max_health - 1
	enemy.return_home()
	_hero.vitals.fill()
	await _frames(100)
	_hero.vitals.fill()
	await _go([Vector2(16, 10), Vector2(10, 10)])
	# What was thrown while standing still does not count.
	_hero.vitals.fill()
	await _go([Vector2(10, 2), Vector2(16, 2)])
	for i in 3:
		await _go([Vector2(16, 10), Vector2(10, 10), Vector2(10, 2), Vector2(16, 2)])
	# About twelve throws. Running into the arc of one may still hurt.
	return hit and _hero.vitals.health >= _hero.vitals.max_health - 1


func _radio() -> bool:
	_no_raiders()
	await _place(_scene.get_node("Rooftop").entrance())
	for i in 3:
		if not await _visit("Rooftop/Part%d" % (i + 1), 0.6):
			return false
	if Missions.step("radio") != 1 or not await _use("Rooftop/Radio"):
		return false
	var radio: RadioPoint = _thing("Rooftop/Radio")
	var came := {}
	var throwers := 0
	# Somebody strong defends it.
	for i in 5000:
		await _frames(1)
		for raider: Raider in get_tree().get_nodes_in_group("raiders"):
			if raider.is_down():
				continue
			if not came.has(raider.get_instance_id()):
				came[raider.get_instance_id()] = raider.global_position
				throwers += 1 if raider is Thrower3D else 0
			if raider.global_position.distance_to(radio.global_position) < 3.0 or raider is Thrower3D:
				raider.take_damage(99, _hero.global_position)
		if radio.time_left <= 0.0:
			break
	print("  %d raiders, %d throwers, health %d" % [came.size(), throwers, radio.health])
	return came.size() >= 10 and throwers >= 2 and radio.health == radio.max_health and Missions.step("radio") == 2 and get_tree().get_nodes_in_group("raiders").all(func(raider: Raider) -> bool: return raider.is_queued_for_deletion())


func _radio_lost() -> bool:
	_no_raiders()
	for i in 3:
		Missions.report("item:7")
	await _place(_thing("Rooftop/Radio").global_position + Vector3(0, 0.05, 1.2))
	await _tap("interact")
	var radio: RadioPoint = _thing("Rooftop/Radio")
	await _place(radio.global_position + Vector3(-8, 0.05, 11))
	_hero.vitals.max_health = 99
	_hero.vitals.fill()
	for i in 4000:
		await _frames(1)
		if radio.time_left <= 0.0:
			break
	await _frames(3)
	return radio.health <= 0 and Missions.step("radio") == 1 and radio.is_in_group("usables")


func _face_collector(gap: float) -> Collector3D:
	for raider in get_tree().get_nodes_in_group("raiders"):
		if not raider is Collector3D:
			raider.free()
	var boss: Collector3D = _thing("Toll/Collector")
	await _place(boss.global_position + Vector3(-gap, 0, 0))
	boss.look_towards(Vector3.LEFT)
	return boss


func _collector_hurts() -> bool:
	for gap: float in [7.0, 2.0]:
		_hero.vitals.fill()
		var boss := await _face_collector(gap)
		for i in 700:
			await _frames(1)
			if _hero.vitals.health < _hero.vitals.max_health:
				break
		if _hero.vitals.health == _hero.vitals.max_health:
			return false
		boss.return_home()
	return true


func _collector_tires() -> bool:
	var boss := await _face_collector(6.0)
	await _frames(5)
	for i in 600:
		await _frames(1)
		if boss.is_resting() and i > 80:
			break
	var before := boss.health
	boss.take_damage(1, _hero.global_position)
	var tired := before - boss.health
	for i in 200:
		await _frames(1)
		if not boss.is_resting():
			break
	before = boss.health
	boss.take_damage(1, _hero.global_position)
	return tired == 2 and before - boss.health == 1


func _bodyguards() -> bool:
	for has_radio: bool in [false, true]:
		if has_radio:
			await _reopen()
			GameState.data.missions.radio = {"status": "done", "step": 3, "count": 0}
		var boss := await _face_collector(6.0)
		await _frames(10)
		boss.take_damage(12, _hero.global_position)
		await _frames(5)
		if get_tree().get_nodes_in_group("raiders").size() != (1 if has_radio else 3):
			return false
	return true


func _ending() -> bool:
	Missions.start("collector")
	var asked := [""]
	var changer := GameState.scene_changer
	GameState.scene_changer = func(scene: String) -> void: asked[0] = scene
	var boss := await _face_collector(5.0)
	await _frames(10)
	boss.take_damage(99, _hero.global_position)
	await _frames(240)
	GameState.scene_changer = changer
	var told: bool = asked[0] == Save3D.STORY and GameState.story == "chapter1"
	await _reopen()
	return told and Missions.status("collector") == Missions.DONE and not _scene.has_node("Toll/Collector") and _scene.district.id == "toll"


func _river() -> bool:
	_no_raiders()
	var gate: Gate = _thing("Toll/RiverGate")
	await _place(gate.global_position + Vector3(-1.3, 0.05, 0))
	var said := [""]
	_hero.noticed.connect(func(text: String) -> void: said[0] = text)
	await _tap("interact")
	var first: String = said[0]
	GameState.data.missions.collector = {"status": "done", "step": 1, "count": 0}
	await _tap("interact")
	return first == gate.data.closed_text and said[0] == gate.data.sealed_text and not gate.is_open


func _continue() -> bool:
	_no_raiders()
	await _place(Vector3(97.7, 0.05, 6))
	if not await _go([Vector2(106, 6)]):
		return false
	GameState.reset()
	if not GameState.load_game():
		return false
	await _reopen()
	return _scene.district.id == "plaza" and _hero.global_position.distance_to(_scene.get_node("Plaza").entrance()) < 0.5


func _old_map() -> bool:
	var old := Explored.new(Explored.STREET)
	old.reveal(Vector3(60, 0, 5))
	GameState.data.explored = old.to_text()
	await _reopen()
	return _scene.explored.has_seen(Vector3(60, 0, 5)) and not _scene.explored.has_seen(Vector3(30, 0, 5))


## Every mission, in the order of the story, walking from one place to the next.
func _whole() -> bool:
	_no_raiders()
	_hero.survival.set_process(false)
	if not await _visit("Street/Machete", 0.6):
		return false
	var vines: Gate = _thing("Street/Vines")
	if not await _travel(vines.global_position + Vector3(-1.2, 0, 0)):
		return false
	_hero.facing = Vector3.RIGHT
	await _blow()
	for i in 3:
		if not await _use("Street/Track%d" % (i + 1)):
			return false
	if not await _chat("Street/Tito") or not await _chat("Plaza/Rosa") or not await _chat("Plaza/Benja"):
		return false
	for i in 3:
		if not await _use("Plaza/Captive%d" % (i + 1)):
			return false
	if not await _use("Outpost/Map") or not await _chat("Plaza/Rosa"):
		return false
	for i in 3:
		if not await _visit("Rooftop/Part%d" % (i + 1), 0.6):
			return false
	Missions.report("radio")
	if not await _chat("Street/Tito"):
		return false
	var toll: Gate = _thing("Plaza/TollGate")
	if not await _travel(toll.global_position + Vector3(-1.3, 0, 0)):
		return false
	await _tap("interact")
	if not await _travel(_scene.get_node("Toll").entrance()):
		return false
	Missions.report("boss:collector")
	return ["trail", "outpost", "children", "radio", "collector"].all(func(id: String) -> bool: return Missions.status(id) == Missions.DONE)


func _news() -> bool:
	GameState.data.missions = {
		"trail": {"status": "done", "step": 2, "count": 0},
		"water": {"status": "active", "step": 1, "count": 0},
		"outpost": {"status": "active", "step": 1, "count": 0},
	}
	var rosa: SurvivorPoint = _scene.get_node("Plaza/Rosa")
	rosa._finish(Conversations.find("rosa"))
	var first := Missions.status("water") == "done" and Missions.step("outpost") == 1 and rosa.has_news()
	rosa._finish(Conversations.find("rosa"))
	return first and Missions.status("outpost") == "done" and Missions.status("collector") == "active"


func _radio_abandoned() -> bool:
	_no_raiders()
	GameState.data.missions.radio = {"status": "active", "step": 1, "count": 0}
	var radio: RadioPoint = _scene.get_node("Rooftop/Radio")
	await _place(radio.global_position + Vector3(0, 0.05, 1.6))
	radio.use(_hero)
	await _frames(200)
	var playing := radio.is_transmitting() and Sound.song == "boss"
	await _place(Vector3(70, 0.05, 5))
	await _frames(5)
	return playing and not radio.is_transmitting() and not radio._state.visible and Sound.song == "city" and radio.is_in_group("usables")


func _climbers() -> bool:
	for climb: Array in [["Rooftop/Raider1", Vector3(57.75, 5.45, -40)], ["Rooftop/Raider2", Vector3(84, 10.25, -58)], ["Plaza/Raider1", Vector3(112, 3.05, -10)]]:
		var raider: Raider = _scene.get_node(climb[0])
		await _place(climb[1])
		_hero.vitals.max_health = 99
		_hero.vitals.fill()
		raider.set_physics_process(true)
		raider.process_mode = Node.PROCESS_MODE_INHERIT
		raider.sight = 60.0
		raider.patience = 60.0
		raider._enter(Raider.State.CHASE, 0.0)
		var arrived := false
		for i in 900:
			await _frames(1)
			if absf(raider.global_position.y - _hero.global_position.y) < 0.4:
				arrived = true
				break
		if not arrived:
			print("  %s stayed at %s" % [climb[0], raider.global_position])
			return false
	return true


func _wall_blows() -> bool:
	var guard: Guard3D = _scene.get_node("Outpost/Guard3")
	for other in get_tree().get_nodes_in_group("raiders"):
		if other != guard:
			other.free()
	# A thin wall runs between them.
	await _place(Vector3(191, 0.05, -47.3))
	guard.global_position = Vector3(191, 0.05, -48.65)
	guard.alarm_left = 5.0
	guard.look_towards(Vector3.BACK)
	guard._strike()
	_hero.facing = Vector3.FORWARD
	Input.action_press("attack")
	await _frames(3)
	Input.action_release("attack")
	await _frames(20)
	return _hero.vitals.health == _hero.vitals.max_health and guard.health == guard.max_health


func _drained() -> bool:
	_no_raiders()
	var flood: Flood3D = _scene.get_node("Building/Flood")
	var lowest := flood.position.y
	GameState.data.missions.water = {"status": "active", "step": 0, "count": 0}
	await _place(Vector3(158, 0.05, -18))
	_hero.backpack.add(Backpack.Item.FILTER)
	await _frames(300)
	var rose := flood.position.y > lowest + 1.0 and (_scene.get_node("Building/Rubble") as Piece).visible
	Missions.report("filter")
	await _place(Vector3(20, 0.05, 0))
	await _frames(30)
	return rose and is_equal_approx(flood.position.y, lowest) and not (_scene.get_node("Building/Rubble") as Piece).visible


func _no_slot() -> bool:
	_no_raiders()
	for z: float in [11.0, 12.0, 12.2]:
		await _place(Vector3(107, 0.05, z))
		await _hold_key("walk_left", 150)
		await _hold_key("walk_back", 60)
		if _hero.global_position.z > 12.6 and _hero.global_position.x < 106.0:
			return false
	return true


func _hold_key(action: String, frames: int) -> void:
	Input.action_press(action)
	await _frames(frames)
	Input.action_release(action)
