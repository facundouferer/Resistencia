class_name Workbench
extends Interactable
## Turns scrap into permanent improvements, one after another.

const PICTURE := preload("res://art/scenery/workbench.png")
const UPGRADES := [
	{"cost": 6, "stat": "health", "text": "Vendas y placas: más vida"},
	{"cost": 10, "stat": "strength", "text": "Nudillos y filo: más daño"},
	{"cost": 12, "stat": "food", "text": "Cocina: la comida rinde más"},
	{"cost": 16, "stat": "health", "text": "Chaleco reforzado: más vida"},
	{"cost": 24, "stat": "strength", "text": "Hoja templada: más daño"},
]


func _ready() -> void:
	prompt = "Mejorar el refugio"


func interact(player: Player) -> void:
	var level := int(GameState.data.workbench)
	if level >= UPGRADES.size():
		player.noticed.emit("Ya no queda nada por mejorar")
		return
	var upgrade: Dictionary = UPGRADES[level]
	var scrap := player.backpack.count(Backpack.Item.SCRAP)
	if scrap < upgrade.cost:
		player.noticed.emit("%s. Chatarra: %d de %d" % [upgrade.text, scrap, upgrade.cost])
		return
	player.backpack.use(Backpack.Item.SCRAP, upgrade.cost)
	GameState.data.workbench = level + 1
	GameState.data.upgrades[upgrade.stat] = int(GameState.data.upgrades.get(upgrade.stat, 0)) + 1
	player.refresh_upgrades()
	player.health = player.max_health
	player.health_changed.emit(player.health, player.max_health)
	Sound.play("tool", 0.0)
	player.noticed.emit("Mejora lista. " + upgrade.text)


func _draw() -> void:
	CharacterArt.picture(self, PICTURE, Vector2(0, 40))
