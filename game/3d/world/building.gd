@tool
class_name Building
extends Node3D
## Provisional building. The origin is the middle of its front wall, at street level, and it
## extends towards -Z. `hollow` makes a room with a door; otherwise it is a solid block.

const WALL := 0.25

@export var size := Vector3(10, 4, 8):
	set(value):
		size = value
		_rebuild()
@export var color := Color("6f6a78"):
	set(value):
		color = value
		_rebuild()
@export var hollow := false:
	set(value):
		hollow = value
		_rebuild()
## Middle of the door, from the middle of the front.
@export var door := 0.0:
	set(value):
		door = value
		_rebuild()
@export var door_width := 2.2:
	set(value):
		door_width = value
		_rebuild()
@export var sign_text := "":
	set(value):
		sign_text = value
		_rebuild()
@export var sign_color := Color("d8a03c"):
	set(value):
		sign_color = value
		_rebuild()
@export var awning := false:
	set(value):
		awning = value
		_rebuild()
## Part of the roof and the walls is missing.
@export var ruined := false:
	set(value):
		ruined = value
		_rebuild()
@export var is_lit := false:
	set(value):
		is_lit = value
		_rebuild()

## Leaves hanging from the roof, from 0 to 1.
@export_range(0.0, 1.0) var overgrowth := 0.4:
	set(value):
		overgrowth = value
		_rebuild()

var roof: Fadeable
var _parts: Node3D


func _ready() -> void:
	add_to_group("buildings")
	_rebuild()


## Rectangle covered on the ground, for the map.
func footprint() -> Rect2:
	var corner := global_transform * Vector3(-size.x / 2.0, 0, -size.z)
	var other := global_transform * Vector3(size.x / 2.0, 0, 0)
	return Rect2(corner.x, corner.z, other.x - corner.x, other.z - corner.z).abs()


func _rebuild() -> void:
	if not is_inside_tree():
		return
	if _parts:
		_parts.free()
	_parts = Node3D.new()
	add_child(_parts)
	if hollow:
		_build_room()
	else:
		_build_block()


func _build_block() -> void:
	roof = null
	var block := _piece(size, Vector3(0, size.y / 2.0, -size.z / 2.0), color)
	block.position = Vector3(0, 0, 0)
	Shapes.wall(Shapes.box(block, Vector3(size.x + 0.3, 0.35, size.z + 0.3), Vector3(0, size.y + 0.1, -size.z / 2.0), color.darkened(0.25)), color.darkened(0.25))
	_overgrow(block)
	_windows(block, 0.0 if size.y < 4.5 else 3.4)
	_front(block)
	if ruined:
		_rubble(block)


func _build_room() -> void:
	var middle := Vector3(0, size.y / 2.0, -size.z / 2.0)
	_piece(Vector3(size.x, size.y, WALL), Vector3(0, middle.y, -size.z + WALL / 2.0), color)
	for side: float in [-1.0, 1.0]:
		_piece(Vector3(WALL, size.y, size.z), Vector3(side * (size.x - WALL) / 2.0, middle.y, middle.z), color)
	var left := door - door_width / 2.0 + size.x / 2.0
	var right := size.x - left - door_width
	var front := _piece(Vector3(left, size.y, WALL), Vector3(-size.x / 2.0 + left / 2.0, middle.y, -WALL / 2.0), color)
	var other := _piece(Vector3(right, size.y, WALL), Vector3(size.x / 2.0 - right / 2.0, middle.y, -WALL / 2.0), color)
	for part: Array in [[front, -size.x / 2.0 + left / 2.0, left], [other, size.x / 2.0 - right / 2.0, right]]:
		if part[2] > 1.6:
			var glass := Color("ffcf7a") if is_lit else Color("27394a")
			Shapes.box(part[0], Vector3(part[2] - 0.9, 1.5, 0.06), Vector3(part[1], 1.45, 0.02), glass, 1.1 if is_lit else 0.0)
	var top := _piece(Vector3(door_width, size.y - 2.4, WALL), Vector3(door, (size.y + 2.4) / 2.0, -WALL / 2.0), color)
	_front(top)
	_overgrow(top)
	var cover := Vector3(size.x * (0.55 if ruined else 1.0), 0.25, size.z)
	roof = _piece(cover, Vector3(-(size.x - cover.x) / 2.0, size.y + 0.12, middle.z), color.darkened(0.3))
	Shapes.box(_parts, Vector3(size.x - 0.1, 0.06, size.z - 0.1), Vector3(0, 0.0, middle.z), Color("4d4038"))
	if ruined:
		_rubble(roof)
	var room := Interior.new()
	room.roof = roof
	Shapes.collider(room, Vector3(size.x - 0.6, 3.0, size.z - 0.5), Vector3(0, 1.5, middle.z))
	_parts.add_child(room)


