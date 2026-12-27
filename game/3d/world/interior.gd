class_name Interior
extends Area3D
## Room whose roof disappears while the hero is inside.

var roof: Fadeable


func _init() -> void:
	collision_layer = 0
	collision_mask = 2


func _physics_process(_delta: float) -> void:
	if roof and has_overlapping_bodies():
		roof.fade(1.0)
