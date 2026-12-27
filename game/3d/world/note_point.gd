class_name NotePoint
extends UsePoint
## Text to read. With an `event` it is a clue: it tells the missions and then disappears.

@export_multiline var text := ""
@export var event := ""
@export_enum("paper", "footprints", "toy") var look := "paper"


func use(hero: Hero) -> void:
	Sound.play("note")
	hero.noticed.emit(text)
	if event:
		hero.person.play(&"pick", 0.6)
		GameState.mark(id)
		Missions.report(event)
		queue_free()


func _build() -> void:
	match look:
		"paper":
			Shapes.tube(self, 0.04, 0.04, 1.2, Vector3(0, 0.6, 0), Color("4c3b30"), 5)
			Shapes.box(self, Vector3(0.6, 0.75, 0.04), Vector3(0, 1.25, 0.05), Color("d8d0b8")).rotation.x = -0.25
		"footprints":
			for i in 7:
				var is_child := i % 3 == 2
				var foot := Shapes.box(self, Vector3(0.13, 0.015, 0.32) * (0.55 if is_child else 1.0), Vector3(-0.9 + i * 0.32, 0.012, 0.22 * (1 if i % 2 else -1)), Color("17130f"))
				foot.rotation.y = -PI / 2.0 + sin(i * 2.0) * 0.2
		"toy":
			var fur := Color("b5743f")
			Shapes.ball(self, Vector3(0.24, 0.26, 0.2), Vector3(0, 0.13, 0), fur)
			Shapes.ball(self, Vector3(0.2, 0.19, 0.18), Vector3(0, 0.33, 0), fur)
			for side: float in [-1.0, 1.0]:
				Shapes.ball(self, Vector3(0.08, 0.08, 0.05), Vector3(side * 0.08, 0.42, 0), fur, 6)
	_show_mark(1.95 if look == "paper" else 0.9)
