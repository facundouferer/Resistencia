class_name StoryStage
extends Node2D
## Draws the cutscenes with the game's own sprites, in a 1280 x 720 space.
## Each shot is a function of `time`, so it can be drawn at any instant.

const STAGE := Vector2(1280, 720)
const FLOOR := 560.0

const FAR := preload("res://art/scenery/far.png")
const MIDDLE := preload("res://art/scenery/middle.png")
const CITY := preload("res://art/scenery/near_city.png")
const CAMP := preload("res://art/scenery/near_park.png")
const RIVER := preload("res://art/scenery/near_river.png")
const GROUND := preload("res://art/scenery/ground_wild.png")
const STREET := preload("res://art/scenery/ground_street.png")
const INTERIOR := preload("res://art/scenery/interior.png")
const DOOR := preload("res://art/scenery/shop_door.png")
const FLOWER := preload("res://art/scenery/flower.png")
const BURST := preload("res://art/scenery/burst.png")
const RAIDER := preload("res://art/characters/raider.png")
const COLLECTOR := preload("res://art/characters/collector.png")
const CHILD := preload("res://art/characters/child.png")

const CHILD_HEIGHT := 62.0
## Walking speed when going home, in pixels per second.
const STROLL := 84.0
const DOORWAY := 1124.0
const BED := 250.0

var time := 0.0
var shot := ""


func show_shot(id: String, seconds: float) -> void:
	shot = id
	time = seconds
	queue_redraw()


func _draw() -> void:
	if shot:
		call(shot)


# Opening


## Years go by: days flicker, rain falls, the water climbs.
func _flood() -> void:
	var day := 0.5 + 0.5 * sin(time * 4.0)
	_sky(Color(0.1, 0.14, 0.22).lerp(Color(0.5, 0.56, 0.58), day))
	var light := Color(0.45, 0.5, 0.7).lerp(Color(0.85, 0.88, 0.9), day)
	var pan := time * 26.0
	_layer(FAR, pan * 0.3, 640.0, light)
	_layer(MIDDLE, pan * 0.6, 650.0 + 90.0 * (1.0 - _ramp(0.5, 6.0)), light)
	_layer(CITY, pan, 640.0, light)
	var level := 600.0 - 95.0 * _ramp(0.5, 7.0)
	_water(level, light)
	_rain(1.0)
	if fmod(time, 3.1) < 0.09:
		draw_rect(Rect2(Vector2.ZERO, STAGE), Color(1, 1, 1, 0.55))


func _asleep() -> void:
	_shop(Color.WHITE, 0.0)
	_sleepers()
	_sunbeam(1.0)


## The door shakes, bursts, and three raiders run in.
func _break_in() -> void:
	var shake := 0.0
	for knock: float in [0.5, 1.2]:
		if time > knock and time < knock + 0.3:
			shake = sin(time * 90.0) * 5.0
	var is_open := time > 1.9
	_shop(Color.WHITE, shake, not is_open)
	if time < 1.4:
		_sleepers()
	elif time < 4.9:
		_hero(BED + 40.0, CharacterArt.once(Clips.HERO_PUNCH, (time - 3.9) / 0.6))
		_son(BED - 34.0, _loop(Clips.CHILD_REACH, 1.5) if time > 2.2 else _loop(Clips.IDLE, 3.6))
	else:
		_hero(BED + 40.0, _loop(Clips.HERO_TIED, 0.9))
		_son(BED - 34.0, _loop(Clips.CHILD_REACH, 1.1))
	if is_open:
		_raider_runs(2.0, BED + 108.0, 4.7)
		_raider_runs(2.35, BED + 210.0, 4.9)
		_raider_runs(2.7, BED + 340.0, 5.0)
	_blast(1.9, Vector2(DOORWAY, 450), 5.0)
	_sunbeam(1.0)


