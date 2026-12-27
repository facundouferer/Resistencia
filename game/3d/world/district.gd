class_name District
extends Node3D
## Joins the hero, the clock, the light, the screen, the missions and the map of a part of the city.

const SLEEP_HOURS := 8.0
const AGENT_RADIUS := 0.5

## Short name used by the save file.
@export var id := "street"
@export var title := ""
@export var music := "city"
## Ground covered by the map, in metres: x and z.
@export var area := Rect2(-8, -20, 108, 40)

var night := Night.new()
var explored: Explored
var map_view := MapView.new()

@onready var _hero: Hero = $Hero
@onready var _clock: GameClock = $Clock
@onready var _hud := $HUD


func _enter_tree() -> void:
	Save3D.use()
	for child in get_children():
		if not "id" in child:
			continue
		child.id = "%s/%s" % [id, child.name]
		if not GameState.is_marked(child.id):
			continue
		if child is Gate:
			child.ready.connect((child as Gate).open)
		else:
			remove_child(child)
			child.queue_free()


func _ready() -> void:
	add_child(night)
	Quality.apply(night, get_viewport())
	explored = Explored.new(area)
	explored.load_text(GameState.data.get("explored", ""))
	map_view.explored = explored
	_hud.add_child(map_view)
	_place_texts()
	_hud.get_node("Controls").text = "Mover: WASD o clic   Pegar: J o clic   Usar: E o clic derecho   Zoom: rueda   Despacio: Shift   Esquivar: Espacio   Comer: 1   Beber: 2   Mapa: Tab   Sonido: M"
	Sound.play_music(music)
	Sound.play_ambience(true)
	GameState.apply(_hero, _clock)
	_hero.bound = GameState.data.bound
	_hero.start_at($Start.global_position)
	_bake_paths()
	_connect_hero()
	_clock.advanced.connect(_on_time_advanced)
	Missions.announced.connect(_hud.announce)
	Missions.changed.connect(_on_missions_changed)
	for gate: Gate in get_tree().get_nodes_in_group("gates"):
		gate.opened.connect(_save)
	_hud.show_health(_hero.vitals.health, _hero.vitals.max_health)
	_hud.show_backpack(_hero.backpack)
	_on_time_advanced(0.0)
	if not _hero.bound:
		Missions.start("trail")
	_on_missions_changed()
	_hud.show_notice("Pulsa Esquivar varias veces para romper las ataduras" if _hero.bound else title)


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
	for boss: Boss3D in get_tree().get_nodes_in_group("bosses"):
		boss.spoke.connect(_hud.show_notice)
		boss.engaged.connect(Sound.play_music.bind("boss"))
		boss.defeated.connect(Sound.play_music.bind(music))
	_hero.backpack.changed.connect(func() -> void: _hud.show_backpack(_hero.backpack))
	_hero.freed.connect(func() -> void:
		GameState.data.bound = false
		Missions.start("trail"))


func _physics_process(_delta: float) -> void:
	explored.reveal(_hero.global_position)
	var target: Node3D = null if _hero.bound else _hero.nearby_usable()
	_hud.show_prompt("E o clic derecho: " + target.prompt if target else "")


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
	_clock.advance(SLEEP_HOURS)
	_hero.survival.rest()
	_hud.show_survival(_hero.survival)
	for raider: Raider in get_tree().get_nodes_in_group("raiders"):
		raider.return_home()
	_hud.show_notice("Pasaron %d horas. %s" % [int(SLEEP_HOURS), "Partida guardada" if _save() else "No se pudo guardar la partida"])


func _save() -> bool:
	GameState.capture(_hero, _clock)
	GameState.data.zone = Save3D.START
	GameState.data.version = Save3D.VERSION
	GameState.data.explored = explored.to_text()
	return GameState.save_game()


## Paths for the raiders, from the solid pieces of the district. Gates are left out: they may open.
func _bake_paths() -> void:
	var paths := NavigationMesh.new()
	paths.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	paths.geometry_collision_mask = 1
	paths.agent_radius = AGENT_RADIUS
	paths.agent_height = 1.75
	paths.filter_baking_aabb = AABB(Vector3(area.position.x, -1, area.position.y), Vector3(area.size.x, 2.5, area.size.y))
	var source := NavigationMeshSourceGeometryData3D.new()
	NavigationServer3D.parse_source_geometry_data(paths, source, self)
	NavigationServer3D.bake_from_source_geometry_data(paths, source)
	var region := NavigationRegion3D.new()
	region.navigation_mesh = paths
	add_child(region)
