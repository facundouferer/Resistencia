class_name BenchPoint
extends UsePoint
## Workbench. Turns scrap into permanent improvements, one after another.

const UPGRADES := [
	{"cost": 6, "stat": "health", "text": "Vendas y placas: más vida"},
	{"cost": 10, "stat": "strength", "text": "Nudillos y filo: más daño"},
	{"cost": 12, "stat": "food", "text": "Cocina: la comida rinde más"},
	{"cost": 16, "stat": "health", "text": "Chaleco reforzado: más vida"},
	{"cost": 24, "stat": "strength", "text": "Hoja templada: más daño"},
]


func use(hero: Hero) -> void:
	var level := int(GameState.data.workbench)
	if level >= UPGRADES.size():
		hero.noticed.emit("Ya no queda nada por mejorar")
		return
	var upgrade: Dictionary = UPGRADES[level]
	var scrap := hero.backpack.count(Backpack.Item.SCRAP)
	if scrap < upgrade.cost:
		hero.noticed.emit("%s. Chatarra: %d de %d" % [upgrade.text, scrap, upgrade.cost])
		return
	hero.backpack.use(Backpack.Item.SCRAP, upgrade.cost)
	GameState.data.workbench = level + 1
	GameState.data.upgrades[upgrade.stat] = int(GameState.data.upgrades.get(upgrade.stat, 0)) + 1
	hero.vitals.refresh_upgrades()
	hero.vitals.fill()
	Sound.play("tool", 0.0)
	hero.noticed.emit("Mejora lista. " + upgrade.text)


func _build() -> void:
	Shapes.box(self, Vector3(1.8, 0.1, 0.8), Vector3(0, 0.9, -0.3), Color("7a5a3e"))
	for x: float in [-0.8, 0.8]:
		Shapes.box(self, Vector3(0.1, 0.9, 0.7), Vector3(x, 0.45, -0.3), Color("5b4636"))
	Shapes.box(self, Vector3(0.35, 0.25, 0.3), Vector3(-0.5, 1.05, -0.3), Color("a8433c"))
	Shapes.box(self, Vector3(0.6, 0.05, 0.1), Vector3(0.35, 0.98, -0.2), Color("9aa4ad"))
	_show_mark(1.7)
