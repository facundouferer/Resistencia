class_name Backpack
extends Node
## Items the player carries, stored as amounts per kind.

signal changed

enum Item { FOOD, WATER, MACHETE, HOOK, CROWBAR, SCRAP, FILTER, PART, BOAT }

const TOOLS := [Item.MACHETE, Item.HOOK, Item.CROWBAR, Item.BOAT]
const NAMES := {
	Item.FOOD: "Comida",
	Item.WATER: "Agua",
	Item.MACHETE: "Machete",
	Item.HOOK: "Garfio",
	Item.CROWBAR: "Barreta",
	Item.SCRAP: "Chatarra",
	Item.FILTER: "Filtro",
	Item.PART: "Repuesto",
	Item.BOAT: "Bote",
}

var _amounts := {}


func add(item: Item, amount := 1) -> void:
	_amounts[item] = count(item) + amount
	changed.emit()


## Removes units. Returns false when there are not enough.
func use(item: Item, amount := 1) -> bool:
	if count(item) < amount:
		return false
	_amounts[item] -= amount
	changed.emit()
	return true


func count(item: Item) -> int:
	return _amounts.get(item, 0)


func has(item: Item) -> bool:
	return count(item) > 0


func describe() -> String:
	var parts: Array[String] = []
	for item: Item in NAMES:
		if has(item):
			parts.append("%s x%d" % [NAMES[item], count(item)])
	return ", ".join(parts) if parts else "vacía"


## String keys, because JSON does not keep integer ones.
func to_dictionary() -> Dictionary:
	var result := {}
	for item: Item in _amounts:
		result[str(item)] = _amounts[item]
	return result


func load_dictionary(amounts: Dictionary) -> void:
	_amounts.clear()
	for key: String in amounts:
		_amounts[int(key)] = int(amounts[key])
	changed.emit()
