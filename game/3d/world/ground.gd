@tool
class_name Ground
extends StaticBody3D
## Flat piece of paving. The origin is the middle of its upper face.

const PAVING := preload("res://3d/world/ground.gdshader")

@export var size := Vector2(40, 20)
@export_range(0.0, 1.0) var puddles := 0.42
## Bare earth, without tiles.
@export var is_dirt := false
@export var stone := Color(0.30, 0.29, 0.31)


func _ready() -> void:
	collision_mask = 0
	var paving := pave(stone, puddles)
	if is_dirt:
		paving.set_shader_parameter("tile", 1000.0)
	var piece := Shapes.box(self, Vector3(size.x, 1.0, size.y), Vector3(0, -0.5, 0), stone)
	piece.material_override = paving
	Shapes.collider(self, Vector3(size.x, 1.0, size.y), Vector3(0, -0.5, 0))


static func pave(tint: Color, wet: float) -> ShaderMaterial:
	var paving := ShaderMaterial.new()
	paving.shader = PAVING
	paving.set_shader_parameter("stains", Shapes.STAINS)
	paving.set_shader_parameter("puddles", wet)
	paving.set_shader_parameter("stone", tint)
	return paving
