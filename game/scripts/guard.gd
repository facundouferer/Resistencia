class_name Guard
extends Enemy
## Watches a cone in front of it. Seeing the player alarms every guard in the zone.
## An unaware guard falls with one hit.

const GUARD_SHEET := preload("res://art/characters/guard.png")
const NIGHT_SIGHT := 270.0
const DAY_SIGHT := 430.0
const NOTICE_TIME := 0.55
const ALARM_TIME := 9.0
const PAUSE_TIME := 1.6

var alarm_left := 0.0

var _notice := 0.0
var _pause_left := 0.0


static func is_alarm_on(tree: SceneTree) -> bool:
	return tree.get_nodes_in_group("guards").any(func(guard: Guard) -> bool: return guard.alarm_left > 0.0)


func _ready() -> void:
	super()
	add_to_group("guards")


func take_damage(amount: int, source_x: float) -> void:
	super(amount if alarm_left > 0.0 else health, source_x)


func _walk() -> void:
	var delta := get_physics_process_delta_time()
	var player := get_tree().get_first_node_in_group("player") as Player
	var sees := player != null and _sees(player)
	_notice = clampf(_notice + (delta if sees else -delta * 0.7), 0.0, NOTICE_TIME)
	if sees and (_notice >= NOTICE_TIME or alarm_left > 0.0):
		_raise_alarm()
	alarm_left = maxf(alarm_left - delta, 0.0)
	if alarm_left > 0.0:
		if player and not player.is_hidden():
			_direction = signf(player.global_position.x - global_position.x)
			velocity.x = _direction * chase_speed if _has_ground_ahead() else 0.0
		else:
			velocity.x = 0.0
		return
	if _notice > 0.0:
		velocity.x = 0.0
		return
	_patrol(delta)


func _patrol(delta: float) -> void:
	_pause_left -= delta
	if _pause_left > 0.0:
		velocity.x = 0.0
		return
	var is_past := (global_position.x - _home_x) * _direction > patrol_distance
	if is_past or not _has_ground_ahead():
		if _pause_left > -0.1:
			_direction = -_direction
			_pause_left = -0.2
		else:
			_pause_left = PAUSE_TIME
		velocity.x = 0.0
		return
	velocity.x = _direction * patrol_speed


func _sees(player: Player) -> bool:
	var offset := player.global_position - global_position
	var is_in_cone := offset.x * _direction > -10.0 and absf(offset.x) < _sight() and absf(offset.y) < 40.0 + absf(offset.x) * 0.3
	if not is_in_cone or player.is_hidden():
		return false
	var query := PhysicsRayQueryParameters2D.create(global_position, player.global_position, 1)
	return get_world_2d().direct_space_state.intersect_ray(query).is_empty()


func _sight() -> float:
	var hour := float(GameState.data.hour)
	return NIGHT_SIGHT if hour < 6.0 or hour >= 19.0 else DAY_SIGHT


func _raise_alarm() -> void:
	if not is_alarm_on(get_tree()):
		Sound.play("alarm", 0.0)
	for guard: Guard in get_tree().get_nodes_in_group("guards"):
		guard.alarm_left = ALARM_TIME


func _draw() -> void:
	var reach := _sight()
	var strength := 0.3 if alarm_left > 0.0 else 0.12 + 0.2 * _notice / NOTICE_TIME
	var tint := Color(1.0, 0.3, 0.2, strength) if alarm_left > 0.0 else Color(1.0, 0.9, 0.4, strength)
	draw_colored_polygon(PackedVector2Array([
		Vector2(8 * _direction, -44), Vector2(reach * _direction, -44 - reach * 0.16), Vector2(reach * _direction, 34)
	]), tint)
	super()
	if _notice > 0.0 or alarm_left > 0.0:
		draw_rect(Rect2(-4, -100, 8, 14), Color(1.0, 0.35, 0.2))
		draw_rect(Rect2(-4, -82, 8, 6), Color(1.0, 0.35, 0.2))


func _sheet() -> Texture2D:
	return GUARD_SHEET
