class_name StorySet
extends Node3D
## Small places for the cutscenes, built by code. Each one has its light and its moving pieces.

const WOOD := Color("4a3a30")
const PLASTER := Color("8a8078")
const LEAVES := Color("4b8a45")
## Turn of the light inside Night, to point the sun somewhere else.
const NIGHT_TURN := Vector3(-0.95, 0.65, 0)
const SHOP := Vector3(9, 3.1, 6)
const DOOR := Vector2(2.6, 2.5)
## Height of the mattresses.
const BED := 0.16
const BLANKET := -2.7

var night := Night.new()
## Inside the light of the sky is weaker.
var shade := 1.0

# Shop
var shutter: Node3D
var blankets: Array[Node3D] = []
var door_light: SpotLight3D
var window: MeshInstance3D
var street_lamp: Lamp
# Flooded street
var water: Node3D
var jungle: Array[Node3D] = []
var floating: Array[Node3D] = []
# Toll
var keys: Node3D


func _init() -> void:
	add_child(night)


func build(place: String) -> void:
	call("_build_" + place)
	Quality.apply(night, get_viewport())


## Points the sun, or the moon. `pitch` is its height and `yaw` where it shines to.
func aim_sun(pitch: float, yaw: float) -> void:
	night.basis = Basis.from_euler(Vector3(pitch, yaw, 0)) * Basis.from_euler(NIGHT_TURN).inverse()


func show_daylight(day: float) -> void:
	night.show_daylight(day)
	night.environment.ambient_light_energy *= shade


# Clothes shop. The street is towards +X and the beds are at the other end.


func _build_shop() -> void:
	shade = 0.85
	Shapes.box(self, Vector3(SHOP.x, 0.1, SHOP.z), Vector3(0, -0.05, 0), WOOD)
	for i in 12:
		Shapes.box(self, Vector3(SHOP.x, 0.004, 0.02), Vector3(0, 0.001, i * 0.5 - 2.75), WOOD.darkened(0.45))
	_wall(Vector3(SHOP.x, 0.2, SHOP.z), Vector3(0, SHOP.y + 0.1, 0))
	_wall(Vector3(0.2, SHOP.y, SHOP.z), Vector3(-SHOP.x / 2.0, SHOP.y / 2.0, 0))
	_wall(Vector3(SHOP.x, SHOP.y, 0.2), Vector3(0, SHOP.y / 2.0, SHOP.z / 2.0 + 0.1))
	_build_window_wall()
	_build_door()
	_build_beds()
	for x: float in [0.9, 3.0]:
		_rack(Vector3(x, 0, -2.45))
	_shelf(Vector3(-4.2, 0, -2.1))
	_build_outside()


func _wall(size: Vector3, at: Vector3) -> MeshInstance3D:
	return Shapes.wall(Shapes.box(self, size, at, PLASTER), PLASTER)


## Back wall, with a high window over the beds.
func _build_window_wall() -> void:
	var back := -SHOP.z / 2.0 - 0.1
	var hole := Rect2(-2.7, 1.55, 1.9, 1.05)
	var left := hole.position.x + SHOP.x / 2.0
	var right := SHOP.x / 2.0 - hole.end.x
	_wall(Vector3(left, SHOP.y, 0.2), Vector3(-SHOP.x / 2.0 + left / 2.0, SHOP.y / 2.0, back))
	_wall(Vector3(right, SHOP.y, 0.2), Vector3(SHOP.x / 2.0 - right / 2.0, SHOP.y / 2.0, back))
	_wall(Vector3(hole.size.x, hole.position.y, 0.2), Vector3(hole.get_center().x, hole.position.y / 2.0, back))
	_wall(Vector3(hole.size.x, SHOP.y - hole.end.y, 0.2), Vector3(hole.get_center().x, (SHOP.y + hole.end.y) / 2.0, back))
	for i in 4:
		Shapes.box(self, Vector3(0.05, hole.size.y, 0.05), Vector3(hole.position.x + (i + 0.5) * hole.size.x / 4.0, hole.get_center().y, back), Color("2b2624"))
	Shapes.box(self, Vector3(hole.size.x, 0.05, 0.05), Vector3(hole.get_center().x, hole.get_center().y, back), Color("2b2624"))
	# The sky seen through the glass.
	window = Shapes.box(self, Vector3(6, 4, 0.05), Vector3(hole.get_center().x, 2.4, back - 2.5), Color.WHITE)
	window.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	window.material_override = StandardMaterial3D.new()
	(window.material_override as StandardMaterial3D).shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED


