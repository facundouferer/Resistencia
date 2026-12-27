class_name Explored
extends RefCounted
## Remembers which squares of the district the hero has seen.

const CELL := 4.0
const SIGHT := 11.0

var area := Rect2()
var _columns := 0
var _rows := 0
var _seen := PackedByteArray()


func _init(covered: Rect2) -> void:
	area = covered
	_columns = ceili(area.size.x / CELL)
	_rows = ceili(area.size.y / CELL)
	_seen.resize(_columns * _rows)


func reveal(at: Vector3) -> void:
	for cell in cells():
		if cell.get_center().distance_to(Vector2(at.x, at.z)) < SIGHT:
			_seen[_index(cell.get_center())] = 1


func has_seen(at: Vector3) -> bool:
	var index := _index(Vector2(at.x, at.z))
	return index >= 0 and _seen[index] == 1


func cells() -> Array[Rect2]:
	var all: Array[Rect2] = []
	for row in _rows:
		for column in _columns:
			all.append(Rect2(area.position + Vector2(column, row) * CELL, Vector2.ONE * CELL))
	return all


func to_text() -> String:
	return Marshalls.raw_to_base64(_seen)


## Ignores maps of another size, saved before the district changed.
func load_text(text: String) -> void:
	var saved := Marshalls.base64_to_raw(text) if text else PackedByteArray()
	if saved.size() == _seen.size():
		_seen = saved


func _index(point: Vector2) -> int:
	var cell := Vector2i(((point - area.position) / CELL).floor())
	if cell.x < 0 or cell.y < 0 or cell.x >= _columns or cell.y >= _rows:
		return -1
	return cell.y * _columns + cell.x
