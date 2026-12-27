class_name Boss3D
extends Raider
## What every boss shares: it speaks, never flinches and shows a wide health bar.

signal spoke(text: String)
signal defeated

@export var title := ""

## Set by the district. A defeated boss is gone for good.
var id := ""

var _is_engaged := false
@onready var _bar := WideBar.new(title, max_health)


func _ready() -> void:
	add_child(_bar)
	super()
	add_to_group("bosses")


func reset() -> void:
	super()
	_is_engaged = false
	_bar.show_value(health)
	_bar.hide()


func take_damage(amount: int, _from: Vector3) -> void:
	if is_down():
		return
	health -= amount
	_bar.show_value(health)
	_hold = 0.06
	Impact.burst(self, Vector3(0, 1.4, 0), Color("ffcf7a"))
	Sound.play("hit" if health > 0 else "boss_fall")
	if health > 0:
		return
	velocity = Vector3.ZERO
	person.set_pose(&"down")
	collision_layer = 0
	_enter(State.DOWN, 6.0)
	_bar.hide()
	if id:
		GameState.mark(id)
	_fall()
	defeated.emit()


func is_fighting() -> bool:
	return _is_engaged and not is_down()


func return_home() -> void:
	if not is_down():
		super()


func _fall() -> void:
	pass


## The hero once in sight, and starts the fight the first time. Later it never loses them.
func _opponent() -> Hero:
	if not _is_engaged:
		if not sees_hero():
			return null
		_is_engaged = true
		_bar.show()
	return _hero()
