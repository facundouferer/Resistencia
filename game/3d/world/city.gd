class_name City
extends Node3D
## The whole map. Joins the hero, the clock, the light, the screen, the missions and the districts.

const SLEEP_HOURS := 8.0
const AGENT_RADIUS := 0.5
## Districts closer than this are drawn and alive.
const NEAR := 32.0

## Ground covered by the map, in metres: x and z.
@export var area := Rect2(-8, -120, 248, 228)
## Heights where somebody can walk.
@export var lowest := -13.0
@export var highest := 16.0

var night := Night.new()
var explored: Explored
var map_view := MapView.new()
## The part of the city where the hero is.
var district: District

var _paths := NavigationRegion3D.new()
## Being prepared in the background.
var _next_paths: NavigationMesh

@onready var _hero: Hero = $Hero
@onready var _clock: GameClock = $Clock
@onready var _hud := $HUD


func _enter_tree() -> void:
	Save3D.use()


func _ready() -> void:
	add_child(night)
	_surround()
	Quality.apply(night, get_viewport())
	explored = Explored.new(area)
	explored.load_text(GameState.data.get("explored", ""))
	map_view.explored = explored
	_hud.add_child(map_view)
	_place_texts()
	_hud.get_node("Controls").text = "Mover: WASD o clic   Pegar: J o clic   Usar: E o clic derecho   Zoom: rueda   Despacio: Shift   Esquivar: Espacio   Comer: 1   Beber: 2   Mapa: Tab   Sonido: M"
	Sound.play_ambience(true)
	GameState.apply(_hero, _clock)
	_hero.bound = GameState.data.bound
	district = _saved_district()
	_hero.start_at(district.entrance())
	_bake_paths()
	_connect_hero()
	_connect_bosses()
	($Building/Flood as Flood3D).way_changed.connect(_bake_paths.bind(true))
	_clock.advanced.connect(_on_time_advanced)
	Missions.announced.connect(_hud.announce)
	Missions.changed.connect(_on_missions_changed)
	for gate: Gate in get_tree().get_nodes_in_group("gates"):
		gate.opened.connect(save)
	_hud.show_health(_hero.vitals.health, _hero.vitals.max_health)
	_hud.show_backpack(_hero.backpack)
	_on_time_advanced(0.0)
	if not _hero.bound:
		Missions.start("trail")
	_on_missions_changed()
	_wake_districts()
	_hud.show_notice("Pulsa Esquivar varias veces para romper las ataduras" if _hero.bound else district.title)


func districts() -> Array[District]:
	var all: Array[District] = []
	for child in get_children():
		if child is District:
			all.append(child)
	return all


func save() -> bool:
	GameState.capture(_hero, _clock)
	GameState.data.zone = Save3D.START
	GameState.data.entry = district.id
	GameState.data.version = Save3D.VERSION
	GameState.data.explored = explored.to_text()
	return GameState.save_game()


## Texts go to the edges, away from the shop signs.
func _place_texts() -> void:
	var controls: Label = _hud.get_node("Controls")
	controls.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	controls.offset_left = 24.0
	controls.offset_top = -30.0
	controls.offset_bottom = -6.0
	controls.add_theme_font_size_override("font_size", 14)
	var missions: Label = _hud.get_node("Missions")
	missions.offset_top = 14.0
	missions.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT


func _connect_hero() -> void:
	_hero.vitals.changed.connect(_hud.show_health)
	_hero.noticed.connect(_hud.show_notice)
	_hero.sleep_requested.connect(_sleep)
	_hero.talk_requested.connect(_hud.start_talk)
	_hero.died.connect(_on_hero_died)
	_hero.backpack.changed.connect(func() -> void: _hud.show_backpack(_hero.backpack))
	_hero.freed.connect(func() -> void:
		GameState.data.bound = false
		Missions.start("trail"))


func _connect_bosses() -> void:
	for boss: Boss3D in get_tree().get_nodes_in_group("bosses"):
		boss.spoke.connect(_hud.show_notice)
		if boss is Collector3D:
			boss.defeated.connect(_finish_chapter)


func _saved_district() -> District:
	for part in districts():
		if part.id == GameState.data.entry:
			return part
	return $Street


func _physics_process(_delta: float) -> void:
	_wake_districts()
	_follow_hero()
	if _next_paths and not NavigationServer3D.is_baking_navigation_mesh(_next_paths):
		_paths.navigation_mesh = _next_paths
		_next_paths = null
	Sound.play_music("boss" if _is_fighting() else district.music)
	explored.reveal(_hero.global_position)
	var target: Node3D = null if _hero.bound else _hero.nearby_usable()
	_hud.show_prompt("E o clic derecho: " + target.prompt if target else "")


