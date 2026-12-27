class_name MapView
extends Control
## Map of what has been explored. Opens and closes with the map button.

const INK := Color("0d1520")
const GROUND := Color("3a4454")
const FLOORS := Color("566176")
const WALLS := Color("8d8792")
const WATER := Color("2c5f78")
const CLOSED := Color("e0603f")
const OPEN := Color("6fc46a")

## The built part of the city, in metres: x and z.
const SHOWN := Rect2(-8, -86, 248, 188)

var explored: Explored


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	hide()


func _process(_delta: float) -> void:
	if Input.is_action_just_pressed("map"):
		visible = not visible
		Sound.play("ui")
	if visible:
		queue_redraw()


func _draw() -> void:
	var zoom := minf((size.x - 160.0) / SHOWN.size.x, (size.y - 240.0) / SHOWN.size.y)
	# To the left, because the missions are written on the right.
	var origin := (size - SHOWN.size * zoom) / 2.0 - Vector2(120, 0)
	draw_rect(Rect2(origin, SHOWN.size * zoom).grow(24.0), Color(INK, 0.93))
	var place := func(area: Rect2) -> Rect2: return Rect2(origin + (area.position - SHOWN.position) * zoom, area.size * zoom)
	for cell in explored.cells_in(SHOWN):
		if explored.is_seen(cell):
			draw_rect(place.call(explored.square(cell)), GROUND)
	for water: Water in get_tree().get_nodes_in_group("water"):
		_draw_seen(water.footprint(), WATER, place)
	for floor_piece: Piece in get_tree().get_nodes_in_group("floors"):
		_draw_seen(floor_piece.footprint(), FLOORS, place)
	for solid: Node3D in get_tree().get_nodes_in_group("buildings"):
		_draw_seen(solid.call("footprint"), WALLS.darkened(0.45) if solid is Building and solid.hollow else WALLS, place)
	for gate: Gate in get_tree().get_nodes_in_group("gates"):
		if explored.has_seen(gate.global_position):
			var along := gate.global_basis.x * gate.width / 2.0
			var middle := Vector2(gate.global_position.x, gate.global_position.z)
			var half := Vector2(along.x, along.z)
			draw_line(place.call(Rect2(middle - half, Vector2.ZERO)).position, place.call(Rect2(middle + half, Vector2.ZERO)).position, OPEN if gate.is_open else CLOSED, 5.0)
	for shelter: Node3D in get_tree().get_nodes_in_group("shelters"):
		if explored.has_seen(shelter.global_position):
			draw_circle(place.call(Rect2(shelter.global_position.x, shelter.global_position.z, 0, 0)).position, 7.0, Color("ffd257"))
	_name_districts(place)
	var hero: Hero = get_tree().get_first_node_in_group("hero")
	var at: Vector2 = place.call(Rect2(hero.global_position.x, hero.global_position.z, 0, 0)).position
	var way := Vector2(hero.facing.x, hero.facing.z)
	draw_colored_polygon(PackedVector2Array([at + way * 13.0, at + way.orthogonal() * 7.0 - way * 7.0, at - way.orthogonal() * 7.0 - way * 7.0]), Color.WHITE)
	var font := get_theme_default_font()
	var legend := [["Vos", Color.WHITE], ["Refugio", Color("ffd257")], ["Paso cerrado", CLOSED], ["Paso abierto", OPEN]]
	for i in legend.size():
		var corner := origin + Vector2(i * 170.0, SHOWN.size.y * zoom + 60.0)
		draw_circle(corner + Vector2(0, -6), 6.0, legend[i][1])
		draw_string_outline(font, corner + Vector2(14, 0), legend[i][0], HORIZONTAL_ALIGNMENT_LEFT, -1, 18, 6, INK)
		draw_string(font, corner + Vector2(14, 0), legend[i][0], HORIZONTAL_ALIGNMENT_LEFT, -1, 18)


func _name_districts(place: Callable) -> void:
	var font := get_theme_default_font()
	for part: District in get_tree().get_nodes_in_group("districts"):
		if not explored.has_seen(part.entrance()):
			continue
		var room: Rect2 = place.call(part.ground())
		var width := maxf(room.size.x, 90.0)
		var corner := Vector2(room.get_center().x - width / 2.0, room.get_center().y)
		draw_multiline_string_outline(font, corner, part.title, HORIZONTAL_ALIGNMENT_CENTER, width, 14, -1, 6, INK)
		draw_multiline_string(font, corner, part.title, HORIZONTAL_ALIGNMENT_CENTER, width, 14)


## Only the squares already explored show what stands on them.
func _draw_seen(part: Rect2, color: Color, place: Callable) -> void:
	for cell in explored.cells_in(part):
		if explored.is_seen(cell):
			draw_rect(place.call(part.intersection(explored.square(cell))), color)
