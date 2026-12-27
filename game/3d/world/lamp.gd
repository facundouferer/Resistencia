@tool
class_name Lamp
extends Node3D
## Street lamp with a warm light. Only a few should cast shadows.

@export var height := 3.6
@export var energy := 9.0
@export var reach := 11.0
@export var casts_shadow := false
@export var color := Color("ffb45e")
## Without a post it is just a light: a fire, a shop window.
@export var has_post := true

var light := OmniLight3D.new()


## Lamps go out as the day comes.
func show_daylight(day: float) -> void:
	light.light_energy = energy * (1.0 - 0.85 * day)


func _ready() -> void:
	add_to_group("lamps")
	light.light_color = color
	light.light_energy = energy
	light.omni_range = reach
	light.shadow_enabled = casts_shadow
	light.light_volumetric_fog_energy = 1.4
	light.position = Vector3(0, height - 0.35, 0.5 if has_post else 0.0)
	add_child(light)
	if not has_post:
		return
	var post := StaticBody3D.new()
	Shapes.tube(post, 0.08, 0.05, height, Vector3(0, height / 2.0, 0), Color("2c3036"), 6)
	Shapes.box(post, Vector3(0.08, 0.08, 0.7), Vector3(0, height, 0.3), Color("2c3036"))
	Shapes.collider(post, Vector3(0.2, height, 0.2), Vector3(0, height / 2.0, 0))
	add_child(post)
	Shapes.ball(self, Vector3(0.3, 0.22, 0.3), Vector3(0, height - 0.12, 0.55), color).material_override = Shapes.material(color, 4.0)
