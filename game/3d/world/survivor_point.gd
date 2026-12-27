class_name SurvivorPoint
extends UsePoint
## Someone who talks, gives missions and remembers what you did.

const LOOKS := {
	"rosa": ["Business_Female_02", {"hair": Color("b9b4ab")}],
	"tito": ["Male_Adult_05", {}],
	"benja": ["Male_Child_02", {}],
}

@export_enum("rosa", "tito", "benja") var who := "rosa"

var person := Person.new()


func use(hero: Hero) -> void:
	var talk := Conversations.find(who)
	var to := global_position - hero.global_position
	hero.facing = Vector3(to.x, 0, to.z).normalized()
	hero.talk_requested.emit(_adapt(talk.lines), _finish.bind(talk))


func has_news() -> bool:
	return Conversations.find(who).get("news", false)


static func _adapt(lines: Array) -> Array:
	return lines.map(func(line: Array) -> Array: return [line[0], Conversations.IN_3D.get(line[1], line[1])])


func _finish(talk: Dictionary) -> void:
	# Other news wait for their own talk.
	Missions.report("talk:" + who, talk.when.keys())
	for mission: String in talk.get("start", []):
		Missions.start(mission)


func _build() -> void:
	prompt = "Hablar con " + Conversations.NAMES[who]
	add_child(person)
	person.dress(LOOKS[who][0], LOOKS[who][1], 0.45)
	var body := StaticBody3D.new()
	Shapes.collider(body, Vector3(0.5, 1.7, 0.5), Vector3(0, 0.85, 0))
	add_child(body)
	_show_mark(1.65 if who == "benja" else 2.15)


func _process(delta: float) -> void:
	super(delta)
	_mark.visible = has_news()
	var hero: Hero = get_tree().get_first_node_in_group("hero")
	if hero and hero.global_position.distance_to(global_position) < 6.0:
		var to := hero.global_position - global_position
		person.rotation.y = lerp_angle(person.rotation.y, atan2(-to.x, -to.z), 1.0 - exp(-4.0 * delta))
	person.advance(0.0, delta)
