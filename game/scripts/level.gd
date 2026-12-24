class_name Level
extends Node2D
## Shared behaviour of every zone of the city.

const NIGHT_TINT := Color(0.62, 0.7, 0.95)
const DAY_TINT := Color(1.05, 1.02, 0.96)
const NIGHT_SKY := Color(0.05, 0.09, 0.13)
const DAY_SKY := Color(0.93, 0.68, 0.45)
const SLEEP_HOURS := 8.0

@export var title := ""
@export var width := 4800
@export var music := "city"
## Vertical limits of the camera. Falling below them respawns the player.
@export var top := 0
@export var bottom := 720

@onready var _player: Player = $Player
@onready var _clock: GameClock = $Clock
@onready var _hud := $HUD
@onready var _tint: CanvasModulate = $Tint


func _ready() -> void:
	Sound.play_music(music)
	Sound.play_ambience(true)
	GameState.apply(_player, _clock)
	var entry: String = GameState.data.entry
	if entry and has_node(entry):
		_player.start_at(get_node(entry).global_position)
	_player.bound = GameState.data.bound
	$Player/Camera.limit_right = width
	$Player/Camera.limit_top = top
	$Player/Camera.limit_bottom = bottom
	_player.fall_limit = bottom + 180.0
	_player.health_changed.connect(_hud.show_health)
	_player.noticed.connect(_hud.show_notice)
	_player.sleep_requested.connect(_sleep)
	_player.reunited.connect(_finish)
	_player.freed.connect(func() -> void:
		GameState.data.bound = false
		Missions.start("trail"))
	_player.talk_requested.connect(_hud.start_talk)
	_player.died.connect(_on_player_died)
	Missions.announced.connect(_hud.announce)
	Missions.changed.connect(_on_missions_changed)
	_player.backpack.changed.connect(func() -> void: _hud.show_backpack(_player.backpack))
	_clock.advanced.connect(_on_time_advanced)
	for child in get_children():
		if child is ZoneExit:
			child.used.connect(_leave)
		elif child is Boss:
			child.spoke.connect(_hud.show_notice)
			child.engaged.connect(Sound.play_music.bind("boss"))
			child.defeated.connect(Sound.play_music.bind("story"))
			if child is Collector:
				child.defeated.connect(_finish_chapter)
	_hud.show_health(_player.health, _player.max_health)
	_hud.show_backpack(_player.backpack)
	_on_time_advanced(0.0)
	_on_missions_changed()
	if not _player.bound:
		Missions.start("trail")
	_hud.show_notice(
		"Pulsa Saltar varias veces para romper las ataduras" if _player.bound else title
	)


func _process(_delta: float) -> void:
	var target: Interactable = null if _player.bound else _player.nearby_interactable()
	_hud.show_prompt("E: " + target.prompt if target else "")


func _exit_tree() -> void:
	get_tree().paused = false
	RenderingServer.set_default_clear_color(NIGHT_SKY)


func _on_time_advanced(hours: float) -> void:
	GameState.data.day = _clock.day
	GameState.data.hour = _clock.hour
	Missions.check_deadlines()
	_player.survival.advance(hours)
	_hud.show_missions(Missions.describe())
	_hud.show_survival(_player.survival)
	_hud.show_time(_clock)
	var light := _clock.daylight()
	_tint.color = NIGHT_TINT.lerp(DAY_TINT, light)
	RenderingServer.set_default_clear_color(NIGHT_SKY.lerp(DAY_SKY, light))


func _sleep() -> void:
	Sound.play("sleep", 0.0)
	_clock.advance(SLEEP_HOURS)
	_player.survival.rest()
	_hud.show_survival(_player.survival)
	GameState.capture(_player, _clock)
	var saved := GameState.save_game()
	_hud.show_notice(
		"Pasaron %d horas. %s" % [
			int(SLEEP_HOURS), "Partida guardada" if saved else "No se pudo guardar la partida"
		]
	)


func _leave(target: String, entry: String) -> void:
	if _player.backpack.has(Backpack.Item.FILTER) and Missions.step("water") == 0:
		Missions.report("filter")
	GameState.capture(_player, _clock)
	GameState.travel(target, entry)
	GameState.save_game()


func _on_missions_changed() -> void:
	_player.refresh_upgrades()
	_hud.show_missions(Missions.describe())


## Drowning with the filter means starting that search again.
func _on_player_died() -> void:
	if has_node("Flood") and _player.backpack.has(Backpack.Item.FILTER) and Missions.step("water") == 0:
		_player.backpack.use(Backpack.Item.FILTER)
		GameState.data.taken.erase("%s/Filter" % GameState.data.zone)
		_leave.call_deferred(GameState.data.zone, GameState.data.entry)


func _finish_chapter() -> void:
	Missions.report("boss:collector")
	await get_tree().create_timer(3.0).timeout
	GameState.capture(_player, _clock)
	GameState.data.zone = GameState.CHAPTER_TWO_ZONE
	GameState.data.entry = "FromPlaza"
	GameState.save_game()
	GameState.tell_story("chapter1")


func _finish() -> void:
	GameState.tell_story(Endings.choose(_clock.day, int(GameState.data.freed)))
