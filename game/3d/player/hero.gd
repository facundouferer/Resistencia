class_name Hero
extends CharacterBody3D
## The protagonist: walks in any direction, dodges, fights and uses things.
## Tune the exported values to adjust the feel.

signal noticed(text: String)
signal sleep_requested
## `after` is called when the conversation ends.
signal talk_requested(lines: Array, after: Callable)
signal died
## Emitted when the ropes from the opening scene break.
signal freed

## Mother or father, as in the character creator.
const BODIES := ["Female_Adult_08", "Male_Adult_20"]
const PULLS_TO_BREAK_FREE := 6
const STEP_DISTANCE := 1.35

@export_group("Movement")
@export var run_speed := 5.6
@export var slow_speed := 1.9
@export var acceleration := 34.0
@export var friction := 40.0
@export var turning := 13.0
@export var gravity := 24.0

## Rowing over flooded ground.
@export var row_speed := 4.4
@export var row_acceleration := 7.0

@export_group("Dodge")
@export var dodge_speed := 7.4
@export var dodge_time := 0.46
@export var dodge_pause := 0.45
## Seconds without damage from the start of the dodge.
@export var dodge_safe := 0.26

@export_group("Combat")
@export var reach := 1.8
## A blow turns to an enemy this close, unless it is behind.
@export var aim_distance := 2.9
## The blow lands while the arm is extended: from `attack_start` to `attack_end`.
@export var attack_start := 0.1
@export var attack_end := 0.28
@export var attack_time := 0.42
## Speed while striking, because the feet are planted.
@export var attack_step := 0.3
## Push towards the enemy when it is out of reach.
@export var lunge := 6.0
@export var invulnerability_time := 0.8
## A press this many seconds early still counts.
@export var attack_buffer := 0.16

@export_group("Survival")
## Speed multiplier while exhausted.
@export var tired_speed := 0.6

@export_group("")
## Falling below this height returns the hero to the last safe place.
@export var lowest := -30.0

## Horizontal direction the hero looks at.
var facing := Vector3.FORWARD
var bound := false

## Where the hero wakes up after dying or falling.
var home := Vector3.ZERO
## Crossing water in the boat. Nobody fights nor rolls there.
var is_afloat := false

var _boat := Boat.hull()
var _dodge_left := 0.0
var _dodge_wait := 0.0
var _safe_left := 0.0
var _blink_left := 0.0
var _attack_left := 0.0
var _attack_asked := 0.0
var _hold := 0.0
var _hit: Array[Node] = []
var _wish := Vector3.ZERO
var _pulls := 0
var _walked := 0.0

## What the mouse asks for.
var pointer := Pointer.new(self)

@onready var vitals: Vitals = $Vitals
@onready var survival: Survival = $Survival
@onready var backpack: Backpack = $Backpack
@onready var person: Person = $Person
@onready var camera: HeroCamera = $Camera


func _ready() -> void:
	add_to_group("hero")
	add_child(pointer)
	add_child(_boat)
	_boat.hide()
	home = global_position
	var look: Dictionary = GameState.data.look
	person.dress(BODIES[int(look.body)], dyes(look))
	backpack.changed.connect(_show_tool)
	vitals.died.connect(_die)
	survival.starving.connect(lose_health.bind(1))


## Colours of a look of the character creator.
static func dyes(look: Dictionary) -> Dictionary:
	return {"skin": Person.SKINS[int(look.skin)], "hair": Person.HAIRS[int(look.hair)], "clothes": Person.CLOTHES[int(look.clothes)]}


func _physics_process(delta: float) -> void:
	_hold -= delta
	if _hold > 0.0:
		return
	if bound:
		_struggle(delta)
		return
	_blink_left = maxf(_blink_left - delta, 0.0)
	_attack_left = maxf(_attack_left - delta, 0.0)
	_dodge_left = maxf(_dodge_left - delta, 0.0)
	_dodge_wait = maxf(_dodge_wait - delta, 0.0)
	_safe_left = maxf(_safe_left - delta, 0.0)
	_wish = _read_wish(delta)
	_float()
	if not is_afloat:
		_fight(delta)
	_steer(delta)
	_fall(delta)
	move_and_slide()
	_make_steps(delta)
	_use_items()
	_turn(delta)
	_pose(delta)
	person.visible = int(_blink_left * 16.0) % 2 == 0
	if global_position.y < lowest:
		respawn()


func start_at(point: Vector3) -> void:
	global_position = point
	home = point
	pointer.stop()
	camera.snap()


func respawn() -> void:
	velocity = Vector3.ZERO
	start_at(home)


