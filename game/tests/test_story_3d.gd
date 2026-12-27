extends Node
## Plays the cutscenes of the 3D game. Run with:
##   godot --headless --fixed-fps 60 --path game res://tests/test_story_3d.tscn

const STORY := "res://3d/story_3d.tscn"
const LOWEST_BONE := -0.06

var _failures := 0
var _story: Control
var _requested: Array[String] = []


func _ready() -> void:
	get_window().size = Vector2i(1280, 720)
	GameState.save_path = "user://test_story.json"
	GameState.scene_changer = func(scene: String) -> void: _requested.append(scene)
	for body in 2:
		await _test("the opening plays by itself, body %d" % body, _plays_alone, "intro", body)
		await _test("the end of chapter one plays by itself, body %d" % body, _plays_alone, "chapter1", body)
	await _test("the opening leaves the hero tied", _leaves_bound, "intro")
	await _test("the end of the chapter does not tie the hero", _leaves_free, "chapter1")
	await _test("every action skips one shot", _skips, "intro")
	for id: String in ["intro", "chapter1"]:
		await _test("%s can be skipped at once" % id, _skips_at_once, id)
		await _test("nobody sinks into the floor in %s" % id, _stays_up, id)
	for body in 2:
		await _test("nobody floats when changing pose, body %d" % body, _changes_low, "intro", body)
		await _test("the club lands on the head, body %d" % body, _club_lands, "intro", body)
		await _test("the hands are tied behind the back, body %d" % body, _hands_behind, "intro", body)
		await _test("the hero lies with both feet on the floor, body %d" % body, _lies_down, "intro", body)
	await _test("the collector falls without standing up and rests on his hands", _collector_falls, "chapter1")
	await _test("the raiders take the son out of the shop", _son_leaves, "intro")
	print("FAILED: %d" % _failures if _failures else "ALL TESTS PASSED")
	get_tree().quit(1 if _failures else 0)


func _test(title: String, body: Callable, story: String, look := 0) -> void:
	GameState.reset()
	GameState.data.look.body = look
	GameState.story = story
	_requested.clear()
	_story = load(STORY).instantiate()
	add_child(_story)
	var passed: bool = await body.call()
	print("%s %s" % ["PASS" if passed else "FAIL", title])
	if not passed:
		_failures += 1
	_story.free()
	await _frames(2)


## Every shot is seen, in order, with its whole text on the screen.
func _plays_alone() -> bool:
	var shots: Array = _story.SHOTS[GameState.story]
	var complete := {}
	var seconds := 0.0
	for shot: Dictionary in shots:
		seconds += shot.seconds
	for i in int(seconds * 60.0) + 60:
		var label: Label = _story.get_node("Text")
		if label.text == shots[_story._page].text and label.visible_characters >= label.text.length():
			complete[_story._page] = true
		if _requested:
			break
		await _frames(1)
	return complete.size() == shots.size() and _requested == [Save3D.START]


func _leaves_bound() -> bool:
	GameState.data.bound = false
	_skip_all()
	return GameState.data.bound


func _leaves_free() -> bool:
	_skip_all()
	return not GameState.data.bound


func _skips() -> bool:
	for i in _story.SKIP_ACTIONS.size():
		await _frames(3)
		Input.action_press(_story.SKIP_ACTIONS[i])
		await _frames(3)
		Input.action_release(_story.SKIP_ACTIONS[i])
		if _story._page != i + 1:
			return false
	return _requested.is_empty()


## Extra presses after the end must not ask for the game twice.
func _skips_at_once() -> bool:
	_skip_all()
	_story.advance()
	await _frames(5)
	return _requested == [Save3D.START]


func _stays_up() -> bool:
	for page: int in _story.SHOTS[GameState.story].size():
		for seconds: float in [0.1, 1.2, 2.4]:
			_story.show_instant(page, seconds)
			for actor: StoryActor in _story.get_node("Stage")._actors():
				for bone: String in ["Hips", "Head", "LeftFoot", "RightFoot", "LeftHand", "RightHand"]:
					if actor.bone_at(bone).y < LOWEST_BONE:
						print("page %d, second %.1f: %s at %.2f" % [page, seconds, bone, actor.bone_at(bone).y])
						return false
	return true