## One raider talks; another carries the child out.
func _taken() -> void:
	_shop(Color.WHITE, 0.0, false)
	var carrier := lerpf(BED - 60.0, 1420.0, clampf((time - 2.4) / 4.4, 0.0, 1.0))
	_hero(BED + 40.0, _loop(Clips.HERO_TIED, 0.8 if time > 2.2 else 1.6))
	_actor(RAIDER, Vector2(BED + 170.0, FLOOR), _loop(Clips.IDLE, 2.6), -1.0)
	_actor(RAIDER, Vector2(BED + 300.0, FLOOR), _loop(Clips.IDLE, 3.3), -1.0)
	var is_walking := time > 2.4
	var step := absf(sin(time * 9.0)) * 4.0 if is_walking else 0.0
	CharacterArt.draw_son(
		self, _look(), Vector2(carrier - 8.0, FLOOR - 52.0 - step),
		_loop(Clips.CHILD_KICK, 0.75), -1.0
	)
	_base_transform()
	_actor(RAIDER, Vector2(carrier, FLOOR), _gait(Clips.RUN, carrier) if is_walking else Clips.GRAB.x, 1.0)
	_sunbeam(1.0)


func _blow() -> void:
	_shop(Color.WHITE, 0.0, false)
	var is_hit := time > 0.95
	if is_hit:
		_hero_lying(BED + 10.0, FLOOR, _loop(Clips.HERO_TIED_LYING, 3.6))
	else:
		_hero(BED + 40.0, _loop(Clips.HERO_TIED, 0.8))
	_actor(RAIDER, Vector2(BED + 122.0, FLOOR), CharacterArt.once(Clips.CLUB, (time - 0.35) / 1.03), -1.0)
	_sunbeam(1.0)
	_blast(0.95, Vector2(BED + 60.0, FLOOR - 60.0), 1.5)
	if is_hit:
		draw_rect(Rect2(Vector2.ZERO, STAGE), Color(1, 1, 1, 1.0 - _ramp(0.95, 1.2)))
		draw_rect(Rect2(Vector2.ZERO, STAGE), Color(0, 0, 0, _ramp(1.4, 2.4)))


## The clock runs from late morning to night while the light crosses the floor.
func _night_falls() -> void:
	var passed := day_passed()
	var light := Color.WHITE.lerp(Color(1.0, 0.62, 0.4), _ramp(1.5, 3.2)).lerp(Color(0.3, 0.38, 0.68), _ramp(3.0, 4.8))
	_shop(light, 0.0, false)
	if time < 6.0:
		_hero_lying(BED + 10.0, FLOOR, _loop(Clips.HERO_TIED_LYING, 3.6), light)
	else:
		_hero(BED + 40.0, _loop(Clips.HERO_TIED, 1.0 if time > 6.6 else 3.0))
		draw_rect(Rect2(BED - 40.0, FLOOR - 130.0, 170, 134), Color(0.05, 0.07, 0.2, 0.25))
	_sunbeam(1.0 - _ramp(2.2, 3.8), passed * 260.0)


## How much of the unconscious afternoon has gone by, from 0 to 1.
func day_passed() -> float:
	return _ramp(0.8, 4.8)


# Endings


func _reunion() -> void:
	_camp()
	var hero_x := lerpf(120.0, 560.0, clampf(time / 2.4, 0.0, 1.0))
	_hero(hero_x, _gait(Clips.JOG, hero_x) if time < 2.4 else _loop(Clips.HERO_OPEN_ARMS, 2.4))
	var son_x := lerpf(980.0, 612.0, clampf((time - 2.2) / 1.5, 0.0, 1.0))
	if time < 2.2:
		_son(son_x, _loop(Clips.IDLE, 3.6), -1.0)
	elif time < 3.7:
		_son(son_x, _gait(Clips.RUN, -son_x, CHILD_HEIGHT), -1.0)
	else:
		_pair_hugging(560.0)
	_petals()


func _embrace() -> void:
	_camp()
	_pair_hugging(560.0)
	_petals()


func _pair_hugging(x: float) -> void:
	_son(x + 27.0, _loop(Clips.CHILD_REACH, 3.2), -1.0)
	_hero(x, _loop(Clips.HERO_HUG, 3.2))


func _walk_home() -> void:
	_dawn_street()
	_hero(600.0, _gait(Clips.WALK, time * STROLL))
	_son(668.0, _gait(Clips.WALK, time * STROLL, CHILD_HEIGHT))


