@tool
class_name Prop
extends Fadeable
## Simple provisional objects that dress the districts.

@export_enum("statue", "column", "bench", "crates", "tent", "fire", "banner", "booth", "container", "antenna", "tank", "stall") var kind := "crates"
@export var color := Color(0.62, 0.6, 0.58)


func _ready() -> void:
	super()
	match kind:
		"statue":
			_solid(Vector3(1.5, 1.0, 1.5), Vector3(0, 0.5, 0), Color("77727a"))
			_solid(Vector3(0.9, 2.6, 0.7), Vector3(0, 2.3, 0), color, false)
			var turn := absf(position.x * 1.7 + position.z)
			for i in 5:
				var part := Shapes.ball(self, Vector3(0.75 - i * 0.1, 0.75, 0.5 - i * 0.04), Vector3(sin(turn + i * 1.1) * 0.22, 1.35 + i * 0.5, cos(turn + i * 1.4) * 0.14), color, 9)
				part.rotation = Vector3(0.3 * sin(turn + i), turn + i * 0.7, 0.5 * cos(turn + i * 0.8))
		"column":
			_solid(Vector3(0.7, 3.4, 0.7), Vector3(0, 1.7, 0), color)
			Shapes.box(self, Vector3(1.0, 0.25, 1.0), Vector3(0, 0.12, 0), color.darkened(0.15))
			Shapes.box(self, Vector3(1.0, 0.25, 1.0), Vector3(0, 3.4, 0), color.lightened(0.1))
		"bench":
			_solid(Vector3(1.9, 0.55, 0.6), Vector3(0, 0.28, 0), Color("6b5540"))
			Shapes.box(self, Vector3(1.9, 0.45, 0.1), Vector3(0, 0.8, -0.28), Color("7a6248"))
		"crates":
			_solid(Vector3(1.0, 0.9, 1.0), Vector3(-0.4, 0.45, 0), Color("6b5540"))
			_solid(Vector3(0.9, 0.7, 0.9), Vector3(0.65, 0.35, 0.2), Color("7a6248"))
			Shapes.box(self, Vector3(0.75, 0.6, 0.75), Vector3(-0.3, 1.2, 0.05), Color("5b4636")).rotation.y = 0.4
		"tent":
			for side: float in [-1.0, 1.0]:
				Shapes.box(self, Vector3(2.5, 0.08, 4.0), Vector3(side * 0.95, 1.0, 0), color).rotation.z = -side * 0.86
			Shapes.box(self, Vector3(2.4, 1.4, 0.08), Vector3(0, 0.7, -1.9), color.darkened(0.3))
			Shapes.collider(self, Vector3(3.2, 1.9, 4.0), Vector3(0, 0.95, 0))
		"fire":
			for i in 4:
				Shapes.tube(self, 0.08, 0.06, 0.9, Vector3(0, 0.12, 0), Color("3a2a20"), 6).rotation = Vector3(PI / 2.0, i * 0.8, 0)
			for i in 5:
				Shapes.ball(self, Vector3(0.24, 0.6 - i * 0.06, 0.24), Vector3(sin(i * 2.4) * 0.17, 0.38, cos(i * 2.4) * 0.17), Color("ff8a3a"), 6).material_override = Shapes.material(Color("ff8a3a"), 2.6)
			_solid(Vector3(0.8, 0.8, 0.8), Vector3(0, 0.4, 0), Color("ff8a3a"), false)
		"banner":
			_solid(Vector3(0.12, 3.4, 0.12), Vector3(0, 1.7, 0), Color("4c3b30"))
			Shapes.box(self, Vector3(0.9, 1.5, 0.04), Vector3(0.5, 2.5, 0), Color("b04a78"))
			for i in 5:
				Shapes.ball(self, Vector3(0.2, 0.2, 0.05), Vector3(0.5 + sin(i * TAU / 5.0) * 0.17, 2.6 + cos(i * TAU / 5.0) * 0.17, 0.04), Color("f0a9c6"), 6)
		"booth":
			Shapes.wall(Shapes.box(self, Vector3(2.4, 2.4, 2.4), Vector3(0, 1.2, 0), color), color)
			Shapes.box(self, Vector3(2.9, 0.2, 2.9), Vector3(0, 2.5, 0), Color("a8433c"))
			Shapes.box(self, Vector3(1.6, 0.9, 0.06), Vector3(0, 1.6, 1.2), Color("ffcf7a"), 1.0)
			Shapes.collider(self, Vector3(2.4, 2.6, 2.4), Vector3(0, 1.3, 0))
		"container":
			Shapes.wall(Shapes.box(self, Vector3(6.0, 2.6, 2.5), Vector3(0, 1.3, 0), color), color)
			for i in 9:
				Shapes.box(self, Vector3(0.12, 2.3, 0.08), Vector3(-2.7 + i * 0.67, 1.3, 1.27), color.darkened(0.25))
			Shapes.collider(self, Vector3(6.0, 2.6, 2.5), Vector3(0, 1.3, 0))
		"antenna":
			_solid(Vector3(0.16, 6.0, 0.16), Vector3(0, 3.0, 0), Color("7b858e"))
			for i in 5:
				Shapes.box(self, Vector3(1.4 - i * 0.2, 0.05, 0.05), Vector3(0, 3.6 + i * 0.5, 0), Color("9aa4ad"))
		"tank":
			_solid(Vector3(1.8, 0.6, 1.8), Vector3(0, 0.3, 0), Color("5b5f66"))
			Shapes.tube(self, 1.0, 0.9, 1.6, Vector3(0, 1.4, 0), color, 12)
			_solid(Vector3(1.8, 1.8, 1.8), Vector3(0, 1.4, 0), color, false)
		"stall":
			_solid(Vector3(2.2, 0.9, 0.8), Vector3(0, 0.45, 0), Color("6b5540"))
			for x: float in [-1.1, 1.1]:
				Shapes.tube(self, 0.05, 0.05, 2.3, Vector3(x, 1.15, -0.5), Color("4c3b30"), 6)
			Shapes.box(self, Vector3(2.6, 0.06, 1.7), Vector3(0, 2.3, -0.1), color).rotation.x = 0.18


func _solid(size: Vector3, at: Vector3, tint: Color, is_drawn := true) -> void:
	if is_drawn:
		Shapes.box(self, size, at, tint)
	Shapes.collider(self, size, at)
