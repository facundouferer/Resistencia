class_name Shapes
extends RefCounted
## Builds the simple low-poly pieces of the provisional art. Materials are shared by colour.

## Every shader that includes noise.gdshaderinc needs it as "stains".
const STAINS := preload("res://3d/visuals/noise.png")

static var _materials := {}
static var _meshes := {}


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


## Old walls. With `plain` they use a flat colour, to compare or for slow computers.
static var plain := false


static func wall(piece: MeshInstance3D, color: Color) -> MeshInstance3D:
	if plain:
		return piece
	var key := ["wall", color]
	if not _materials.has(key):
		var made := ShaderMaterial.new()
		made.shader = preload("res://3d/visuals/weathered.gdshader")
		made.set_shader_parameter("paint", color)
		made.set_shader_parameter("stains", STAINS)
		_materials[key] = made
	piece.material_override = _materials[key]
	return piece


static func add(parent: Node3D, mesh: Mesh, at: Vector3, color: Color, glow := 0.0) -> MeshInstance3D:
	var piece := MeshInstance3D.new()
	piece.mesh = mesh
	piece.material_override = material(color, glow)
	piece.position = at
	parent.add_child(piece)
	return piece


## All boxes share one mesh, scaled, so the renderer can draw equal ones together.
static func box(parent: Node3D, size: Vector3, at: Vector3, color: Color, glow := 0.0) -> MeshInstance3D:
	if not _meshes.has("box"):
		_meshes["box"] = BoxMesh.new()
	var piece := add(parent, _meshes["box"], at, color, glow)
	piece.scale = size
	return piece


static func ball(parent: Node3D, size: Vector3, at: Vector3, color: Color, sides := 8) -> MeshInstance3D:
	var key := "ball%d" % sides
	if not _meshes.has(key):
		var mesh := SphereMesh.new()
		mesh.radius = 0.5
		mesh.height = 1.0
		mesh.radial_segments = sides
		@warning_ignore("integer_division")
		mesh.rings = sides / 2
		_meshes[key] = mesh
	var piece := add(parent, _meshes[key], at, color)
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
