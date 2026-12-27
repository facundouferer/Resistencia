class_name Pointer
extends Node3D
## Turns clicks into intentions for the hero: a click on the ground walks there around the walls,
## and a click on an enemy or on vines gets close and strikes. Holding the button keeps going.

## Distance from the click to the middle of a body that still picks it.
const BODY := 0.75
const ARRIVED := 0.2
## Seconds without getting closer after which the hero gives up, as in front of a closed gate.
const PATIENCE := 0.5
## Holding longer than this follows the cursor.
const HOLD := 0.18

var hero: Hero
## Raider or Gate to strike, or null when only walking.
var target: Node3D

var _route := PackedVector3Array()
var _goal := Vector3.ZERO
var _is_walking := false
var _held := 0.0
var _is_holding := false
var _stuck := 0.0
var _closest := INF
var _ring := MeshInstance3D.new()


func _init(owner_hero: Hero) -> void:
	hero = owner_hero


func _ready() -> void:
	var circle := TorusMesh.new()
	circle.inner_radius = 0.2
	circle.outer_radius = 0.26
	circle.rings = 24
	circle.ring_segments = 4
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	paint.albedo_color = Color(1.0, 0.84, 0.34, 0.75)
	circle.material = paint
	_ring.mesh = circle
	_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ring.top_level = true
	_ring.hide()
	add_child(_ring)


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed("point") or hero.bound:
		return
	_held = 0.0
	_is_holding = true
	var spot: Vector2 = (event as InputEventMouseButton).position
	target = _pick(spot)
	if target:
		_go(target.global_position)
	else:
		_walk_to(spot)


func stop() -> void:
	target = null
	_is_walking = false
	_is_holding = false
	_ring.hide()


## Whether the target is close enough to strike it now.
func can_strike() -> bool:
	if target is Raider:
		return hero.global_position.distance_to(target.global_position) < hero.reach - 0.1
	return target is Gate and (target as Gate).gap_to(hero.global_position) < hero.reach - 0.3


## Call after a blow: one click is one blow, and holding repeats it.
func struck() -> void:
	if not _is_holding:
		stop()


## Where to walk, on the ground. Its length goes from 0 to 1.
func way(delta: float) -> Vector3:
	_follow_button(delta)
	if not _is_walking:
		return Vector3.ZERO
	if target:
		if can_strike():
			return Vector3.ZERO
		if target.global_position.distance_to(_goal) > 0.3:
			_go(target.global_position)
	while _route and _flat(_route[0]).length() < ARRIVED:
		_route.remove_at(0)
	if _route.is_empty():
		_arrive()
		return Vector3.ZERO
	var left := _flat(_route[0]).length()
	for i in _route.size() - 1:
		left += _route[i].distance_to(_route[i + 1])
	_stuck += delta
	if left < _closest - 0.05:
		_closest = left
		_stuck = 0.0
	if _stuck > PATIENCE:
		_arrive()
		return Vector3.ZERO
	return _flat(_route[0]).normalized() * clampf(left / (2.6 if hero.is_afloat else 0.5), 0.3, 1.0)


func _follow_button(delta: float) -> void:
	if target is Raider and (target as Raider).is_down() or target is Gate and (target as Gate).is_open:
		stop()
	if not _is_holding:
		return
	_is_holding = Input.is_action_pressed("point")
	_held += delta
	if _is_holding and _held > HOLD and target == null:
		_walk_to(get_viewport().get_mouse_position())


func _arrive() -> void:
	_is_walking = false
	target = null
	_ring.hide()


func _walk_to(spot: Vector2) -> void:
	var from := hero.camera.project_ray_origin(spot)
	var way_down := hero.camera.project_ray_normal(spot)
	var hit: Variant = _ground_at(from, way_down)
	if hit == null:
		hit = Plane(Vector3.UP, hero.global_position.y).intersects_ray(from, way_down)
	if hit != null:
		_go(hit)


## The floor, stairs or water seen there, through walls and roofs.
func _ground_at(from: Vector3, way_down: Vector3) -> Variant:
	var query := PhysicsRayQueryParameters3D.create(from, from + way_down * 80.0, 1 | Gate.LAYER)
	var skipped: Array[RID] = []
	for i in 12:
		query.exclude = skipped
		var hit := get_world_3d().direct_space_state.intersect_ray(query)
		if hit.is_empty():
			return null
		var is_wall := hit.collider is Fadeable and not (hit.collider is Piece and (hit.collider as Piece).is_floor)
		if not is_wall and not hit.collider is Water and hit.normal.y > 0.7:
			return hit.position
		skipped.append(hit.rid)
	return null


func _go(goal: Vector3) -> void:
	_goal = goal
	_route = NavigationServer3D.map_get_path(get_world_3d().navigation_map, hero.global_position, goal, true)
	# Paths only cover the ground. In the boat the hero goes straight.
	if _route.is_empty() or hero.is_afloat:
		_route = PackedVector3Array([goal])
	elif hero.is_over_water(goal):
		_route.append(goal)
	_stuck = 0.0
	_closest = INF
	_is_walking = true
	_ring.visible = target == null
	_ring.global_position = _route[-1] + Vector3(0, 0.04, 0)


## The enemy or the vines under the cursor.
func _pick(spot: Vector2) -> Node3D:
	var from := hero.camera.project_ray_origin(spot)
	var to := from + hero.camera.project_ray_normal(spot) * 60.0
	var best: Node3D = null
	var best_gap := BODY
	for raider: Raider in get_tree().get_nodes_in_group("raiders"):
		var chest := raider.global_position + Vector3(0, 0.9, 0)
		var gap := chest.distance_to(Geometry3D.get_closest_point_to_segment(chest, from, to))
		if gap < best_gap and not raider.is_down():
			best = raider
			best_gap = gap
	if best:
		return best
	var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, to, Gate.LAYER))
	if hit and hit.collider is Gate and (hit.collider as Gate).data.look == "vines":
		return hit.collider
	return null


func _flat(point: Vector3) -> Vector3:
	var to := point - hero.global_position
	return Vector3(to.x, 0, to.z)
