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

const GREENS := [Color("2f6b3a"), Color("3f7f3f"), Color("27583a"), Color("4b8a45")]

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
	var number := int(absf(global_position.x * 13.0 + global_position.z * 7.0))
	if kind == "bush":
		for i in 4:
			var angle := i * 1.7 + number
			var leaf := Shapes.ball(_parts, Vector3(0.9, 0.7, 0.9) * (0.7 + 0.15 * ((i + number) % 3)), Vector3(cos(angle) * 0.4, 0.25 + 0.1 * i, sin(angle) * 0.4), GREENS[(i + number) % 4], 6)
			leaf.rotation = Vector3(i, angle, 0)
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
		for i in 9:
			var angle := i * TAU / 9.0 + number
			for part in 2:
				var frond := Shapes.box(crown, Vector3(0.42 - 0.14 * part, 0.04, 1.3), Vector3.ZERO, GREENS[(i + part) % 4])
				var tilt := 0.15 + 0.75 * part
				frond.basis = Basis(Vector3.UP, angle) * Basis(Vector3.RIGHT, -tilt)
				var out := 0.6 + 1.15 * part
				frond.position = Vector3(-sin(angle) * out, height - 0.02 - 0.62 * part, -cos(angle) * out)
	else:
		for i in 6:
			var angle := i * TAU / 5.0 + number
			var out := 0.0 if i == 5 else 1.05
			var leaf := Shapes.ball(crown, Vector3(2.3, 1.6, 2.3) * (0.8 + 0.1 * ((i + number) % 4)), Vector3(cos(angle) * out, height + (0.75 if i == 5 else 0.1 * (i % 3)), sin(angle) * out), GREENS[(i + number) % 4], 7)
			leaf.rotation.y = angle
