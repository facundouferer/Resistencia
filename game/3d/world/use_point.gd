class_name UsePoint
extends Node3D
## Something the hero can use when close. A small light shows where it is.

@export var prompt := "Usar"
@export var reach := 1.7

## Set by the district: "street/Track1".
var id := ""
var _mark: MeshInstance3D


func _ready() -> void:
	add_to_group("usables")
	_build()


func gap_to(point: Vector3) -> float:
	return global_position.distance_to(point)


func use(_hero: Hero) -> void:
	pass


## Draws the provisional object.
func _build() -> void:
	pass


func _show_mark(height: float) -> void:
	_mark = Shapes.box(self, Vector3.ONE * 0.13, Vector3(0, height, 0), Color("ffd257"), 2.5)
	_mark.rotation = Vector3(0.78, 0, 0.62)


func _process(delta: float) -> void:
	if _mark:
		_mark.rotate_y(delta * 2.0)
