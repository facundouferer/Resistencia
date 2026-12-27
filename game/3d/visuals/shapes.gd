class_name Shapes
extends RefCounted
## Builds the simple low-poly pieces of the provisional art. Materials are shared by colour.

static var _materials := {}


static func material(color: Color, glow := 0.0, roughness := 0.9) -> StandardMaterial3D:
	var key := [color, glow, roughness]
	if not _materials.has(key):
		var made := StandardMaterial3D.new()
		made.albedo_color = color
		made.roughness = roughness
		if glow > 0.0:
			made.emission_enabled = true
			made.emission = color
			made.emission_energy_multiplier = glow
		_materials[key] = made
	return _materials[key]


static func add(parent: Node3D, mesh: PrimitiveMesh, at: Vector3, color: Color, glow := 0.0) -> MeshInstance3D:
	var piece := MeshInstance3D.new()
	mesh.material = material(color, glow)
	piece.mesh = mesh
	piece.position = at
	parent.add_child(piece)
	return piece


static func box(parent: Node3D, size: Vector3, at: Vector3, color: Color, glow := 0.0) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	return add(parent, mesh, at, color, glow)


static func ball(parent: Node3D, size: Vector3, at: Vector3, color: Color, sides := 8) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radius = 0.5
	mesh.height = 1.0
	mesh.radial_segments = sides
	@warning_ignore("integer_division")
	mesh.rings = sides / 2
	var piece := add(parent, mesh, at, color)
	piece.scale = size
	return piece


static func tube(parent: Node3D, bottom: float, top: float, height: float, at: Vector3, color: Color, sides := 8) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.bottom_radius = bottom
	mesh.top_radius = top
	mesh.height = height
	mesh.radial_segments = sides
	mesh.rings = 1
	return add(parent, mesh, at, color)


## A solid box shape for a body.
static func collider(body: CollisionObject3D, size: Vector3, at := Vector3.ZERO) -> void:
	var node := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	node.shape = shape
	node.position = at
	body.add_child(node)
