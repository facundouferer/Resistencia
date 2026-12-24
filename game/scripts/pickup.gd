class_name Pickup
extends Area2D
## Item lying in the level. Goes to the backpack on touch.

const SHEET := preload("res://art/scenery/items.png")

@export var item := Backpack.Item.FOOD
@export var amount := 1


func _ready() -> void:
	if GameState.is_taken(self):
		queue_free()
		return
	body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node2D) -> void:
	if body is Player:
		(body as Player).collect(item, amount)
		GameState.take(self)
		Missions.report("item:%d" % item)
		queue_free()


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	var bob := roundf(sin(Time.get_ticks_msec() / 250.0) * 2.0) * 2.0
	draw_texture_rect_region(SHEET, Rect2(-24, -28 + bob, 48, 56), Rect2(item * 24, 0, 24, 28))
