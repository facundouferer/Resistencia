class_name Collector
extends Boss
## Toll keeper: throws bags of coins from afar, lunges up close, then runs out of breath.
## At half health he gets faster and, if nobody helps, his bodyguards arrive.

const COLLECTOR_SHEET := preload("res://art/characters/collector.png")
const ENEMY := preload("res://scenes/enemy.tscn")
const THROW_TIME := 0.42

enum Phase { WALK, THROW, WINDUP, LUNGE, REST }

const TAUNTS := [
	"Recaudador: Para cruzar se paga. Con lo que tengas.",
	"Recaudador: Tu pibe ya cruzó. Ese salió barato.",
	"Recaudador: Todo tiene precio en esta ciudad. Vos también.",
]

var _phase := Phase.REST
var _phase_left := 1.0
var _bags_left := 0
var _taunt := 0
var _is_furious := false


func _ready() -> void:
	super()
	if GameState.is_taken(self):
		queue_free()


func take_damage(amount: int, source_x: float) -> void:
	super(amount * (2 if _phase == Phase.REST else 1), source_x)
	if not _is_furious and health > 0 and health * 2 <= max_health:
		_is_furious = true
		if Missions.status("radio") == Missions.DONE:
			spoke.emit("Recaudador: ¡Guardias! ¿Dónde están mis guardias?")
		else:
			spoke.emit("Recaudador: ¡Guardias! ¡Que pague con los huesos!")
			_call_bodyguards.call_deferred()


func _fall() -> void:
	GameState.take(self)
	spoke.emit("Recaudador: El río... Se lo llevaron por el río...")


func _call_bodyguards() -> void:
	for side: float in [-1.0, 1.0]:
		var raider: Enemy = ENEMY.instantiate()
		raider.position = position + Vector2(side * 380.0, 0)
		raider.sight_distance = 900.0
		get_parent().add_child(raider)


func _walk() -> void:
	var player := _opponent()
	if player == null:
		velocity.x = 0.0
		return
	var haste := 1.35 if _is_furious else 1.0
	_phase_left -= get_physics_process_delta_time() * haste
	var offset := player.global_position.x - global_position.x
	if _phase != Phase.LUNGE and _phase != Phase.REST:
		_direction = signf(offset)
	velocity.x = 0.0
	match _phase:
		Phase.WALK:
			velocity.x = _direction * chase_speed * haste
			if absf(offset) < 120.0:
				_enter(Phase.WINDUP, 0.5)
				Sound.play("windup")
			elif _phase_left <= 0.0:
				_bags_left = 5 if _is_furious else 3
				_enter(Phase.THROW, 0.5)
		Phase.THROW:
			if _phase_left <= 0.0:
				var spread := (_bags_left - 2) * 80.0
				var target := position + player.global_position - global_position + Vector2(spread, 0)
				Projectile.throw(self, position + Vector2(20 * _direction, -56), target, 0.9, "coins")
				Sound.play("slash")
				_bags_left -= 1
				_phase_left = THROW_TIME
				if _bags_left <= 0:
					_enter(Phase.REST, 1.3)
		Phase.WINDUP:
			if _phase_left <= 0.0:
				_enter(Phase.LUNGE, 0.4)
				Sound.play("charge")
		Phase.LUNGE:
			velocity.x = _direction * 480.0
			if _phase_left <= 0.0 or is_on_wall():
				_enter(Phase.REST, 1.3)
		Phase.REST:
			if _phase_left <= 0.0:
				spoke.emit(TAUNTS[_taunt % TAUNTS.size()])
				_taunt += 1
				_enter(Phase.WALK, 1.6)


func _enter(phase: Phase, seconds: float) -> void:
	_phase = phase
	_phase_left = seconds


func _sheet() -> Texture2D:
	return COLLECTOR_SHEET


func _frame(delta: float) -> int:
	match _phase:
		Phase.THROW:
			return CharacterArt.once(Clips.THROW, 0.6 * (1.0 - clampf(_phase_left / THROW_TIME, 0.0, 1.0)))
		Phase.WINDUP:
			return CharacterArt.once(Clips.CLUB, 0.45 * (1.0 - _phase_left / 0.5))
		Phase.LUNGE:
			return CharacterArt.once(Clips.CLUB, 0.45 + 0.55 * (1.0 - _phase_left / 0.4))
		Phase.REST:
			return CharacterArt.loop(Clips.PANT, 1.4)
	return super(delta)
