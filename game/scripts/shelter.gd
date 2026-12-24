class_name Shelter
extends Interactable
## Place where the player can sleep, which also saves the game.

const PICTURE := preload("res://art/scenery/shelter.png")


func interact(player: Player) -> void:
	if player.survival.can_sleep():
		player.sleep_requested.emit()
	else:
		player.noticed.emit("Todavía no hace falta dormir")


func _draw() -> void:
	CharacterArt.picture(self, PICTURE, Vector2(0, 67))
