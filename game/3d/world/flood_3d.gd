class_name Flood3D
extends Node3D
## Water that starts rising once the filter is taken. Staying under it costs health, and part of
## the way down collapses. The origin is the middle of the surface, at its lowest.

const SURFACE := preload("res://3d/world/flood.gdshader")

@export var size := Vector2(24, 90)
@export var rise_speed := 0.26
## Height, from the origin, where it stops.
@export var highest := 9.4
@export var damage_interval := 1.1
## Where the filter lies.
@export var filter_place := Vector3.ZERO
## Piece that falls and closes the short way back.
@export var rubble: NodePath

## The short way back closed or opened.
signal way_changed

var is_rising := false

var _damage_left := 1.1
var _filter_id := ""

@onready var _lowest := position.y


func _ready() -> void:
	var sheet := PlaneMesh.new()
	sheet.size = size
	var paint := ShaderMaterial.new()
	paint.shader = SURFACE
	sheet.material = paint
	var piece := MeshInstance3D.new()
	piece.mesh = sheet
	piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(piece)
	_filter_id = "%s/Filter" % (get_parent() as District).id
	(get_node(rubble) as Piece).put(false)
	reset.call_deferred()


## Leaves everything ready for another attempt.
func reset() -> void:
	is_rising = false
	position.y = _lowest
	_drop_ceiling(false)
	if GameState.is_marked(_filter_id) or get_parent().has_node("Filter"):
		return
	var filter := ItemDrop.new()
	filter.name = "Filter"
	filter.item = Backpack.Item.FILTER
	filter.id = _filter_id
	filter.position = filter_place
	get_parent().add_child(filter)


func _physics_process(delta: float) -> void:
	var hero: Hero = get_tree().get_first_node_in_group("hero")
	if hero == null:
		return
	if not is_rising and hero.backpack.has(Backpack.Item.FILTER) and Missions.step("water") == 0:
		_start(hero)
	# Once the filter is delivered and nobody is around, the water goes down.
	if is_rising and Missions.step("water") >= 1 and not (get_parent() as District).visible:
		reset()
	if is_rising:
		position.y = minf(position.y + rise_speed * delta, _lowest + highest)
	if not _covers(hero.global_position):
		_damage_left = damage_interval
		return
	_damage_left -= delta
	if _damage_left <= 0.0:
		_damage_left = damage_interval
		hero.lose_health(1)


func _start(hero: Hero) -> void:
	is_rising = true
	Sound.play("alarm", 0.0)
	Sound.play("break")
	_drop_ceiling(true)
	if not hero.died.is_connected(_lose_filter):
		hero.died.connect(_lose_filter)
	hero.noticed.emit("¡El sótano se llena! Subí ya")


## Drowning with the filter means starting that search again.
func _lose_filter() -> void:
	var hero: Hero = get_tree().get_first_node_in_group("hero")
	if not is_rising or Missions.step("water") != 0 or not hero.backpack.use(Backpack.Item.FILTER):
		return
	GameState.data.taken.erase(_filter_id)
	reset()


func _drop_ceiling(is_down: bool) -> void:
	var piece: Piece = get_node(rubble)
	if piece.visible != is_down:
		piece.put(is_down)
		way_changed.emit()


func _covers(point: Vector3) -> bool:
	var local := to_local(point)
	return absf(local.x) < size.x / 2.0 and absf(local.z) < size.y / 2.0 and local.y < -1.0 and local.y > -20.0
