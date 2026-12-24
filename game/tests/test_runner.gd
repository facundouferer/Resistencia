extends Node
## Plays the prototype with simulated input. Run with:
##   godot --headless --path game res://tests/test_runner.tscn
## Add `-- 1/3` to run only the first of three parts, so parts can run at the same time.

const ZONES := ["street", "plaza", "domo", "port", "river", "park", "building", "outpost", "rooftop", "toll"]

var _failures := 0
var _part := 0
var _parts := 1
var _count := 0
var _save := "user://test_save.json"
var _main: Node2D
var _requested := ""
var _heard: Array[String] = []
var _player: Player


func _ready() -> void:
	for argument in OS.get_cmdline_user_args():
		if argument.contains("/"):
			_part = int(argument.get_slice("/", 0)) - 1
			_parts = int(argument.get_slice("/", 1))
			_save = "user://test_save_%d.json" % _part
	GameState.save_path = _save
	Sound.effect_played.connect(func(id: String) -> void: _heard.append(id))
	GameState.scene_changer = func(scene: String) -> void: _requested = scene
	await _test("moves right", _moves_right)
	await _test("jumps and lands", _jumps_and_lands)
	await _test("short press jumps lower", _short_press_jumps_lower)
	await _test("punch damages an enemy once", _punch_damages_once)
	await _test("three punches defeat an enemy", _three_punches_defeat)
	await _test("enemy contact hurts the player", _contact_hurts)
	await _test("falling respawns the player", _falling_respawns)
	await _test("the street leads to the square", _street_exit)
	await _test("a floating platform can be stood on", _platform_holds)
	await _test("the level can be completed", _level_completable)
	await _test("hunger, thirst and tiredness grow with time", _needs_grow)
	await _test("starving costs health", _starving_hurts)
	await _test("eating and drinking use the backpack", _eat_and_drink)
	await _test("sleeping in a shelter passes the night", _sleep_in_shelter)
	await _test("sleeping outside a shelter does nothing", _no_sleep_outside)
	await _test("being tired slows the player", _tired_is_slower)
	await _test("dying does not cause a starvation loop", _respawn_recovers)
	await _test("the machete can be reached", _machete_reachable)
	await _test("vines need the machete", _vines_need_machete)
	await _test("every exit leads to a real entry point", _exits_resolve)
	await _test("ropes must be broken before moving", _ropes)
	await _test("the hook gives a second jump", _hook_jump)
	await _test("the river needs the hook", _river_needs_hook, "river")
	await _test("the river can be crossed with the hook", _river_crossed, "river")
	await _test("the hook can be reached", _hook_reachable, "domo")
	await _test("the crowbar can be reached", _crowbar_reachable, "port")
	await _test("the park gate needs the crowbar", _gate, "park")
	await _test("captives are freed, not hurt", _captive_freed)
	await _test("taken things stay gone", _taken_persists)
	await _test("Ignacio can be defeated and the son reached", _boss_and_son, "park")
	await _test("the ending depends on days and freed children", _endings)
	await _test("saving and loading keeps progress", _save_roundtrip)
	await _test("a damaged save is rejected", _bad_save)
	await _test("new game goes creator, opening, street", _new_game_flow)
	await _test("every sound exists and songs loop", _sounds_load)
	await _test("actions make their sounds", _actions_sound)
	await _test("the music follows the place and the fight", _music_changes, "park")
	await _test("sound can be muted", _mute)
	await _test("every cutscene plays through and ends", _cutscenes_play)
	await _test("the opening can be skipped shot by shot", _cutscene_skips)
	await _test("tracks lead to Rosa, who gives two missions", _trail)
	await _test("Benja's mission frees three children", _children_freed, "plaza")
	await _test("the children are moved when time runs out", _children_deadline, "plaza")
	await _test("the filter can be taken before the flood", _flood_escape, "building")
	await _test("the flood drowns whoever stays", _flood_drowns, "building")
	await _test("guards see ahead, not behind nor in the weeds", _guard_sight, "outpost")
	await _test("an unaware guard falls with one hit", _silent_hit, "outpost")
	await _test("the map needs calm guards", _map_needs_calm, "outpost")
	await _test("the shield only stops frontal hits", _shield, "plaza")
	await _test("throwers hit from afar", _thrower_hits, "rooftop")
	await _test("the parts and the radio can be reached", _rooftop_climb, "rooftop")
	await _test("the radio must be defended", _radio_defence, "rooftop")
	await _test("the workbench improves the player", _workbench)
	await _test("locked roads open with their mission", _locked_roads, "plaza")
	await _test("the collector ends the chapter", _collector_falls, "toll")
	await _test("the collector can hurt a careless player", _collector_hurts, "toll")
	await _test("feet stay planted while walking", _feet_planted)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(_save))
	print("FAILED: %d" % _failures if _failures else "ALL TESTS PASSED")
	get_tree().quit(1 if _failures else 0)