func _walk_together() -> void:
	_dawn_street()
	for x: float in [380.0, 450.0, 520.0]:
		_child(x, _gait(Clips.WALK, time * STROLL + x, CHILD_HEIGHT), 1.0)
	_hero(620.0, _gait(Clips.WALK, time * STROLL))
	_son(690.0, _gait(Clips.WALK, time * STROLL, CHILD_HEIGHT))
	_child(746.0, _gait(Clips.WALK, time * STROLL + 25.0, CHILD_HEIGHT), 1.0)


func _stranger() -> void:
	_camp()
	var hero_x := lerpf(120.0, 520.0, clampf(time / 2.6, 0.0, 1.0))
	_hero(hero_x, _gait(Clips.JOG, hero_x) if time < 2.6 else _loop(Clips.HERO_OPEN_ARMS, 2.4))
	_son(780.0, _loop(Clips.IDLE, 3.6), -1.0)
	_flower(Vector2(776, FLOOR - 42.0))
	_petals()


## Freed children run in, one takes the son's hand and the flower falls.
func _children_arrive() -> void:
	_camp()
	_hero(520.0, _loop(Clips.HERO_OPEN_ARMS if time < 1.5 else Clips.HERO_IDLE, 3.0))
	for i in 3:
		var arrival := 1.6 + i * 0.4
		var target: float = [728.0, 440.0, 370.0][i]
		var x := lerpf(-60.0, target, clampf((time - 0.3 - i * 0.2) / arrival, 0.0, 1.0))
		_child(x, _gait(Clips.RUN, x, CHILD_HEIGHT) if x < target else _loop(Clips.IDLE, 3.0 + i * 0.4), 1.0)
	_son(780.0, _loop(Clips.IDLE, 3.6), -1.0)
	var fall := _ramp(3.8, 5.0)
	_flower(Vector2(776.0 + sin(fall * 9.0) * 12.0, lerpf(FLOOR - 42.0, FLOOR - 6.0, fall)), fall * 5.0)
	if time > 3.0:
		draw_rect(Rect2(740, FLOOR - 24.0, 24, 4), Color(0.78, 0.5, 0.32))
	_petals()


func _rejection() -> void:
	_camp()
	_hero(520.0, _loop(Clips.HERO_OPEN_ARMS if time < 3.2 else Clips.HERO_GRIEF, 2.4))
	_club_on_ground(850.0)
	_son(780.0, _loop(Clips.IDLE, 3.6), -1.0 if time < 3.8 else 1.0)
	_flower(Vector2(776.0 if time < 3.8 else 784.0, FLOOR - 42.0))
	_petals()


func _leaves() -> void:
	var light := Color(0.62, 0.66, 0.85)
	_sky(Color(0.3, 0.24, 0.34))
	_layer(FAR, 0.0, 640.0, light)
	_layer(MIDDLE, 0.0, 640.0, light)
	_layer(RIVER, 0.0, 640.0, light)
	_ground(GROUND, 0.0, light)
	_hero(360.0, _loop(Clips.HERO_GRIEF, 2.2))
	var walked := clampf((time - 1.4) / 9.0, 0.0, 1.0)
	if time < 1.0:
		_club_on_ground(690.0)
		_son(640.0, _loop(Clips.IDLE, 3.6))
	else:
		var son_x := lerpf(640.0, 1400.0, walked)
		_son(son_x, _gait(Clips.CHILD_CLUB_WALK, son_x, CHILD_HEIGHT))
	_rain(_ramp(2.0, 5.0))


## The collector gives up the toll and tells where the child went.
func _toll() -> void:
	_river_bank(Color(0.7, 0.72, 0.9), 0.0)
	_hero(520.0, _loop(Clips.HERO_IDLE, 3.2))
	CharacterArt.sprite(self, COLLECTOR, Vector2(690, FLOOR), _loop(Clips.PANT, 1.5), -1.0)
	_base_transform()


func _across_the_river() -> void:
	var walked := time * STROLL
	_river_bank(Color(0.7, 0.72, 0.9).lerp(Color(1.0, 0.93, 0.85), _ramp(0.0, 7.0)), walked)
	_hero(600.0, _gait(Clips.WALK, walked))