func _piece(extent: Vector3, at: Vector3, tint: Color) -> Fadeable:
	var body := Fadeable.new()
	Shapes.wall(Shapes.box(body, extent, at, tint), tint)
	Shapes.collider(body, extent, at)
	_parts.add_child(body)
	return body


func _windows(parent: Node3D, from: float) -> void:
	var columns := int(size.x / 2.4)
	var row := from + 0.0
	var seed_value := int(absf(global_position.x) * 7.0) + int(size.y * 3.0)
	while row > 0.0 and row < size.y - 1.6:
		for i in columns:
			var x := (i + 0.5) * size.x / columns - size.x / 2.0
			var lit := is_lit and (i * 7 + int(row) * 3 + seed_value) % 9 == 0
			Shapes.box(parent, Vector3(1.15, 1.35, 0.08), Vector3(x, row + 0.8, 0.0), Color("ffc46b") if lit else Color("26313f"), 1.4 if lit else 0.0)
			Shapes.box(parent, Vector3(1.35, 0.1, 0.2), Vector3(x, row + 0.08, 0.05), color.lightened(0.12))
		row += 2.7
	if from > 0.0 or size.y >= 3.0:
		Shapes.box(parent, Vector3(size.x - 1.4, 1.7, 0.08), Vector3(0, 1.25, 0.0), Color("1f2a34"))


func _front(parent: Node3D) -> void:
	if sign_text:
		var width := minf(size.x - 0.6, sign_text.length() * 0.42 + 1.0)
		Shapes.box(parent, Vector3(width, 0.75, 0.16), Vector3(0, 3.0, 0.1), sign_color.darkened(0.35))
		var label := Label3D.new()
		label.text = sign_text
		label.font_size = 88
		label.pixel_size = 0.006
		label.modulate = sign_color.lightened(0.45)
		label.outline_size = 10
		label.position = Vector3(0, 3.0, 0.2)
		parent.add_child(label)
	if awning:
		var width := size.x - 0.8
		var stripes := int(width / 0.7)
		for i in stripes:
			var cloth := Shapes.box(parent, Vector3(width / stripes, 0.06, 1.35), Vector3((i + 0.5) * width / stripes - width / 2.0, 2.45, 0.62), Color("a8433c") if i % 2 else Color("cfc7b4"))
			cloth.rotation.x = 0.35


func _overgrow(parent: Node3D) -> void:
	var random := RandomNumberGenerator.new()
	random.seed = hash(global_position)
	var places: Array[Transform3D] = []
	for i in int(size.x * 1.6 * overgrowth):
		var x := random.randf_range(-0.5, 0.5) * size.x
		var length := random.randf_range(0.4, 1.0) * size.y * 0.55
		for j in int(length * 18.0):
			var at := Vector3(x + sin(j * 0.17 + i) * 0.16 + random.randf_range(-0.1, 0.1), size.y + 0.2 - j / 18.0, 0.14)
			var way := Vector3(random.randf_range(-0.6, 0.6), -0.7, random.randf_range(0.2, 0.8)).normalized()
			places.append(Foliage.leaf_at(at, way, random.randf_range(0.14, 0.27), random.randf() * TAU))
	for i in int(size.x * size.z * 1.1 * overgrowth) if not hollow else 0:
		var on_roof := Vector3(random.randf_range(-0.5, 0.5) * size.x, size.y + 0.25, -random.randf() * size.z)
		for j in 9:
			places.append(Foliage.leaf_at(on_roof, Vector3(random.randf_range(-0.8, 0.8), 1, random.randf_range(-0.8, 0.8)).normalized(), random.randf_range(0.2, 0.5), random.randf() * TAU))
	if places:
		Foliage.scatter(parent, places)


func _rubble(parent: Node3D) -> void:
	for i in 7:
		var at := Vector3(size.x * (0.05 + 0.065 * i), 0.12 if hollow else size.y + 0.3, -size.z * (0.15 + 0.12 * ((i * 5) % 7)))
		var stone := Shapes.box(parent if not hollow else _parts, Vector3(0.7, 0.45, 0.55) * (0.6 + 0.12 * (i % 4)), at, color.darkened(0.15))
		stone.rotation = Vector3(i * 0.7, i * 1.3, i * 0.4)
