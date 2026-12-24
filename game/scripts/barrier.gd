@tool
class_name Barrier
extends Block
## Blocks the way until it is hit while carrying the right tool.

@export var tool_needed := Backpack.Item.MACHETE


func _ready() -> void:
	super()
	if not Engine.is_editor_hint() and GameState.is_taken(self):
		queue_free()


func open() -> void:
	Sound.play("break")
	GameState.take(self)
	for height in [450, 700, 930]:
		Burst.spawn(self, position + Vector2(size.x / 2.0, height), 2.0)
	queue_free()


func _draw() -> void:
	if art:
		_draw_tiles(Vector2((size.x - art.get_size().x * 2.0) / 2.0, 0), Vector2(art.get_size().x * 2.0, size.y))