func _river_bank(light: Color, pan: float) -> void:
	_sky(Color(0.95, 0.62, 0.45) * light)
	_layer(FAR, pan * 0.15, 640.0, light)
	_layer(MIDDLE, pan * 0.4, 640.0, light)
	_layer(RIVER, pan * 0.75, 620.0, light)
	_ground(GROUND, pan, light)


# Sets


func _shop(light: Color, door_shift: float, has_door := true) -> void:
	draw_texture_rect(INTERIOR, Rect2(0, 0, 1280, 720), false, light)
	if has_door:
		draw_texture_rect(DOOR, Rect2(DOORWAY - 72.0 + door_shift, 252, 144, 316), false, light)


func _camp() -> void:
	_sky(Color(0.93, 0.62, 0.45))
	_layer(FAR, 0.0, 640.0, Color.WHITE)
	_layer(MIDDLE, 0.0, 640.0, Color(0.85, 0.88, 0.95))
	_layer(CAMP, 0.0, 600.0, Color(0.8, 0.82, 0.88))
	_ground(GROUND, 0.0, Color.WHITE)


func _dawn_street() -> void:
	var dawn := _ramp(0.0, 9.0)
	var light := Color(0.5, 0.56, 0.85).lerp(Color(1.0, 0.92, 0.85), dawn)
	_sky(Color(0.12, 0.14, 0.3).lerp(Color(1.0, 0.66, 0.45), dawn))
	draw_circle(Vector2(930, lerpf(620.0, 250.0, dawn)), 52.0, Color(1.0, 0.92, 0.65))
	var pan := time * STROLL
	_layer(FAR, pan * 0.15, 640.0, light)
	_layer(MIDDLE, pan * 0.4, 640.0, light)
	_layer(CITY, pan * 0.75, 620.0, light)
	_ground(STREET, pan, light)


func _sky(color: Color) -> void:
	draw_rect(Rect2(Vector2.ZERO, STAGE), color)


func _layer(picture: Texture2D, pan: float, bottom: float, light: Color) -> void:
	var area := picture.get_size() * 2.0
	var x := -fposmod(pan, area.x)
	while x < STAGE.x:
		draw_texture_rect(picture, Rect2(Vector2(roundf(x), bottom - area.y), area), false, light)
		x += area.x


func _ground(picture: Texture2D, pan: float, light: Color) -> void:
	_layer(picture, pan, FLOOR - 16.0 + picture.get_height() * 2.0, light)


func _water(level: float, light: Color) -> void:
	draw_rect(Rect2(0, level, STAGE.x, STAGE.y - level), Color(0.13, 0.36, 0.42, 0.88) * Color(light, 1.0))
	draw_rect(Rect2(0, level, STAGE.x, 4), Color(0.72, 0.92, 0.88))
	for i in 40:
		var x := fposmod(i * 97.0 + time * (20.0 + i % 5 * 9.0), STAGE.x)
		draw_rect(Rect2(floorf(x / 2.0) * 2.0, level + 12.0 + (i * 37) % 80, 26, 2), Color(0.5, 0.78, 0.78, 0.7))


func _rain(amount: float) -> void:
	for i in int(170 * amount):
		var speed := 900.0 + i % 7 * 60.0
		var y := fposmod(i * 131.0 + time * speed, 760.0) - 20.0
		var x := fposmod(i * 211.0 - y * 0.22, STAGE.x)
		draw_line(Vector2(x, y), Vector2(x - 5.0, y + 22.0), Color(0.75, 0.85, 0.95, 0.5), 2.0)


func _petals() -> void:
	for i in 26:
		var y := fposmod(i * 83.0 + time * (42.0 + i % 5 * 9.0), 540.0) + 40.0
		var x := fposmod(i * 157.0 + sin(time * 1.4 + i) * 34.0 - time * 22.0, STAGE.x)
		draw_rect(Rect2(floorf(x / 2.0) * 2.0, floorf(y / 2.0) * 2.0, 6, 4), Color(0.98, 0.62, 0.76))