func _build_door() -> void:
	var front := SHOP.x / 2.0
	var side := (SHOP.z - DOOR.x) / 2.0
	for way: float in [-1.0, 1.0]:
		_wall(Vector3(0.2, SHOP.y, side), Vector3(front, SHOP.y / 2.0, way * (DOOR.x + side) / 2.0))
	_wall(Vector3(0.2, SHOP.y - DOOR.y, DOOR.x), Vector3(front, (SHOP.y + DOOR.y) / 2.0, 0))
	shutter = Node3D.new()
	shutter.position = Vector3(front - 0.1, 0, 0)
	add_child(shutter)
	for i in 10:
		Shapes.box(shutter, Vector3(0.04, 0.22, DOOR.x), Vector3(0, 0.125 + i * 0.25, 0), Color("6d7780") if i % 2 else Color("7b858e"))
		Shapes.box(shutter, Vector3(0.02, 0.05, DOOR.x), Vector3(0, i * 0.25, 0), Color("4a5158"))
	door_light = SpotLight3D.new()
	door_light.light_color = Color("ffe6bd")
	door_light.light_energy = 0.0
	door_light.spot_range = 16.0
	door_light.spot_angle = 26.0
	door_light.shadow_enabled = true
	add_child(door_light)
	door_light.look_at_from_position(Vector3(9.5, 4.2, 1.6), Vector3(0, 0.3, 0))


## Two mattresses side by side, with the pillows away from the street.
func _build_beds() -> void:
	for i in 2:
		var z := -0.42 + i * 0.86
		Shapes.box(self, Vector3(2.15, BED, 0.82), Vector3(-3.15, BED / 2.0, z), Color("a39a88") if i else Color("8d93a0"))
		Shapes.ball(self, Vector3(0.42, 0.16, 0.6), Vector3(-3.78 + i * 0.16, BED + 0.02, z), Color("c9c2b2"), 16)
		var blanket := Node3D.new()
		blanket.position = Vector3(BLANKET + i * 0.1, BED - 0.02, z)
		add_child(blanket)
		Shapes.add(blanket, _cloth(Vector2(1.55 - i * 0.25, 1.06), 0.31 - i * 0.05), Vector3.ZERO, Color("6b4a4e") if i == 0 else Color("4f6b6a"))
		blankets.append(blanket)
	Shapes.box(self, Vector3(0.34, 0.42, 0.26), Vector3(-3.7, 0.21, -1.35), Color("4d5a3c"))
	Shapes.tube(self, 0.05, 0.05, 0.24, Vector3(-3.3, 0.12, -1.25), Color("4f9fe0"), 10)


## Blanket with a body under it: high in the middle, with wrinkles, hanging at the edges.
func _cloth(size: Vector2, height: float) -> ArrayMesh:
	var plane := PlaneMesh.new()
	plane.size = size
	plane.subdivide_width = 40
	plane.subdivide_depth = 28
	var tool := SurfaceTool.new()
	tool.create_from(plane, 0)
	var arrays := tool.commit_to_arrays()
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	for i in points.size():
		var at := points[i]
		var side := absf(at.z) / size.y * 2.0
		var end := absf(at.x) / size.x * 2.0
		var body := height * exp(-pow(side * 1.45, 4.0)) * (1.0 - pow(end, 8.0))
		var folds := 0.012 * sin(at.x * 17.0 + at.z * 9.0) + 0.009 * sin(at.z * 31.0 - at.x * 8.0)
		points[i].y = 0.03 + body + folds - 0.12 * smoothstep(0.8, 1.0, side)
	arrays[Mesh.ARRAY_VERTEX] = points
	var bent := ArrayMesh.new()
	bent.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	tool.create_from(bent, 0)
	tool.generate_normals()
	return tool.commit()


func _rack(at: Vector3) -> void:
	var metal := Color("9a9a9f")
	Shapes.box(self, Vector3(1.8, 0.04, 0.04), at + Vector3(0, 1.65, 0), metal)
	for side: float in [-0.88, 0.88]:
		Shapes.box(self, Vector3(0.04, 1.65, 0.04), at + Vector3(side, 0.82, 0), metal)
		Shapes.box(self, Vector3(0.04, 0.04, 0.6), at + Vector3(side, 0.03, 0), metal)
	for i in 12:
		var color: Color = Person.CLOTHES[(i * 3 + int(at.x)) % Person.CLOTHES.size()].darkened(0.1 * (i % 3))
		var long := 0.7 + 0.15 * (i * 5 % 4)
		var cloth := Shapes.tube(self, 0.25, 0.17, long, at + Vector3(-0.75 + i * 0.137, 1.6 - long / 2.0, 0), color, 10)
		cloth.scale = Vector3(0.2, 1, 1)
		cloth.rotation.y = 0.2 * sin(i * 2.3)


