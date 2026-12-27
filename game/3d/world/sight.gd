class_name Sight
extends RefCounted
## Tells whether walls or closed gates stand between two people.


static func is_clear(from: Node3D, to: Node3D, eyes := 1.2) -> bool:
	var query := PhysicsRayQueryParameters3D.create(from.global_position + Vector3(0, eyes, 0), to.global_position + Vector3(0, 1.2, 0), 1 | Gate.LAYER)
	return from.get_world_3d().direct_space_state.intersect_ray(query).is_empty()
