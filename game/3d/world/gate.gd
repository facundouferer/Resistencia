@tool
class_name Gate
extends Fadeable
## Closed way whose rules come from a GateData. Once open it stays open. The passage runs along local Z.

const LAYER := 1 << 4

signal opened

@export var data: GateData
@export var width := 3.0
@export var height := 3.0

var is_open := false
var reach := 1.7
## Set by the district, so the same name can exist in two of them.
var id := ""


func _ready() -> void:
	super()
	collision_layer = LAYER | BLOCKS_VIEW
	_draw_look()
	if Engine.is_editor_hint():
		return
	Shapes.collider(self, Vector3(width, height, 0.6), Vector3(0, height / 2.0, 0))
	add_to_group("gates")
	if data.look != "vines":
		add_to_group("usables")


## Same shape as a UsePoint, so the hero can use it.
var prompt: String:
	get:
		return data.prompt


func gap_to(point: Vector3) -> float:
	var local := to_local(point)
	return Vector2(maxf(absf(local.x) - width / 2.0, 0.0), local.z).length() if not is_open else INF


func use(hero: Hero) -> void:
	var is_behind := to_local(hero.global_position).z < 0.0
	var has_tool := data.tool < 0 or hero.backpack.has(data.tool)
	var has_mission := data.mission == "" or Missions.status(data.mission) == Missions.DONE
	if not has_tool or not has_mission or (data.only_from_behind and not is_behind):
		hero.noticed.emit(data.closed_text)
		return
	if data.sealed:
		hero.noticed.emit(data.sealed_text)
		return
	Sound.play("break" if data.look == "vines" else "door")
	Impact.burst(self, Vector3(0, 1.2, 0), Color("4b8a45") if data.look == "vines" else Color("9a8f80"), 26)
	open()
	GameState.mark(id)
	opened.emit()


func open() -> void:
	is_open = true
	set_deferred("collision_layer", 0)
	remove_from_group("usables")
	for piece in find_children("*", "GeometryInstance3D", true, false):
		if not piece is CPUParticles3D:
			(piece as GeometryInstance3D).visible = false


func _draw_look() -> void:
	match data.look if data else "vines":
		"vines":
			for i in int(width * 5.0):
				var x := (i + 0.5) / 5.0 - width / 2.0
				var tall := height * (0.75 + 0.25 * sin(i * 2.3))
				var stem := Shapes.tube(self, 0.07, 0.05, tall, Vector3(x, tall / 2.0, sin(i * 1.7) * 0.22), Color("35532f"), 5)
				stem.rotation = Vector3(sin(i * 3.1) * 0.12, 0, sin(i * 1.9) * 0.2)
				for j in 3:
					var leaf := Shapes.box(self, Vector3(0.34, 0.05, 0.24), Vector3(x + sin(i + j) * 0.15, tall * (0.25 + 0.3 * j), 0.2 * cos(i * 2.0 + j)), Foliage.GREENS[(i + j) % 4])
					leaf.rotation = Vector3(0.8 * sin(i + j * 2.0), i + j, 0.5)
		"shutter":
			for i in int(height / 0.25):
				Shapes.box(self, Vector3(width, 0.21, 0.1), Vector3(0, 0.13 + i * 0.25, 0), Color("6d7780") if i % 2 else Color("7b858e"))
		"boom":
			for x: float in [-width / 2.0, width / 2.0]:
				Shapes.box(self, Vector3(0.4, 1.3, 0.5), Vector3(x, 0.65, 0), Color("6d7780"))
			for i in int(width / 0.8):
				Shapes.box(self, Vector3(0.8, 0.16, 0.12), Vector3((i + 0.5) * 0.8 - width / 2.0, 1.05, 0), Color("b8433a") if i % 2 else Color("d8d2c4"))
		"barricade":
			for i in int(width / 1.1):
				var x := (i + 0.5) * 1.1 - width / 2.0
				var plank := Shapes.box(self, Vector3(0.9, height * (0.8 + 0.2 * sin(i * 2.1)), 0.18), Vector3(x, height * 0.45, 0), Color("5b4636").lightened(0.06 * (i % 3)))
				plank.rotation.z = sin(i * 1.7) * 0.12
			for y: float in [0.8, 1.8]:
				Shapes.box(self, Vector3(width, 0.2, 0.12), Vector3(0, y, 0.16), Color("6b5540"))
