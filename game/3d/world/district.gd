class_name District
extends Node3D
## A part of the city: its ground, its people and its things. The City joins them all.

## Short name used by the save file: "street/Machete".
@export var id := "street"
@export var title := ""
@export var music := "city"
## Ground it covers, in metres from its origin: x and z.
@export var area := Rect2(-8, -20, 108, 40)


func _enter_tree() -> void:
	add_to_group("districts")
	for child in get_children():
		if not "id" in child:
			continue
		child.id = "%s/%s" % [id, child.name]
		if not GameState.is_marked(child.id):
			continue
		if child is Gate:
			child.ready.connect((child as Gate).open)
		else:
			remove_child(child)
			child.queue_free()


## The same area, in the map of the city.
func ground() -> Rect2:
	return Rect2(area.position + Vector2(global_position.x, global_position.z), area.size)


## Where the hero appears when coming back to this part.
func entrance() -> Vector3:
	return ($Start as Marker3D).global_position


## Far parts are neither drawn nor moved, which keeps the game fast. Their walls stay.
func wake(is_near: bool) -> void:
	if visible == is_near:
		return
	visible = is_near
	for child in get_children():
		if child is Raider or child is UsePoint or child is ItemDrop:
			child.process_mode = PROCESS_MODE_INHERIT if is_near else PROCESS_MODE_DISABLED
		if child is Boss3D and not is_near:
			child.return_home()
