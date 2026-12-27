class_name Boss3D
extends Raider
## What every boss shares: it speaks, never flinches and shows a wide health bar.

signal spoke(text: String)
## Emitted once, when the fight begins.
signal engaged
signal defeated

@export var title := ""

## Set by the district. A defeated boss is gone for good.
var id := ""

var _is_engaged := false
var _bar := ProgressBar.new()
var _panel := CanvasLayer.new()


func _ready() -> void:
	super()
	add_to_group("bosses")
	_build_bar()


func reset() -> void:
	super()
	_is_engaged = false
	_panel.hide()


func take_damage(amount: int, _from: Vector3) -> void:
	if is_down():
		return
	health -= amount
	_bar.value = health
	_hold = 0.06
	Impact.burst(self, Vector3(0, 1.4, 0), Color("ffcf7a"))
	Sound.play("hit" if health > 0 else "boss_fall")
	if health > 0:
		return
	velocity = Vector3.ZERO
	person.set_pose(&"down")
	collision_layer = 0
	_enter(State.DOWN, 6.0)
	_panel.hide()
	if id:
		GameState.mark(id)
	_fall()
	defeated.emit()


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
		_panel.show()
		engaged.emit()
	return _hero()


func _build_bar() -> void:
	add_child(_panel)
	var label := Label.new()
	label.text = title
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 20)
	label.add_theme_constant_override("outline_size", 6)
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	_bar.max_value = max_health
	_bar.value = max_health
	_bar.show_percentage = false
	_bar.custom_minimum_size = Vector2(420, 14)
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color("d9562f")
	_bar.add_theme_stylebox_override("fill", fill)
	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(label)
	box.add_child(_bar)
	_panel.add_child(box)
	box.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE, 96)
	_panel.hide()
