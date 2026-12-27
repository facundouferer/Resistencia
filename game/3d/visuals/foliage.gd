class_name Foliage
extends RefCounted
## Many leaves drawn at once. All of them share one mesh and one material.

const GREENS := [Color("2f6b3a"), Color("3f7f3f"), Color("27583a"), Color("4b8a45"), Color("5f8f3a")]

static var _leaf: ArrayMesh


## Each place is a Transform3D. The leaf grows from its origin along Y, one metre long.
static func scatter(parent: Node3D, places: Array[Transform3D], shade := 1.0) -> MultiMeshInstance3D:
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_colors = true
	many.mesh = _leaf_mesh()
	many.instance_count = places.size()
	for i in places.size():
		many.set_instance_transform(i, places[i])
		many.set_instance_color(i, (GREENS[i % GREENS.size()] as Color) * shade)
	var node := MultiMeshInstance3D.new()
	node.multimesh = many
	parent.add_child(node)
	return node


## Leaves over a ball, pointing outwards and slightly down.
static func crown(random: RandomNumberGenerator, centre: Vector3, radius: Vector3, count: int, size: float) -> Array[Transform3D]:
	var places: Array[Transform3D] = []
	for i in count:
		var out := Vector3(random.randfn(), random.randfn(), random.randfn()).normalized()
		var at := centre + out * radius * random.randf_range(0.72, 1.05)
		var way := (out + Vector3(0, -0.35, 0) + Vector3(random.randfn(), random.randfn(), random.randfn()) * 0.35).normalized()
		places.append(leaf_at(at, way, random.randf_range(0.7, 1.3) * size, random.randf() * TAU))
	return places


static func leaf_at(at: Vector3, way: Vector3, size: float, spin: float) -> Transform3D:
	var basis := Basis(Quaternion(Vector3.UP, way)) if way.dot(Vector3.DOWN) < 0.99 else Basis(Vector3.RIGHT, PI)
	return Transform3D(basis * Basis(Vector3.UP, spin) * Basis.from_scale(Vector3.ONE * size), at)


static func _leaf_mesh() -> ArrayMesh:
	if _leaf:
		return _leaf
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var outline := [Vector3(0, 0, 0), Vector3(-0.15, 0.42, 0.05), Vector3(0, 0.5, -0.04), Vector3(0.15, 0.42, 0.05), Vector3(0, 1, 0.12)]
	for corner: int in [0, 2, 1, 0, 3, 2, 1, 2, 4, 2, 3, 4]:
		tool.set_uv(Vector2(0.5, outline[corner].y))
		tool.add_vertex(outline[corner])
	tool.generate_normals()
	_leaf = tool.commit()
	var material := ShaderMaterial.new()
	material.shader = preload("res://3d/visuals/leaf.gdshader")
	_leaf.surface_set_material(0, material)
	return _leaf
