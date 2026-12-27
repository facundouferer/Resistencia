class_name Save3D
extends RefCounted
## Where the game continues, and how saves of the retired 2D game are brought in.

const OLD := "user://save.json"
const VERSION := 3
const START := "res://3d/world/city.tscn"
const STORY := "res://3d/story_3d.tscn"
const OLD_ZONES := "res://scenes/zones/"


## Plays a cutscene.
static func tell_story(id: String) -> void:
	GameState.story = id
	GameState.go_to(STORY)


## Loads a save of the 2D game into memory. The original file is only read.
static func import_old(path := OLD) -> bool:
	if not FileAccess.file_exists(path):
		return false
	var loaded: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not loaded is Dictionary:
		return false
	GameState.reset()
	GameState.data.merge(loaded, true)
	var taken := {}
	for key: String in GameState.data.taken:
		taken[key.trim_prefix(OLD_ZONES).replace(".tscn/", "/")] = true
	GameState.data.taken = taken
	GameState.data.zone = START
	GameState.data.entry = ""
	GameState.data.version = VERSION
	return true
