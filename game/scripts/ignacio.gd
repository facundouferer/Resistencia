class_name Ignacio
extends Boss
## Leader of the Lapachos: stalks, warns with a raised club, then charges or leaps.

const BOSS_SHEET := preload("res://art/characters/ignacio.png")

enum Phase { STALK, WINDUP, CHARGE, REST }

const TAUNTS := [
	"Ignacio: ¡Qué linda visita! Pasen, pasen, que hay lugar.",
	"Ignacio: Yo les di un techo. ¿Vos qué le diste?",
	"Ignacio: Tu hijo ya me sonríe, ¿sabías?",
	"Ignacio: Esta ciudad se hundió, y yo la saqué a flote.",
]

@export var charge_speed := 430.0
@export var leap_speed := 560.0

var _phase := Phase.REST
var _phase_left := 0.6
var _taunt := 0


func _ready() -> void:
	super()
	add_to_group("ignacio")


func _fall() -> void:
	remove_from_group("ignacio")
	spoke.emit("Ignacio cayó. Los Lapachos huyen.")


func _walk() -> void:
	var delta := get_physics_process_delta_time()
	var player := _opponent()
	if player == null:
		velocity.x = 0.0
		return
	_phase_left -= delta
	var toward := signf(player.global_position.x - global_position.x)
	match _phase:
		Phase.STALK:
			_direction = toward
			velocity.x = _direction * chase_speed
			if _phase_left <= 0.0:
				_enter(Phase.WINDUP, 0.55)
				Sound.play("windup")
		Phase.WINDUP:
			velocity.x = 0.0
			_direction = toward
			if _phase_left <= 0.0:
				if randf() < 0.4:
					velocity.y = -leap_speed
				_enter(Phase.CHARGE, 0.8)
				Sound.play("charge")
				velocity.x = _direction * charge_speed
		Phase.CHARGE:
			velocity.x = _direction * charge_speed
			if _phase_left <= 0.0 or is_on_wall():
				_enter(Phase.REST, 0.9)
		Phase.REST:
			velocity.x = 0.0
			if _phase_left <= 0.0:
				spoke.emit(TAUNTS[_taunt % TAUNTS.size()])
				_taunt += 1
				_enter(Phase.STALK, 1.6)


func _enter(phase: Phase, seconds: float) -> void:
	_phase = phase
	_phase_left = seconds


func _sheet() -> Texture2D:
	return BOSS_SHEET


func _frame(delta: float) -> int:
	match _phase:
		Phase.WINDUP:
			return CharacterArt.once(Clips.CLUB, 0.45 * (1.0 - _phase_left / 0.55))
		Phase.CHARGE:
			return _gait.advance(velocity.x * _direction * delta, delta)
		Phase.REST:
			return CharacterArt.once(Clips.CLUB, 0.45 + (0.9 - _phase_left) / 0.45) if _phase_left > 0.6 else CharacterArt.loop(Clips.PANT, 1.4)
	return super(delta)
