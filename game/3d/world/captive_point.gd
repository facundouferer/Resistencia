class_name CaptivePoint
extends UsePoint
## Child held by the Lapachos. Can only be freed, never fought.

@export var look := "Female_Child_01"
@export var clothes := Color("6d4a5e")


func use(hero: Hero) -> void:
	GameState.mark(id)
	GameState.data.freed = int(GameState.data.freed) + 1
	Sound.play("freed", 0.0)
	hero.person.play(&"pick", 0.6)
	hero.noticed.emit("Un chico libre. Total: %d" % GameState.data.freed)
	queue_free()


func _build() -> void:
	var child := Person.new()
	add_child(child)
	child.dress(look, {"clothes": clothes}, 0.6)
	child.set_pose(&"tied")
	child.advance(0.0, 1.0)
	_show_mark(1.6)
