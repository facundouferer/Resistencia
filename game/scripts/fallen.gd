class_name Fallen
extends Node2D
## A defeated enemy dropping to the ground, where he stays for a moment.

const FALL_SECONDS := 0.75
const REST_SECONDS := 3.0
const FADE_SECONDS := 0.8

var _sheet: Texture2D
var _facing := 1.0
var _age := 0.0
var _speed := Vector2.ZERO
var _floor := 0.0


static func spawn(enemy: Enemy, sheet: Texture2D, facing: float, push: float) -> void:
	var fallen := Fallen.new()
	fallen._sheet = sheet
	fallen._facing = facing
	var shape := (enemy.get_node("Collision") as CollisionShape2D).shape as RectangleShape2D
	var feet := enemy.global_position + Vector2(0, shape.size.y / 2.0)
	var query := PhysicsRayQueryParameters2D.create(feet - Vector2(0, 10), feet + Vector2(0, 900), 1)
	var ground := enemy.get_world_2d().direct_space_state.intersect_ray(query)
	fallen.position = feet
	fallen._floor = ground.position.y if ground else feet.y
	fallen._speed.x = push
	enemy.get_parent().add_child.call_deferred(fallen)


func _process(delta: float) -> void:
	_age += delta
	_speed.y += 1600.0 * delta
	_speed.x = move_toward(_speed.x, 0.0, 420.0 * delta)
	position.x += _speed.x * delta
	position.y = minf(position.y + _speed.y * delta, _floor)
	if position.y >= _floor:
		_speed.y = 0.0
	modulate.a = clampf((FALL_SECONDS + REST_SECONDS + FADE_SECONDS - _age) / FADE_SECONDS, 0.0, 1.0)
	if modulate.a <= 0.0:
		queue_free()
	queue_redraw()


func _draw() -> void:
	CharacterArt.sprite(self, _sheet, Vector2.ZERO, CharacterArt.once(Clips.FALLING, _age / FALL_SECONDS), _facing)
