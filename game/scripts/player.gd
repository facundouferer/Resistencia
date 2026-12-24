class_name Player
extends CharacterBody2D
## Side-scrolling movement, jumping and punching. Tune the exported values to adjust the feel.

signal health_changed(current: int, maximum: int)
signal noticed(text: String)
signal sleep_requested
signal reunited
signal died
## Asks for a conversation: lines of [speaker, text] and what to do afterwards.
signal talk_requested(lines: Array, after: Callable)
## Emitted when the ropes from the opening scene break.
signal freed

const BASE_HEALTH := 5
const PULLS_TO_BREAK_FREE := 6
const STEP_DISTANCE := 85.0

@export_group("Movement")
@export var max_speed := 300.0
@export var ground_acceleration := 2400.0
@export var air_acceleration := 1500.0
@export var friction := 1900.0

@export_group("Jump")
@export var jump_speed := 620.0
@export var gravity := 1600.0
@export var fall_gravity_multiplier := 1.4
@export var max_fall_speed := 900.0
## Upward speed kept when the jump button is released early.
@export var jump_cut := 0.45
## Seconds after leaving a ledge during which a jump still works.
@export var coyote_time := 0.1
## Seconds a jump pressed before landing is remembered.
@export var jump_buffer := 0.12

@export_group("Combat")
@export var max_health := 5
@export var attack_damage := 1
## The blow lands while the arm is extended: from `attack_start` to `attack_end`.
@export var attack_start := 0.1
@export var attack_end := 0.28
@export var attack_cooldown := 0.42
## Speed multiplier while striking on the ground, because the feet are planted.
@export var attack_step := 0.35
@export var invulnerability_time := 0.8
@export var machete_damage := 2

@export_group("Survival")
@export var food_value := 35.0
@export var water_value := 40.0
## Speed multiplier while exhausted.
@export var tired_speed := 0.6

@export var fall_limit := 900.0

var health := 0
var facing := 1.0
var bound := false

var _spawn_position := Vector2.ZERO
var _pulls := 0
var _distance_walked := 0.0
var _fall_speed := 0.0
var _air_jump_ready := false
var _coyote_left := 0.0
var _buffer_left := 0.0
var _is_attacking := false
var _cooldown_left := 0.0
var _invulnerable_left := 0.0
var _already_hit: Array[Node2D] = []
var _gait := Gait.new()
var _shown_facing := 1.0
var _shown_frame := 0
var _land_age := 1.0
var _stop_age := 1.0
var _was_moving := false

@onready var survival: Survival = $Survival
@onready var backpack: Backpack = $Backpack
@onready var _hitbox: Area2D = $Hitbox


func _ready() -> void:
	_spawn_position = global_position
	health = max_health
	survival.starving.connect(lose_health.bind(1))


func _physics_process(delta: float) -> void:
	_tick_timers(delta)
	if bound:
		_struggle(delta)
		return
	_move(delta)
	_jump(delta)
	_fall_speed = velocity.y
	var was_on_floor := is_on_floor()
	move_and_slide()
	_play_steps(delta, was_on_floor)
	_animate(delta, was_on_floor)
	_attack()
	_use_items()
	if global_position.y > fall_limit:
		respawn()
	queue_redraw()


## Applies what the workbench and the missions have improved.
func refresh_upgrades() -> void:
	var upgrades: Dictionary = GameState.data.upgrades
	var strength := int(upgrades.get("strength", 0))
	max_health = BASE_HEALTH + int(upgrades.get("health", 0)) * 2
	attack_damage = 1 + strength
	machete_damage = 2 + strength
	food_value = 35.0 + 15.0 * int(upgrades.get("food", 0))
	water_value = 60.0 if Missions.status("water") == Missions.DONE else 40.0


## True while standing still among tall weeds.
func is_hidden() -> bool:
	if absf(velocity.x) > 10.0 or not is_on_floor() or _is_attacking:
		return false
	return get_tree().get_nodes_in_group("hideouts").any(
		func(hideout: Area2D) -> bool: return hideout.overlaps_body(self)
	)