## Folded clothes against the wall.
func _shelf(at: Vector3) -> void:
	for i in 4:
		Shapes.box(self, Vector3(0.45, 0.04, 1.5), at + Vector3(0, 0.3 + i * 0.5, 0), WOOD.lightened(0.15))
		for j in 4:
			var color: Color = Person.CLOTHES[(i + j * 2) % Person.CLOTHES.size()]
			Shapes.box(self, Vector3(0.34, 0.08 + 0.05 * ((i + j) % 3), 0.28), at + Vector3(0, 0.39 + i * 0.5, -0.52 + j * 0.35), color)


func _build_outside() -> void:
	_ground(Vector3(4.6 + 10, 0, 0), Vector2(20, 40), 0.4)
	var across := _building(Vector3(13.5, 0, 0), -PI / 2.0, Vector3(16, 7, 6), Color(0.52, 0.44, 0.365))
	across.awning = true
	_plant("tree", Vector3(11, 0, -3.4), 4.0)
	_plant("bush", Vector3(6.6, 0, -2.4), 1.3)
	_plant("bush", Vector3(7.4, 0, 2.7), 1.5)
	street_lamp = Lamp.new()
	street_lamp.position = Vector3(7.5, 0, 1.0)
	street_lamp.energy = 6.0
	add_child(street_lamp)


# Street under the water


func _build_flood() -> void:
	_ground(Vector3(0, 0, -30), Vector2(40, 80), 0.6)
	water = Node3D.new()
	add_child(water)
	_river(water, Vector3(0, 0, -30), Vector2(60, 90))
	var colors := [Color(0.54, 0.46, 0.4), Color(0.43, 0.455, 0.53), Color(0.58, 0.44, 0.37), Color(0.45, 0.5, 0.435)]
	var signs := ["MODAS", "FARMACIA", "LIBRERÍA", "TELAS"]
	for i in 10:
		var side := -1.0 if i % 2 else 1.0
		@warning_ignore("integer_division")
		var row := i / 2
		var size := Vector3(9.4, 5.0 + (i * 7) % 5 * 1.6, 8)
		var house := _building(Vector3(side * 5.6, 0, -3.0 - row * 10.0), -side * PI / 2.0, size, colors[(i + row) % 4])
		house.ruined = i % 3 != 1
		house.overgrowth = 1.0
		house.sign_text = signs[i] if i < 4 else ""
		house.awning = i == 2
	_building(Vector3(1, 0, -56), 0.0, Vector3(26, 12, 8), Color(0.36, 0.39, 0.44)).ruined = true
	for i in 9:
		var side := -1.0 if i % 2 else 1.0
		var kind: String = ["palm", "tree", "bush"][i % 3]
		var at := Vector3(side * (3.1 + (i * 3) % 4 * 0.45), 0, -5.0 - i * 4.2)
		jungle.append(_plant(kind, at, [5.0, 4.4, 2.2][i % 3]))
	for i in 7:
		var plank := Node3D.new()
		plank.position = Vector3(sin(i * 2.4) * 2.8, 0, -1.5 - i * 2.1)
		plank.rotation.y = i * 1.9
		water.add_child(plank)
		Shapes.box(plank, Vector3(1.0 + 0.2 * (i % 3), 0.07, 0.24), Vector3.ZERO, WOOD.lightened(0.1))
		floating.append(plank)
	_rain(Vector3(0, 9, -7), Vector3(9, 1, 12))


func _rain(at: Vector3, area: Vector3) -> void:
	var rain := CPUParticles3D.new()
	var drop := BoxMesh.new()
	drop.size = Vector3(0.012, 0.5, 0.012)
	var look := StandardMaterial3D.new()
	look.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	look.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	look.albedo_color = Color(0.72, 0.8, 0.9, 0.35)
	drop.material = look
	rain.mesh = drop
	rain.amount = 1600
	rain.lifetime = 0.75
	rain.preprocess = 1.0
	rain.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	rain.emission_box_extents = area
	rain.direction = Vector3(-0.08, -1, 0)
	rain.spread = 1.0
	rain.initial_velocity_min = 13.0
	rain.initial_velocity_max = 16.0
	rain.gravity = Vector3.ZERO
	rain.position = at
	add_child(rain)


