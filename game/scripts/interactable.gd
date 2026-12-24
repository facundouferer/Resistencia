class_name Interactable
extends Area2D
## Something the player can use with the interact button while touching it.

@export var prompt := "Usar"


func _enter_tree() -> void:
	add_to_group("interactables")


func interact(_player: Player) -> void:
	pass
