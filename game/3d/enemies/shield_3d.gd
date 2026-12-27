class_name Shield3D
extends Raider
## Blocks blows from the front and turns slowly: go around and hit the back.

## Radians per second.
@export var turn_speed := 1.5


func _ready() -> void:
	super()
	var shield := Node3D.new()
	Shapes.box(shield, Vector3(0.78, 1.15, 0.07), Vector3.ZERO, Color("59646c"))
	Shapes.box(shield, Vector3(0.7, 0.14, 0.03), Vector3(0, 0.3, -0.05), Color("c0537c"))
	Shapes.box(shield, Vector3(0.7, 0.05, 0.03), Vector3(0, -0.3, -0.05), Color("3d464c"))
	shield.position = Vector3(-0.12, 1.0, -0.48)
	person.add_child(shield)


func take_damage(amount: int, from: Vector3) -> void:
	if is_down():
		return
	var to := from - global_position
	if _state != State.STUNNED and _facing.dot(Vector3(to.x, 0, to.z).normalized()) > 0.25:
		Sound.play("block")
		Impact.burst(self, Vector3(0, 1.1, 0) + _facing * 0.5, Color("dfe6ea"), 6)
		return
	var facing := _facing
	super(amount, from)
	_facing = facing


func _act(delta: float) -> Vector3:
	var wish := super(delta)
	# He only walks towards where he already looks.
	if wish and wish.normalized().dot(_facing) < 0.7:
		_look(wish.normalized())
		return Vector3.ZERO
	return wish


func _look(way: Vector3) -> void:
	var turn := _facing.signed_angle_to(way, Vector3.UP)
	var most := turn_speed * get_physics_process_delta_time()
	_facing = _facing.rotated(Vector3.UP, clampf(turn, -most, most)).normalized()
