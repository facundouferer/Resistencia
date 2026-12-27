class_name ShelterPoint
extends UsePoint
## Bed where the hero sleeps, which also saves the game.


func use(hero: Hero) -> void:
	if hero.survival.can_sleep():
		hero.sleep_requested.emit()
	else:
		hero.noticed.emit("Todavía no hace falta dormir")


func _build() -> void:
	add_to_group("shelters")
	Shapes.box(self, Vector3(1.1, 0.22, 2.0), Vector3(-0.6, 0.12, -0.9), Color("8b5f52"))
	Shapes.box(self, Vector3(1.0, 0.1, 1.3), Vector3(-0.6, 0.28, -0.6), Color("4f6f91"))
	Shapes.box(self, Vector3(0.7, 0.14, 0.4), Vector3(-0.6, 0.3, -1.6), Color("cfc7b4"))
	Shapes.box(self, Vector3(0.75, 0.18, 1.4), Vector3(0.6, 0.1, -1.1), Color("6b7a4f"))
	_show_mark(1.3)
