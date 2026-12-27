class_name HeroCamera
extends Camera3D
## Fixed high angle that follows smoothly. Whatever stands between it and the hero fades.

@export var target: Node3D
## Degrees below the horizon.
@export_range(45.0, 50.0) var pitch := 48.0
@export var distance := 10.0
@export var smoothing := 7.0
@export var nearest := 6.0
@export var farthest := 16.0
## Metres that a notch of the wheel moves.
@export var zoom_step := 0.8

## Distance the player chose, kept between scenes. Zero until then.
static var chosen := 0.0

var _focus := Vector3.ZERO
var _shake := 0.0
var _tube := CapsuleShape3D.new()
var _view := PhysicsShapeQueryParameters3D.new()


func _ready() -> void:
	top_level = true
	fov = 34.0
	far = 160.0
	rotation = Vector3(-deg_to_rad(pitch), 0, 0)
	_tube.radius = 0.45
	_view.shape = _tube
	_view.collision_mask = Fadeable.BLOCKS_VIEW
	if chosen:
		distance = chosen
	else:
		chosen = distance
	snap()


## Wheel, or two fingers on a trackpad, which is what a Mac sends.
func _unhandled_input(event: InputEvent) -> void:
	var notches := 0.0
	if event is InputEventMouseButton and event.pressed:
		var turned: float = event.factor if event.factor else 1.0
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			notches = -turned
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			notches = turned
	elif event is InputEventPanGesture:
		notches = event.delta.y * 0.25
	elif event is InputEventMagnifyGesture:
		notches = (1.0 - event.factor) * 10.0
	if notches:
		chosen = clampf(chosen + notches * zoom_step, nearest, farthest)


## Goes straight to the target, without gliding.
func snap() -> void:
	_focus = _goal()
	_aim()


func shake(strength: float) -> void:
	_shake = maxf(_shake, strength)


func _physics_process(delta: float) -> void:
	_focus = _focus.lerp(_goal(), 1.0 - exp(-smoothing * delta))
	distance = lerpf(distance, chosen, 1.0 - exp(-10.0 * delta))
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
	_tube.height = maxf(distance - 1.0, 1.0)
	var axis := (global_position - from).normalized()
	_view.transform = Transform3D(Basis(Quaternion(Vector3.UP, axis)), (from + global_position) / 2.0)
	for hit in get_world_3d().direct_space_state.intersect_shape(_view, 32):
		if hit.collider is Fadeable:
			(hit.collider as Fadeable).fade()