func start_at(point: Vector2) -> void:
	global_position = point
	_spawn_position = point


func nearby_interactable() -> Interactable:
	for area: Interactable in get_tree().get_nodes_in_group("interactables"):
		if area.overlaps_body(self):
			return area
	return null


func take_damage(amount: int, source_x: float) -> void:
	if _invulnerable_left > 0.0:
		return
	_invulnerable_left = invulnerability_time
	velocity = Vector2(260.0 if global_position.x >= source_x else -260.0, -260.0)
	lose_health(amount)


## Direct health loss, without knockback or invulnerability.
func lose_health(amount: int) -> void:
	Sound.play("hurt")
	health = maxi(health - amount, 0)
	health_changed.emit(health, max_health)
	if health == 0:
		died.emit()
		respawn()


func respawn() -> void:
	global_position = _spawn_position
	velocity = Vector2.ZERO
	health = max_health
	survival.recover()
	_invulnerable_left = invulnerability_time
	health_changed.emit(health, max_health)


func collect(item: Backpack.Item, amount := 1) -> void:
	backpack.add(item, amount)
	Sound.play("tool" if item in Backpack.TOOLS else "pickup", 0.0)
	noticed.emit("+ " + Backpack.NAMES[item] + (" x%d" % amount if amount > 1 else ""))


func _play_steps(delta: float, was_on_floor: bool) -> void:
	if not is_on_floor():
		return
	if not was_on_floor and _fall_speed > 200.0:
		Sound.play("land")
		_distance_walked = 0.0
	_distance_walked += absf(velocity.x) * delta
	if _distance_walked >= STEP_DISTANCE:
		_distance_walked = 0.0
		Sound.play("step", 0.15)


func _use_items() -> void:
	if Input.is_action_just_pressed("eat"):
		if backpack.use(Backpack.Item.FOOD):
			survival.eat(food_value)
			Sound.play("eat")
		else:
			noticed.emit("No queda comida")
	if Input.is_action_just_pressed("drink"):
		if backpack.use(Backpack.Item.WATER):
			survival.drink(water_value)
			Sound.play("drink")
		else:
			noticed.emit("No queda agua")
	if Input.is_action_just_pressed("interact"):
		var target := nearby_interactable()
		if target:
			target.interact(self)


func _struggle(delta: float) -> void:
	_shown_frame = CharacterArt.loop(Clips.HERO_TIED, 1.6)
	velocity = Vector2(0.0, minf(velocity.y + gravity * delta, max_fall_speed))
	move_and_slide()
	if Input.is_action_just_pressed("jump"):
		_pulls += 1
		Sound.play("rope")
		if _pulls >= PULLS_TO_BREAK_FREE:
			bound = false
			freed.emit()
			noticed.emit("¡Libre! Hay que encontrar a tu hijo")
	queue_redraw()


func _tick_timers(delta: float) -> void:
	_coyote_left = coyote_time if is_on_floor() else maxf(_coyote_left - delta, 0.0)
	_buffer_left = maxf(_buffer_left - delta, 0.0)
	_cooldown_left = maxf(_cooldown_left - delta, 0.0)
	_is_attacking = _cooldown_left > 0.0
	_invulnerable_left = maxf(_invulnerable_left - delta, 0.0)


func _move(delta: float) -> void:
	var direction := Input.get_axis("move_left", "move_right")
	if is_zero_approx(direction):
		velocity.x = move_toward(velocity.x, 0.0, friction * delta)
		return
	var acceleration := ground_acceleration if is_on_floor() else air_acceleration
	var speed := max_speed * (tired_speed if survival.is_tired() else 1.0)
	if _is_attacking and is_on_floor():
		speed *= attack_step
	velocity.x = move_toward(velocity.x, direction * speed, acceleration * delta)
	if not _is_attacking:
		facing = signf(direction)
		_hitbox.position.x = absf(_hitbox.position.x) * facing


