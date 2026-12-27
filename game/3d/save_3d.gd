class_name Save3D
extends RefCounted
## The 3D game keeps its own save file while both games live together.

const OLD := "user://save.json"
const PATH := "user://save_3d.json"
const VERSION := 2
const START := "res://3d/world/street.tscn"
const OLD_ZONES := "res://scenes/zones/"


## Points saving to the 3D file. Tests use their own path, which is respected.
static func use() -> void:
	if GameState.save_path == OLD:
		GameState.save_path = PATH


static func release() -> void:
	if GameState.save_path == PATH:
		GameState.save_path = OLD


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
