extends CanvasLayer
## Status bars, clock, backpack and short notices.

const BARS := {
	"Vida": Color(0.88, 0.28, 0.28),
	"Comida": Color(0.95, 0.55, 0.22),
	"Agua": Color(0.3, 0.68, 0.95),
	"Energía": Color(0.95, 0.85, 0.35),
}

var _bars := {}
var _notice_left := 0.0

## Conversation in progress: lines of [speaker, text]. The game is paused meanwhile.
var _lines: Array = []
var _after := Callable()
var _letters := 0.0
## A button must be released before it counts, so one press never does two things.
var _is_waiting_release := false
var _announcements: Array[String] = []

@onready var _missions: Label = $Missions
@onready var _talk: Panel = $Talk
@onready var _speaker: Label = $Talk/Speaker
@onready var _line: Label = $Talk/Line
@onready var _clock: Label = $Clock
@onready var _backpack: Label = $Backpack
@onready var _notice: Label = $Notice
@onready var _prompt: Label = $Prompt


func _ready() -> void:
	for label: Label in [_clock, _backpack, _notice, _prompt, _missions, $Controls]:
		_outline(label)
	var y := 20.0
	for title: String in BARS:
		var label := Label.new()
		label.text = title
		label.position = Vector2(24, y - 4.0)
		_outline(label)
		add_child(label)
		var bar := ProgressBar.new()
		bar.show_percentage = false
		bar.position = Vector2(100, y)
		bar.size = Vector2(180, 16)
		var fill := StyleBoxFlat.new()
		fill.bg_color = BARS[title]
		bar.add_theme_stylebox_override("fill", fill)
		add_child(bar)
		_bars[title] = bar
		y += 26.0


func _process(delta: float) -> void:
	_talk_step(delta)
	_notice_left = maxf(_notice_left - delta, 0.0)
	if _notice_left <= 0.0 and _announcements and not _talk.visible:
		show_notice(_announcements.pop_front())
	_notice.visible = _notice_left > 0.0 and not _talk.visible


func start_talk(lines: Array, after: Callable) -> void:
	_lines = lines.duplicate()
	_after = after
	_talk.show()
	get_tree().paused = true
	_show_line()


func is_talking() -> bool:
	return _talk.visible


func _show_line() -> void:
	var line: Array = _lines.pop_front()
	_speaker.text = Conversations.NAMES.get(line[0], "Vos")
	_line.text = line[1]
	_letters = 0.0
	_line.visible_characters = 0
	_is_waiting_release = true


func _talk_step(delta: float) -> void:
	if not _talk.visible:
		return
	_letters += delta * 45.0
	_line.visible_characters = int(_letters)
	var is_pressed := ["interact", "jump", "attack", "point"].any(
		func(action: String) -> bool: return Input.is_action_pressed(action)
	)
	if _is_waiting_release:
		_is_waiting_release = is_pressed
		if not is_pressed and _line.text.is_empty():
			_end_talk()
	elif is_pressed and _letters < _line.text.length():
		_letters = _line.text.length()
		_is_waiting_release = true
	elif is_pressed:
		Sound.play("ui")
		if _lines:
			_show_line()
		else:
			_line.text = ""
			_is_waiting_release = true


func _end_talk() -> void:
	_talk.hide()
	get_tree().paused = false
	_after.call()


## Mission news waits for its turn, so it never hides behind another notice.
func announce(text: String) -> void:
	_announcements.append(text)


func show_missions(text: String) -> void:
	_missions.text = text


func show_notice(text: String) -> void:
	_notice.text = text
	_notice_left = clampf(text.length() * 0.07, 3.0, 9.0)


func show_prompt(text: String) -> void:
	_prompt.text = text


func show_health(current: int, maximum: int) -> void:
	_bars["Vida"].value = 100.0 * current / maximum


func show_survival(survival: Survival) -> void:
	_bars["Comida"].value = survival.food
	_bars["Agua"].value = survival.water
	_bars["Energía"].value = survival.energy


func show_time(clock: GameClock) -> void:
	_clock.text = "Día %d   %02d:%02d" % [clock.day, int(clock.hour), int(fmod(clock.hour, 1.0) * 60.0)]


func show_backpack(backpack: Backpack) -> void:
	_backpack.text = "Mochila: " + backpack.describe()


func _outline(label: Label) -> void:
	label.add_theme_color_override("font_outline_color", Color(0.09, 0.07, 0.11))
	label.add_theme_constant_override("outline_size", 8)
