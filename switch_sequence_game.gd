extends Node3D
class_name SwitchSequenceGame

## Each switch gets a hidden target position (up/down) at start. Flip
## switches freely (spam allowed) — a switch's LED goes green whenever
## its CURRENT position matches its target, off otherwise. Win when all
## switches match simultaneously. Partway through, one target randomly
## flips sides, so an already-green switch can go dark again — keeps
## the player re-checking the whole panel instead of setting and
## forgetting each one.

signal solved(bonus_seconds: float)
signal failed(penalty_seconds: float)

@export var switches: Array[SwitchToggle] = []
@export var input_time_limit: float = 15.0
@export var target_flip_min_delay: float = 3.0  # how often a target
@export var target_flip_max_delay: float = 7.0  # silently switches sides
@export var bonus_seconds: float = 10.0
@export var penalty_seconds: float = 5.0

var _targets: Array[bool] = []
var _phase := "idle"  # idle, input
var _timer := 0.0
var _next_target_flip_timer := 0.0


func _ready() -> void:
	start(0)  # TEMP — remove once triggered from your 3D orchestrator instead


func start(difficulty: float = 0.0) -> void:
	_targets.clear()
	for s in switches:
		_targets.append(randi() % 2 == 1)
		s.reset()
		s.set_interactive(true)
		if not s.toggled.is_connected(_on_switch_toggled):
			s.toggled.connect(_on_switch_toggled)

	_update_all_leds()
	_phase = "input"
	_timer = input_time_limit
	_schedule_next_target_flip()


func _schedule_next_target_flip() -> void:
	_next_target_flip_timer = randf_range(target_flip_min_delay, target_flip_max_delay)


func _process(delta: float) -> void:
	if _phase != "input":
		return

	_timer -= delta
	if _timer <= 0.0:
		_fail()
		return

	_next_target_flip_timer -= delta
	if _next_target_flip_timer <= 0.0:
		_flip_one_target()
		_schedule_next_target_flip()


## Silently switches one random target to the opposite side — this is
## what makes an already-correct (green) switch go dark again.
func _flip_one_target() -> void:
	if _targets.is_empty():
		return
	var idx: int = randi() % _targets.size()
	_targets[idx] = not _targets[idx]
	_update_led(idx)


func _on_switch_toggled(switch: SwitchToggle, _is_on: bool) -> void:
	if _phase != "input":
		return
	var idx: int = switches.find(switch)
	if idx == -1:
		return
	_update_led(idx)
	_check_win()


func _update_led(idx: int) -> void:
	var is_match: bool = switches[idx].is_flipped() == _targets[idx]
	switches[idx].set_led(is_match)


func _update_all_leds() -> void:
	for i in range(switches.size()):
		_update_led(i)


func _check_win() -> void:
	for i in range(switches.size()):
		if switches[i].is_flipped() != _targets[i]:
			return
	_succeed()


func _succeed() -> void:
	_phase = "idle"
	for s in switches:
		s.set_interactive(false)
	emit_signal("solved", bonus_seconds)


func _fail() -> void:
	_phase = "idle"
	for s in switches:
		s.set_interactive(false)
	emit_signal("failed", penalty_seconds)
