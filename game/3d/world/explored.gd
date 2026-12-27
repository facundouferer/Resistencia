class_name Explored
extends RefCounted
## Remembers which squares of the city the hero has seen.

const CELL := 4.0
const SIGHT := 11.0
## Map of the saves made when the street was the whole game.
const STREET := Rect2(-8, -20, 108, 40)

var area := Rect2()
var columns := 0
var rows := 0
var _seen := PackedByteArray()


func _init(covered: Rect2) -> void:
	area = covered
	columns = ceili(area.size.x / CELL)
	rows = ceili(area.size.y / CELL)
	_seen.resize(columns * rows)


func reveal(at: Vector3) -> void:
	var here := Vector2(at.x, at.z)
	for cell in cells_in(Rect2(here, Vector2.ZERO).grow(SIGHT)):
		if square(cell).get_center().distance_to(here) < SIGHT:
			_seen[cell.y * columns + cell.x] = 1


func has_seen(at: Vector3) -> bool:
	for cell in cells_in(Rect2(at.x, at.z, 0, 0)):
		return is_seen(cell)
	return false


func is_seen(cell: Vector2i) -> bool:
	return _seen[cell.y * columns + cell.x] == 1


## Ground of a square, in metres.
func square(cell: Vector2i) -> Rect2:
	return Rect2(area.position + Vector2(cell) * CELL, Vector2.ONE * CELL)


## Squares touched by a rectangle.
func cells_in(part: Rect2) -> Array[Vector2i]:
	var all: Array[Vector2i] = []
	var first := Vector2i(((part.position - area.position) / CELL).floor())
	var last := Vector2i(((part.end - area.position) / CELL).floor())
	for row in range(maxi(first.y, 0), mini(last.y, rows - 1) + 1):
		for column in range(maxi(first.x, 0), mini(last.x, columns - 1) + 1):
			all.append(Vector2i(column, row))
	return all


func to_text() -> String:
	return Marshalls.raw_to_base64(_seen)


func load_text(text: String) -> void:
	var saved := Marshalls.base64_to_raw(text) if text else PackedByteArray()
	if saved.size() == _seen.size():
		_seen = saved
		return
	var street := Explored.new(STREET) if area != STREET else null
	if street and saved.size() == street._seen.size():
		street._seen = saved
		for cell in street.cells_in(STREET):
			if street.is_seen(cell):
				for place in cells_in(street.square(cell).grow(-0.1)):
					_seen[place.y * columns + place.x] = 1
