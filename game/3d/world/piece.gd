@tool
class_name Piece
extends Fadeable
## Solid block for walls, floors and roofs to walk on. The origin is the middle of its base.

@export var size := Vector3(4, 3, 0.3)
@export var color := Color(0.43, 0.42, 0.47)
## Paved, to walk on.
@export var is_floor := false
@export var windows := false


func _ready() -> void:
	super()
	var middle := Vector3(0, size.y / 2.0, 0)
	Shapes.wall(Shapes.box(self, size, middle, color), color)
	Shapes.collider(self, size, middle)
	if not is_floor:
		add_to_group("buildings")
	else:
		add_to_group("floors")
		var paving := ShaderMaterial.new()
		paving.shader = Ground.PAVING
		paving.set_shader_parameter("puddles", 0.2)
		paving.set_shader_parameter("stone", color)
		Shapes.box(self, Vector3(size.x, 0.04, size.z), Vector3(0, size.y - 0.015, 0), color).material_override = paving
	if windows:
		_open_windows()


## Rectangle covered on the ground, for the map.
func footprint() -> Rect2:
	return Rect2(global_position.x - size.x / 2.0, global_position.z - size.z / 2.0, size.x, size.z)


func _open_windows() -> void:
	var row := size.y - 2.2
	while row > 0.3:
		for i in int(size.x / 2.6):
			var x := (i + 0.5) * 2.6 - int(size.x / 2.6) * 1.3
			var is_lit := (i * 5 + int(row * 3.0)) % 7 == 0
			Shapes.box(self, Vector3(1.2, 1.3, 0.08), Vector3(x, row + 0.65, size.z / 2.0), Color("ffc46b") if is_lit else Color("26313f"), 1.2 if is_lit else 0.0)
		row -= 2.7


## Appears or disappears, like a ceiling that falls.
func put(is_there: bool) -> void:
	visible = is_there
	collision_layer = 1 | BLOCKS_VIEW if is_there else 0
