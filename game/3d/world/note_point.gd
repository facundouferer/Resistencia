class_name NotePoint
extends UsePoint
## Text to read. With an `event` it is a clue: it tells the missions and then disappears.

@export_multiline var text := ""
@export var event := ""
## Cannot be used while the guards are alarmed.
@export var needs_calm := false
@export_enum("paper", "footprints", "toy", "map") var look := "paper"


func use(hero: Hero) -> void:
	if needs_calm and Guard3D.is_alarm_on(get_tree()):
		hero.noticed.emit("No con la alarma sonando. Escondete hasta que se calmen")
		return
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
		"map":
			Shapes.box(self, Vector3(1.5, 0.08, 0.9), Vector3(0, 0.85, -0.2), Color("6b5540"))
			for x: float in [-0.65, 0.65]:
				Shapes.box(self, Vector3(0.1, 0.85, 0.7), Vector3(x, 0.42, -0.2), Color("4c3b30"))
			Shapes.box(self, Vector3(0.8, 0.02, 0.55), Vector3(0, 0.9, -0.2), Color("e3d6b0"))
		"toy":
			var fur := Color("b5743f")
			Shapes.ball(self, Vector3(0.24, 0.26, 0.2), Vector3(0, 0.13, 0), fur)
			Shapes.ball(self, Vector3(0.2, 0.19, 0.18), Vector3(0, 0.33, 0), fur)
			for side: float in [-1.0, 1.0]:
				Shapes.ball(self, Vector3(0.08, 0.08, 0.05), Vector3(side * 0.08, 0.42, 0), fur, 6)
	_show_mark({"paper": 1.95, "map": 1.4}.get(look, 0.9))
