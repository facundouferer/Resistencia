class_name Burst
extends Node2D
## Short explosion used for hits, defeats and broken barriers.

const SHEET := preload("res://art/scenery/burst.png")
const FRAMES := 6
const SECONDS := 0.36

var _age := 0.0


static func spawn(near: Node2D, at: Vector2, zoom := 1.0) -> void:
	var burst := Burst.new()
	burst.position = at
	burst.scale = Vector2.ONE * CharacterArt.PIXEL * zoom
	burst.z_index = 5
	near.get_parent().add_child.call_deferred(burst)


func _process(delta: float) -> void:
	_age += delta
	if _age >= SECONDS:
		queue_free()
	queue_redraw()


func _draw() -> void:
	var frame := mini(int(_age / SECONDS * FRAMES), FRAMES - 1)
	draw_texture_rect_region(SHEET, Rect2(-24, -24, 48, 48), Rect2(frame * 48, 0, 48, 48))