func _test(title: String, body: Callable, zone := "street") -> void:
	_count += 1
	if _count % _parts != _part:
		return
	GameState.reset()
	_requested = ""
	_open(zone)
	_heard.clear()
	await _frames(20)
	var passed: bool = await body.call()
	print("%s %s" % ["PASS" if passed else "FAIL", title])
	if not passed:
		_failures += 1
	for action in ["move_left", "move_right", "jump", "attack", "eat", "drink", "interact"]:
		Input.action_release(action)
	_main.free()
	await _frames(2)


func _open(zone: String) -> void:
	GameState.data.zone = "res://scenes/zones/%s.tscn" % zone
	_main = load(GameState.data.zone).instantiate()
	add_child(_main)
	_player = _main.get_node("Player")


func _reopen(zone: String) -> void:
	GameState.capture(_player, _clock())
	_main.free()
	_open(zone)
	await _frames(5)


func _frames(count: int) -> void:
	for i in count:
		await get_tree().physics_frame


func _moves_right() -> bool:
	var start := _player.global_position.x
	Input.action_press("move_right")
	await _frames(30)
	return _player.global_position.x > start + 80.0


func _jump_height(held_frames: int) -> float:
	var ground := _player.global_position.y
	var top := ground
	Input.action_press("jump")
	for i in 60:
		if i == held_frames:
			Input.action_release("jump")
		await _frames(1)
		top = minf(top, _player.global_position.y)
	return ground - top


func _jumps_and_lands() -> bool:
	var height := await _jump_height(40)
	return height > 100.0 and _player.is_on_floor()


func _short_press_jumps_lower() -> bool:
	var short := await _jump_height(3)
	var long := await _jump_height(40)
	return short > 10.0 and short < long * 0.7


func _face_enemy() -> Enemy:
	var enemy: Enemy = _main.get_node("Enemy1")
	enemy.set_physics_process(false)
	_player.global_position = enemy.global_position - Vector2(60, 0)
	await _frames(5)
	return enemy


func _punch() -> void:
	Input.action_press("attack")
	await _frames(2)
	Input.action_release("attack")
	await _frames(24)


func _punch_damages_once() -> bool:
	var enemy := await _face_enemy()
	await _punch()
	return enemy.health == enemy.max_health - 1


func _three_punches_defeat() -> bool:
	var enemy := await _face_enemy()
	for i in 3:
		await _punch()
	return not is_instance_valid(enemy)


func _contact_hurts() -> bool:
	_player.global_position = _main.get_node("Enemy1").global_position
	await _frames(5)
	return _player.health == _player.max_health - 1


func _falling_respawns() -> bool:
	var start := _player.global_position
	_player.global_position = Vector2(1170, 850)
	await _frames(30)
	return _player.global_position.distance_to(start) < 20.0


func _street_exit() -> bool:
	_player.global_position = Vector2(4760, 560)
	await _frames(5)
	return _requested.ends_with("plaza.tscn") and GameState.data.entry == "FromStreet"


