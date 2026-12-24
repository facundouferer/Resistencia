class_name ZoneExit
extends Interactable
## Leads to another zone: on touch at the edges, with the interact button at doors.

const PICTURE := preload("res://art/scenery/door.png")

signal used(target: String, entry: String)

@export_file("*.tscn") var target := ""
## Name of the marker where the player appears in the target zone.
@export var entry := ""
@export var is_door := false
## Mission that has to be done first, and what to say until then.
@export var needs_mission := ""
@export var locked_text := ""


func _ready() -> void:
	if not is_door:
		remove_from_group("interactables")
		body_entered.connect(func(body: Node2D) -> void: _use(body as Player))


func interact(player: Player) -> void:
	Sound.play("door")
	_use(player)


func _use(player: Player) -> void:
	if needs_mission and Missions.status(needs_mission) != Missions.DONE:
		player.noticed.emit(locked_text)
		return
	used.emit(target, entry)


func _draw() -> void:
	if is_door:
		CharacterArt.picture(self, PICTURE, Vector2(0, 67))