func _sunbeam(strength: float, shift := 0.0) -> void:
	if strength <= 0.0:
		return
	var beam := PackedVector2Array([
		Vector2(672, 196), Vector2(944, 196), Vector2(640.0 + shift, FLOOR + 20.0), Vector2(230.0 + shift, FLOOR + 20.0)
	])
	draw_colored_polygon(beam, Color(1.0, 0.9, 0.6, 0.16 * strength))
	for i in 24:
		var t := fposmod(i * 0.137 + time * 0.03, 1.0)
		var x := lerpf(780.0, 440.0 + shift, t) + sin(time + i * 2.0) * 110.0
		draw_rect(Rect2(x, lerpf(210.0, FLOOR, t), 3, 3), Color(1, 0.95, 0.75, 0.55 * strength))


# Actors


func _sleepers() -> void:
	_hero_lying(BED - 30.0, FLOOR - 2.0, _loop(Clips.HERO_LYING, 4.2))
	CharacterArt.draw_son(self, _look(), Vector2(BED + 24.0, FLOOR), _loop(Clips.CHILD_LYING, 3.4))
	_base_transform()


func _hero(x: float, frame: int, facing := 1.0, y := FLOOR) -> void:
	CharacterArt.draw(self, _look(), Vector2(x, y), frame, facing)
	_base_transform()


func _hero_lying(x: float, y: float, frame: int, light := Color.WHITE) -> void:
	CharacterArt.draw(self, _look(), Vector2(x - 46.0, y), frame)
	_base_transform()
	if light != Color.WHITE:
		draw_rect(Rect2(x - 90.0, y - 44.0, 100, 48), Color(0.05, 0.07, 0.2, 0.35 * (1.0 - light.r)))


func _son(x: float, frame: int, facing := 1.0) -> void:
	CharacterArt.draw_son(self, _look(), Vector2(x, FLOOR), frame, facing)
	_base_transform()


func _child(x: float, frame: int, facing: float) -> void:
	_actor(CHILD, Vector2(x, FLOOR), frame, facing)


func _raider_runs(start: float, target: float, arrive: float) -> void:
	if time < start:
		return
	var progress := clampf((time - start) / (arrive - start), 0.0, 1.0)
	var x := lerpf(DOORWAY, target, progress)
	_actor(RAIDER, Vector2(x, FLOOR), _gait(Clips.RUN, -x) if progress < 1.0 else Clips.GRAB.x, -1.0)


func _actor(sheet: Texture2D, feet: Vector2, frame: int, facing: float) -> void:
	CharacterArt.sprite(self, sheet, Vector2(feet.x, feet.y), frame, facing)
	_base_transform()


func _flower(at: Vector2, angle := 0.0) -> void:
	draw_set_transform(at, angle)
	draw_texture_rect(FLOWER, Rect2(-10, -10, 20, 20), false)
	_base_transform()


func _club_on_ground(x: float) -> void:
	draw_line(Vector2(x - 26.0, FLOOR - 4.0), Vector2(x + 26.0, FLOOR - 6.0), Color(0.09, 0.07, 0.11), 14.0)
	draw_line(Vector2(x - 24.0, FLOOR - 4.0), Vector2(x + 24.0, FLOOR - 6.0), Color(0.49, 0.2, 0.13), 9.0)


func _blast(start: float, at: Vector2, zoom: float) -> void:
	var frame := int((time - start) / 0.07)
	if time < start or frame > 5:
		return
	var area := Vector2(96, 96) * zoom / 2.0
	draw_texture_rect_region(BURST, Rect2(at - area / 2.0, area), Rect2(frame * 48, 0, 48, 48))


## Frame of a gait after covering `distance`, so feet do not slide.
func _gait(clip: Vector2i, distance: float, height := CharacterArt.ADULT_HEIGHT) -> int:
	return CharacterArt.cycle(clip, distance / Gait.stride(clip, height))


func _loop(clip: Vector2i, seconds: float) -> int:
	return CharacterArt.cycle(clip, time / seconds)


func _look() -> Dictionary:
	return GameState.data.look


func _base_transform() -> void:
	draw_set_transform(Vector2.ZERO)


## 0 before `from`, 1 after `to`, smooth in between.
func _ramp(from: float, to: float) -> float:
	return smoothstep(from, to, time)
