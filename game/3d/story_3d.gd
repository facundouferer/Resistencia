extends Control
## Plays the cutscenes of the 3D game: timing, text, sounds, camera and black bars.
## The actors are in StoryStage3D.

const STAGE := Vector2(1280, 720)
const TOP_BAR := 70.0
const BOTTOM_BAR := 590.0
const LETTERS_PER_SECOND := 38.0
const SKIP_ACTIONS := ["jump", "dodge", "interact", "attack", "point", "ui_accept"]
## Loading a set must not eat the beginning of its shot.
const LONGEST_FRAME := 0.1

## `act` names a shot of StoryStage3D and `sounds` are [time, id]. `cut` skips the fade in and
## `fade_out` darkens between two times.
## Each `camera` is [from second, to second, position, target, final position, final target, field of view].
const SHOTS := {
	"intro": [
		{"text": "Nadie recuerda qué día empezó. Fueron años y años de lluvia, y la selva entró en Resistencia.", "seconds": 8.0, "act": "flood",
			"camera": [[0.0, 8.0, Vector3(-1.0, 1.7, 4.0), Vector3(0.4, 3.0, -16), Vector3(0.7, 2.3, -2.5), Vector3(-0.2, 2.9, -22), 45.0]]},
		{"text": "Un local de ropa en la peatonal. Adentro, tu hijo duerme a tu lado.", "seconds": 5.5, "act": "asleep",
			"camera": [[0.4, 5.0, Vector3(1.2, 1.8, 2.7), Vector3(-2.2, 0.7, -0.5), Vector3(-1.9, 1.5, 2.2), Vector3(-3.1, 0.25, 0.1), 40.0]]},
		{"text": "De día, unos golpes. Hombres con flores de lapacho en la ropa.", "seconds": 7.0, "act": "break_in", "cut": true,
			"sounds": [[0.5, "door"], [1.2, "door"], [1.9, "break"]],
			"camera": [
				[0.0, 1.05, Vector3(-1.5, 1.3, 1.6), Vector3(-3.2, 0.3, -0.05), Vector3(-1.4, 1.35, 1.6), Vector3(-3.1, 0.42, -0.05), 40.0],
				[1.05, 2.6, Vector3(-4.2, 1.6, 1.75), Vector3(0.4, 0.75, -0.1), Vector3(-4.1, 1.45, 1.6), Vector3(1.2, 0.95, -0.2), 48.0],
				[3.5, 5.2, Vector3(-2.2, 1.35, -0.75), Vector3(1.2, 1.1, 0.1), Vector3(-2.3, 1.35, -0.75), Vector3(1.2, 1.15, 0.1), 40.0],
				[5.2, 7.0, Vector3(0.5, 1.35, 2.9), Vector3(-1.3, 1.05, 0.0), Vector3(0.2, 1.35, 2.7), Vector3(-1.4, 1.05, 0.0), 40.0],
			]},
		{"text": "", "seconds": 3.0, "act": "blow", "cut": true, "sounds": [[1.0, "hit"]],
			"camera": [[0.9, 2.2, Vector3(-1.0, 1.25, 2.8), Vector3(-1.1, 1.05, 0), Vector3(-0.9, 1.05, 3.1), Vector3(-1.2, 0.92, 0), 40.0]]},
		{"text": "", "seconds": 3.0, "act": "tie", "cut": true, "sounds": [[0.6, "rope"], [1.7, "rope"]],
			"camera": [[0.0, 3.0, Vector3(0.45, 1.05, 1.55), Vector3(-1.65, 0.82, -0.2), Vector3(0.1, 1.0, 1.35), Vector3(-1.65, 0.8, -0.2), 40.0]]},
		{"text": "—Ignacio necesita de su sangre.\nSabés lo que significa: se lo llevan como esclavo.", "seconds": 7.0, "act": "taken", "cut": true,
			"camera": [
				[0.0, 5.0, Vector3(-3.1, 1.2, 0.75), Vector3(1.0, 0.98, -0.35), Vector3(-2.9, 1.15, 0.7), Vector3(2.5, 1.0, -0.3), 42.0],
				[5.0, 7.0, Vector3(-0.3, 0.95, 0.6), Vector3(-1.7, 0.84, 0), Vector3(-0.45, 0.95, 0.55), Vector3(-1.7, 0.86, 0), 38.0],
			]},
		{"text": "", "seconds": 2.5, "act": "faint", "cut": true, "fade_out": [1.4, 2.3],
			"camera": [[0.4, 1.6, Vector3(0.4, 0.8, 0.5), Vector3(-1.7, 0.72, 0), Vector3(0.2, 0.45, 0.4), Vector3(-1.7, 0.3, -0.2), 42.0]]},
		{"text": "Horas después, te despertás. Ya es de noche.", "clock": true, "seconds": 8.0, "act": "night_falls", "fade_out": [7.5, 8.0],
			"camera": [
				[1.0, 5.6, Vector3(1.4, 1.5, 2.4), Vector3(-1.7, 0.4, -0.1), Vector3(0.6, 0.95, 1.7), Vector3(-1.5, 0.35, 0.15), 40.0],
				[5.6, 7.2, Vector3(0.6, 0.95, 1.7), Vector3(-1.5, 0.35, 0.15), Vector3(-0.2, 0.95, 0.65), Vector3(-1.7, 0.84, 0), 40.0],
			]},
	],
	"chapter1": [
		{"text": "El recaudador suelta las llaves del peaje.", "seconds": 5.0, "act": "toll",
			"camera": [[0.5, 4.5, Vector3(-1.2, 1.5, 4.4), Vector3(0.7, 0.8, -0.4), Vector3(-0.5, 1.2, 3.9), Vector3(0.6, 0.8, 0), 42.0]]},
		{"text": "—Al pibe ya lo cruzaron. Ignacio lo quiere a su lado.", "seconds": 6.5, "act": "toll_talk", "cut": true,
			"camera": [[0.0, 6.0, Vector3(-0.8, 0.85, 1.9), Vector3(1.4, 0.28, 0), Vector3(-0.5, 0.75, 1.6), Vector3(1.5, 0.2, 0), 38.0]]},
		{"text": "Del otro lado del río hay una huella chica entre muchas grandes.", "seconds": 11.0, "act": "far_bank", "fade_out": [10.2, 11.0],
			"ending": "FIN DEL CAPÍTULO UNO",
			"camera": [[1.8, 9.0, Vector3(0.1, 0.6, 1.35), Vector3(0.0, -0.13, 0.25), Vector3(1.0, 2.9, 9.6), Vector3(0, 0.7, -10), 42.0]]},
	],
}

