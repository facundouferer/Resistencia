class_name Radio
extends Interactable
## Repaired with three parts, then defended from waves of raiders while it transmits.

const PICTURE := preload("res://art/scenery/radio.png")
const ENEMY := preload("res://scenes/enemy.tscn")
const THROWER := preload("res://scenes/thrower.tscn")
const PARTS := 3

@export var transmission_seconds := 75.0
@export var wave_interval := 6.5
@export var max_health := 10
## Raiders arrive at these distances from the radio.
@export var arrivals := [-520.0, 520.0]

var health := 0
var time_left := 0.0

var _wave_left := 0.0
var _arrived := 0
var _raiders: Array[Node] = []


func _ready() -> void:
	prompt = "Arreglar la radio"
	if _is_working():
		remove_from_group("interactables")


func interact(player: Player) -> void:
	if time_left > 0.0:
		return
	if not _is_at_repair_step():
		player.noticed.emit("Faltan repuestos. Hacen falta %d" % PARTS)
		return
	health = max_health
	time_left = transmission_seconds
	_wave_left = 2.0
	_arrived = 0
	remove_from_group("interactables")
	Sound.play("tool", 0.0)
	Sound.play_music("boss")
	player.noticed.emit("¡Está transmitiendo! Que no la rompan")


func take_hit() -> void:
	health -= 1
	Burst.spawn(self, position + Vector2(0, -10), 0.6)
	Sound.play("block")
	if health <= 0:
		_stop("La radio se cortó. Podés volver a intentarlo")
		add_to_group("interactables")


func _physics_process(delta: float) -> void:
	queue_redraw()
	if time_left <= 0.0:
		return
	time_left -= delta
	_wave_left -= delta
	if _wave_left <= 0.0:
		_wave_left = wave_interval
		_send_raider()
	if time_left <= 0.0:
		_stop("Alguien contestó. ¡Los escucharon!")
		Missions.report("radio")


func _send_raider() -> void:
	var is_thrower := _arrived % 4 == 3
	var raider: Enemy = (THROWER if is_thrower else ENEMY).instantiate()
	raider.position = position + Vector2(arrivals[_arrived % arrivals.size()], -20)
	raider.target = null if is_thrower else self
	raider.sight_distance = 900.0 if is_thrower else 150.0
	_arrived += 1
	get_parent().add_child(raider)
	_raiders.append(raider)


func _stop(text: String) -> void:
	time_left = 0.0
	for raider in _raiders:
		if is_instance_valid(raider):
			Burst.spawn(self, raider.position, 1.0)
			raider.queue_free()
	_raiders.clear()
	Sound.play_music("jungle")
	var player := get_tree().get_first_node_in_group("player") as Player
	player.noticed.emit(text)


func _is_at_repair_step() -> bool:
	return Missions.status("radio") == Missions.ACTIVE and Missions.step("radio") == 1


func _is_working() -> bool:
	return Missions.status("radio") == Missions.DONE or Missions.step("radio") >= 2


func _draw() -> void:
	CharacterArt.picture(self, PICTURE, Vector2(0, 40))
	if time_left > 0.0:
		for i in 3:
			var size := fposmod(Time.get_ticks_msec() / 12.0 + i * 30.0, 90.0)
			draw_arc(Vector2(0, -70), size, -PI, 0.0, 16, Color(1.0, 0.85, 0.4, 1.0 - size / 90.0), 4.0)
		_bar(-104.0, float(health) / max_health, Color(1.0, 0.45, 0.25))
		_bar(-92.0, 1.0 - time_left / transmission_seconds, Color(0.4, 0.85, 1.0))


func _bar(y: float, fraction: float, color: Color) -> void:
	draw_rect(Rect2(-62, y, 124, 10), Color(0.09, 0.07, 0.11))
	draw_rect(Rect2(-60, y + 2.0, 120.0 * fraction, 6), color)
