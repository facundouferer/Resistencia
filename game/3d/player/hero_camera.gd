class_name HeroCamera
extends Camera3D
## Fixed high angle that follows smoothly. Whatever stands between it and the hero fades.

@export var target: Node3D
## Degrees below the horizon.
@export_range(45.0, 50.0) var pitch := 48.0
@export var distance := 19.0
@export var smoothing := 7.0

var _focus := Vector3.ZERO
var _shake := 0.0
var _view := PhysicsShapeQueryParameters3D.new()


func _ready() -> void:
	top_level = true
	fov = 34.0
	far = 160.0
	rotation = Vector3(-deg_to_rad(pitch), 0, 0)
	var tube := CapsuleShape3D.new()
	tube.radius = 0.45
	tube.height = distance - 1.0
	_view.shape = tube
	_view.collision_mask = Fadeable.BLOCKS_VIEW
	snap()


## Goes straight to the target, without gliding.
func snap() -> void:
	_focus = _goal()
	_aim()


func shake(strength: float) -> void:
	_shake = maxf(_shake, strength)


func _physics_process(delta: float) -> void:
	_focus = _focus.lerp(_goal(), 1.0 - exp(-smoothing * delta))
	_shake = move_toward(_shake, 0.0, delta * 0.9)
	_aim()
	_fade_blockers()


func _goal() -> Vector3:
	return target.global_position + Vector3(0, 0.9, 0)


func _aim() -> void:
	var jolt := Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * _shake
	global_position = _focus + global_basis.z * distance + global_basis * jolt


func _fade_blockers() -> void:
	var from := _goal() + global_basis.z * 0.9
	var axis := (global_position - from).normalized()
	_view.transform = Transform3D(Basis(Quaternion(Vector3.UP, axis)), (from + global_position) / 2.0)
	for hit in get_world_3d().direct_space_state.intersect_shape(_view, 32):
		if hit.collider is Fadeable:
			(hit.collider as Fadeable).fade()
