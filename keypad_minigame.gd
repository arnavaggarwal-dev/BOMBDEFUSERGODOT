extends Control
class_name KeypadMinigame

## Build the UI yourself in the editor as children of this Control:
##   - Label "CodeDisplay"  — shows the flashed code, then the typed input
##   - GridContainer "Digits" with 10 Button children (text "0".."9")
##   - Button "Backspace" (optional) — assign to `backspace_button`
##   - Button "Clear" (optional) — assign to `clear_button`
## Digit buttons auto-connect via _ready(); Backspace/Clear connect
## automatically too if assigned.

signal solved(bonus_seconds: float)
signal failed(penalty_seconds: float)

@export var code_display: Label
@export var digit_grid: GridContainer  # container holding your 10 buttons
@export var backspace_button: Button
@export var clear_button: Button
@export var flash_duration: float = 1.5
@export var input_time_limit: float = 15
@export var base_digit_count: int = 4
@export var bonus_seconds: float = 5
@export var penalty_seconds: float = 5.0

var _target_code := ""
var _typed := ""
var _phase := "idle"  # idle, flashing, input
var _timer := 0.0


func _ready() -> void:
	if digit_grid:
		for child in digit_grid.get_children():
			if child is Button:
				child.pressed.connect(_on_digit_pressed.bind(child.text))
	if backspace_button:
		backspace_button.pressed.connect(_on_backspace_pressed)
	if clear_button:
		clear_button.pressed.connect(_on_clear_pressed)


func start(difficulty: float = 0.0) -> void:
	var digit_count: int = base_digit_count + int(difficulty)  # harder = more digits
	_target_code = ""
	for i in range(digit_count):
		_target_code += str(randi() % 10)

	_typed = ""
	_phase = "flashing"
	_timer = flash_duration
	if code_display:
		code_display.text = _target_code


func _process(delta: float) -> void:
	if _phase == "idle":
		return
	_timer -= delta

	if _phase == "flashing":
		if _timer <= 0.0:
			_phase = "input"
			_timer = input_time_limit
			if code_display:
				code_display.text = "____".substr(0, _target_code.length())
	elif _phase == "input":
		if _timer <= 0.0:
			_fail()


func _on_digit_pressed(digit: String) -> void:
	if _phase != "input":
		return
	_typed += digit
	_update_display()

	if _typed.length() >= _target_code.length():
		if _typed == _target_code:
			_succeed()
		else:
			_fail()


func _on_backspace_pressed() -> void:
	if _phase != "input" or _typed.is_empty():
		return
	_typed = _typed.substr(0, _typed.length() - 1)
	_update_display()


func _on_clear_pressed() -> void:
	if _phase != "input":
		return
	_typed = ""
	_update_display()


func _update_display() -> void:
	if code_display:
		code_display.text = _typed + "____".substr(0, _target_code.length() - _typed.length())


func _succeed() -> void:
	_phase = "idle"
	if code_display:
		code_display.text = "SOLVED"
		code_display.modulate = Color(0.2, 1.0, 0.2)
	emit_signal("solved", bonus_seconds)


func _fail() -> void:
	_phase = "idle"
	if code_display:
		code_display.text = "FAILED"
		code_display.modulate = Color(1.0, 0.2, 0.2)
	emit_signal("failed", penalty_seconds)
