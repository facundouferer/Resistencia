class_name Enemy
extends CharacterBody2D
## Lapachos raider: patrols around its post and chases the player on sight.

const BODY_SIZE := Vector2(42, 70)
const SHEET := preload("res://art/characters/raider.png")

@export var max_health := 3
@export var patrol_speed := 70.0
@export var chase_speed := 140.0
@export var patrol_distance := 120.0
@export var sight_distance := 320.0
@export var contact_damage := 1
@export var gravity := 1600.0
@export var stun_time := 0.25
@export var scrap := 1

var health := 0
## Something to attack when the player is not close, like the radio.
var target: Node2D

var _home_x := 0.0
var _direction := 1.0
var _stun_left := 0.0
var _target_hit_left := 0.0
var _gait := Gait.new()
var _shown_facing := 1.0
var _shown_frame := 0

@onready var _touch: Area2D = $Touch


func _ready() -> void:
	health = max_health
	_home_x = global_position.x


func _physics_process(delta: float) -> void:
	_stun_left = maxf(_stun_left - delta, 0.0)
	if not is_on_floor():
		velocity.y += gravity * delta
	elif _stun_left <= 0.0:
		_walk()
	move_and_slide()
	if _stun_left <= 0.0:
		for body in _touch.get_overlapping_bodies():
			if body is Player:
				(body as Player).take_damage(contact_damage, global_position.x)
	_shown_facing = CharacterArt.turn(_shown_facing, _direction, delta)
	_shown_frame = _frame(delta)
	queue_redraw()


func take_damage(amount: int, source_x: float) -> void:
	health -= amount
	Burst.spawn(self, position, 0.6)
	Sound.play("hit" if health > 0 else "defeat")
	if health <= 0:
		_drop_scrap()
		Fallen.spawn(self, _sheet(), _direction, 150.0 if global_position.x >= source_x else -150.0)
		queue_free()
		return
	_stun_left = stun_time
	velocity = Vector2(280.0 if global_position.x >= source_x else -280.0, -160.0)


func visible_player() -> Player:
	var player := get_tree().get_first_node_in_group("player") as Player
	if player == null or player.is_hidden():
		return null
	return player if global_position.distance_to(player.global_position) < sight_distance else null


func _hit_target() -> void:
	_target_hit_left -= get_physics_process_delta_time()
	if _target_hit_left <= 0.0:
		_target_hit_left = 1.2
		target.call("take_hit")


func _drop_scrap() -> void:
	var player := get_tree().get_first_node_in_group("player") as Player
	if player and scrap:
		player.backpack.add(Backpack.Item.SCRAP, scrap)


func _walk() -> void:
	var speed := patrol_speed
	var player := visible_player()
	if player:
		_direction = signf(player.global_position.x - global_position.x)
		speed = chase_speed
	elif is_instance_valid(target):
		var offset := target.global_position.x - global_position.x
		_direction = signf(offset)
		speed = chase_speed
		if absf(offset) < 50.0:
			velocity.x = 0.0
			_hit_target()
			return
	elif absf(global_position.x - _home_x) > patrol_distance:
		_direction = signf(_home_x - global_position.x)
	if _has_ground_ahead():
		velocity.x = _direction * speed
	else:
		velocity.x = 0.0
		_direction = -_direction


func _has_ground_ahead(direction := _direction) -> bool:
	var from := global_position + Vector2(direction * 30.0, 0.0)
	var query := PhysicsRayQueryParameters2D.create(from, from + Vector2(0.0, 60.0), 1)
	return not get_world_2d().direct_space_state.intersect_ray(query).is_empty()


func _draw() -> void:
	CharacterArt.sprite(self, _sheet(), Vector2(0, BODY_SIZE.y / 2.0), _shown_frame, _shown_facing)
	if health < max_health:
		draw_rect(Rect2(-22.0, -74.0, 44.0, 6.0), Color(0.09, 0.07, 0.11))
		draw_rect(Rect2(-20.0, -72.0, 40.0 * health / max_health, 2.0), Color(1.0, 0.45, 0.25))


func _sheet() -> Texture2D:
	return SHEET


func _frame(delta: float) -> int:
	if _stun_left > 0.0:
		return CharacterArt.once(Clips.HURT, 1.0 - _stun_left / stun_time)
	if is_instance_valid(target) and _target_hit_left > 0.0 and absf(velocity.x) < 1.0:
		return CharacterArt.once(Clips.CLUB, 1.0 - _target_hit_left / 1.2)
	if absf(velocity.x) > 1.0:
		return _gait.advance(velocity.x * _direction * delta, delta)
	return CharacterArt.loop(Clips.IDLE, 3.6)
