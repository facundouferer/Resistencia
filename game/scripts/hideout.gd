class_name Hideout
extends Area2D
## Tall weeds. Standing still inside hides the player.

const PICTURE := preload("res://art/scenery/weeds.png")


func _enter_tree() -> void:
	add_to_group("hideouts")
	z_index = 1


## The weeds thin out around the player, who must stay visible on the screen.
func _physics_process(delta: float) -> void:
	var has_player := get_overlapping_bodies().any(func(body: Node2D) -> bool: return body is Player)
	modulate.a = move_toward(modulate.a, 0.55 if has_player else 1.0, delta * 4.0)


func _draw() -> void:
	CharacterArt.picture(self, PICTURE, Vector2(0, 40))
