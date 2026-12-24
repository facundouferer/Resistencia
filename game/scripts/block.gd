@tool
class_name Block
extends StaticBody2D
## Solid rectangle used to lay out the level. The origin is its top-left corner.

## Rows of art above the walkable edge: grass and leaves.
const GROUND_LIP := 8
const LEDGE_LIP := 6

@export var size := Vector2(180, 24):
	set(value):
		size = value
		_refresh()
## Ground tile or ledge picture. Blocks without art are invisible limits.
@export var art: Texture2D:
	set(value):
		art = value
		queue_redraw()
## Floating platforms can be crossed from below and from the sides.
@export var one_way := false:
	set(value):
		one_way = value
		_refresh()

var _collision: CollisionShape2D


func _ready() -> void:
	_collision = CollisionShape2D.new()
	_collision.shape = RectangleShape2D.new()
	add_child(_collision)
	_refresh()


func _draw() -> void:
	if art == null:
		return
	if one_way:
		_draw_ledge()
	else:
		_draw_tiles(Vector2(0, -GROUND_LIP * 2), Vector2(size.x, size.y + GROUND_LIP * 2))


## Keeps both ends of the picture and repeats its middle to fit any width.
func _draw_ledge() -> void:
	var width := size.x / 2.0
	var picture := art.get_size()
	var end := minf(width, picture.x) / 2.0
	_draw_part(0.0, end, 0.0)
	_draw_part(picture.x - end, end, width - end)
	var x := end
	while x < width - end:
		var part := minf(picture.x / 2.0, width - end - x)
		_draw_part(picture.x / 4.0, part, x)
		x += part


func _draw_part(source_x: float, width: float, x: float) -> void:
	var height := art.get_size().y
	draw_texture_rect_region(
		art, Rect2(x * 2.0, -LEDGE_LIP * 2, width * 2.0, height * 2.0), Rect2(source_x, 0, width, height)
	)


func _draw_tiles(from: Vector2, area: Vector2) -> void:
	var tile := art.get_size() * 2.0
	for row in ceili(area.y / tile.y):
		for column in ceili(area.x / tile.x):
			var at := Vector2(column, row) * tile
			var part := tile.min(area - at)
			draw_texture_rect_region(art, Rect2(from + at, part), Rect2(Vector2.ZERO, part / 2.0))


func _refresh() -> void:
	if _collision:
		(_collision.shape as RectangleShape2D).size = size
		_collision.position = size / 2.0
		_collision.one_way_collision = one_way
	queue_redraw()