func _platform_holds() -> bool:
	_player.global_position = Vector2(590, 440)
	await _frames(40)
	return _player.is_on_floor() and _player.global_position.y < 500.0


## Runs right, jumping the flooded gaps and punching whoever gets close.
func _level_completable() -> bool:
	_player.backpack.add(Backpack.Item.MACHETE)
	Input.action_press("move_right")
	for frame in 2400:
		await _frames(1)
		var x := _player.global_position.x
		if x < 100.0:
			return false
		var at_gap := (x > 1040.0 and x < 1100.0) or (x > 2240.0 and x < 2300.0)
		if at_gap and _player.is_on_floor():
			Input.action_press("jump")
		elif _player.velocity.y > 0.0:
			Input.action_release("jump")
		if frame % 20 == 0 and _is_blocked_ahead():
			Input.action_press("attack")
		else:
			Input.action_release("attack")
		if _requested != "":
			return true
	return false


func _is_blocked_ahead() -> bool:
	return _main.get_children().any(func(node: Node) -> bool:
		return node is Enemy and absf(node.global_position.x - _player.global_position.x) < 130.0
	) or _player.is_on_wall()


func _clock() -> GameClock:
	return _main.get_node("Clock")


func _tap(action: String) -> void:
	Input.action_press(action)
	await _frames(2)
	Input.action_release(action)
	await _frames(2)


func _needs_grow() -> bool:
	var needs := _player.survival
	var before := [needs.food, needs.water, needs.energy]
	_clock().advance(5.0)
	return (
		needs.food < before[0] and needs.water < before[1] and needs.energy < before[2]
		and _clock().day == 2
	)


func _starving_hurts() -> bool:
	_player.survival.water = 0.0
	_clock().advance(1.0)
	return _player.health == _player.max_health - 1


func _eat_and_drink() -> bool:
	var needs := _player.survival
	needs.food = 10.0
	needs.water = 10.0
	await _tap("eat")
	if needs.food > 10.0:
		return false
	_player.collect(Backpack.Item.FOOD)
	_player.collect(Backpack.Item.WATER)
	await _tap("eat")
	await _tap("drink")
	return (
		needs.food > 40.0 and needs.water > 40.0
		and not _player.backpack.has(Backpack.Item.FOOD)
		and not _player.backpack.has(Backpack.Item.WATER)
	)


func _sleep_in_shelter() -> bool:
	_player.survival.energy = 20.0
	await _tap("interact")
	return _player.survival.energy > 95.0 and _clock().day == 2


func _no_sleep_outside() -> bool:
	_player.global_position.x = 420.0
	_player.survival.energy = 20.0
	await _frames(5)
	await _tap("interact")
	return _player.survival.energy < 25.0 and _clock().day == 1


func _tired_is_slower() -> bool:
	_player.survival.energy = 5.0
	Input.action_press("move_right")
	await _frames(40)
	return _player.velocity.x > 100.0 and _player.velocity.x < _player.max_speed * 0.7


func _respawn_recovers() -> bool:
	_player.survival.food = 0.0
	_player.survival.water = 0.0
	_player.lose_health(_player.max_health)
	return _player.health == _player.max_health and _player.survival.food >= 40.0


func _machete_reachable() -> bool:
	_player.global_position = Vector2(1430, 474)
	await _frames(5)
	Input.action_press("move_right")
	for frame in 300:
		await _frames(1)
		var x := _player.global_position.x
		if _player.is_on_floor() and ((x > 1550.0 and x < 1600.0) or (x > 1790.0 and x < 1840.0)):
			Input.action_press("jump")
		elif _player.velocity.y > 0.0:
			Input.action_release("jump")
		if _player.backpack.has(Backpack.Item.MACHETE):
			return true
	return false


func _vines_need_machete() -> bool:
	_player.global_position = Vector2(2570, 560)
	await _frames(5)
	await _punch()
	if not _main.has_node("Level/Vines"):
		return false
	_player.collect(Backpack.Item.MACHETE)
	await _punch()
	return not _main.has_node("Level/Vines")


