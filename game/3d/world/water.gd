@tool
class_name Water
extends StaticBody3D
## Flooded ground. Its GateData says what is needed to cross it: with the boat, the hero floats.
## The origin is the middle of its surface.

const SURFACE := preload("res://3d/world/water.gdshader")

@export var data: GateData
@export var size := Vector2(10, 10)

var reach := 1.4


func _ready() -> void:
	collision_mask = 0
	var sheet := PlaneMesh.new()
	# A little over the shore, so that nothing shows between them.
	sheet.size = size + Vector2(0.2, 0.2)
	var paint := ShaderMaterial.new()
	paint.shader = SURFACE
	sheet.material = paint
	var piece := MeshInstance3D.new()
	piece.mesh = sheet
	piece.position.y = 0.04
	piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(piece)
	if Engine.is_editor_hint():
		return
	var bottom := StaticBody3D.new()
	# Out of the ground layer, so that no path crosses the water.
	bottom.collision_layer = Gate.LAYER
	bottom.collision_mask = 0
	Shapes.collider(bottom, Vector3(size.x, 1.0, size.y), Vector3(0, -0.5, 0))
	add_child(bottom)
	# Low enough to see over it, and too high to step on.
	collision_layer = Gate.LAYER
	Shapes.collider(self, Vector3(size.x, 0.8, size.y), Vector3(0, 0.4, 0))
	add_to_group("water")
	add_to_group("usables")


var prompt: String:
	get:
		return data.prompt


func footprint() -> Rect2:
	return Rect2(global_position.x - size.x / 2.0, global_position.z - size.y / 2.0, size.x, size.y)


func covers(point: Vector3) -> bool:
	return footprint().has_point(Vector2(point.x, point.z)) and absf(point.y - global_position.y) < 1.5


## Nothing to use for whoever can already cross.
func gap_to(point: Vector3) -> float:
	var hero: Hero = get_tree().get_first_node_in_group("hero")
	if hero == null or _lets_pass(hero):
		return INF
	var local := to_local(point)
	return Vector2(maxf(absf(local.x) - size.x / 2.0, 0.0), maxf(absf(local.z) - size.y / 2.0, 0.0)).length()


func use(hero: Hero) -> void:
	hero.noticed.emit(data.closed_text)


func _physics_process(_delta: float) -> void:
	var hero: Hero = get_tree().get_first_node_in_group("hero")
	if hero == null:
		return
	if _lets_pass(hero):
		hero.add_collision_exception_with(self)
	else:
		hero.remove_collision_exception_with(self)


func _lets_pass(hero: Hero) -> bool:
	return hero.backpack.has(data.tool)
