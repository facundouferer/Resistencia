class_name Projectile3D
extends Node3D
## Stone or bag of coins thrown in an arc. A mark on the ground shows where it will land.

const GRAVITY := 18.0
const BODY := 0.6

var velocity := Vector3.ZERO

var _age := 0.0
var _mark := MeshInstance3D.new()


## Aims so that it lands on `goal` after `seconds`. Both points are in the world.
static func throw(from: Node3D, start: Vector3, goal: Vector3, seconds: float, what: String) -> void:
	var thrown := Projectile3D.new()
	from.get_parent().add_child(thrown)
	thrown.global_position = start
	thrown.velocity = (goal - start) / seconds + Vector3(0, GRAVITY * seconds / 2.0, 0)
	if what == "coins":
		Shapes.ball(thrown, Vector3(0.3, 0.34, 0.3), Vector3.ZERO, Color("8a6a3a"))
		Shapes.ball(thrown, Vector3(0.14, 0.12, 0.14), Vector3(0, 0.2, 0), Color("e0b84a"))
	else:
		Shapes.ball(thrown, Vector3(0.24, 0.2, 0.22), Vector3.ZERO, Color("8b8f94"), 6)
	thrown._show_mark(goal)


func _show_mark(goal: Vector3) -> void:
	var circle := TorusMesh.new()
	circle.inner_radius = BODY - 0.08
	circle.outer_radius = BODY
	circle.rings = 20
	circle.ring_segments = 3
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	paint.albedo_color = Color(1.0, 0.35, 0.2, 0.7)
	circle.material = paint
	_mark.mesh = circle
	_mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_mark.top_level = true
	add_child(_mark)
	_mark.global_position = goal + Vector3(0, 0.05, 0)


func _physics_process(delta: float) -> void:
	_age += delta
	var before := global_position
	velocity.y -= GRAVITY * delta
	global_position += velocity * delta
	rotate_x(delta * 9.0)
	var hero: Hero = get_tree().get_first_node_in_group("hero")
	if hero:
		var to := hero.global_position - global_position
		if Vector2(to.x, to.z).length() < BODY and to.y > -1.8 and to.y < 0.1:
			hero.take_damage(1, global_position - velocity)
			_break()
			return
	var way := PhysicsRayQueryParameters3D.create(before, global_position, 1)
	if _age > 4.0 or get_world_3d().direct_space_state.intersect_ray(way):
		_break()


func _break() -> void:
	Impact.burst(get_parent(), get_parent().to_local(global_position), Color("b9a77e"), 7)
	queue_free()
