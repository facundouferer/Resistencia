class_name Hero
extends CharacterBody3D
## The protagonist: walks in any direction and dodges. Tune the exported values to adjust the feel.

@export_group("Movement")
@export var run_speed := 5.6
@export var slow_speed := 1.9
@export var acceleration := 34.0
@export var friction := 40.0
@export var turning := 13.0
@export var gravity := 24.0

@export_group("Dodge")
@export var dodge_speed := 11.0
@export var dodge_time := 0.28
@export var dodge_pause := 0.45
## Seconds without damage from the start of the dodge.
@export var dodge_safe := 0.26

## Falling below this height returns the hero to the last safe place.
@export var lowest := -8.0

## Horizontal direction the hero looks at.
var facing := Vector3.FORWARD

var _spawn := Vector3.ZERO
var _dodge_left := 0.0
var _dodge_wait := 0.0
var _safe_left := 0.0

@onready var person: Person = $Person
@onready var camera: HeroCamera = $Camera


func _ready() -> void:
	add_to_group("hero")
	_spawn = global_position


func _physics_process(delta: float) -> void:
	_dodge_left = maxf(_dodge_left - delta, 0.0)
	_dodge_wait = maxf(_dodge_wait - delta, 0.0)
	_safe_left = maxf(_safe_left - delta, 0.0)
	_steer(delta)
	_fall(delta)
	move_and_slide()
	_turn(delta)
	person.advance(Vector2(velocity.x, velocity.z).length(), delta)
	if global_position.y < lowest:
		respawn()


func start_at(point: Vector3) -> void:
	global_position = point
	_spawn = point
	camera.snap()


func respawn() -> void:
	velocity = Vector3.ZERO
	start_at(_spawn)


func is_dodging() -> bool:
	return _dodge_left > 0.0


func is_invulnerable() -> bool:
	return _safe_left > 0.0


## The direction asked for, on the ground and seen from the camera. Its length goes from 0 to 1.
func _wish() -> Vector3:
	var stick := Input.get_vector("walk_left", "walk_right", "walk_forward", "walk_back")
	return Vector3(stick.x, 0, stick.y).rotated(Vector3.UP, camera.global_rotation.y)


func _steer(delta: float) -> void:
	var wish := _wish()
	if Input.is_action_just_pressed("dodge") and _dodge_left <= 0.0 and _dodge_wait <= 0.0:
		_dodge(wish)
	if _dodge_left > 0.0:
		return
	var speed := slow_speed if Input.is_action_pressed("walk_slow") else run_speed
	var flat := Vector3(velocity.x, 0, velocity.z)
	flat = flat.move_toward(wish * speed, (acceleration if wish else friction) * delta)
	velocity = Vector3(flat.x, velocity.y, flat.z)
	if wish:
		facing = wish.normalized()


func _dodge(wish: Vector3) -> void:
	facing = wish.normalized() if wish else facing
	velocity = Vector3(facing.x * dodge_speed, velocity.y, facing.z * dodge_speed)
	_dodge_left = dodge_time
	_dodge_wait = dodge_time + dodge_pause
	_safe_left = maxf(_safe_left, dodge_safe)
	person.play(&"dodge", dodge_time)
	Sound.play("jump")


func _fall(delta: float) -> void:
	velocity.y = 0.0 if is_on_floor() else velocity.y - gravity * delta


func _turn(delta: float) -> void:
	person.rotation.y = lerp_angle(person.rotation.y, atan2(-facing.x, -facing.z), 1.0 - exp(-turning * delta))
