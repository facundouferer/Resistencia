class_name Clue
extends Interactable
## Something to examine once. It reports an event to the missions.

@export_multiline var text := ""
@export var event := "track"
@export var picture: Texture2D
## Distance from the origin down to the floor.
@export var floor_offset := 25.0
## Cannot be used while guards are alarmed.
@export var needs_calm := false


func _ready() -> void:
	if GameState.is_taken(self):
		queue_free()


func interact(player: Player) -> void:
	if needs_calm and Guard.is_alarm_on(get_tree()):
		player.noticed.emit("No con la alarma sonando. Escondete hasta que se calmen")
		return
	GameState.take(self)
	Sound.play("note")
	player.noticed.emit(text)
	Missions.report(event)
	queue_free()


func _draw() -> void:
	CharacterArt.picture(self, picture, Vector2(0, floor_offset))
