class_name WideBar
extends CanvasLayer
## Wide bar with a name at the bottom of the screen, for bosses and long tasks.

var _bar := ProgressBar.new()


func _init(title: String, most: float, color := Color("d9562f"), height := 96) -> void:
	var label := Label.new()
	label.text = title
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 20)
	label.add_theme_constant_override("outline_size", 6)
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	_bar.max_value = most
	_bar.value = most
	_bar.step = 0.0
	_bar.show_percentage = false
	_bar.custom_minimum_size = Vector2(420, 14)
	_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var fill := StyleBoxFlat.new()
	fill.bg_color = color
	_bar.add_theme_stylebox_override("fill", fill)
	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(label)
	box.add_child(_bar)
	add_child(box)
	box.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE, height)
	hide()


func show_value(value: float) -> void:
	_bar.value = value
