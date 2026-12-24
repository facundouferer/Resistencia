@tool
extends Node2D
## One background layer. The picture is as wide as Parallax2D's repeat size.

@export var picture: Texture2D
@export var base_y := 640.0


func _draw() -> void:
	if picture:
		var size := picture.get_size() * 2.0
		draw_texture_rect(picture, Rect2(Vector2(0, base_y - size.y), size), false)
