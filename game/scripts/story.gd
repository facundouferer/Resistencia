extends Control
## Plays the opening and ending cutscenes: timing, text, sounds, camera and black bars.

const STAGE := Vector2(1280, 720)
const TOP_BAR := 70.0
const BOTTOM_BAR := 590.0
const LETTERS_PER_SECOND := 38.0


## `draw` names a StoryStage function and `sounds` are [time, id]. `cut` skips the fade in.
## `camera` goes from one (x, y, zoom) to another between two times.
const SHOTS := {
	"intro": [
		{"text": "Nadie recuerda qué día empezó. Fueron años y años de lluvia, y la selva entró en Resistencia.", "seconds": 8.0, "draw": "_flood", "camera": [Vector3(640, 330, 1.0), Vector3(640, 360, 1.25), 0.0, 8.0]},
		{"text": "Un local de ropa en la peatonal. Adentro, tu hijo duerme a tu lado.", "seconds": 5.5, "draw": "_asleep", "camera": [Vector3(640, 330, 1.0), Vector3(270, 470, 2.4), 0.6, 4.0]},
		{"text": "De día, unos golpes. Hombres con flores de lapacho en la ropa.", "seconds": 7.0, "draw": "_break_in", "camera": [Vector3(1020, 430, 1.8), Vector3(400, 460, 1.9), 2.1, 3.6], "cut": true, "sounds": [[0.5, "door"], [1.2, "door"], [1.9, "break"], [4.9, "rope"], [5.4, "rope"]]},
		{"text": "—Ignacio necesita su sangre.\nSabés lo que significa: se lo llevan como esclavo.", "seconds": 7.0, "draw": "_taken", "camera": [Vector3(380, 460, 2.2), Vector3(900, 460, 1.4), 2.6, 5.0], "cut": true},
		{"text": "", "seconds": 2.8, "draw": "_blow", "camera": [Vector3(300, 470, 2.4), Vector3(300, 470, 2.7), 0.0, 1.5], "cut": true, "sounds": [[0.95, "hit"]]},
		{"text": "Horas después, te despertás. Ya es de noche.", "clock": true, "seconds": 8.0, "draw": "_night_falls", "camera": [Vector3(520, 400, 1.4), Vector3(290, 470, 2.4), 3.5, 6.5]},
	],
	"chapter1": [
		{"text": "El recaudador suelta las llaves del peaje.", "seconds": 5.0, "draw": "_toll", "camera": [Vector3(640, 420, 1.4), Vector3(610, 470, 2.2), 0.5, 4.0]},
		{"text": "—Al pibe ya lo cruzaron. Ignacio lo quiere a su lado.", "seconds": 6.5, "draw": "_toll", "camera": [Vector3(610, 470, 2.2), Vector3(610, 470, 2.5), 0.0, 6.0], "cut": true},
		{"text": "Del otro lado del río hay una huella chica entre muchas grandes.", "seconds": 11.0, "draw": "_across_the_river", "camera": [Vector3(640, 470, 2.2), Vector3(640, 330, 1.0), 1.0, 6.0], "ending": "FIN DEL CAPÍTULO UNO"},
	],
	"together": [
		{"text": "Tu hijo te mira y tarda apenas un segundo en correr.", "seconds": 5.0, "draw": "_reunion", "camera": [Vector3(560, 420, 1.4), Vector3(590, 470, 2.4), 2.2, 4.4]},
		{"text": "—Sabía que ibas a venir.", "seconds": 5.0, "draw": "_embrace", "camera": [Vector3(590, 470, 2.4), Vector3(590, 470, 2.9), 0.0, 4.5], "cut": true},
		{"text": "Vuelven a la peatonal cuando empieza a amanecer.", "seconds": 12.0, "draw": "_walk_home", "camera": [Vector3(640, 470, 2.2), Vector3(640, 330, 1.0), 1.0, 5.0], "ending": "JUNTOS"},
	],
	"way_back": [
		{"text": "Tu hijo no se mueve. Lleva una flor de lapacho en el pecho.", "seconds": 5.5, "draw": "_stranger", "camera": [Vector3(500, 420, 1.4), Vector3(740, 470, 2.6), 2.4, 4.4]},
		{"text": "Entonces llegan los chicos que liberaste, y uno le toma la mano.", "seconds": 7.0, "draw": "_children_arrive", "camera": [Vector3(740, 470, 2.6), Vector3(600, 460, 1.7), 0.0, 1.8], "cut": true},
		{"text": "No dice nada, pero camina con ustedes.", "seconds": 12.0, "draw": "_walk_together", "camera": [Vector3(580, 470, 2.0), Vector3(640, 330, 1.0), 1.0, 5.0], "ending": "EL CAMINO DE VUELTA"},
	],
	"too_late": [
		{"text": "Tu hijo te mira como a alguien que no conoce.", "seconds": 5.5, "draw": "_stranger", "camera": [Vector3(500, 420, 1.4), Vector3(740, 470, 2.6), 2.4, 4.4]},
		{"text": "—Ignacio me cuidó. Vos no viniste.", "seconds": 6.0, "draw": "_rejection", "camera": [Vector3(740, 470, 2.6), Vector3(660, 470, 2.0), 2.6, 4.0], "cut": true},
		{"text": "Levanta el garrote del suelo y se va hacia el río.", "seconds": 12.0, "draw": "_leaves", "camera": [Vector3(620, 460, 2.0), Vector3(640, 330, 1.0), 1.4, 5.0], "ending": "DEMASIADO TARDE"},
	],
}

