extends Node
## Tracks missions. The world reports events ("track", "talk:rosa"...) and active missions advance.
## Progress lives in GameState.data.missions, so it is saved with the game.

signal changed
signal announced(text: String)

const ACTIVE := "active"
const DONE := "done"
const FAILED := "failed"

## `auto` missions start by themselves when their first event happens.
## `hours` gives a deadline, counted from the start.
const ALL := {
	"trail": {
		"title": "Las huellas",
		"steps": [
			{"event": "track", "count": 3, "text": "Buscar rastros de tu hijo en la peatonal"},
			{"event": "talk:rosa", "text": "Preguntar en la Plaza 25 de Mayo"},
		],
	},
	"water": {
		"title": "Agua limpia",
		"auto": true,
		"steps": [
			{"event": "filter", "text": "Sacar un filtro del sótano del edificio inundado, en la plaza"},
			{"event": "talk:rosa", "text": "Llevarle el filtro a Rosa"},
		],
	},
	"outpost": {
		"title": "El puesto de Los Lapachos",
		"auto": true,
		"steps": [
			{"event": "map", "text": "Robar el mapa del puesto sin que te vean. De noche ven menos"},
			{"event": "talk:rosa", "text": "Mostrarle el mapa a Rosa"},
		],
	},
	"children": {
		"title": "Los chicos de la plaza",
		"auto": true,
		"hours": 14.0,
		"steps": [
			{"event": "freed:plaza", "count": 3, "text": "Liberar a los chicos antes del traslado"},
		],
	},
	"radio": {
		"title": "La radio",
		"auto": true,
		"steps": [
			{"event": "item:7", "count": 3, "text": "Juntar repuestos en las terrazas"},
			{"event": "radio", "text": "Arreglar la radio de la terraza y defenderla"},
			{"event": "talk:tito", "text": "Contarle a Tito que la radio anda"},
		],
	},
	"collector": {
		"title": "El recaudador",
		"steps": [
			{"event": "boss:collector", "text": "Vencer al recaudador en el peaje, al este de la plaza"},
		],
	},
}


func start(id: String) -> void:
	if status(id):
		return
	var mission := {"status": ACTIVE, "step": 0, "count": 0}
	if ALL[id].has("hours"):
		mission.deadline = _now() + float(ALL[id].hours)
	_state()[id] = mission
	announced.emit("Misión nueva: " + ALL[id].title)
	Sound.play("mission", 0.0)
	changed.emit()


## "" when it has not started, otherwise ACTIVE, DONE or FAILED.
func status(id: String) -> String:
	return _state()[id].status if _state().has(id) else ""


func step(id: String) -> int:
	return int(_state()[id].step) if _state().has(id) else 0


## `only` limits which missions listen. Empty means all of them.
func report(event: String, only: Array = []) -> void:
	for id: String in ALL:
		if ALL[id].get("auto", false) and not status(id) and ALL[id].steps[0].event == event:
			start(id)
	for id: String in ALL:
		if (only.is_empty() or id in only) and status(id) == ACTIVE and ALL[id].steps[step(id)].event == event:
			_advance(id)


## Total hours since the beginning, called as the clock moves.
func check_deadlines() -> void:
	for id: String in _state():
		var mission: Dictionary = _state()[id]
		if mission.status == ACTIVE and mission.has("deadline") and _now() > float(mission.deadline):
			mission.status = FAILED
			announced.emit("Misión perdida: " + ALL[id].title)
			changed.emit()


## One line per active mission, for the screen.
func describe() -> String:
	var lines: Array[String] = []
	for id: String in ALL:
		if status(id) != ACTIVE:
			continue
		var mission: Dictionary = _state()[id]
		var goal: Dictionary = ALL[id].steps[step(id)]
		var line: String = goal.text
		if goal.has("count"):
			line += " (%d/%d)" % [int(mission.count), goal.count]
		if mission.has("deadline"):
			line += ". Quedan %d h" % ceili(float(mission.deadline) - _now())
		lines.append("%s\n  %s" % [ALL[id].title, line])
	return "\n".join(lines)


func _advance(id: String) -> void:
	var mission: Dictionary = _state()[id]
	mission.count = int(mission.count) + 1
	if int(mission.count) >= int(ALL[id].steps[step(id)].get("count", 1)):
		mission.step = step(id) + 1
		mission.count = 0
		if step(id) >= ALL[id].steps.size():
			mission.status = DONE
			announced.emit("Misión cumplida: " + ALL[id].title)
			Sound.play("mission", 0.0)
	changed.emit()


func _state() -> Dictionary:
	return GameState.data.missions


func _now() -> float:
	return float(GameState.data.day) * 24.0 + float(GameState.data.hour)