func _exits_resolve() -> bool:
	for zone: String in ZONES:
		var scene: Node = load("res://scenes/zones/%s.tscn" % zone).instantiate()
		for child in scene.get_children():
			if child is ZoneExit:
				var target: Node = load(child.target).instantiate()
				var found := target.has_node(child.entry)
				target.free()
				if not found:
					print("  missing entry %s in %s" % [child.entry, child.target])
					scene.free()
					return false
		scene.free()
	return true


func _ropes() -> bool:
	_player.bound = true
	var start := _player.global_position.x
	Input.action_press("move_right")
	await _frames(20)
	if absf(_player.global_position.x - start) > 1.0:
		return false
	for i in Player.PULLS_TO_BREAK_FREE:
		await _tap("jump")
	await _frames(20)
	return not _player.bound and _player.global_position.x > start + 20.0


func _hook_jump() -> bool:
	var single := await _jump_height(40)
	_player.backpack.add(Backpack.Item.HOOK)
	await _frames(20)
	var ground := _player.global_position.y
	var top := ground
	Input.action_press("jump")
	for i in 90:
		if i == 20:
			Input.action_release("jump")
		if i == 22:
			Input.action_press("jump")
		await _frames(1)
		top = minf(top, _player.global_position.y)
	return ground - top > single * 1.3


## Runs right, jumping at each gap and again near the top when possible.
func _cross_river() -> bool:
	for enemy in _main.get_children():
		if enemy is Enemy:
			enemy.free()
	Input.action_press("move_right")
	var in_air := 0
	for frame in 1500:
		await _frames(1)
		var x := _player.global_position.x
		if _requested.ends_with("park.tscn"):
			return true
		in_air = 0 if _player.is_on_floor() else in_air + 1
		var at_gap := (x > 1060.0 and x < 1110.0) or (x > 2360.0 and x < 2410.0)
		if (at_gap and in_air == 0) or in_air == 34:
			Input.action_press("jump")
		elif in_air == 30 or in_air == 0:
			Input.action_release("jump")
	return false


func _river_needs_hook() -> bool:
	return not await _cross_river()


func _river_crossed() -> bool:
	_player.backpack.add(Backpack.Item.HOOK)
	return await _cross_river()


## Hops from platform to platform with the plain jump until the item is taken.
func _climb(item: Backpack.Item, edges: Array) -> bool:
	Input.action_press("move_right")
	for frame in 900:
		await _frames(1)
		var x := _player.global_position.x
		if _player.backpack.has(item):
			return true
		for edge: float in edges:
			if _player.is_on_floor() and x > edge - 30.0 and x < edge + 20.0:
				Input.action_press("jump")
		if _player.velocity.y > 0.0:
			Input.action_release("jump")
	return false


func _hook_reachable() -> bool:
	_player.global_position = Vector2(620, 560)
	_main.get_node("Enemy1").free()
	return await _climb(Backpack.Item.HOOK, [690.0, 870.0, 1120.0, 1370.0])


func _crowbar_reachable() -> bool:
	for enemy in _main.get_children():
		if enemy is Enemy:
			enemy.free()
	return await _climb(Backpack.Item.CROWBAR, [890.0, 1790.0])


func _gate() -> bool:
	_player.global_position = Vector2(815, 560)
	await _frames(5)
	await _punch()
	if not _main.has_node("Level/Gate"):
		return false
	_player.collect(Backpack.Item.CROWBAR)
	await _punch()
	return not _main.has_node("Level/Gate")


func _captive_freed() -> bool:
	_player.global_position = _main.get_node("Captive1").global_position - Vector2(20, 13)
	await _frames(5)
	await _punch()
	if not _main.has_node("Captive1") or GameState.data.freed != 0:
		return false
	await _tap("interact")
	return not _main.has_node("Captive1") and GameState.data.freed == 1


