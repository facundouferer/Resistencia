@tool
class_name Ground
extends StaticBody3D
## Flat piece of paving. The origin is the middle of its upper face.

const PAVING := preload("res://3d/world/ground.gdshader")

@export var size := Vector2(40, 20)
@export_range(0.0, 1.0) var puddles := 0.42
@export var stone := Color(0.30, 0.29, 0.31)


func _ready() -> void:
	collision_mask = 0
	var paving := ShaderMaterial.new()
	paving.shader = PAVING
	paving.set_shader_parameter("puddles", puddles)
	paving.set_shader_parameter("stone", stone)
	var piece := Shapes.box(self, Vector3(size.x, 1.0, size.y), Vector3(0, -0.5, 0), stone)
	piece.material_override = paving
	Shapes.collider(self, Vector3(size.x, 1.0, size.y), Vector3(0, -0.5, 0))