func collect(item: Backpack.Item, amount := 1) -> void:
	backpack.add(item, amount)
	Sound.play("tool" if item in Backpack.TOOLS else "pickup", 0.0)
	noticed.emit("+ " + Backpack.NAMES[item] + (" x%d" % amount if amount > 1 else ""))


func take_damage(amount: int, from: Vector3) -> void:
	if is_invulnerable():
		return
	_safe_left = invulnerability_time
	_blink_left = invulnerability_time
	var push := global_position - from
	velocity = Vector3(push.x, 0, push.z).normalized() * 7.0
	_attack_left = 0.0
	person.play(&"hurt", 0.35)
	camera.shake(0.16)
	lose_health(amount)


## Direct health loss, without push or invulnerability.
func lose_health(amount: int) -> void:
	Sound.play("hurt")
	vitals.lose(amount)


## The closest thing that can be used, or null.
func nearby_usable() -> Node3D:
	var best: Node3D = null
	var best_gap := INF
	for thing: Node3D in get_tree().get_nodes_in_group("usables"):
		var gap: float = thing.gap_to(global_position)
		if gap < best_gap and gap <= thing.reach:
			best = thing
			best_gap = gap
	return best


## Nobody sees who stays still, or goes slowly, among the tall weeds.
func is_hidden() -> bool:
	if is_afloat or _attack_left > 0.0 or Vector2(velocity.x, velocity.z).length() > slow_speed + 0.2:
		return false
	return get_tree().get_nodes_in_group("hideouts").any(func(weeds: Hideout3D) -> bool: return weeds.covers(global_position))


func is_dodging() -> bool:
	return _dodge_left > 0.0


func is_invulnerable() -> bool:
	return _safe_left > 0.0


## The direction asked for, on the ground and seen from the camera. Its length goes from 0 to 1.
func _read_wish(delta: float) -> Vector3:
	var stick := Input.get_vector("walk_left", "walk_right", "walk_forward", "walk_back")
	if stick:
		pointer.stop()
		return Vector3(stick.x, 0, stick.y).rotated(Vector3.UP, camera.global_rotation.y)
	return pointer.way(delta)


func _steer(delta: float) -> void:
	var wish := _wish
	if is_afloat:
		_row(wish, delta)
		return
	if Input.is_action_just_pressed("dodge") and _dodge_left <= 0.0 and _dodge_wait <= 0.0:
		_dodge(wish)
	if _dodge_left > 0.0:
		return
	var speed := slow_speed if Input.is_action_pressed("walk_slow") else run_speed
	speed *= tired_speed if survival.is_tired() else 1.0
	if _attack_left > 0.0:
		speed *= attack_step
	var flat := Vector3(velocity.x, 0, velocity.z)
	flat = flat.move_toward(wish * speed, (acceleration if wish else friction) * delta)
	velocity = Vector3(flat.x, velocity.y, flat.z)
	if wish and _attack_left <= 0.0:
		facing = wish.normalized()


func _row(wish: Vector3, delta: float) -> void:
	var flat := Vector3(velocity.x, 0, velocity.z).move_toward(wish * row_speed, row_acceleration * delta)
	velocity = Vector3(flat.x, velocity.y, flat.z)
	if wish:
		facing = wish.normalized()


func is_over_water(point: Vector3) -> bool:
	return get_tree().get_nodes_in_group("water").any(func(water: Water) -> bool: return water.covers(point))


## Gets into the boat over water, and out of it on the shore.
func _float() -> void:
	if is_over_water(global_position) == is_afloat:
		return
	is_afloat = not is_afloat
	_boat.visible = is_afloat
	_dodge_left = 0.0
	_attack_left = 0.0
	person.position.y = 0.16 if is_afloat else 0.0
	person.set_pose(&"crouch" if is_afloat else &"")
	Sound.play("jump")


func _pose(delta: float) -> void:
	var speed := Vector2(velocity.x, velocity.z).length()
	if is_afloat:
		_boat.rotation.y = person.rotation.y
		_boat.position.y = 0.03 + sin(Time.get_ticks_msec() / 500.0) * 0.02
		person.advance(0.0, delta)
		return
	person.set_pose(&"crouch" if speed < 0.1 and is_hidden() else &"")
	person.advance(speed, delta)


func _dodge(wish: Vector3) -> void:
	facing = wish.normalized() if wish else facing
	velocity = Vector3(facing.x * dodge_speed, velocity.y, facing.z * dodge_speed)
	_attack_left = 0.0
	_dodge_left = dodge_time
	_dodge_wait = dodge_time + dodge_pause
	_safe_left = maxf(_safe_left, dodge_safe)
	person.play(&"dodge", dodge_time)
	Sound.play("jump")


