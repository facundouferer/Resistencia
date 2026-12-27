class_name Guard3D
extends Raider
## Watches a cone in front, drawn on the ground. Seeing the hero alarms every guard.
## An unaware guard falls with one hit.

const NIGHT_SIGHT := 5.4
const DAY_SIGHT := 8.6
const NOTICE_TIME := 0.55
const ALARM_TIME := 9.0
## Half of the cone.
const WIDTH := deg_to_rad(32.0)
const CALM := Color(1.0, 0.9, 0.4)
const ALARMED := Color(1.0, 0.3, 0.2)

var alarm_left := 0.0

var _notice := 0.0
var _cone := MeshInstance3D.new()
var _paint := StandardMaterial3D.new()


static func is_alarm_on(tree: SceneTree) -> bool:
	return tree.get_nodes_in_group("guards").any(func(guard: Guard3D) -> bool: return guard.alarm_left > 0.0 and not guard.is_down())


func _ready() -> void:
	super()
	add_to_group("guards")
	_build_cone()


func reset() -> void:
	super()
	alarm_left = 0.0
	_notice = 0.0


func take_damage(amount: int, from: Vector3) -> void:
	super(amount if alarm_left > 0.0 else health, from)


func sees_hero() -> bool:
	if alarm_left > 0.0:
		var hero := _hero()
		return hero != null and not hero.is_hidden()
	return _sees_in_cone()


func _act(delta: float) -> Vector3:
	_draw_cone()
	if _state not in [State.PATROL, State.CHASE]:
		alarm_left = maxf(alarm_left - delta, 0.0)
		return super(delta)
	var sees := _sees_in_cone()
	_notice = clampf(_notice + (delta if sees else -delta * 0.7), 0.0, NOTICE_TIME)
	if sees and (_notice >= NOTICE_TIME or alarm_left > 0.0):
		_raise_alarm()
	alarm_left = maxf(alarm_left - delta, 0.0)
	if alarm_left > 0.0:
		var hero := _hero()
		# Whoever hides in time is lost from sight.
		return _chase(delta) if hero and not hero.is_hidden() else Vector3.ZERO
	_state = State.PATROL
	if _notice > 0.0:
		_face_hero()
		return Vector3.ZERO
	return _patrol()


func _sees_in_cone() -> bool:
	var hero := _hero()
	if hero == null or hero.is_hidden():
		return false
	var to := hero.global_position - global_position
	var flat := Vector3(to.x, 0, to.z)
	if flat.length() > _sight() or absf(to.y) > 2.0 or _facing.angle_to(flat.normalized()) > WIDTH:
		return false
	return Sight.is_clear(self, hero, 1.5)


static func _sight() -> float:
	var hour := float(GameState.data.hour)
	return NIGHT_SIGHT if hour < 6.0 or hour >= 19.0 else DAY_SIGHT


func _raise_alarm() -> void:
	if not is_alarm_on(get_tree()):
		Sound.play("alarm", 0.0)
	for guard: Guard3D in get_tree().get_nodes_in_group("guards"):
		if not guard.is_down():
			guard.alarm_left = ALARM_TIME


func _build_cone() -> void:
	var fan := SurfaceTool.new()
	fan.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 12:
		fan.add_vertex(Vector3.ZERO)
		for j: int in [i + 1, i]:
			var angle := lerpf(-WIDTH, WIDTH, j / 12.0)
			fan.add_vertex(Vector3(sin(angle), 0, -cos(angle)))
	_paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	_cone.mesh = fan.commit()
	_cone.material_override = _paint
	_cone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_cone.position.y = 0.06
	add_child(_cone)


func _draw_cone() -> void:
	_cone.visible = not is_down()
	_cone.rotation.y = atan2(-_facing.x, -_facing.z)
	_cone.scale = Vector3.ONE * _sight()
	_paint.albedo_color = Color(ALARMED, 0.32) if alarm_left > 0.0 else Color(CALM, 0.14 + 0.22 * _notice / NOTICE_TIME)
