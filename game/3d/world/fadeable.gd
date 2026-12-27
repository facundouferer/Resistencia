class_name Fadeable
extends StaticBody3D
## Solid piece that turns see-through while something asks for it, and comes back by itself.

const BLOCKS_VIEW := 1 << 3
const SPEED := 5.0
const SEE_THROUGH := 0.8

## 0 solid, 1 invisible.
var amount := 0.0

var _wanted := 0.0
var _hold := 0.0


func _init() -> void:
	collision_layer = 1 | BLOCKS_VIEW
	collision_mask = 0


func _ready() -> void:
	set_physics_process(false)


## Must be repeated while the piece has to stay hidden.
func fade(wanted := SEE_THROUGH) -> void:
	_wanted = maxf(wanted, _wanted) if _hold > 0.0 else wanted
	_hold = 0.1
	set_physics_process(true)


func _physics_process(delta: float) -> void:
	_hold -= delta
	amount = move_toward(amount, _wanted if _hold > 0.0 else 0.0, SPEED * delta)
	for piece: GeometryInstance3D in find_children("*", "GeometryInstance3D", true, false):
		piece.transparency = amount
	if amount == 0.0:
		set_physics_process(false)