func _taken_persists() -> bool:
	_player.global_position = _main.get_node("Machete").global_position
	await _frames(5)
	await _reopen("street")
	return not _main.has_node("Machete") and _player.backpack.has(Backpack.Item.MACHETE)


func _boss_and_son() -> bool:
	var son: Node2D = _main.get_node("Son")
	_player.global_position = son.global_position - Vector2(10, 13)
	await _frames(5)
	await _tap("interact")
	if _requested != "":
		return false
	_player.backpack.add(Backpack.Item.MACHETE)
	var boss: Ignacio = _main.get_node("Ignacio")
	for i in 40:
		if not is_instance_valid(boss):
			break
		_player.health = _player.max_health
		_player.facing = 1.0
		_player.global_position = boss.global_position - Vector2(70, 0)
		await _punch()
	if is_instance_valid(boss):
		return false
	_player.global_position = son.global_position - Vector2(10, 13)
	await _frames(5)
	await _tap("interact")
	return _requested == GameState.STORY and GameState.story == "together"


func _endings() -> bool:
	return (
		Endings.choose(1, 0) == "together"
		and Endings.choose(8, 0) == "together"
		and Endings.choose(9, 5) == "way_back"
		and Endings.choose(9, 4) == "too_late"
	)


func _save_roundtrip() -> bool:
	_player.collect(Backpack.Item.HOOK)
	_player.survival.energy = 20.0
	GameState.data.look.hair = 3
	await _tap("interact")
	GameState.reset()
	if not GameState.load_game():
		return false
	_main.free()
	_open("street")
	await _frames(5)
	return (
		_player.backpack.has(Backpack.Item.HOOK)
		and _clock().day == 2
		and int(GameState.data.look.hair) == 3
	)


func _bad_save() -> bool:
	var file := FileAccess.open(_save, FileAccess.WRITE)
	file.store_string("[]")
	file.close()
	return not GameState.load_game()


func _new_game_flow() -> bool:
	var title: Node = load(GameState.TITLE).instantiate()
	add_child(title)
	title.get_node("Menu/New").pressed.emit()
	title.free()
	if _requested != GameState.CREATOR:
		return false
	var creator: Node = load(GameState.CREATOR).instantiate()
	add_child(creator)
	creator.get_node("Options/body").pressed.emit()
	creator.get_node("Options/Start").pressed.emit()
	creator.free()
	if _requested != GameState.STORY or GameState.data.look.body != 1:
		return false
	var story: Node = load(GameState.STORY).instantiate()
	add_child(story)
	for i in 6:
		story.advance()
	story.free()
	return _requested == GameState.START_ZONE and GameState.data.bound


func _sounds_load() -> bool:
	for file in DirAccess.get_files_at("res://scripts"):
		if not file.ends_with(".gd"):
			continue
		var regex := RegEx.create_from_string('Sound\\.play\\((.*)\\)')
		for call_match in regex.search_all(FileAccess.get_file_as_string("res://scripts/" + file)):
			for id in RegEx.create_from_string('"([a-z_]+)"').search_all(call_match.get_string(1)):
				if not ResourceLoader.exists(Sound.FOLDER % id.get_string(1)):
					print("  missing sound " + id.get_string(1))
					return false
	for song in ["title", "city", "jungle", "camp", "boss", "story", "ending", "ambience"]:
		var stream: AudioStreamWAV = Sound._load(song, true)
		if stream.loop_mode != AudioStreamWAV.LOOP_FORWARD or stream.loop_end < 10 * stream.mix_rate:
			return false
	return true


func _actions_sound() -> bool:
	await _jump_height(10)
	await _face_enemy()
	for i in 3:
		await _punch()
	_player.collect(Backpack.Item.FOOD)
	await _tap("eat")
	_player.lose_health(1)
	for id in ["jump", "land", "punch", "hit", "defeat", "pickup", "eat", "hurt"]:
		if id not in _heard:
			print("  not heard: " + id)
			return false
	return true