# Toll of the river


func _build_toll() -> void:
	aim_sun(-0.7, 0.5)
	_ground(Vector3(-4, 0, 0), Vector2(22, 90), 0.42)
	_river(self, Vector3(37, -0.5, 0), Vector2(60, 90))
	# Booth with its light.
	Shapes.wall(Shapes.box(self, Vector3(1.7, 1.1, 1.7), Vector3(2.9, 0.55, -3.1), Color("7d6a52")), Color("7d6a52"))
	for x: float in [-0.8, 0.8]:
		for z: float in [-0.8, 0.8]:
			Shapes.box(self, Vector3(0.1, 1.2, 0.1), Vector3(2.9 + x, 1.7, -3.1 + z), Color("5b4636"))
	Shapes.box(self, Vector3(2.2, 0.14, 2.2), Vector3(2.9, 2.35, -3.1), Color("5a2540"))
	_light(Vector3(2.9, 2.0, -3.1), Color("ffb45e"), 5.0, 9.0, false)
	# The barrier crosses the road.
	Shapes.box(self, Vector3(0.3, 1.15, 0.3), Vector3(2.9, 0.57, -1.9), Color("3a3d42"))
	for i in 11:
		Shapes.box(self, Vector3(0.1, 0.14, 0.5), Vector3(2.9, 1.05, -1.6 + i * 0.5), Color("b23a34") if i % 2 else Color("d8d2c4"))
	Shapes.box(self, Vector3(0.14, 1.0, 0.14), Vector3(2.9, 0.5, 4.0), Color("3a3d42"))
	# Bank and jungle.
	for i in 6:
		_plant("bush", Vector3(5.6 + sin(i * 2.0) * 0.6, 0, -7.5 + i * 3.2), 1.0 + 0.25 * (i % 3))
	_plant("palm", Vector3(5.2, 0, -5.2), 5.0)
	_plant("tree", Vector3(1.0, 0, -6.4), 4.6)
	_plant("tree", Vector3(-4.0, 0, -6.2), 5.0)
	_plant("bush", Vector3(-1.6, 0, -4.8), 1.6)
	_far_shore(Vector3(62, -0.5, 0), PI / 2.0)
	_light(Vector3(-0.6, 2.7, 2.6), Color("ffcf94"), 2.6, 7.0, true)
	keys = Node3D.new()
	add_child(keys)
	var ring := TorusMesh.new()
	ring.inner_radius = 0.045
	ring.outer_radius = 0.055
	Shapes.add(keys, ring, Vector3.ZERO, Color("d9b45a"), 0.25)
	for i in 4:
		var key := Node3D.new()
		key.rotation.y = 0.9 + i * 0.55
		keys.add_child(key)
		Shapes.box(key, Vector3(0.02, 0.012, 0.11), Vector3(0, 0, 0.11), Color("d9b45a"), 0.25)
		Shapes.box(key, Vector3(0.045, 0.012, 0.03), Vector3(0.015, 0, 0.15), Color("d9b45a"), 0.25)


# The other bank


func _build_far_bank() -> void:
	aim_sun(-0.42, 2.75)
	var mud := Color("5a4a3e")
	Shapes.ball(self, Vector3(70, 1.6, 26), Vector3(0, -0.8, 7.0), mud, 64)
	_river(self, Vector3(0, -0.32, -30), Vector2(140, 66))
	# Two men walked side by side, with the child between them.
	for i in 14:
		var side := -1.0 if i % 2 else 1.0
		for man: float in [-1.0, 1.0]:
			_footprint(Vector3(man * 0.5 + side * 0.13, 0, 4.4 - i * 0.55 + man * 0.12), 1.0, 0.12 * sin(i * 2.7 + man))
	_footprint(Vector3(0.0, 0, 0.3), 0.6, 0.1)
	_light(Vector3(-1.6, 1.0, -1.6), Color("9db8ff"), 1.6, 6.0, true)
	_far_shore(Vector3(0, -0.4, -58), 0.0)
	_plant("palm", Vector3(-7.5, -0.1, 0.5), 6.0)
	_plant("palm", Vector3(8.6, -0.1, -0.6), 5.2)
	_plant("tree", Vector3(-10.5, -0.2, 3.0), 5.5)
	_plant("tree", Vector3(11.5, -0.2, 2.6), 5.0)
	for i in 8:
		_plant("bush", Vector3((-1.0 if i % 2 else 1.0) * (4.6 + i * 0.7), -0.05, 3.0 - i * 0.6), 1.0 + 0.2 * (i % 3))
	var moon := Shapes.ball(self, Vector3.ONE * 5.0, Vector3(-16, 24, -100), Color("dfe8ff"), 32)
	moon.material_override = Shapes.material(Color("dfe8ff"), 1.6)


