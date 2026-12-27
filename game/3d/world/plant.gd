@tool
class_name Plant
extends Node3D
## Provisional jungle plant. Trunks are solid; leaves only block the view.

@export_enum("tree", "palm", "bush") var kind := "tree":
	set(value):
		kind = value
		_rebuild()
@export var height := 5.0:
	set(value):
		height = value
		_rebuild()

var _parts: Node3D


func _ready() -> void:
	_rebuild()


func _rebuild() -> void:
	if not is_inside_tree():
		return
	if _parts:
		_parts.free()
	_parts = Node3D.new()
	add_child(_parts)
	var random := RandomNumberGenerator.new()
	random.seed = hash(global_position)
	var number := int(absf(global_position.x * 13.0 + global_position.z * 7.0))
	if kind == "bush":
		Foliage.scatter(_parts, Foliage.crown(random, Vector3(0, 0.35, 0) * height, Vector3(0.7, 0.55, 0.7) * height, 260, 0.26))
		return
	var trunk := StaticBody3D.new()
	trunk.collision_mask = 0
	Shapes.tube(trunk, 0.24, 0.13, height, Vector3(0, height / 2.0, 0), Color("4c3b30"), 7)
	Shapes.collider(trunk, Vector3(0.45, height, 0.45), Vector3(0, height / 2.0, 0))
	_parts.add_child(trunk)
	var crown := Fadeable.new()
	crown.collision_layer = Fadeable.BLOCKS_VIEW
	_parts.add_child(crown)
	Shapes.collider(crown, Vector3(3.4, 1.8, 3.4), Vector3(0, height, 0))
	if kind == "palm":
		_grow_palm(crown, random)
	else:
		var places: Array[Transform3D] = []
		for i in 6:
			var angle := i * TAU / 5.0 + number
			var out := 0.0 if i == 5 else 1.05
			var centre := Vector3(cos(angle) * out, height + (0.7 if i == 5 else 0.12 * (i % 3)), sin(angle) * out)
			var radius := Vector3(1.05, 0.72, 1.05) * (0.85 + 0.1 * ((i + number) % 4))
			Shapes.ball(crown, radius * 1.5, centre, Color("1c3a24"), 7)
			places.append_array(Foliage.crown(random, centre, radius, 300, 0.27))
		Foliage.scatter(crown, places)


## Curved fronds with leaflets on both sides.
func _grow_palm(crown: Node3D, random: RandomNumberGenerator) -> void:
	var places: Array[Transform3D] = []
	for i in 13:
		var turn := Basis(Vector3.UP, i * TAU / 13.0 + random.randf_range(-0.2, 0.2))
		var length := random.randf_range(1.9, 2.5)
		var lift := random.randf_range(0.5, 1.1)
		for j in 22:
			var along := (j + 1) / 22.0
			var at := turn * Vector3(0, lift * sin(along * 2.6) - along * along * 1.3, -along * length)
			for side: float in [-1.0, 1.0]:
				var way := (turn * Vector3(side, -0.45, -0.75)).normalized()
				places.append(Foliage.leaf_at(at + Vector3(0, height, 0), way, 0.62 * sin(0.35 + along * 2.5), side * 0.4))
	Foliage.scatter(crown, places)