func _music_changes() -> bool:
	if Sound.song != "camp":
		return false
	var boss: Ignacio = _main.get_node("Ignacio")
	_player.global_position = boss.global_position - Vector2(300, 0)
	await _frames(20)
	if Sound.song != "boss":
		return false
	boss.take_damage(boss.health, 0.0)
	await _frames(2)
	return Sound.song == "story" and "boss_fall" in _heard


func _mute() -> bool:
	Sound.toggle_mute()
	var muted := AudioServer.is_bus_mute(0)
	Sound.toggle_mute()
	return muted and not AudioServer.is_bus_mute(0)


func _cutscenes_play() -> bool:
	for id: String in ["intro", "chapter1", "together", "way_back", "too_late"]:
		GameState.story = id
		_requested = ""
		var story: Control = load("res://scenes/story.tscn").instantiate()
		add_child(story)
		var seconds := 0.0
		for shot: Dictionary in story.SHOTS[id]:
			seconds += shot.seconds
		var shots_seen := {}
		for i in int(seconds * 10.0) + 20:
			if _requested:
				break
			shots_seen[story._page] = true
			story._process(0.1)
			if i % 10 == 0:
				await get_tree().process_frame
		var is_complete: bool = shots_seen.size() == story.SHOTS[id].size() and _requested != ""
		story.free()
		if not is_complete:
			print("  did not finish: " + id)
			return false
	return true


func _cutscene_skips() -> bool:
	GameState.story = "intro"
	_requested = ""
	var story: Control = load("res://scenes/story.tscn").instantiate()
	add_child(story)
	await _tap("jump")
	await _frames(3)
	var page_after_tap: int = story._page
	for i in story.SHOTS.intro.size() - 1:
		story.advance()
	story.free()
	return page_after_tap == 1 and _requested.contains("street")


## Uses whatever is at `node`, reading any conversation to its end.
func _use(node: String) -> void:
	_player.global_position = _main.get_node(node).global_position
	_player.velocity = Vector2.ZERO
	await _frames(5)
	await _tap("interact")
	for i in 60:
		if not get_tree().paused:
			break
		await _tap("jump")
	await _frames(3)


## Runs and jumps through standing points. Returns the seconds taken, or -1 when stuck.
func _route(points: Array) -> float:
	var frames := 0
	var held := 9
	for point: Vector2 in points:
		var limit := frames + 900
		while true:
			var offset := point - (_player.global_position + Vector2(0, 36))
			if absf(offset.x) < 14.0 and absf(offset.y) < 12.0 and _player.is_on_floor():
				break
			if frames > limit:
				print("  stuck at %s going to %s" % [_player.global_position, point])
				return -1.0
			_player._invulnerable_left = 1.0
			for action in ["move_left", "move_right"]:
				Input.action_release(action)
			if absf(offset.x) > 8.0:
				Input.action_press("move_right" if offset.x > 0.0 else "move_left")
			if _player.is_on_floor():
				held += 1
				if held == 5:
					Input.action_release("jump")
				if held > 6 and offset.y < -20.0 and absf(offset.x) < 175.0:
					Input.action_press("jump")
					held = 0
			await _frames(1)
			frames += 1
	for action in ["move_left", "move_right", "jump"]:
		Input.action_release(action)
	return frames / 60.0


func _trail() -> bool:
	for i in 3:
		await _use("Track%d" % (i + 1))
	if Missions.step("trail") != 1:
		return false
	await _reopen("plaza")
	await _use("Rosa")
	return (
		Missions.status("trail") == Missions.DONE and Missions.status("outpost") == Missions.ACTIVE
		and Missions.status("water") == Missions.ACTIVE
	)


func _children_freed() -> bool:
	await _use("Benja")
	for i in 3:
		await _use("Captive%d" % (i + 1))
	return Missions.status("children") == Missions.DONE and GameState.data.freed == 3


