class_name Captive
extends Interactable
## Child held by the Lapachos. Can only be freed, never fought.

const SHEET := preload("res://art/characters/child.png")


## Mission this child belongs to. Failing it means the child was moved away.
@export var mission := ""


func _ready() -> void:
	if GameState.is_taken(self) or _was_moved():
		queue_free()
		return
	Missions.changed.connect(func() -> void:
		if _was_moved():
			queue_free())


func _was_moved() -> bool:
	return mission != "" and Missions.status(mission) == Missions.FAILED


func interact(player: Player) -> void:
	GameState.take(self)
	Sound.play("freed", 0.0)
	GameState.data.freed = int(GameState.data.freed) + 1
	player.noticed.emit("Un chico libre. Total: %d" % GameState.data.freed)
	if mission:
		Missions.report("freed:plaza")
	queue_free()


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	CharacterArt.sprite(self, SHEET, Vector2(0, 23), CharacterArt.loop(Clips.CHILD_TIED, 2.2))
