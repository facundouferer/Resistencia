class_name Night
extends Node3D
## Sun, moon, sky and fog. `show_daylight` goes from 0 at night to 1 at noon.

const MOON := Color("7fa2e6")
const SUN := Color("ffe2b0")
const NIGHT_SKY := Color("0b1626")
const DAY_SKY := Color("a9b3a6")

var environment := Environment.new()
var _light := DirectionalLight3D.new()


func _init() -> void:
	var world := WorldEnvironment.new()
	world.environment = environment
	add_child(world)
	environment.background_mode = Environment.BG_COLOR
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	environment.tonemap_white = 4.0
	environment.glow_enabled = true
	environment.glow_intensity = 0.5
	environment.glow_bloom = 0.05
	environment.fog_enabled = true
	environment.fog_density = 0.004
	environment.volumetric_fog_density = 0.012
	environment.volumetric_fog_length = 48.0
	_light.shadow_enabled = true
	# Two maps are enough: the first one covers all that the camera of the game usually sees.
	_light.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	_light.directional_shadow_split_1 = 0.5
	_light.directional_shadow_max_distance = 40.0
	_light.rotation = Vector3(-0.95, 0.65, 0)
	add_child(_light)
	show_daylight(0.0)


## How much light the sky gives, to check the day and the night.
func brightness() -> float:
	return _light.light_energy


func show_daylight(day: float) -> void:
	_light.light_color = MOON.lerp(SUN, day)
	_light.light_energy = lerpf(0.95, 2.3, day)
	environment.background_color = NIGHT_SKY.lerp(DAY_SKY, day)
	environment.ambient_light_color = Color("5b78ad").lerp(Color("c9b8a4"), day)
	environment.ambient_light_energy = lerpf(0.95, 0.9, day)
	environment.volumetric_fog_density = lerpf(0.012, 0.003, day)
	environment.fog_density = lerpf(0.004, 0.002, day)
	environment.fog_light_color = NIGHT_SKY.lerp(DAY_SKY, day)
