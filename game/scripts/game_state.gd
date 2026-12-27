extends Node
## Progress that survives scene changes and is written to the save file.

## The 2D game used "user://save.json", which may still be on the player's disk and is never written.
var save_path := "user://save_3d.json"
var data := {}
## Which story the story screen tells: "intro" or an ending name.
var story := "intro"
## Replaceable so tests can observe scene changes without performing them.
var scene_changer: Callable = _change_scene


## Here and not in _ready, because things in the city ask what was taken as they enter the tree.
func _init() -> void:
	reset()


func reset() -> void:
	data = {
		"zone": "",
		"entry": "",
		"day": 1,
		"hour": 20.0,
		"health": 5,
		"food": 80.0,
		"water": 80.0,
		"energy": 80.0,
		"items": {},
		"taken": {},
		"freed": 0,
		"missions": {},
		"upgrades": {},
		"workbench": 0,
		"bound": false,
		"look": {"body": 0, "skin": 1, "hair": 0, "clothes": 0},
	}


## Works with any player that carries Vitals, Survival and Backpack nodes.
func capture(player: Node, clock: GameClock) -> void:
	data.day = clock.day
	data.hour = clock.hour
	var survival: Survival = player.get_node("Survival")
	data.health = (player.get_node("Vitals") as Vitals).health
	data.food = survival.food
	data.water = survival.water
	data.energy = survival.energy
	data.items = (player.get_node("Backpack") as Backpack).to_dictionary()


func apply(player: Node, clock: GameClock) -> void:
	clock.day = int(data.day)
	clock.hour = data.hour
	var vitals: Vitals = player.get_node("Vitals")
	vitals.refresh_upgrades()
	vitals.health = mini(int(data.health), vitals.max_health)
	var survival: Survival = player.get_node("Survival")
	survival.food = data.food
	survival.water = data.water
	survival.energy = data.energy
	(player.get_node("Backpack") as Backpack).load_dictionary(data.items)


func go_to(scene: String) -> void:
	scene_changer.call(scene)


## Remembers that a pickup, gate or captive is gone for good, with names like "street/Machete".
func mark(id: String) -> void:
	data.taken[id] = true


func is_marked(id: String) -> bool:
	return data.taken.has(id)


func has_save() -> bool:
	return FileAccess.file_exists(save_path)


func save_game() -> bool:
	var file := FileAccess.open(save_path, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify(data))
	return true


func load_game() -> bool:
	if not has_save():
		return false
	var loaded: Variant = JSON.parse_string(FileAccess.get_file_as_string(save_path))
	if not loaded is Dictionary:
		return false
	reset()
	data.merge(loaded, true)
	return true


func _change_scene(scene: String) -> void:
	get_tree().change_scene_to_file.call_deferred(scene)