## Waking up and falling, the hips stay between the heights of the two poses.
func _changes_low() -> bool:
	var stage: StoryStage3D = _story.get_node("Stage")
	for change: Array in [["_hero", 2, 0.6, 1.5], ["_son", 2, 1.25, 2.05], ["_hero", 6, 0.7, 1.4], ["_hero", 7, 5.7, 7.0]]:
		if not _stays_between(change, func() -> StoryActor: return stage.get(change[0])):
			return false
	return true


## `change` is [actor, page, first second, last second].
func _stays_between(change: Array, who: Callable) -> bool:
	_story.show_instant(change[1], change[2])
	var heights: Array[float] = []
	while _story._time < change[3]:
		heights.append((who.call() as StoryActor).bone_at("Hips").y)
		_story._time += 1.0 / 60.0
		_story.get_node("Stage").step(1.0 / 60.0)
	heights.append((who.call() as StoryActor).bone_at("Hips").y)
	var highest: float = maxf(heights[0], heights[-1])
	if heights.max() > highest + 0.05:
		print("%s: hips at %.2f between %.2f and %.2f" % [change, heights.max(), heights[0], heights[-1]])
		return false
	return true


## At the moment of the sound the club touches the head, and not the legs.
func _club_lands() -> bool:
	_story.show_instant(3, StoryStage3D.BLOW)
	var stage: StoryStage3D = _story.get_node("Stage")
	var club := stage._raiders[0]._in_world("RightHand") * Person.GRIP
	var nearest := INF
	for i in 14:
		nearest = minf(nearest, (club * Vector3(0, 0.07 - i * 0.055, 0)).distance_to(stage._hero.bone_at("Head")))
	return nearest < 0.25 and _story.SHOTS.intro[3].sounds[0][0] == StoryStage3D.BLOW


func _hands_behind() -> bool:
	for instant: Array in [[4, 0.1], [4, 2.8], [5, 6.0], [6, 0.5], [6, 1.1], [7, 3.0], [7, 6.3], [7, 7.6]]:
		_story.show_instant(instant[0], instant[1])
		var hero: StoryActor = _story.get_node("Stage")._hero
		var front := hero.axes_of("Chest").z
		for hand: String in ["LeftHand", "RightHand"]:
			if front.dot(hero.bone_at(hand) - hero.bone_at("Chest")) > -0.1:
				print("%s in front at %s" % [hand, instant])
				return false
		if hero.bone_at("LeftHand").distance_to(hero.bone_at("RightHand")) > 0.12:
			return false
	return true


func _lies_down() -> bool:
	for instant: Array in [[6, 2.2], [7, 0.1], [7, 4.0]]:
		_story.show_instant(instant[0], instant[1])
		var hero: StoryActor = _story.get_node("Stage")._hero
		for bone: String in ["LeftFoot", "RightFoot", "LeftToes", "RightToes", "Hips"]:
			if hero.bone_at(bone).y > 0.2:
				print("%s at %.2f in %s" % [bone, hero.bone_at(bone).y, instant])
				return false
		if hero.bone_at("Head").y > 0.3:
			return false
	return true


func _collector_falls() -> bool:
	var stage: StoryStage3D = _story.get_node("Stage")
	if not _stays_between(["collector", 0, 2.0, 3.2], func() -> StoryActor: return stage._collector):
		return false
	for instant: Array in [[0, 4.0], [1, 0.1], [1, 6.0]]:
		_story.show_instant(instant[0], instant[1])
		for hand: String in ["LeftHand", "RightHand"]:
			if absf(stage._collector.bone_at(hand).y - 0.05) > 0.03:
				print("%s at %.2f in %s" % [hand, stage._collector.bone_at(hand).y, instant])
				return false
	return true


func _son_leaves() -> bool:
	_story.show_instant(5, 6.5)
	var stage: StoryStage3D = _story.get_node("Stage")
	return stage._son.position.x > StorySet.SHOP.x / 2.0 and stage._hero.position.x < 0.0


func _skip_all() -> void:
	for i in _story.SHOTS[GameState.story].size():
		_story.advance()


func _frames(count: int) -> void:
	for i in count:
		await get_tree().process_frame