## A shoe pressed in the mud, pointing inland. 1 is the size of an adult.
func _footprint(at: Vector3, size: float, turn: float) -> void:
	var mark := Node3D.new()
	# On the surface of the bank, which is a flattened ball.
	var away := (at.z - 7.0) / 13.0
	mark.position = Vector3(at.x, 0.8 * sqrt(1.0 - pow(at.x / 35.0, 2) - away * away) - 0.8, at.z)
	mark.rotation = Vector3(atan(0.8 / 13.0 * away), turn, 0)
	mark.scale = Vector3.ONE * size
	add_child(mark)
	_sole(mark, 1.0, 0.004, Color("43362c"))
	_sole(mark, 0.86, 0.006, Color("2f251e"))
	for i in 6:
		var z := [-0.105, -0.075, -0.045, -0.015, 0.085, 0.11][i] as float
		Shapes.box(mark, Vector3(0.062 if i < 4 else 0.045, 0.004, 0.009), Vector3(0, 0.0065, z), Color("4d3f33"))


## Outline of a shoe on the ground, 29 cm long, with the toes towards -Z.
func _sole(parent: Node3D, wide: float, up: float, color: Color) -> void:
	var half := [Vector2(0, -0.145), Vector2(0.025, -0.138), Vector2(0.044, -0.112), Vector2(0.05, -0.07), Vector2(0.043, -0.025),
		Vector2(0.03, 0.02), Vector2(0.03, 0.06), Vector2(0.036, 0.095), Vector2(0.03, 0.128), Vector2(0, 0.142)]
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_normal(Vector3.UP)
	for i in half.size() - 1:
		for side: float in [-1.0, 1.0]:
			var corners := [Vector3.ZERO, Vector3(half[i].x * side, 0, half[i].y), Vector3(half[i + 1].x * side, 0, half[i + 1].y)]
			if side < 0.0:
				corners.reverse()
			for corner: Vector3 in corners:
				tool.add_vertex(corner * Vector3(wide, 1, lerpf(1.0, wide, 0.4)))
	Shapes.add(parent, tool.commit(), Vector3(0, up, 0), color)


# Pieces


func _ground(at: Vector3, size: Vector2, puddles: float) -> void:
	var ground := Ground.new()
	ground.size = size
	ground.puddles = puddles
	ground.position = at
	add_child(ground)


## The paving with nothing but water.
func _river(parent: Node3D, at: Vector3, size: Vector2) -> void:
	var river := Ground.new()
	river.size = size
	river.puddles = 1.1
	river.position = at
	parent.add_child(river)


func _building(at: Vector3, yaw: float, size: Vector3, color: Color) -> Building:
	var building := Building.new()
	building.position = at
	building.rotation.y = yaw
	building.size = size
	building.color = color
	add_child(building)
	return building


func _plant(kind: String, at: Vector3, height: float) -> Plant:
	var plant := Plant.new()
	plant.kind = kind
	plant.height = height
	plant.position = at
	add_child(plant)
	return plant


## Dark trees and a few lights beyond the river.
func _far_shore(at: Vector3, yaw: float) -> void:
	var shore := Node3D.new()
	shore.position = at
	shore.rotation.y = yaw
	add_child(shore)
	# Seen against the sky: only the outline counts.
	var outline := StandardMaterial3D.new()
	outline.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	outline.albedo_color = Color("070f14")
	for i in 90:
		var size := Vector3(3.0 + 2.0 * absf(sin(i * 2.3)), 2.0 + 5.5 * pow(sin(i * 1.7), 2), 3)
		Shapes.ball(shore, size, Vector3(i * 1.5 - 67.0, 0.8 + 0.4 * size.y, 0), Color.BLACK, 12).material_override = outline
	for i in 5:
		Shapes.ball(shore, Vector3.ONE * 0.4, Vector3(i * 9.0 - 14.0, 1.6 + i % 2, 3.0), Color("ffb45e")).material_override = Shapes.material(Color("ffb45e"), 4.0)


func _light(at: Vector3, color: Color, energy: float, reach: float, casts: bool) -> void:
	var light := OmniLight3D.new()
	light.position = at
	light.light_color = color
	light.light_energy = energy
	light.omni_range = reach
	light.light_specular = 0.2
	light.shadow_enabled = casts
	add_child(light)
