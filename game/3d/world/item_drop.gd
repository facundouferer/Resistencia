class_name ItemDrop
extends Node3D
## Item on the ground. Goes to the backpack when the hero steps close.

const REACH := 0.9
const COLORS := {
	Backpack.Item.FOOD: Color("d0573f"),
	Backpack.Item.WATER: Color("4f9fe0"),
	Backpack.Item.SCRAP: Color("9aa4ad"),
}

@export var item := Backpack.Item.FOOD
@export var amount := 1

var id := ""
var _shape := Node3D.new()


func _ready() -> void:
	add_child(_shape)
	_shape.position.y = 0.45
	match item:
		Backpack.Item.WATER:
			Shapes.tube(_shape, 0.1, 0.1, 0.28, Vector3.ZERO, COLORS[item], 7)
			Shapes.tube(_shape, 0.05, 0.04, 0.1, Vector3(0, 0.18, 0), Color("dfe8ee"), 6)
		Backpack.Item.MACHETE:
			_shape.add_child(blade())
			_shape.rotation.z = 0.9
		Backpack.Item.SCRAP:
			for i in 3:
				Shapes.box(_shape, Vector3(0.26, 0.05, 0.16), Vector3(0, i * 0.07 - 0.07, 0), COLORS[item]).rotation.y = i * 0.9
		Backpack.Item.BOAT:
			var hull := Boat.hull()
			hull.scale = Vector3.ONE * 0.45
			_shape.add_child(hull)
		Backpack.Item.CROWBAR:
			Shapes.tube(_shape, 0.03, 0.03, 0.8, Vector3.ZERO, Color("a83c32"), 6)
			Shapes.box(_shape, Vector3(0.16, 0.05, 0.06), Vector3(0.07, 0.4, 0), Color("a83c32"))
			_shape.rotation.z = 0.8
		Backpack.Item.FILTER:
			Shapes.tube(_shape, 0.16, 0.16, 0.42, Vector3.ZERO, Color("dfe6ea"), 10)
			for y: float in [-0.21, 0.21]:
				Shapes.tube(_shape, 0.19, 0.19, 0.06, Vector3(0, y, 0), Color("3f7fa8"), 10)
		Backpack.Item.PART:
			Shapes.box(_shape, Vector3(0.36, 0.05, 0.26), Vector3.ZERO, Color("3f7a4c"))
			for x: float in [-0.1, 0.02, 0.12]:
				Shapes.tube(_shape, 0.035, 0.035, 0.14, Vector3(x, 0.08, 0), Color("d8b25a"), 6)
		_:
			Shapes.tube(_shape, 0.12, 0.12, 0.2, Vector3.ZERO, COLORS.get(item, Color("c0a060")), 9)
			Shapes.tube(_shape, 0.123, 0.123, 0.08, Vector3.ZERO, Color("efe6cf"), 9)
	var light := OmniLight3D.new()
	light.light_color = Color("ffe0a0")
	light.light_energy = 0.5
	light.omni_range = 1.8
	light.position.y = 0.7
	add_child(light)


## The machete, seen on the ground or in the hand.
static func blade() -> Node3D:
	var machete := Node3D.new()
	Shapes.box(machete, Vector3(0.05, 0.16, 0.05), Vector3.ZERO, Color("4c3b30"))
	Shapes.box(machete, Vector3(0.025, 0.56, 0.09), Vector3(0, -0.36, 0), Color("c9d2d8"))
	return machete


func _physics_process(delta: float) -> void:
	_shape.rotate_y(delta * 1.6)
	var hero: Hero = get_tree().get_first_node_in_group("hero")
	if hero == null or hero.global_position.distance_to(global_position) > REACH:
		return
	hero.collect(item, amount)
	hero.person.play(&"pick", 0.45)
	GameState.mark(id)
	Missions.report("item:%d" % item)
	queue_free()