func _fall(delta: float) -> void:
	velocity.y = 0.0 if is_on_floor() else velocity.y - gravity * delta


func _turn(delta: float) -> void:
	person.rotation.y = lerp_angle(person.rotation.y, atan2(-facing.x, -facing.z), 1.0 - exp(-turning * delta))


func _fight(delta: float) -> void:
	var wants_blow := Input.is_action_just_pressed("attack") or (_attack_left <= 0.0 and pointer.can_strike())
	_attack_asked = attack_buffer if wants_blow else maxf(_attack_asked - delta, 0.0)
	if _attack_asked > 0.0 and _attack_left <= 0.0 and _dodge_left <= 0.0:
		_start_blow()
	var elapsed := attack_time - _attack_left
	if _attack_left <= 0.0 or elapsed < attack_start or elapsed > attack_end:
		return
	var has_machete := backpack.has(Backpack.Item.MACHETE)
	for raider: Raider in get_tree().get_nodes_in_group("raiders"):
		if raider in _hit or raider.is_down() or not _reaches(raider.global_position) or not Sight.is_clear(self, raider):
			continue
		_hit.append(raider)
		raider.take_damage(vitals.machete_damage if has_machete else vitals.attack_damage, global_position)
		# Both stop for an instant, which gives weight to the blow.
		_hold = 0.06
		camera.shake(0.07)
	for gate: Gate in get_tree().get_nodes_in_group("gates"):
		if gate not in _hit and gate.data.look == "vines" and gate.gap_to(global_position) < reach:
			_hit.append(gate)
			gate.use(self)


func _start_blow() -> void:
	_attack_asked = 0.0
	_attack_left = attack_time
	_hit.clear()
	var has_machete := backpack.has(Backpack.Item.MACHETE)
	person.play(&"slash" if has_machete else &"punch", attack_time)
	Sound.play("slash" if has_machete else "punch")
	var enemy: Node3D = pointer.target if pointer.can_strike() else _aim()
	pointer.struck()
	if enemy == null:
		return
	var to := enemy.global_position - global_position
	facing = Vector3(to.x, 0, to.z).normalized()
	if to.length() > 1.3:
		velocity = facing * lunge


## The best enemy to hit: close, and not opposite to where the player points.
func _aim() -> Raider:
	var way := _wish.normalized() if _wish else facing
	var best: Raider = null
	var best_score := INF
	for raider: Raider in get_tree().get_nodes_in_group("raiders"):
		var to := raider.global_position - global_position
		var turn := way.angle_to(Vector3(to.x, 0, to.z).normalized())
		if raider.is_down() or to.length() > aim_distance or turn > deg_to_rad(115.0):
			continue
		var score := to.length() + turn * 0.6
		if score < best_score:
			best = raider
			best_score = score
	return best


func _reaches(point: Vector3) -> bool:
	var to := point - global_position
	return to.length() < reach and facing.dot(to.normalized()) > 0.3


func _struggle(delta: float) -> void:
	person.set_pose(&"tied")
	person.advance(0.0, delta)
	velocity = Vector3.ZERO
	if not Input.is_action_just_pressed("dodge"):
		return
	_pulls += 1
	Sound.play("rope")
	person.play(&"hurt", 0.2)
	if _pulls >= PULLS_TO_BREAK_FREE:
		bound = false
		_dodge_wait = 0.4
		person.set_pose(&"")
		freed.emit()
		noticed.emit("¡Libre! Hay que encontrar a tu hijo")


func _use_items() -> void:
	if Input.is_action_just_pressed("eat"):
		if backpack.use(Backpack.Item.FOOD):
			survival.eat(vitals.food_value)
			Sound.play("eat")
		else:
			noticed.emit("No queda comida")
	if Input.is_action_just_pressed("drink"):
		if backpack.use(Backpack.Item.WATER):
			survival.drink(vitals.water_value)
			Sound.play("drink")
		else:
			noticed.emit("No queda agua")
	if Input.is_action_just_pressed("interact"):
		var target := nearby_usable()
		if target:
			pointer.stop()
			target.use(self)


func _make_steps(delta: float) -> void:
	if not is_on_floor() or _dodge_left > 0.0 or is_afloat:
		return
	_walked += Vector2(velocity.x, velocity.z).length() * delta
	if _walked >= STEP_DISTANCE:
		_walked = 0.0
		Sound.play("step", 0.15)


func _show_tool() -> void:
	person.hold(ItemDrop.blade() if backpack.has(Backpack.Item.MACHETE) else null)


func _die() -> void:
	died.emit()
	respawn()
	survival.recover()
	_safe_left = invulnerability_time
	_blink_left = invulnerability_time
	vitals.fill()
