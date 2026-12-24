class_name Son
extends Interactable
## The protagonist's child. Reaching him ends the story.


func interact(player: Player) -> void:
	if get_tree().get_first_node_in_group("ignacio"):
		player.noticed.emit("Ignacio sigue en pie")
		return
	player.reunited.emit()


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	CharacterArt.draw_son(self, GameState.data.look, Vector2(0, 23), CharacterArt.loop(Clips.IDLE, 3.6), -1.0)
