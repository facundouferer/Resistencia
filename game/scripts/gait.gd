class_name Gait
extends RefCounted
## Chooses walking, jogging or running and advances it by the distance covered,
## so the supporting foot stays planted on the ground.

const JOG_FROM := 112.0
const RUN_FROM := 205.0
## Keeps a speed near a limit from flickering between two gaits.
const MARGIN := 14.0

var phase := 0.0

var _height := 88.0
var _clip := Clips.WALK


func _init(height := 88.0) -> void:
	_height = height


## `distance` is signed: negative means stepping backwards. Returns the frame to draw.
func advance(distance: float, delta: float) -> int:
	var speed := absf(distance) / maxf(delta, 0.0001) * 88.0 / _height
	var jog := JOG_FROM + (-MARGIN if _clip != Clips.WALK else MARGIN)
	var run := RUN_FROM + (-MARGIN if _clip == Clips.RUN else MARGIN)
	_clip = Clips.WALK if speed < jog else Clips.JOG if speed < run else Clips.RUN
	phase = fposmod(phase + distance / stride(_clip, _height), 1.0)
	return CharacterArt.cycle(_clip, phase)


static func stride(clip: Vector2i, height := 88.0) -> float:
	match clip:
		Clips.RUN:
			return Clips.RUN_STRIDE * height
		Clips.JOG:
			return Clips.JOG_STRIDE * height
	return Clips.WALK_STRIDE * height
