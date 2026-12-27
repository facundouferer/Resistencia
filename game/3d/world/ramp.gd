@tool
class_name Ramp
extends StaticBody3D
## Stairs seen, ramp felt. Starts at its origin and goes up towards -Z.

@export var rise := 2.5
@export var run := 6.0
@export var width := 3.0
@export var color := Color(0.42, 0.4, 0.44)


func _ready() -> void:
	collision_mask = 0
	var length := Vector2(run, rise).length()
	var slope := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(width, 0.4, length + 0.3)
	slope.shape = shape
	slope.rotation.x = atan2(rise, run)
	slope.position = Vector3(0, rise / 2.0, -run / 2.0) - slope.basis.y * 0.2
	add_child(slope)
	var steps := int(absf(rise) / 0.18)
	for i in steps:
		var top := rise * (i + 0.5) / steps
		Shapes.box(self, Vector3(width, 0.5, run / steps), Vector3(0, top - 0.25, -(i + 0.5) * run / steps), color.lightened(0.05 * (i % 2)))
	for side: float in [-1.0, 1.0]:
		var rail := Shapes.box(self, Vector3(0.16, 0.7, length), Vector3(side * width / 2.0, rise / 2.0 + 0.3, -run / 2.0), color.darkened(0.25))
		rail.rotation.x = slope.rotation.x
		var edge := CollisionShape3D.new()
		var wall := BoxShape3D.new()
		wall.size = Vector3(0.16, 1.6, length)
		edge.shape = wall
		edge.transform = Transform3D(slope.basis, Vector3(side * width / 2.0, rise / 2.0 + 0.6, -run / 2.0))
		add_child(edge)
