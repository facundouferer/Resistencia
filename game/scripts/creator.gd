extends Control
## Character creation among the racks of the clothing shop.

const OPTIONS := {
	"body": ["Personaje", 2],
	"skin": ["Piel", 4],
	"hair": ["Cabello", 5],
	"clothes": ["Ropa", 5],
}


func _ready() -> void:
	for key: String in OPTIONS:
		var button := Button.new()
		button.name = key
		button.custom_minimum_size = Vector2(300, 48)
		button.pressed.connect(_next.bind(key))
		$Options.add_child(button)
	var start := Button.new()
	start.name = "Start"
	start.text = "Empezar"
	start.custom_minimum_size = Vector2(300, 56)
	start.pressed.connect(_start)
	$Options.add_child(start)
	_refresh()
	$Options/body.grab_focus()


func _next(key: String) -> void:
	var look: Dictionary = GameState.data.look
	Sound.play("ui")
	look[key] = (int(look[key]) + 1) % int(OPTIONS[key][1])
	_refresh()


func _refresh() -> void:
	var look: Dictionary = GameState.data.look
	for key: String in OPTIONS:
		var value: String = CharacterArt.BODIES[int(look.body)] if key == "body" else str(int(look[key]) + 1)
		($Options.get_node(key) as Button).text = "%s: %s" % [OPTIONS[key][0], value]
	queue_redraw()


func _process(_delta: float) -> void:
	queue_redraw()


func _start() -> void:
	GameState.tell_story("intro")


func _draw() -> void:
	draw_rect(Rect2(0, 0, 4000, 4000), Color(0.14, 0.12, 0.12))
	draw_rect(Rect2(120, 230, 440, 8), Color(0.6, 0.6, 0.62))
	for i in 9:
		var color: Color = CharacterArt.CLOTHES[i % CharacterArt.CLOTHES.size()]
		draw_rect(Rect2(135 + i * 46, 238, 36, 80), color.darkened(0.45))
	draw_rect(Rect2(120, 590, 440, 10), Color(0.35, 0.28, 0.22))
	CharacterArt.draw(self, GameState.data.look, Vector2(340, 592), CharacterArt.loop(Clips.IDLE, 3.6), 1.0, 3.0)