func _is_fighting() -> bool:
	return get_tree().get_nodes_in_group("bosses").any(func(boss: Boss3D) -> bool: return boss.is_fighting()) \
		or get_tree().get_nodes_in_group("radios").any(func(radio: RadioPoint) -> bool: return radio.is_transmitting())


func _wake_districts() -> void:
	var at := Vector2(_hero.global_position.x, _hero.global_position.z)
	for part in districts():
		part.wake(part == district or part.ground().grow(NEAR).has_point(at))


## Changing district saves the game, as changing zone did in the 2D game.
func _follow_hero() -> void:
	var at := Vector2(_hero.global_position.x, _hero.global_position.z)
	for part in districts():
		# A step inside, so that standing on the border does not count as entering again and again.
		if part == district or not part.ground().grow(-1.0).has_point(at):
			continue
		district = part
		_hero.home = part.entrance()
		get_tree().call_group("radios", "abandon")
		_hud.show_notice(part.title)
		_report_filter()
		save()
		return


## The filter counts once it is out of the flooded building.
func _report_filter() -> void:
	if district.id != "building" and _hero.backpack.has(Backpack.Item.FILTER) and Missions.step("water") == 0:
		Missions.report("filter")


func _on_time_advanced(hours: float) -> void:
	GameState.data.day = _clock.day
	GameState.data.hour = _clock.hour
	Missions.check_deadlines()
	_hero.survival.advance(hours)
	_hud.show_missions(Missions.describe())
	_hud.show_survival(_hero.survival)
	_hud.show_time(_clock)
	night.show_daylight(_clock.daylight())
	for lamp: Lamp in get_tree().get_nodes_in_group("lamps"):
		lamp.show_daylight(_clock.daylight())


func _on_missions_changed() -> void:
	_hero.vitals.refresh_upgrades()
	_hud.show_missions(Missions.describe())


## Raiders come back while the hero sleeps.
func _sleep() -> void:
	Sound.play("sleep", 0.0)
	get_tree().call_group("radios", "abandon")
	_clock.advance(SLEEP_HOURS)
	_hero.survival.rest()
	_hud.show_survival(_hero.survival)
	for raider: Raider in get_tree().get_nodes_in_group("raiders"):
		raider.return_home()
	_hud.show_notice("Pasaron %d horas. %s" % [int(SLEEP_HOURS), "Partida guardada" if save() else "No se pudo guardar la partida"])


## A boss who wins waits again in his place, with all his health.
func _on_hero_died() -> void:
	for boss: Boss3D in get_tree().get_nodes_in_group("bosses"):
		boss.return_home()


func _finish_chapter() -> void:
	Missions.report("boss:collector")
	await get_tree().create_timer(3.0).timeout
	save()
	Save3D.tell_story("chapter1")


## Paths for everybody, from the solid pieces of the city. Gates are left out: they may open.
## Water is not: only the boat crosses it.
func _bake_paths(in_background := false) -> void:
	var paths := NavigationMesh.new()
	paths.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	paths.geometry_collision_mask = 1
	paths.agent_radius = AGENT_RADIUS
	paths.agent_height = 1.75
	paths.filter_baking_aabb = AABB(Vector3(area.position.x, lowest, area.position.y), Vector3(area.size.x, highest - lowest, area.size.y))
	var source := NavigationMeshSourceGeometryData3D.new()
	NavigationServer3D.parse_source_geometry_data(paths, source, self)
	for water: Water in get_tree().get_nodes_in_group("water"):
		var shore := water.footprint()
		var corners := PackedVector3Array()
		for corner: Vector2 in [shore.position, Vector2(shore.end.x, shore.position.y), shore.end, Vector2(shore.position.x, shore.end.y)]:
			corners.append(Vector3(corner.x, 0, corner.y))
		source.add_projected_obstruction(corners, water.global_position.y - 1.0, 2.0, false)
	if in_background:
		NavigationServer3D.bake_from_source_geometry_data_async(paths, source)
		_next_paths = paths
		return
	NavigationServer3D.bake_from_source_geometry_data(paths, source)
	_paths.navigation_mesh = paths
	add_child(_paths)


## Still water around the city, with a hole for the basement.
func _surround() -> void:
	for part: Rect2 in [Rect2(-160, -280, 306, 580), Rect2(170, -280, 230, 580), Rect2(146, -280, 24, 195), Rect2(146, -14, 24, 314)]:
		var sheet := PlaneMesh.new()
		sheet.size = part.size
		var paint := ShaderMaterial.new()
		paint.shader = Water.SURFACE
		sheet.material = paint
		var piece := MeshInstance3D.new()
		piece.mesh = sheet
		piece.position = Vector3(part.get_center().x, -0.3, part.get_center().y)
		piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(piece)
