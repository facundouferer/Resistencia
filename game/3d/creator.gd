extends Control
## Character creation among the racks of the clothing shop. Dragging the mouse turns the person.

const BODIES := ["Mujer", "Hombre"]
const OPTIONS := {
	"body": ["Personaje", 2],
	"skin": ["Piel", 4],
	"hair": ["Cabello", 5],
	"clothes": ["Ropa", 5],
}

var _person := Person.new()
var _angle := 0.35
var _is_dragging := false


func _ready() -> void:
	_build_room()
	for key: String in OPTIONS:
		_button(key, 48, _next.bind(key))
	_button("Start", 56, _start).text = "Empezar"
	_refresh()
	$Options/body.grab_focus()


func _button(id: String, height: float, action: Callable) -> Button:
	var button := Button.new()
	button.name = id
	button.custom_minimum_size = Vector2(300, height)
	button.pressed.connect(action)
	$Options.add_child(button)
	return button


func _next(key: String) -> void:
	var look: Dictionary = GameState.data.look
	Sound.play("ui")
	look[key] = (int(look[key]) + 1) % int(OPTIONS[key][1])
	_refresh()


func _refresh() -> void:
	var look: Dictionary = GameState.data.look
	for key: String in OPTIONS:
		var value: String = BODIES[int(look.body)] if key == "body" else str(int(look[key]) + 1)
		($Options.get_node(key) as Button).text = "%s: %s" % [OPTIONS[key][0], value]
	_person.dress(Hero.BODIES[int(look.body)], Hero.dyes(look), 0.15)


func _start() -> void:
	Save3D.tell_story("intro")


func _process(delta: float) -> void:
	_angle += Input.get_axis("walk_left", "walk_right") * delta * 2.0
	_person.rotation.y = PI + _angle
	_person.advance(0.0, delta)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_is_dragging = event.pressed
	elif event is InputEventMouseMotion and _is_dragging:
		_angle += event.relative.x * 0.01


func _build_room() -> void:
	var room := Node3D.new()
	$Room/View.add_child(room)
	room.add_child(_person)
	Shapes.box(room, Vector3(9, 0.1, 5), Vector3(0, -0.05, 0), Color("4a3a30"))
	Shapes.box(room, Vector3(9, 4, 0.1), Vector3(0, 2, -1.7), Color("3b3634"))
	Shapes.box(room, Vector3(3.4, 0.04, 0.04), Vector3(0, 1.95, -1.1), Color("9a9a9f"))
	for i in 11:
		var cloth: Color = Person.CLOTHES[i % Person.CLOTHES.size()].darkened(0.25)
		Shapes.box(room, Vector3(0.05, 0.85, 0.42), Vector3(-1.5 + i * 0.3, 1.5, -1.1), cloth).rotation.y = 0.15 * sin(i * 2.3)
	var world := WorldEnvironment.new()
	world.environment = Environment.new()
	world.environment.background_mode = Environment.BG_COLOR
	world.environment.background_color = Color("241f1f")
	world.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world.environment.ambient_light_color = Color("8f98ad")
	world.environment.ambient_light_energy = 0.55
	world.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	room.add_child(world)
	_lamp(room, Vector3(-1.4, 2.3, 2.2), Color("ffe0b8"), 3.2, true)
	_lamp(room, Vector3(1.9, 1.7, 1.2), Color("9db8ff"), 1.0, false)
	var camera := Camera3D.new()
	camera.fov = 32.0
	camera.position = Vector3(0, 1.15, 3.7)
	room.add_child(camera)
	camera.look_at_from_position(camera.position, Vector3(0, 0.92, 0))


func _lamp(room: Node, at: Vector3, color: Color, energy: float, casts: bool) -> void:
	var lamp := OmniLight3D.new()
	lamp.position = at
	lamp.light_color = color
	lamp.light_energy = energy
	lamp.omni_range = 7.0
	lamp.shadow_enabled = casts
	room.add_child(lamp)
