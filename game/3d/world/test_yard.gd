extends Node3D
## Small place to try movement, camera, collisions and fading. Built by code because it is disposable.


func _ready() -> void:
	var night := Night.new()
	add_child(night)
	Quality.apply(night, get_viewport())
	var ground := Ground.new()
	ground.size = Vector2(44, 36)
	add_child(ground)
	_building("Shop", Vector3(0, 0, 0), Vector3(9, 3.6, 8), true)
	_building("Block", Vector3(-10, 0, 0), Vector3(9, 7, 8), false)
	_building("Low", Vector3(-9, 0, 15), Vector3(9, 3.2, 4), false)
	var screen := Fadeable.new()
	screen.name = "Screen"
	Shapes.box(screen, Vector3(4, 3, 0.3), Vector3(3, 1.5, 10), Color("8a5a48"))
	Shapes.collider(screen, Vector3(4, 3, 0.3), Vector3(3, 1.5, 10))
	add_child(screen)
	_terrace()
	for at: Vector3 in [Vector3(-3, 0, 11), Vector3(14, 0, 9), Vector3(-16, 0, 6)]:
		_plant("tree", at, 4.6)
	_plant("palm", Vector3(17, 0, 3), 6.0)
	_plant("bush", Vector3(5.5, 0, 1.2), 1.0)
	for at: Vector3 in [Vector3(-5.2, 0, 1.2), Vector3(6, 0, 11.4)]:
		var lamp := Lamp.new()
		lamp.casts_shadow = true
		lamp.position = at
		add_child(lamp)
	var help := Label.new()
	help.text = "Moverse: WASD o palanca   Despacio: Shift   Esquivar: Espacio o A"
	help.position = Vector2(24, 20)
	add_child(help)


func _building(title: String, at: Vector3, size: Vector3, hollow: bool) -> void:
	var building := Building.new()
	building.name = title
	building.size = size
	building.hollow = hollow
	building.awning = hollow
	building.sign_text = "MODAS" if hollow else ""
	building.position = at
	add_child(building)


func _plant(kind: String, at: Vector3, height: float) -> void:
	var plant := Plant.new()
	plant.kind = kind
	plant.height = height
	plant.position = at
	add_child(plant)


## A ramp up to a raised platform.
func _terrace() -> void:
	var body := StaticBody3D.new()
	Shapes.box(body, Vector3(5, 1.6, 5), Vector3(9, 0.8, -2.5), Color("5d5a66"))
	Shapes.collider(body, Vector3(5, 1.6, 5), Vector3(9, 0.8, -2.5))
	add_child(body)
	var ramp := StaticBody3D.new()
	var length := Vector2(4.0, 1.6).length()
	Shapes.box(ramp, Vector3(2.4, 0.2, length), Vector3(0, -0.1, 0), Color("76707c"))
	Shapes.collider(ramp, Vector3(2.4, 0.2, length), Vector3(0, -0.1, 0))
	ramp.position = Vector3(9, 0.8, 2.0)
	ramp.rotation.x = atan2(1.6, 4.0)
	add_child(ramp)
