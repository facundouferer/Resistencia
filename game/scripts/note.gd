class_name Note
extends Interactable
## Diary page, sign or recording that tells what happened to the city.

const PICTURE := preload("res://art/scenery/note.png")

@export_multiline var text := ""


func interact(player: Player) -> void:
	Sound.play("note")
	player.noticed.emit(text)


func _draw() -> void:
	CharacterArt.picture(self, PICTURE, Vector2(0, 25))
