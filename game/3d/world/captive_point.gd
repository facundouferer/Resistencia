class_name CaptivePoint
extends UsePoint
## Child held by the Lapachos. Can only be freed, never fought.


func use(hero: Hero) -> void:
	GameState.mark(id)
	GameState.data.freed = int(GameState.data.freed) + 1
	Sound.play("freed", 0.0)
	hero.person.play(&"pick", 0.6)
	hero.noticed.emit("Un chico libre. Total: %d" % GameState.data.freed)
	queue_free()


func _build() -> void:
	var child := Person.new()
	child.tallness = 0.68
	add_child(child)
	child.dress(Color("bd7a4a"), Color("4a332a"), Color("c9b04a"))
	child.set_pose(&"tied")
	child.advance(0.0, 1.0)
	_show_mark(1.6)
