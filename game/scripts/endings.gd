class_name Endings
extends RefCounted
## Chooses the ending from how long the search took and who was helped.

const LAST_GOOD_DAY := 8
const FREED_NEEDED := 5


static func choose(day: int, freed: int) -> String:
	if day <= LAST_GOOD_DAY:
		return "together"
	return "way_back" if freed >= FREED_NEEDED else "too_late"