func _children_deadline() -> bool:
	await _use("Benja")
	_clock().advance(15.0)
	await _frames(3)
	return Missions.status("children") == Missions.FAILED and not _main.has_node("Captive2")


const FILTER_ROUTE := [
	Vector2(1315, 780), Vector2(1200, 870), Vector2(205, 960), Vector2(85, 1050),
	Vector2(200, 1140), Vector2(1195, 1230), Vector2(1315, 1320), Vector2(1200, 1410), Vector2(205, 1500),
	Vector2(85, 1590), Vector2(200, 1680), Vector2(1195, 1770), Vector2(1315, 1860), Vector2(1200, 1950),
	Vector2(200, 1950),
]
const ESCAPE_ROUTE := [
	Vector2(1300, 1950), Vector2(1315, 1860), Vector2(1195, 1770), Vector2(1080, 1680), Vector2(320, 1680),
	Vector2(85, 1590), Vector2(205, 1500), Vector2(320, 1410), Vector2(1080, 1410),
	Vector2(1315, 1320), Vector2(1195, 1230), Vector2(1080, 1140), Vector2(320, 1140),
	Vector2(85, 1050), Vector2(205, 960), Vector2(320, 870), Vector2(1080, 870),
	Vector2(1315, 780), Vector2(1195, 690), Vector2(1080, 600), Vector2(100, 600),
]


func _flood_escape() -> bool:
	Missions.start("water")
	var down := await _route(FILTER_ROUTE)
	if down < 0.0 or not _player.backpack.has(Backpack.Item.FILTER):
		return false
	var health := _player.health
	var up := await _route(ESCAPE_ROUTE)
	print("  down %.1f s, up %.1f s, health lost %d" % [down, up, health - _player.health])
	await _use("ToPlaza")
	return up > 0.0 and _player.health > 0 and _player.backpack.has(Backpack.Item.FILTER) and Missions.step("water") == 1


func _flood_drowns() -> bool:
	Missions.start("water")
	_player.collect(Backpack.Item.FILTER)
	_player.global_position = Vector2(700, 1900)
	await _frames(900)
	return _requested.contains("building") and not _player.backpack.has(Backpack.Item.FILTER)


func _lone_guard(offset: float) -> Guard:
	var guard: Guard = _main.get_node("Guard1")
	for i in range(2, 7):
		_main.get_node("Guard%d" % i).free()
	guard.patrol_speed = 0.0
	guard._direction = 1.0
	_player.global_position = guard.global_position + Vector2(offset, 0)
	await _frames(50)
	return guard


func _guard_sight() -> bool:
	var guard := await _lone_guard(-150.0)
	if guard.alarm_left > 0.0:
		return false
	_main.get_node("Weeds2").global_position = _player.global_position + Vector2(350, 0)
	_player.global_position.x += 350.0
	await _frames(50)
	if guard.alarm_left > 0.0 or not _player.is_hidden():
		return false
	_main.get_node("Weeds2").free()
	await _frames(50)
	return guard.alarm_left > 0.0 and "alarm" in _heard


func _silent_hit() -> bool:
	var guard := await _lone_guard(-60.0)
	_player.facing = 1.0
	await _punch()
	return not is_instance_valid(guard) and "alarm" not in _heard


func _map_needs_calm() -> bool:
	var guard: Guard = _main.get_node("Guard1")
	guard._raise_alarm()
	await _use("Map")
	if Missions.status("outpost"):
		return false
	for other: Guard in get_tree().get_nodes_in_group("guards"):
		other.set_physics_process(false)
		other.alarm_left = 0.0
	await _use("Map")
	return Missions.step("outpost") == 1


func _shield() -> bool:
	var bearer: ShieldBearer = _main.get_node("Shield1")
	bearer.set_physics_process(false)
	bearer._direction = -1.0
	bearer.take_damage(1, bearer.global_position.x - 50.0)
	if bearer.health != bearer.max_health or "block" not in _heard:
		return false
	bearer.take_damage(1, bearer.global_position.x + 50.0)
	return bearer.health == bearer.max_health - 1


