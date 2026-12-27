extends Node
## Measures how fast the 3D game goes in each district. It needs a real window. Run with:
##   godot --path game --disable-vsync res://tests/measure_3d.tscn
## Options, after "--": levels=0,1,2  size=1920x1080  districts=street,plaza  hour=12

const SETTLE := 40
const SAMPLE := 200
## Metres per second of the walk that looks for hitches.
const WALK := 8.0

var _options := {"levels": "0,1,2", "size": "1280x720", "districts": "", "hour": "23"}
var _city: City
var _hero: Hero


func _ready() -> void:
	for option in OS.get_cmdline_user_args():
		if "=" in option:
			_options[option.get_slice("=", 0)] = option.get_slice("=", 1)
	GameState.save_path = "user://measure_save.json"
	GameState.scene_changer = func(_scene: String) -> void: pass
	GameState.reset()
	GameState.data.hour = float(_options.hour)
	AudioServer.set_bus_mute(0, true)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var size: PackedStringArray = _options.size.split("x")
	get_window().size = Vector2i(int(size[0]), int(size[1]))
	Quality.level = int(_options.levels.get_slice(",", 0))
	var start := Time.get_ticks_msec()
	var scene: PackedScene = load("res://3d/world/city.tscn")
	var loaded := Time.get_ticks_msec()
	_city = scene.instantiate()
	add_child(_city)
	var built := Time.get_ticks_msec()
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	print("loading: files %d ms, city %d ms, first picture %d ms" % [loaded - start, built - loaded, Time.get_ticks_msec() - built])
	_hero = _city.get_node("Hero")
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	for level: String in _options.levels.split(","):
		await _measure_level(int(level))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(GameState.save_path))
	get_tree().quit()


func _measure_level(level: int) -> void:
	Quality.level = level
	Quality.apply(_city.night, get_viewport())
	print("\n%s, %s" % [Quality.NAMES[level], _options.size])
	print("%-10s %6s %7s %7s %7s %6s %7s" % ["district", "fps", "p99 ms", "physics", "draw", "calls", "ktris"])
	for part in _city.districts():
		if _options.districts and not part.id in _options.districts.split(","):
			continue
		_hero.start_at(part.entrance())
		print("%-10s %s" % [part.id, await _sample(SETTLE, SAMPLE)])
	if not _options.districts:
		await _walk()


func _sample(settle: int, count: int) -> String:
	for i in settle:
		await get_tree().process_frame
	var viewport := get_viewport().get_viewport_rid()
	var frames: Array[float] = []
	var physics := 0.0
	var draw := 0.0
	var last := Time.get_ticks_usec()
	for i in count:
		_keep_alive()
		await get_tree().process_frame
		var now := Time.get_ticks_usec()
		frames.append((now - last) / 1000.0)
		last = now
		physics += Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0
		draw += RenderingServer.viewport_get_measured_render_time_cpu(viewport) + RenderingServer.get_frame_setup_time_cpu()
	var total: float = frames.reduce(func(sum: float, frame: float) -> float: return sum + frame, 0.0)
	frames.sort()
	return "%6.0f %7.1f %7.2f %7.2f %6d %7d" % [
		1000.0 * count / total, frames[int(count * 0.99) - 1], physics / count, draw / count,
		Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
		Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1000.0,
	]


## Crosses the map from the shop to the river, to find the frames that take too long.
func _walk() -> void:
	_hero.start_at((_city.get_node("Street") as District).entrance())
	for i in SETTLE:
		await get_tree().process_frame
	var worst := []
	var count := 0
	var spent := 0.0
	var last := Time.get_ticks_usec()
	var x := _hero.global_position.x
	while x < 225.0:
		_keep_alive()
		await get_tree().process_frame
		var now := Time.get_ticks_usec()
		var frame := (now - last) / 1000.0
		last = now
		count += 1
		spent += frame
		worst.append([frame, x])
		x += WALK * minf(frame / 1000.0, 0.05)
		_hero.global_position = Vector3(x, 0.05, 0.0)
	worst.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	print("walk: %d fps, %d frames over 33 ms. Slowest: %s" % [
		1000.0 * count / spent, worst.filter(func(one: Array) -> bool: return one[0] > 33.0).size(),
		", ".join(worst.slice(0, 5).map(func(one: Array) -> String: return "%.0f ms at x %.0f" % one)),
	])


func _keep_alive() -> void:
	_hero.vitals.health = _hero.vitals.max_health
