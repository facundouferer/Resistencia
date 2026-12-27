extends Control
## Title screen.

## Picture, scroll speed, vertical offset and tint of each background layer.
const LAYERS := [
	[preload("res://art/scenery/far.png"), 6.0, -40.0, Color(0.7, 0.75, 0.95)],
	[preload("res://art/scenery/middle.png"), 14.0, 10.0, Color(0.55, 0.62, 0.8)],
	[preload("res://art/scenery/near_city.png"), 28.0, 50.0, Color(0.6, 0.65, 0.8)],
]

@onready var _continue: Button = $Menu/Continue


func _ready() -> void:
	Sound.play_music("title")
	Sound.play_ambience(false)
	_continue.disabled = not GameState.has_save()
	$Menu/New.pressed.connect(_start_new)
	_continue.pressed.connect(_continue_game)
	$Menu/Sound.pressed.connect(_toggle_sound)
	_show_sound()
	_add_3d_entrance()
	$Menu/Quit.pressed.connect(func() -> void: get_tree().quit())
	($Menu/New if _continue.disabled else _continue).grab_focus()


## Entrance to the 3D game while both versions live together.
func _add_3d_entrance() -> void:
	var button := Button.new()
	button.text = "Probar la versión 3D"
	button.custom_minimum_size = Vector2(0, 52)
	button.pressed.connect(GameState.go_to.bind("res://3d/start.tscn"))
	$Menu.add_child(button)
	$Menu.move_child(button, $Menu/Quit.get_index())


func _toggle_sound() -> void:
	Sound.toggle_mute()
	Sound.play("ui")
	_show_sound()


func _show_sound() -> void:
	$Menu/Sound.text = "Sonido: %s" % ("no" if AudioServer.is_bus_mute(0) else "sí")


func _start_new() -> void:
	Sound.play("ui")
	GameState.reset()
	GameState.go_to(GameState.CREATOR)


func _continue_game() -> void:
	if GameState.load_game():
		GameState.go_to(GameState.data.zone)
	else:
		_continue.disabled = true
		_continue.text = "La partida guardada no se puede leer"


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	for layer: Array in LAYERS:
		var picture: Texture2D = layer[0]
		var width := picture.get_width() * 2.0
		var x := -fposmod(Time.get_ticks_msec() / 1000.0 * float(layer[1]), width)
		while x < size.x:
			draw_texture_rect(
				picture, Rect2(roundf(x), size.y - 580.0 + float(layer[2]), width, 580), false, layer[3]
			)
			x += width
	CharacterArt.draw(self, GameState.data.look, Vector2(size.x - 330.0, size.y - 40.0), CharacterArt.loop(Clips.IDLE, 3.6), -1.0, 3.0)
