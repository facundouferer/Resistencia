class_name RadioPoint
extends UsePoint
## Repaired with three parts, then defended from waves of raiders while it transmits.

const RAIDER := preload("res://3d/enemies/raider.tscn")
const THROWER := preload("res://3d/enemies/thrower_3d.tscn")
const PARTS := 3

@export var transmission_seconds := 75.0
@export var wave_interval := 6.5
@export var max_health := 10
## Raiders arrive at these places, from the radio.
@export var arrivals: Array[Vector3] = [Vector3(-9, 0, 0), Vector3(9, 0, 0), Vector3(0, 0, 7)]

var health := 0
var time_left := 0.0

var _wave_left := 0.0
var _arrived := 0
var _raiders: Array[Raider] = []

@onready var _state := WideBar.new("Radio", max_health)
@onready var _signal := WideBar.new("Transmisión", transmission_seconds, Color("5fc7ff"), 150)


func use(hero: Hero) -> void:
	if not (Missions.status("radio") == Missions.ACTIVE and Missions.step("radio") == 1):
		hero.noticed.emit("Faltan repuestos. Hacen falta %d" % PARTS)
		return
	health = max_health
	time_left = transmission_seconds
	_wave_left = 2.0
	_arrived = 0
	remove_from_group("usables")
	_state.show()
	_signal.show()
	Sound.play("tool", 0.0)
	hero.died.connect(_give_up)
	hero.noticed.emit("¡Está transmitiendo! Que no la rompan")


func is_transmitting() -> bool:
	return time_left > 0.0


## Nobody defends it once the hero leaves or sleeps.
func abandon() -> void:
	if is_transmitting():
		_give_up()


func take_hit() -> void:
	if not is_transmitting():
		return
	health -= 1
	Impact.burst(self, Vector3(0, 1.2, 0), Color("ffcf7a"))
	Sound.play("block")
	if health <= 0:
		_give_up()


func _physics_process(delta: float) -> void:
	if time_left <= 0.0:
		return
	time_left -= delta
	_state.show_value(health)
	_signal.show_value(transmission_seconds - time_left)
	_wave_left -= delta
	if _wave_left <= 0.0:
		_wave_left = wave_interval
		_send_raider()
	if time_left <= 0.0:
		_stop("Alguien contestó. ¡Los escucharon!")
		Missions.report("radio")


func _give_up() -> void:
	_stop("La radio se cortó. Podés volver a intentarlo")
	add_to_group("usables")


func _send_raider() -> void:
	var is_thrower := _arrived % 4 == 3
	var raider: Raider = (THROWER if is_thrower else RAIDER).instantiate()
	raider.position = position + arrivals[_arrived % arrivals.size()]
	raider.target = null if is_thrower else self
	raider.sight = 18.0 if is_thrower else 3.0
	raider.hearing = raider.sight
	_arrived += 1
	get_parent().add_child(raider)
	_raiders.append(raider)


func _stop(text: String) -> void:
	time_left = 0.0
	_state.hide()
	_signal.hide()
	for raider in _raiders:
		if is_instance_valid(raider):
			raider.queue_free()
	_raiders.clear()
	var hero: Hero = get_tree().get_first_node_in_group("hero")
	hero.died.disconnect(_give_up)
	hero.noticed.emit(text)


func _build() -> void:
	prompt = "Arreglar la radio"
	add_to_group("radios")
	reach = 2.0
	add_child(_state)
	add_child(_signal)
	var body := StaticBody3D.new()
	Shapes.box(body, Vector3(1.6, 0.9, 0.8), Vector3(0, 0.45, 0), Color("5b4636"))
	Shapes.box(body, Vector3(1.1, 0.55, 0.5), Vector3(-0.1, 1.17, 0), Color("4a5a55"))
	Shapes.box(body, Vector3(0.4, 0.22, 0.04), Vector3(-0.3, 1.22, 0.26), Color("ffcf7a"), 1.2)
	for x: float in [0.08, 0.28]:
		Shapes.tube(body, 0.07, 0.07, 0.06, Vector3(x, 1.15, 0.27), Color("d8d2c4")).rotation.x = PI / 2.0
	Shapes.tube(body, 0.06, 0.03, 5.5, Vector3(0.65, 2.75, -0.3), Color("7b858e"), 6)
	for i in 4:
		Shapes.box(body, Vector3(1.5 - i * 0.3, 0.05, 0.05), Vector3(0.65, 3.4 + i * 0.55, -0.3), Color("9aa4ad"))
	Shapes.collider(body, Vector3(1.6, 1.5, 0.8), Vector3(0, 0.75, 0))
	add_child(body)
	_show_mark(2.0)
	if Missions.status("radio") == Missions.DONE or Missions.step("radio") >= 2:
		remove_from_group("usables")
