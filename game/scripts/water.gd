extends ColorRect
## Flood water with drifting pixel highlights.


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	var time := Time.get_ticks_msec() / 1000.0
	draw_rect(Rect2(0, 0, size.x, 4), Color(0.72, 0.92, 0.88))
	draw_rect(Rect2(0, 4, size.x, 6), Color(0.3, 0.62, 0.64))
	for i in 14:
		var y := 14.0 + floorf(i * 11.0 / 2.0) * 2.0
		var length := 14.0 + (i * 7) % 20
		var x := floorf(fposmod(i * 53.0 + time * (10.0 + i % 4 * 6.0), size.x) / 2.0) * 2.0
		draw_rect(Rect2(x, y, minf(length, size.x - x), 2), Color(0.45, 0.76, 0.75, 0.7))
