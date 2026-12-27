class_name Survivor
extends Interactable
## Someone who talks, gives missions and remembers what you did.

const SHEETS := {
	"rosa": preload("res://art/characters/rosa.png"),
	"tito": preload("res://art/characters/tito.png"),
	"benja": preload("res://art/characters/child.png"),
}

@export_enum("rosa", "tito", "benja") var id := "rosa"


func _ready() -> void:
	prompt = "Hablar con " + Conversations.NAMES[id]


func interact(player: Player) -> void:
	var talk := Conversations.find(id)
	player.talk_requested.emit(talk.lines, _finish.bind(talk))


func _finish(talk: Dictionary) -> void:
	Missions.report("talk:" + id, talk.when.keys())
	for mission: String in talk.get("start", []):
		Missions.start(mission)


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	var player := get_tree().get_first_node_in_group("player") as Node2D
	var facing := -1.0 if player and player.global_position.x < global_position.x else 1.0
	CharacterArt.sprite(self, SHEETS[id], Vector2(0, 36), CharacterArt.loop(Clips.IDLE, 3.6), facing)
	if Conversations.find(id).get("news", false):
		var y := (-54.0 if id == "benja" else -88.0) + roundf(sin(Time.get_ticks_msec() / 220.0) * 2.0) * 2.0
		draw_rect(Rect2(-6, y - 2, 12, 28), Color(0.09, 0.07, 0.11))
		draw_rect(Rect2(-4, y, 8, 14), Color(1.0, 0.82, 0.3))
		draw_rect(Rect2(-4, y + 18, 8, 6), Color(1.0, 0.82, 0.3))
