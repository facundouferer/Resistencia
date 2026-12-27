class_name Conversations
extends RefCounted
## What each survivor says. The first entry whose conditions all hold is used.
## Conditions: "" not started, "active", "done", "failed", or "step:N" while active.

const NAMES := {"rosa": "Rosa", "tito": "Tito", "benja": "Benja"}

const ALL := {
	"rosa": [
		{
			"when": {"trail": "step:1"},
			"news": true,
			"lines": [
				["rosa", "Quieta la mano. Si fueras de Los Lapachos ya me habrías pegado."],
				["you", "Busco a mi hijo. Se lo llevaron de la peatonal."],
				["rosa", "Los vi cruzar la plaza con un chico. Pasaron por el peaje, hacia el río."],
				["rosa", "Ahí manda el recaudador. Sin el mapa de sus guardias no llegás ni a la barrera."],
				["rosa", "El mapa está en el puesto, al este de la plaza. Andá de noche y escondete en los yuyos."],
				["rosa", "Y si te animás: en el sótano del edificio inundado quedó un filtro. Acá el agua nos está enfermando."],
			],
			"start": ["outpost", "water"],
		},
		{
			"when": {"water": "step:1"},
			"news": true,
			"lines": [
				["rosa", "¡El filtro! Hace meses que tomamos agua marrón."],
				["rosa", "Llevate estas botellas. Desde hoy, cada trago te va a rendir más."],
			],
		},
		{
			"when": {"outpost": "step:1"},
			"news": true,
			"lines": [
				["rosa", "A ver ese mapa... Cambian la guardia y el recaudador queda solo."],
				["rosa", "Juega sucio: tira bolsas de monedas. Cuando se cansa, pegale."],
				["rosa", "Si alguien más pudiera ayudarte... Tito, en la peatonal, hablaba de una radio."],
			],
			"start": ["collector"],
		},
		{
			"when": {"collector": "done"},
			"lines": [["rosa", "Cayó el recaudador y esta noche la plaza cantó. Traé a tu hijo a casa."]],
		},
		{
			"when": {"outpost": "active"},
			"lines": [["rosa", "El puesto está al este. Si te ven, escondete y esperá a que se calmen."]],
		},
		{
			"when": {"water": "active"},
			"lines": [["rosa", "Cuando saques el filtro, el sótano se va a llenar. No te quedes mirando."]],
		},
		{
			"when": {"collector": "active"},
			"lines": [["rosa", "El peaje está al final de la plaza. Descansá antes de ir."]],
		},
		{"when": {}, "lines": [["rosa", "Acá nadie regala nada. Pero tampoco se deja sola a la gente."]]},
	],
	"tito": [
		{
			"when": {"radio": ""},
			"news": true,
			"lines": [
				["tito", "¿Ves la antena ahí arriba? Desde esa terraza se escuchaba toda la provincia."],
				["tito", "Los Lapachos la rompieron. Con tres repuestos la hago hablar de nuevo."],
				["tito", "Están desparramados por las terrazas. Cuidado: en cuanto suene, van a subir a callarla."],
			],
			"start": ["radio"],
		},
		{
			"when": {"radio": "step:2"},
			"news": true,
			"lines": [
				["tito", "¡La escuché desde acá! Y no fui el único: contestaron los vecinos de Villa Prosperidad."],
				["tito", "Me dijeron que si vas al peaje, los guardias del recaudador van a estar ocupados."],
			],
		},
		{
			"when": {"radio": "step:1"},
			"lines": [["tito", "Ya tenés los tres repuestos. La radio está arriba de todo."]],
		},
		{
			"when": {"radio": "active"},
			"lines": [["tito", "Tres repuestos. Fijate en los bordes de las terrazas."]],
		},
		{"when": {}, "lines": [["tito", "Shhh... Escuchá. Hay gente viva del otro lado del río."]]},
	],
	"benja": [
		{
			"when": {"children": ""},
			"news": true,
			"lines": [
				["benja", "¡No grites! Yo me escapé, pero agarraron a tres de los míos."],
				["benja", "Los tienen en la plaza. En unas horas los pasan al campamento y no vuelven."],
				["you", "Decime dónde."],
				["benja", "Uno arriba de los techos de mármol, otro pasando el agua y otro con el del escudo."],
				["benja", "Al del escudo no le pegues de frente. Saltalo."],
			],
			"start": ["children"],
		},
		{
			"when": {"children": "active"},
			"lines": [["benja", "Apurate, por favor. No se quedan mucho en ningún lado."]],
		},
		{
			"when": {"children": "failed"},
			"lines": [["benja", "Se los llevaron. Ya no están."]],
		},
		{"when": {}, "lines": [["benja", "Están todos. ¡Están todos! Cuando seas viejo te voy a cuidar yo."]]},
	],
}


## Advice that changes in the 3D game, where nobody jumps.
const IN_3D := {"Al del escudo no le pegues de frente. Saltalo.": "Al del escudo no le pegues de frente. Buscale la espalda."}

## What the bosses shout while they fight.
const TAUNTS := {
	"ignacio": [
		"Ignacio: ¡Qué linda visita! Pasen, pasen, que hay lugar.",
		"Ignacio: Yo les di un techo. ¿Vos qué le diste?",
		"Ignacio: Tu hijo ya me sonríe, ¿sabías?",
		"Ignacio: Esta ciudad se hundió, y yo la saqué a flote.",
	],
	"collector": [
		"Recaudador: Para cruzar se paga. Con lo que tengas.",
		"Recaudador: Tu pibe ya cruzó. Ese salió barato.",
		"Recaudador: Todo tiene precio en esta ciudad. Vos también.",
	],
}


static func find(npc: String) -> Dictionary:
	for entry: Dictionary in ALL[npc]:
		if entry.when.keys().all(func(id: String) -> bool: return _holds(id, entry.when[id])):
			return entry
	return {}


static func _holds(mission: String, wanted: String) -> bool:
	var status := Missions.status(mission)
	if wanted.begins_with("step:"):
		return status == Missions.ACTIVE and Missions.step(mission) == int(wanted.trim_prefix("step:"))
	return status == wanted