var _page := 0
var _time := 0.0

@onready var _stage: StoryStage = $Stage
@onready var _frame: Control = $Frame
@onready var _text: Label = $Text
@onready var _ending: Label = $Ending


func _ready() -> void:
	_frame.draw.connect(_draw_frame)
	Sound.play_music("ending" if GameState.story in ["together", "way_back"] else "story")
	Sound.play_ambience(false)
	_begin_shot()


func _process(delta: float) -> void:
	var before := _time
	_time += delta
	var shot := _shot()
	for cue: Array in shot.get("sounds", []):
		if before < cue[0] and _time >= cue[0]:
			Sound.play(cue[1])
	_text.visible_characters = int(_time * LETTERS_PER_SECOND)
	_show()
	for action in ["jump", "interact", "attack", "point", "ui_accept"]:
		if Input.is_action_just_pressed(action):
			Sound.play("ui")
			advance()
			return
	if _time >= shot.seconds:
		advance()


func advance() -> void:
	_page += 1
	if _page < SHOTS[GameState.story].size():
		_begin_shot()
		return
	set_process(false)
	_page -= 1
	if GameState.story == "intro":
		GameState.data.bound = true
		GameState.travel(GameState.START_ZONE, "")
	elif GameState.story == "chapter1":
		GameState.go_to(GameState.data.zone)
	else:
		GameState.go_to(GameState.TITLE)


## Shows one instant of a shot. Used to review the animations.
func show_instant(page: int, seconds: float) -> void:
	set_process(false)
	_page = page
	_begin_shot()
	_time = seconds
	_text.visible_characters = -1
	_show()


func _begin_shot() -> void:
	_time = 0.0
	_text.text = _shot().text
	_text.visible_characters = 0
	_ending.text = _shot().get("ending", "")
	_show()


func _shot() -> Dictionary:
	return SHOTS[GameState.story][_page]


func _show() -> void:
	_ending.modulate.a = _ramp(2.0, 3.5)
	_stage.show_shot(_shot().draw, _time)
	_aim_camera()
	_frame.queue_redraw()


## Keeps the view between the bars and inside the stage.
func _aim_camera() -> void:
	var camera: Array = _shot().camera
	var view: Vector3 = camera[0].lerp(camera[1], _ramp(camera[2], camera[3]))
	var picture := Rect2(0, TOP_BAR, STAGE.x, BOTTOM_BAR - TOP_BAR)
	var half := picture.size / 2.0 / view.z
	var focus := Vector2(view.x, view.y).clamp(picture.position + half, picture.end - half)
	_stage.scale = Vector2.ONE * view.z
	_stage.position = (_origin() + picture.get_center() - focus * view.z).round()


## Fade, clock and black bars, over the stage and under the text.
func _draw_frame() -> void:
	var margin := _origin()
	_frame.draw_set_transform(margin)
	if not _shot().has("cut"):
		_frame.draw_rect(Rect2(Vector2.ZERO, STAGE), Color(0, 0, 0, 1.0 - _ramp(0.0, 0.6)))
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