func _jump(delta: float) -> void:
	if not is_on_floor():
		var multiplier := fall_gravity_multiplier if velocity.y > 0.0 else 1.0
		velocity.y = minf(velocity.y + gravity * multiplier * delta, max_fall_speed)
	if Input.is_action_just_pressed("jump"):
		_buffer_left = jump_buffer
	if is_on_floor():
		_air_jump_ready = backpack.has(Backpack.Item.HOOK)
	if _buffer_left > 0.0 and (_coyote_left > 0.0 or _air_jump_ready):
		if _coyote_left <= 0.0:
			_air_jump_ready = false
		velocity.y = -jump_speed
		Sound.play("jump")
		_buffer_left = 0.0
		_coyote_left = 0.0
	if Input.is_action_just_released("jump") and velocity.y < 0.0:
		velocity.y *= jump_cut


func _attack() -> void:
	if Input.is_action_just_pressed("attack") and _cooldown_left <= 0.0:
		_is_attacking = true
		_cooldown_left = attack_cooldown
		_already_hit.clear()
		Sound.play("slash" if backpack.has(Backpack.Item.MACHETE) else "punch")
	var elapsed := attack_cooldown - _cooldown_left
	if not _is_attacking or elapsed < attack_start or elapsed > attack_end:
		return
	for body in _hitbox.get_overlapping_bodies():
		if body in _already_hit:
			continue
		_already_hit.append(body)
		var has_machete := backpack.has(Backpack.Item.MACHETE)
		if body is Enemy:
			var damage := machete_damage if has_machete else attack_damage
			(body as Enemy).take_damage(damage, global_position.x)
		elif body is Barrier:
			var barrier := body as Barrier
			if backpack.has(barrier.tool_needed):
				barrier.open()
			else:
				noticed.emit("Hace falta: " + Backpack.NAMES[barrier.tool_needed])


func _draw() -> void:
	var blinking := _invulnerable_left > 0.0 and int(_invulnerable_left * 20.0) % 2 == 0
	CharacterArt.draw(
		self, GameState.data.look, Vector2(0, 36), _shown_frame, _shown_facing, 1.0,
		0.35 if blinking else 0.6 if is_hidden() else 1.0
	)


## Picks the frame from what the body is doing. Walking follows the distance covered.
func _animate(delta: float, was_on_floor: bool) -> void:
	_shown_facing = CharacterArt.turn(_shown_facing, facing, delta)
	_land_age += delta
	_stop_age += delta
	var speed := absf(velocity.x)
	if is_on_floor() and not was_on_floor and _fall_speed > 260.0:
		_land_age = 0.0
	var is_moving := not is_zero_approx(Input.get_axis("move_left", "move_right"))
	if _was_moving and not is_moving and speed > 190.0:
		_stop_age = 0.0
	_was_moving = is_moving
	if _is_attacking:
		var progress := 1.0 - _cooldown_left / attack_cooldown
		_shown_frame = CharacterArt.once(
			Clips.HERO_SLASH if backpack.has(Backpack.Item.MACHETE) else Clips.HERO_PUNCH, progress
		)
	elif invulnerability_time - _invulnerable_left < 0.24 and _invulnerable_left > 0.0:
		_shown_frame = CharacterArt.once(Clips.HERO_HURT, (invulnerability_time - _invulnerable_left) / 0.24)
	elif not is_on_floor():
		_shown_frame = CharacterArt.once(Clips.HERO_JUMP, inverse_lerp(-jump_speed, jump_speed, velocity.y))
	elif is_moving and speed > 8.0:
		_shown_frame = _gait.advance(velocity.x * facing * delta, delta)
	elif _land_age < 0.26:
		_shown_frame = CharacterArt.once(Clips.HERO_LAND, _land_age / 0.26)
	elif _stop_age < 0.3:
		_shown_frame = CharacterArt.once(Clips.HERO_STOP, _stop_age / 0.3)
	else:
		_shown_frame = CharacterArt.loop(Clips.HERO_IDLE, 3.6)
