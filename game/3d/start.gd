extends Control
## Entrance to the 3D game while the 2D one still exists.

const CREATOR := "res://3d/creator.tscn"

@onready var _menu: VBoxContainer = $Menu


func _ready() -> void:
	Save3D.use()
	Sound.play_music("title")
	Sound.play_ambience(false)
	var has_save := GameState.has_save()
	var resume := _button("Continuar", _resume)
	resume.disabled = not has_save
	var fresh := _button("Nueva partida", _start_new)
	if FileAccess.file_exists(Save3D.OLD):
		_button("Traer la partida del juego 2D", _import)
	var quality := _button("", Callable())
	quality.pressed.connect(func() -> void:
		Quality.choose((Quality.current() + 1) % Quality.NAMES.size())
		_name_quality(quality))
	_name_quality(quality)
	_button("Volver al juego 2D", func() -> void:
		Save3D.release()
		GameState.go_to(GameState.TITLE))
	_button("Salir", func() -> void: get_tree().quit())
	(resume if has_save else fresh).grab_focus()


func _button(text: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(360, 50)
	if action.is_valid():
		button.pressed.connect(action)
	_menu.add_child(button)
	return button


func _name_quality(button: Button) -> void:
	button.text = "Calidad gráfica: " + Quality.NAMES[Quality.current()]


func _start_new() -> void:
	GameState.reset()
	GameState.go_to(CREATOR)


func _resume() -> void:
	if GameState.load_game():
		GameState.go_to(Save3D.START)


func _import() -> void:
	if Save3D.import_old():
		GameState.go_to(Save3D.START)
