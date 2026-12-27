class_name Quality
extends RefCounted
## Graphics levels, for computers of different power.

const NAMES := ["Baja", "Media", "Alta"]
const PATH := "user://settings_3d.cfg"
## Lines of the 3D picture at most. On bigger windows it is enlarged; texts stay sharp.
const LINES := [540, 900, 1440]

static var level := -1


static func current() -> int:
	if level < 0:
		var file := ConfigFile.new()
		file.load(PATH)
		level = clampi(int(file.get_value("graphics", "level", 1)), 0, 2)
	return level


static func choose(value: int) -> void:
	level = value
	var file := ConfigFile.new()
	file.set_value("graphics", "level", value)
	file.save(PATH)


static func apply(night: Night, viewport: Viewport) -> void:
	var value := current()
	night.environment.volumetric_fog_enabled = value == 2
	night.environment.ssr_enabled = value == 2
	night.environment.ssao_enabled = value >= 1
	viewport.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR if value == 0 else Viewport.SCALING_3D_MODE_FSR
	var window := viewport.get_window()
	if not window.size_changed.is_connected(_fit):
		window.size_changed.connect(_fit)
	_fit()
	viewport.msaa_3d = [Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X][value]
	viewport.positional_shadow_atlas_size = [1024, 2048, 4096][value]
	RenderingServer.directional_shadow_atlas_set_size([1024, 2048, 4096][value], true)


## Keeps the cost of the picture the same on any screen.
static func _fit() -> void:
	var window := (Engine.get_main_loop() as SceneTree).root
	window.scaling_3d_scale = minf(1.0, float(LINES[current()]) / maxi(window.size.y, 1))
