class_name Impact
extends RefCounted
## Short burst of pieces for blows and broken things.


static func burst(near: Node3D, at: Vector3, color: Color, amount := 10) -> void:
	var pieces := CPUParticles3D.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3.ONE * 0.09
	mesh.material = Shapes.material(color, 0.6)
	pieces.mesh = mesh
	pieces.amount = amount
	pieces.lifetime = 0.5
	pieces.one_shot = true
	pieces.explosiveness = 1.0
	pieces.direction = Vector3.UP
	pieces.spread = 80.0
	pieces.initial_velocity_min = 2.0
	pieces.initial_velocity_max = 5.0
	pieces.gravity = Vector3(0, -14, 0)
	pieces.finished.connect(pieces.queue_free)
	near.add_child(pieces)
	pieces.position = at
	pieces.emitting = true
