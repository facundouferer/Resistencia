@tool
class_name Grass
extends Node3D
## Grass that grew between the tiles. Covers a rectangle around its origin.

@export var area := Vector2(8, 3)
@export var tufts := 60
@export var tallest := 0.55


func _ready() -> void:
	var random := RandomNumberGenerator.new()
	random.seed = hash(position)
	var places: Array[Transform3D] = []
	for i in tufts:
		var at := Vector3(random.randf_range(-0.5, 0.5) * area.x, 0, random.randf_range(-0.5, 0.5) * area.y)
		for j in 14:
			var lean := Vector3(random.randf_range(-0.5, 0.5), 1, random.randf_range(-0.5, 0.5)).normalized()
			places.append(Foliage.leaf_at(at + Vector3(random.randf_range(-0.12, 0.12), 0, random.randf_range(-0.12, 0.12)), lean, random.randf_range(0.4, 1.0) * tallest * 0.85, random.randf() * TAU))
	Foliage.scatter(self, places, 0.85).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
