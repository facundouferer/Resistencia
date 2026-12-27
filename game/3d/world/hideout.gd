@tool
class_name Hideout3D
extends Node3D
## Tall weeds. Whoever stands still or goes slowly inside cannot be seen.

@export var size := Vector2(4, 3)

var _leaves: MultiMeshInstance3D


func _ready() -> void:
	add_to_group("hideouts")
	var random := RandomNumberGenerator.new()
	random.seed = hash(position)
	var places: Array[Transform3D] = []
	for i in int(size.x * size.y * 9.0):
		var at := Vector3(random.randf_range(-0.5, 0.5) * size.x, 0, random.randf_range(-0.5, 0.5) * size.y)
		for j in 5:
			var lean := Vector3(random.randf_range(-0.3, 0.3), 1, random.randf_range(-0.3, 0.3)).normalized()
			places.append(Foliage.leaf_at(at, lean, random.randf_range(0.9, 1.5), random.randf() * TAU))
	_leaves = Foliage.scatter(self, places, 0.9)


func covers(point: Vector3) -> bool:
	var local := to_local(point)
	return absf(local.x) < size.x / 2.0 and absf(local.z) < size.y / 2.0 and absf(local.y) < 1.5


## They thin out around the hero, who must stay visible on the screen.
func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint():
		return
	var hero: Hero = get_tree().get_first_node_in_group("hero")
	_leaves.transparency = move_toward(_leaves.transparency, 0.9 if hero and covers(hero.global_position) else 0.0, delta * 4.0)
