class_name Boat
extends RefCounted
## The boat that crosses the flooded streets, seen on the ground or under the hero. It points to -Z.


static func hull() -> Node3D:
	var boat := Node3D.new()
	var wood := Color("7a5a3e")
	Shapes.box(boat, Vector3(0.95, 0.08, 2.3), Vector3(0, 0.06, 0), wood.darkened(0.25))
	for side: float in [-1.0, 1.0]:
		Shapes.box(boat, Vector3(0.08, 0.38, 2.3), Vector3(side * 0.5, 0.22, 0), wood).rotation.z = -side * 0.22
		var bow := Shapes.box(boat, Vector3(0.08, 0.38, 0.85), Vector3(side * 0.27, 0.24, -1.42), wood.lightened(0.06))
		bow.rotation.y = side * 0.62
	Shapes.box(boat, Vector3(1.0, 0.38, 0.08), Vector3(0, 0.22, 1.15), wood)
	Shapes.box(boat, Vector3(0.95, 0.06, 0.28), Vector3(0, 0.3, 0.55), wood.lightened(0.15))
	return boat
