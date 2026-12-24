class_name CharacterArt
extends RefCounted
## Draws character sprite sheets. The protagonist is tinted per layer: skin, hair and clothes.

const BODIES := ["Mujer", "Hombre"]
const SKINS := [Color("ffdcc0"), Color("f0b27a"), Color("bd7a4a"), Color("80502f")]
const HAIRS := [Color("4a332a"), Color("9a5f2c"), Color("f0c75a"), Color("d04a24"), Color("dcdce0")]
const CLOTHES := [Color("e85a52"), Color("5a94e8"), Color("f0be42"), Color("9474c4"), Color("f2f0ea")]

## Screen pixels per art pixel, for scenery. Characters have twice the detail.
const PIXEL := 2.0
## Height of an adult, from the ground to the top of the head.
const ADULT_HEIGHT := 88.0

const SON_BASE := preload("res://art/characters/son_base.png")
const SON_SKIN := preload("res://art/characters/son_skin.png")
const SON_HAIR := preload("res://art/characters/son_hair.png")

const SHEETS := [
	{
		"base": preload("res://art/characters/woman_base.png"),
		"skin": preload("res://art/characters/woman_skin.png"),
		"hair": preload("res://art/characters/woman_hair.png"),
		"clothes": preload("res://art/characters/woman_clothes.png"),
	},
	{
		"base": preload("res://art/characters/man_base.png"),
		"skin": preload("res://art/characters/man_skin.png"),
		"hair": preload("res://art/characters/man_hair.png"),
		"clothes": preload("res://art/characters/man_clothes.png"),
	},
]


## Draws the protagonist with the feet at `feet`.
static func draw(canvas: CanvasItem, look: Dictionary, feet: Vector2, frame := 0, facing := 1.0, zoom := 1.0, alpha := 1.0, angle := 0.0) -> void:
	var sheets: Dictionary = SHEETS[int(look.body)]
	sprite(canvas, sheets.base, feet, frame, facing, Color(1, 1, 1, alpha), zoom, angle)
	sprite(canvas, sheets.skin, feet, frame, facing, Color(SKINS[int(look.skin)], alpha), zoom, angle)
	sprite(canvas, sheets.hair, feet, frame, facing, Color(HAIRS[int(look.hair)], alpha), zoom, angle)
	sprite(canvas, sheets.clothes, feet, frame, facing, Color(CLOTHES[int(look.clothes)], alpha), zoom, angle)


## The son shares the skin and hair chosen for the protagonist.
static func draw_son(canvas: CanvasItem, look: Dictionary, feet: Vector2, frame := 0, facing := 1.0, angle := 0.0) -> void:
	sprite(canvas, SON_BASE, feet, frame, facing, Color.WHITE, 1.0, angle)
	sprite(canvas, SON_SKIN, feet, frame, facing, SKINS[int(look.skin)], 1.0, angle)
	sprite(canvas, SON_HAIR, feet, frame, facing, HAIRS[int(look.hair)], 1.0, angle)


## `facing` goes from -1 to 1. Values in between show the body halfway through a turn.
static func sprite(canvas: CanvasItem, sheet: Texture2D, feet: Vector2, frame := 0, facing := 1.0, tint := Color.WHITE, zoom := 1.0, angle := 0.0) -> void:
	var width := float(sheet.get_width()) / Clips.COLUMNS
	var size := Vector2(width, width * 5.0 / 6.0)
	var ground := size.y - floorf(size.y / 16.0)
	@warning_ignore("integer_division")
	var cell := Vector2(frame % Clips.COLUMNS, frame / Clips.COLUMNS) * size
	canvas.draw_set_transform(feet, angle, Vector2(zoom * facing, zoom))
	canvas.draw_texture_rect_region(sheet, Rect2(Vector2(-size.x / 2.0, -ground), size), Rect2(cell, size), tint)
	canvas.draw_set_transform(Vector2.ZERO)


## Eases `shown` towards `facing`, so a turn takes a few frames.
static func turn(shown: float, facing: float, delta: float) -> float:
	var next := move_toward(shown, signf(facing), delta * 14.0)
	return next if absf(next) > 0.3 else 0.3 * signf(facing)


## Draws a still picture centred horizontally, with its bottom edge at `bottom`.
static func picture(canvas: CanvasItem, texture: Texture2D, bottom: Vector2, zoom := 1.0) -> void:
	var size := texture.get_size() * PIXEL * zoom
	canvas.draw_texture_rect(texture, Rect2(bottom - Vector2(size.x / 2.0, size.y), size), false)


## Frame of a looping clip that lasts `seconds`.
static func loop(clip: Vector2i, seconds: float) -> int:
	return cycle(clip, Time.get_ticks_msec() / 1000.0 / seconds)


## Frame of a looping clip, where each whole number of `phase` is one repetition.
static func cycle(clip: Vector2i, phase: float) -> int:
	return clip.x + int(fposmod(phase, 1.0) * clip.y) % clip.y


## Frame of a clip played once. `progress` goes from 0 to 1.
static func once(clip: Vector2i, progress: float) -> int:
	return clip.x + clampi(int(progress * clip.y), 0, clip.y - 1)