func _thrower_hits() -> bool:
	var thrower: Node2D = _main.get_node("Thrower1")
	_player.global_position = thrower.global_position - Vector2(260, 0)
	for i in 400:
		await _frames(1)
		if _player.health < _player.max_health:
			return absf(thrower.global_position.x - _player.global_position.x) > 100.0
	return false


func _rooftop_climb() -> bool:
	Missions.start("radio")
	var seconds := await _route([
		Vector2(1285, 510), Vector2(1400, 420), Vector2(1285, 330), Vector2(1130, 240), Vector2(1370, 150), Vector2(1130, 240), Vector2(400, 240), Vector2(215, 150), Vector2(85, 60), Vector2(215, -30),
		Vector2(400, -120), Vector2(135, -210), Vector2(400, -120), Vector2(1130, -120), Vector2(1285, -210),
		Vector2(1400, -300), Vector2(1285, -390), Vector2(1130, -480), Vector2(1370, -570), Vector2(1130, -480),
		Vector2(400, -480), Vector2(215, -570), Vector2(85, -660), Vector2(215, -750), Vector2(400, -840), Vector2(750, -840),
	])
	print("  climb %.1f s" % seconds)
	return seconds > 0.0 and Missions.step("radio") == 1


func _radio_defence() -> bool:
	Missions.start("radio")
	for i in 3:
		Missions.report("item:7")
	var radio: Radio = _main.get_node("Radio")
	await _use("Radio")
	_player.global_position = Vector2(180, 560)
	for i in 2400:
		await _frames(1)
		if radio.time_left <= 0.0:
			break
	if radio.health > 0 or Missions.step("radio") != 1:
		print("  nobody attacked the radio")
		return false
	await _use("Radio")
	radio.time_left = 0.05
	await _frames(10)
	return Missions.step("radio") == 2


func _workbench() -> bool:
	_player.collect(Backpack.Item.SCRAP, 7)
	await _use("Workbench")
	await _use("Workbench")
	return _player.max_health == 7 and _player.health == 7 and _player.backpack.count(Backpack.Item.SCRAP) == 1


func _locked_roads() -> bool:
	var exit: ZoneExit = _main.get_node("ToRiver")
	exit._use(_player)
	if _requested:
		return false
	Missions.report("map")
	Missions.report("talk:rosa")
	exit._use(_player)
	return _requested.contains("toll")


func _collector_falls() -> bool:
	Missions.start("collector")
	var boss: Collector = _main.get_node("Collector")
	var frames := 0
	while is_instance_valid(boss) and frames < 6000:
		_player.health = _player.max_health
		_player.facing = signf(boss.global_position.x - _player.global_position.x)
		_player._hitbox.position.x = absf(_player._hitbox.position.x) * _player.facing
		_player.global_position = boss.global_position - Vector2(60, 0) * _player.facing
		await _punch()
		frames += 26
	if is_instance_valid(boss):
		return false
	await _frames(200)
	return Missions.status("collector") == Missions.DONE and _requested == GameState.STORY and GameState.story == "chapter1"


func _collector_hurts() -> bool:
	_player.global_position = _main.get_node("Collector").global_position - Vector2(250, 0)
	for i in 600:
		await _frames(1)
		if _player.health < _player.max_health:
			return true
	return false


## The gait must advance exactly one cycle per stride, at any speed.
func _feet_planted() -> bool:
	for speed: float in [70.0, 150.0, 300.0]:
		var gait := Gait.new()
		gait.advance(speed / 60.0, 1.0 / 60.0)
		gait.phase = 0.0
		var travelled := 0.0
		while travelled < Gait.stride(gait._clip) * 0.5:
			gait.advance(speed / 60.0, 1.0 / 60.0)
			travelled += speed / 60.0
		if absf(gait.phase - 0.5) > 0.06:
			return false
	return true