var _page := 0
var _time := 0.0

@onready var _stage: StoryStage3D = $Stage
@onready var _camera: Camera3D = $Camera
@onready var _frame: Control = $Frame
@onready var _text: Label = $Text
@onready var _ending: Label = $Ending


func _ready() -> void:
	_frame.draw.connect(_draw_frame)
	Sound.play_music("story")
	Sound.play_ambience(false)
	_begin_shot()


func _process(delta: float) -> void:
	delta = minf(delta, LONGEST_FRAME)
	var before := _time
	_time += delta
	var shot := _shot()
	for cue: Array in shot.get("sounds", []):
		if before < cue[0] and _time >= cue[0]:
			Sound.play(cue[1])
	_text.visible_characters = int(_time * LETTERS_PER_SECOND)
	_stage.step(delta)
	_show()
	for action: String in SKIP_ACTIONS:
		if Input.is_action_just_pressed(action):
			Sound.play("ui")
			advance()
			return
	if _time >= shot.seconds:
		advance()


## Goes to the next shot, or to the game after the last one.
func advance() -> void:
	if not is_processing():
		return
	if _page + 1 < SHOTS[GameState.story].size():
		_page += 1
		_begin_shot()
		return
	set_process(false)
	if GameState.story == "intro":
		GameState.data.bound = true
	GameState.go_to(Save3D.START)


## Shows one instant of a shot. Used to review the animations.
func show_instant(page: int, seconds: float) -> void:
	set_process(false)
	_page = page
	_begin_shot()
	while _time < seconds:
		_time += 1.0 / 60.0
		_stage.step(1.0 / 60.0)
	_text.visible_characters = -1
	_show()


func _begin_shot() -> void:
	_time = 0.0
	_text.text = _shot().text
	_text.visible_characters = 0
	_ending.text = _shot().get("ending", "")
	_stage.begin(_shot().act)
	_show()


func _shot() -> Dictionary:
	return SHOTS[GameState.story][_page]


func _show() -> void:
	_ending.modulate.a = _ramp(5.0, 6.5)
	_aim_camera()
	_frame.queue_redraw()


func _aim_camera() -> void:
	var take: Array = _shot().camera[0]
	for other: Array in _shot().camera:
		if _time >= other[0]:
			take = other
	var way := _ramp(take[0], take[1])
	# Held by hand: never completely still.
	var sway := Vector3(sin(_time * 1.1), sin(_time * 1.7 + 1.0), 0) * 0.012
	_camera.look_at_from_position((take[2] as Vector3).lerp(take[4], way) + sway, (take[3] as Vector3).lerp(take[5], way))
	# The field of view belongs to the 720 lines of the stage, also in taller windows.
	_camera.fov = rad_to_deg(2.0 * atan(tan(deg_to_rad(take[6]) / 2.0) * maxf(size.y / STAGE.y, 1.0)))


## Fade, clock and black bars, over the picture and under the text.
func _draw_frame() -> void:
	var margin := _origin()
	_frame.draw_set_transform(margin)
	var dark := 0.0 if _shot().has("cut") else 1.0 - _ramp(0.0, 0.6)
	if _shot().has("fade_out"):
		dark = maxf(dark, _ramp(_shot().fade_out[0], _shot().fade_out[1]))
	_frame.draw_rect(Rect2(-margin, size), Color(0, 0, 0, dark))
	if _shot().has("clock"):
		_draw_clock()
	_frame.draw_rect(Rect2(-margin, Vector2(size.x + 1.0, margin.y + TOP_BAR)), Color.BLACK)
	_frame.draw_rect(Rect2(-margin.x, BOTTOM_BAR, size.x + 1.0, size.y), Color.BLACK)
	_frame.draw_rect(Rect2(-margin.x, 0, margin.x, STAGE.y), Color.BLACK)
	_frame.draw_rect(Rect2(STAGE.x, 0, margin.x + 1.0, STAGE.y), Color.BLACK)


func _draw_clock() -> void:
	var minutes := int(lerpf(11.0 * 60.0, 20.0 * 60.0, _stage.day_passed()))
	@warning_ignore("integer_division")
	var clock := "%02d:%02d" % [minutes / 60, minutes % 60]
	var font := get_theme_default_font()
	var at := Vector2(980, 150)
	_frame.draw_string_outline(font, at, clock, HORIZONTAL_ALIGNMENT_CENTER, 240, 60, 16, Color(0.09, 0.07, 0.11))
	_frame.draw_string(font, at, clock, HORIZONTAL_ALIGNMENT_CENTER, 240, 60)


func _origin() -> Vector2:
	return ((size - STAGE) / 2.0).max(Vector2.ZERO)


## 0 before `from`, 1 after `to`, smooth in between.
func _ramp(from: float, to: float) -> float:
	return smoothstep(from, to, _time)
